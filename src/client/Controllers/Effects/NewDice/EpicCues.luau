-- Trigger / status / merge cues of E11 Reaper, XE12 Tether, XE13 Mint, XE14 Surge (data: StylesEpics.Cues).
-- Reads the server's F records (shots and the Id-less markers EnemyView skips) and the State snapshot; never
-- decides a number: rings, threads, timers and buffs only redraw the server's Reap / Chunk / Tt / Sh / MintAt / Mp /
-- Su / SuAt. Everything is pooled (FxLib meshes / beams / emitters, plus a small Neon block pool created once and
-- reused); one shared Fx loop draws all cues and gives every object back on finish, Clear() or Fx.Clear().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local MatchClock = require(script.Parent.Parent.Parent.MatchClock)
local Effects = script.Parent.Parent
local Controllers = Effects.Parent
local FxCore = require(Effects.FxCore)
local Fx = require(Effects.FxLib)
local EmitterLayers = require(Effects.EmitterLayers)
local DiceVisuals = require(Controllers.Dice.Visuals)
local NetClient = require(Controllers.NetClient)
local SettingsLogic = require(Controllers.Settings.SettingsLogic)
local Styles = require(script.Parent.StylesEpics)
local MintHud = require(script.Parent.MintHud)
local DiceWiring = require(script.Parent.Parent.DiceWiring)

local Cues = Styles.Cues
local R, T, M, S = Cues.E11, Cues.XE12, Cues.XE13, Cues.XE14
local UP = Vector3.yAxis
local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)
local DIE = DiceVisuals.Size("E11") -- every die is the same cube
local K = Fx.Scale(DIE) -- emitter sizes are authored at D = 5
local BLOCK_MAX = 48 -- 4 Reaper rings (32) + 2 Surge buffs (14) + slack
local CHORDS = Styles.ringChords()

local EpicCues = {}

local enemies = {} -- EnemyView's live table (id -> entry); read only
local folder: Folder? = nil
local snap = nil
local prevBoards = {}
local rings, tethers, mints, surges = {}, {}, {}, {}
local transients = {} -- { update(clock, low, reduced) -> done, release() }
local handle = nil
local strikeBusy = 0

-- Pools ---------------------------------------------------------------------------------------------------------------

local blocks = FxCore.newPool(function()
	local p = Instance.new("Part")
	p.Name = "EpicFx"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = NEON
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Transparency = 1
	return p
end, function(p)
	p.Parent = nil
	p.Transparency = 1
end, BLOCK_MAX)

local function block(color: Color3, size: Vector3): BasePart?
	local p = blocks.borrow()
	if p then
		p.Color, p.Size, p.Transparency, p.Parent = color, size, 1, folder
	end
	return p
end

local function mesh(key: string, color: Color3): MeshPart?
	return Fx.Part(key, { Parent = folder, Color = color, Material = NEON, Transparency = 1 })
end

local function free(p)
	if p and not blocks.release(p) then
		Fx.Release(p)
	end
end

local function freeAll(list)
	for i = #list, 1, -1 do
		free(list[i])
		list[i] = nil
	end
end

local function beam(color: Color3, segments: number?)
	local h = Fx.Beam(workspace.Terrain, workspace.Terrain, {
		Color = color,
		Width0 = 0,
		Segments = segments or 1,
		LightEmission = 1,
	})
	return h
end

local function freeBeam(h)
	if h then
		h.a0.CFrame, h.a1.CFrame = CFrame.identity, CFrame.identity -- other users only set Position
		Fx.ReleaseBeam(h)
	end
end

-- Timer plates (Mint): an invisible plate on the die top with a SurfaceGui ring of ticks. Created once, reused.
local plates = FxCore.newPool(function()
	local p = Instance.new("Part")
	p.Name = "MintTimer"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(M.ringOuter + 0.2, 0.05, M.ringOuter + 0.2)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(260, 260)
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.Parent = p
	local ticks = {}
	local mid = (M.ringOuter + M.ringInner) / 4 / (M.ringOuter + 0.2) -- ring centre line as a share of the plate
	for i = 1, M.ticks do
		local a = (i - 0.5) / M.ticks * math.pi * 2
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5 + math.sin(a) * mid, 0.5 - math.cos(a) * mid)
		f.Size = UDim2.fromScale(0.035, 0.07)
		f.Rotation = math.deg(a)
		f.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		f.Parent = gui
		ticks[i] = f
	end
	return { part = p, ticks = ticks }
end, function(plate)
	plate.part.Parent = nil
end, 6)

-- HP-bar ghost (Reaper chunk): own BillboardGui adorned to the enemy, so an enemy's Destroy never takes it with it.
local ghosts = FxCore.newPool(function()
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = R.ghost
	f.Parent = gui
	return { gui = gui, frame = f }
end, function(g)
	g.gui.Adornee = nil
	g.gui.Parent = nil
end, 6)

-- Helpers -------------------------------------------------------------------------------------------------------------

-- The unified Effects/Dice profile of this die draws its rings, threads, timer, pop, buff and merge: the cue below then
-- keeps only the gui it owns (HP-bar ghost, MintHud payout) and the state resets.
local function wired(id: string): boolean
	return DiceWiring.Handles(id, "launch")
end

local function isReduced(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function arenaOf(r)
	return r.Arena or r.PlayerCount
end

local function pad(cell: number, seat: number, arena): Vector3
	local c = Layout.CellPosition(cell, seat, arena)
	return Vector3.new(c.X, Layout.PadTop, c.Z)
end

local function boardOf(seat: number)
	if snap == nil then
		return nil
	end
	return if seat == snap.Seat then snap.Board else snap.PartnerBoard
end

local function holds(seat: number, cell: number, typeId: string?): boolean
	local board = boardOf(seat)
	local entry = board and board[cell]
	return entry and (typeId == nil or entry.T == typeId) or false
end

local function cameraFacing(pos: Vector3): Vector3
	local camera = workspace.CurrentCamera
	local d = if camera then camera.CFrame.Position - pos else Vector3.zAxis
	d = Vector3.new(d.X, 0, d.Z)
	return if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
end

local function enemyAt(id: number)
	local e = enemies[id]
	if e and e.part and e.part.Parent and not e.dead then
		return e
	end
	return nil
end

local function chest(e): Vector3
	return e.part.Position + UP * (e.part.Size.Y * T.chest)
end

-- Reaper ---------------------------------------------------------------------------------------------------------------

local function freeRing(ring)
	freeAll(ring.parts)
end

local function drawRing(ring, clock: number, reduced: boolean)
	if #ring.parts == 0 then
		for _, c in CHORDS do
			local p = block(R.idle.color, Vector3.new(c.length, R.thick, R.stroke))
			if p == nil then
				freeAll(ring.parts)
				return
			end
			local dir = Vector3.new(math.cos(c.angle), 0, math.sin(c.angle))
			p.CFrame = CFrame.fromMatrix(ring.base + dir * c.radius + UP * R.lift, Vector3.new(-dir.Z, 0, dir.X), UP)
			table.insert(ring.parts, p)
		end
		ring.shown = -1
	end
	local age = clock - ring.at
	local lit = Styles.reaperLit(ring.reap or 0, ring.chunk, age, ring.land, reduced)
	local windup = ring.chunk and not reduced and age < ring.land
	if lit == ring.shown and not windup then
		return
	end
	ring.shown = lit
	local pulse = if windup then 0.5 * math.clamp(age / R.windup, 0, 1) else 0
	for i, c in CHORDS do
		local f = math.clamp(lit - (c.segment - 1), 0, 1)
		local p = ring.parts[i]
		p.Color = R.idle.color:Lerp(R.lit.color, f):Lerp(WHITE, pulse * f)
		p.Transparency = R.idle.transparency + (R.lit.transparency - R.idle.transparency) * f
	end
end

-- The big swoosh across the enemy, drawn by sliding the beam's end, ending on the server's landing time.
local function addSweep(e, land: number, t0: number)
	local start, dur = Styles.reaperSweep(land)
	local h
	table.insert(transients, {
		update = function(clock, low, reduced)
			local age = clock - t0
			if low then
				return true -- Low tier: the ring alone tells the trigger
			end
			if age < start then
				return false
			end
			if not (e.part and e.part.Parent) then
				return true
			end
			local u = if reduced then 1 + (age - start) / dur else (age - start) / dur
			if u >= 2 then
				return true
			end
			if h == nil then
				h = beam(R.lit.color, 12)
				if h == nil then
					return true
				end
				h.beam.Color = ColorSequence.new(R.ghost, R.lit.color)
				h.beam.Width0, h.beam.Width1 = R.sweepWidth[1], R.sweepWidth[2]
			end
			local camera = workspace.CurrentCamera
			local right = if camera then camera.CFrame.RightVector else Vector3.xAxis
			right = Vector3.new(right.X, 0, right.Z).Unit
			local centre = e.part.Position
			local size = e.part.Size.Y
			local a = centre - right * (R.sweepSpan / 2) + UP * (0.35 * size)
			local b = centre + right * (R.sweepSpan / 2) - UP * (0.3 * size)
			h.a0.CFrame = CFrame.fromMatrix(a, UP, right)
			h.a1.CFrame = CFrame.fromMatrix(a:Lerp(b, math.min(u, 1)), UP, right)
			h.beam.CurveSize0, h.beam.CurveSize1 = R.sweepBulge, -R.sweepBulge
			h.beam.Transparency = NumberSequence.new(math.clamp(u - 1, 0, 1))
			return false
		end,
		release = function()
			freeBeam(h)
			h = nil
		end,
	})
end

-- The chunk leaves the bar: a pale piece over the torn span, draining to nothing over 0.40 s (reduced: 0.15 s flash).
local function addGhost(e, chunk: number, land: number, t0: number)
	local src = e.fill and e.fill.Parent and e.fill.Parent.Parent
	if not (src and src:IsA("BillboardGui")) or not e.maxHp or e.maxHp <= 0 then
		return
	end
	local g, x0, w
	table.insert(transients, {
		update = function(clock, _low, reduced)
			local t = clock - t0 - land
			if t < 0 then
				return false
			end
			if not (e.part and e.part.Parent) then
				return true
			end
			local left = Styles.ghostLeft(t, reduced)
			if left <= 0 then
				return true
			end
			if g == nil then
				g = ghosts.borrow()
				if g == nil then
					return true
				end
				w = math.min(chunk / e.maxHp, 1)
				x0 = math.clamp(e.fill.Size.X.Scale, 0, 1 - w)
				g.gui.Size, g.gui.StudsOffset = src.Size, src.StudsOffset
				g.gui.Adornee = e.part
				g.gui.Parent = folder
			end
			g.frame.Position = UDim2.new(x0, 0, 1, e.fill.Parent.Position.Y.Offset) -- the bar's own y: it sits above the gui's bottom headroom
			g.frame.Size = UDim2.new(w * left, 0, 0, 7)
			g.frame.BackgroundTransparency = 0.1 + 0.5 * (1 - left)
			return false
		end,
		release = function()
			if g then
				ghosts.release(g)
				g = nil
			end
		end,
	})
end

local function onReaper(r, clock: number)
	local own = not wired("E11")
	local key = r.Seat .. ":" .. r.Cell
	local ring = rings[key]
	if ring == nil and own then
		ring = { base = pad(r.Cell, r.Seat, arenaOf(r)), seat = r.Seat, cell = r.Cell, parts = {} }
		rings[key] = ring
	end
	local land = r.Flight or 0
	if ring then
		ring.reap, ring.chunk, ring.at, ring.land = r.Reap, r.Chunk ~= nil, clock, land
		ring.shown = -1
	end
	if r.Chunk then
		local e = enemyAt(r.Id)
		if e then
			if own then
				addSweep(e, land, clock)
			end
			addGhost(e, r.Chunk, land, clock)
		end
	end
end

-- Tether ---------------------------------------------------------------------------------------------------------------

local function freeSet(set)
	for _, b in set.beams do
		freeBeam(b.h)
	end
	table.clear(set.beams)
	freeAll(set.rings)
	for _, p in set.pulses do
		free(p.dart)
	end
	table.clear(set.pulses)
end

local function drawSet(set, clock: number, low: boolean, reduced: boolean): boolean
	local n = #set.ids
	for i, id in set.ids do
		local e = enemyAt(id)
		if e then
			set.last[i] =
				{ pos = chest(e), ground = e.part.Position - UP * (e.part.Size.Y / 2 - 0.06), w = e.part.Size.X }
		elseif not set.fadeAt then
			set.fadeAt = clock -- a member died or left: the set fades, the next attack re-picks (new Tt)
		end
	end
	if not set.fadeAt and clock - set.seen > T.idleExpire then
		set.fadeAt = clock
	end
	local age = clock - set.formAt
	if age < 0 then
		return false
	end
	local fade = if set.fadeAt then 1 - (clock - set.fadeAt) / T.fade else 1
	if fade <= 0 or #set.last < n then
		return true
	end
	if not set.built then
		set.built = true
		for _, edge in Styles.tetherEdges(n) do
			local h = beam(T.thread)
			if h == nil then
				break
			end
			table.insert(set.beams, { h = h, a = edge[1], b = edge[2] })
		end
		for _ = 1, n do
			local p = mesh("Fx_Ring", T.node)
			if p == nil then
				break
			end
			table.insert(set.rings, p)
		end
	end
	local f = if reduced then 1 else Fx.Easing.quadOut(age / T.form)
	local flashing = {}
	for i = #set.pulses, 1, -1 do
		local p = set.pulses[i]
		local u = (clock - p.at) / T.pulse
		if u >= 1 then
			free(p.dart)
			table.remove(set.pulses, i)
		elseif u >= 0 then
			local ia, ib = table.find(set.ids, p.from), table.find(set.ids, p.to)
			if ia and ib then
				flashing[math.min(ia, ib) * 10 + math.max(ia, ib)] = true
				if not (low or reduced) then
					p.dart = p.dart or mesh("Fx_Diamond", T.node)
					if p.dart then
						local a, b = set.last[ia].pos, set.last[ib].pos
						local pos = a:Lerp(b, u)
						local dir = if (b - a).Magnitude > 1e-3 then (b - a).Unit else UP
						p.dart.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
						p.dart.Size = T.dart
						p.dart.Transparency = 0
					end
				end
			end
		end
	end
	for _, b in set.beams do
		local hot = flashing[math.min(b.a, b.b) * 10 + math.max(b.a, b.b)]
		local w = T.width * f * (if hot then T.flashWidth else 1)
		b.h.a0.Position, b.h.a1.Position = set.last[b.a].pos, set.last[b.b].pos
		b.h.beam.Width0, b.h.beam.Width1 = w, w
		b.h.beam.Transparency = NumberSequence.new(1 - fade * (if hot then 1 else 0.8))
	end
	for i, p in set.rings do
		local m = set.last[i]
		p.CFrame = CFrame.new(m.ground)
		p.Size = Fx.Meshes.Fx_Ring.Size * (m.w * T.nodeScale * math.max(f, 0.01))
		p.Transparency = 1 - 0.85 * fade
	end
	return false
end

local function onTether(r, clock: number, low: boolean)
	if wired("XE12") then
		return
	end
	if r.Type == "XE12" then
		local key = r.Seat .. ":" .. r.Cell
		local set = tethers[key]
		if r.Tt then
			if set then
				freeSet(set)
				tethers[key] = nil
			end
			local count = 0
			for _ in tethers do
				count += 1
			end
			if count < (if low then 1 else T.maxSets) and #r.Tt >= 2 then
				tethers[key] = {
					ids = table.clone(r.Tt),
					formAt = clock + (r.Flight or 0),
					seen = clock,
					beams = {},
					rings = {},
					pulses = {},
					last = {},
				}
			end
		elseif set then
			set.seen = clock
		end
	end
	for _, share in Styles.shares(r.Id, r.Sh) do
		for _, set in tethers do
			if table.find(set.ids, share[1]) and table.find(set.ids, share[2]) then
				table.insert(set.pulses, { from = share[1], to = share[2], at = clock + (r.Flight or 0) })
				break
			end
		end
	end
end

-- Mint -----------------------------------------------------------------------------------------------------------------

local function freeMint(m)
	if m.plate then
		plates.release(m.plate)
		m.plate = nil
	end
end

local function drawMint(m, server: number)
	if m.plate == nil then
		m.plate = plates.borrow()
		if m.plate == nil then
			return
		end
		m.plate.part.CFrame = CFrame.new(m.base + UP * (DIE + 0.03))
			* CFrame.Angles(0, Layout.DiceYaw(m.arena, m.seat), 0)
		m.plate.part.Parent = folder
		m.shown = -1
	end
	local lit = if m.paused then -1 else Styles.mintFill(server, m.nextAt, m.period) * M.ticks
	local q = math.floor(lit * 4) / 4
	if q == m.shown then
		return
	end
	m.shown = q
	for i, f in m.plate.ticks do
		if m.paused then
			f.BackgroundColor3, f.BackgroundTransparency = M.paused, 0.5
		else
			local a = math.clamp(q - (i - 1), 0, 1)
			f.BackgroundColor3 = M.fillOff:Lerp(M.fillOn, a)
			f.BackgroundTransparency = 0.55 * (1 - a)
		end
	end
end

-- Coin pops off the die top (0.15 s ease-out), then the HUD flies it to the MP meter (own payouts only).
local function addPop(m, amount: number, mine: boolean, reduced: boolean)
	local top = m.base + UP * (DIE + 0.9)
	if mine then
		MintHud.Payout(top, amount, reduced)
	end
	if reduced then
		return -- reduced motion: no pop or flight; the meter ticks and the tag fades
	end
	EmitterLayers.Play(M.popEmit, CFrame.new(top), false, K)
	local coin
	local t0 = os.clock()
	table.insert(transients, {
		update = function(clock)
			local phase, u = Styles.mintPhase(clock - t0)
			if phase ~= "pop" then
				return true
			end
			coin = coin or mesh("Fx_Orb", M.coin)
			if coin == nil then
				return true
			end
			local s = M.coinSize * 1.1 * math.max(Fx.Easing.quadOut(u), 0.01)
			coin.CFrame = Fx.FaceCamera(CFrame.new(top))
			coin.Size = Vector3.new(s, s * 0.15, s)
			coin.Transparency = 0
			return false
		end,
		release = function()
			free(coin)
			coin = nil
		end,
	})
end

local function onMint(r, clock: number, reduced: boolean)
	if wired("XE13") then -- the new timer ring and pop replace the plate; MintHud still flies the coin to the meter
		if r.Mp and snap ~= nil and r.Seat == snap.Seat then
			MintHud.Payout(pad(r.Cell, r.Seat, arenaOf(r)) + UP * (DIE + 0.9), r.Mp, reduced)
		end
		return
	end
	local key = r.Seat .. ":" .. r.Cell
	local m = mints[key]
	if m == nil then
		m = { base = pad(r.Cell, r.Seat, arenaOf(r)), seat = r.Seat, cell = r.Cell, arena = arenaOf(r) }
		mints[key] = m
	end
	m.seen = clock
	if r.Mp then -- payout marker: the server already credited the MP
		if r.MintAt then
			m.period = r.MintAt - MatchClock.Now()
			m.nextAt = r.MintAt
		end
		m.paused = false
		addPop(m, r.Mp, snap ~= nil and r.Seat == snap.Seat, reduced)
	else
		m.paused = r.MintAt == nil -- shots of a 4th+ Mint carry no MintAt (timer held)
		m.nextAt = r.MintAt or m.nextAt
	end
	m.shown = nil
end

-- Surge ----------------------------------------------------------------------------------------------------------------

local function freeSurge(s)
	free(s.ring)
	free(s.bolt)
	free(s.shell)
	freeAll(s.chevrons)
	s.ring, s.bolt, s.shell = nil, nil, nil
	if s.lines then
		s.lines.cancel()
		s.lines = nil
	end
end

local function drawChevrons(s, age: number, opacity: number, reduced: boolean)
	if #s.chevrons == 0 then
		for _, c in S.chevronSet do
			for _ = 1, 2 do
				local p = block(S.colors.chevron, Vector3.new(c.arm, 0.08, 0.16))
				if p == nil then
					freeAll(s.chevrons)
					return
				end
				table.insert(s.chevrons, p)
			end
		end
	end
	local centre = s.base + UP * (DIE / 2)
	local tilt = CFrame.Angles(S.tilt, 0, 0)
	local normal = tilt.UpVector
	local spin = if reduced then 0 else age / S.spin * math.pi * 2
	for j, c in S.chevronSet do
		local th = spin + c.at
		local radial = tilt:VectorToWorldSpace(Vector3.new(math.cos(th), 0, math.sin(th)))
		local tangent = tilt:VectorToWorldSpace(Vector3.new(-math.sin(th), 0, math.cos(th)))
		local tip = centre + radial * S.ringRadius
		for side = 0, 1 do
			local sign = if side == 0 then 1 else -1
			local arm = (-tangent * math.cos(c.angle) + radial * (sign * math.sin(c.angle))).Unit
			local p = s.chevrons[(j - 1) * 2 + side + 1]
			p.CFrame = CFrame.fromMatrix(tip + arm * (c.arm / 2), arm, normal)
			p.Transparency = 1 - opacity
		end
	end
end

local function drawSurge(s, clock: number, server: number, low: boolean, reduced: boolean): boolean
	local age = clock - s.t0
	local remaining = s.untilAt - server
	local phase = Styles.surgePhase(age, remaining, s.strikeAt)
	if phase == "done" then
		return true
	end
	-- telegraph: outline ring on the pad (also re-shown on a refresh while the buff ring keeps turning)
	if age < s.strikeAt + S.strike then
		s.ring = s.ring or mesh("Fx_Ring", S.colors.outline)
		if s.ring then
			local pulse = if reduced then 0.6 else 0.45 + 0.4 * math.sin(age / S.telegraph * math.pi)
			s.ring.CFrame = CFrame.new(s.base + UP * 0.06)
			s.ring.Size = Fx.Meshes.Fx_Ring.Size * S.padRing
			s.ring.Transparency = 1 - pulse
		end
	elseif s.ring then
		free(s.ring)
		s.ring = nil
	end
	if phase == "strike" then
		if not s.struck then
			s.struck = true
			s.bolt = s.bolt or mesh("Arc_Bolt", S.colors.bolt)
			EmitterLayers.Play(S.strikeEmit, CFrame.new(s.base + UP * DIE), reduced, K)
		end
		if s.bolt then
			local mid = s.base + UP * (DIE + S.boltHeight / 2)
			s.bolt.CFrame = CFrame.fromMatrix(mid, UP, cameraFacing(mid))
			s.bolt.Size = Vector3.new(S.boltHeight, 0.15, S.boltWidth)
			s.bolt.Transparency = if reduced then 0.4 else 0
		end
	elseif s.bolt then
		free(s.bolt)
		s.bolt = nil
	end
	if phase == "buff" or phase == "warning" then
		local opacity = if phase == "warning" then Styles.warnOpacity(remaining, low or reduced) else 1
		if not s.lines and not low then
			s.lines = EmitterLayers.Play(S.speedLines, CFrame.new(s.base + UP * 0.3), reduced, K)
			s.lines = s.lines or { cancel = function() end } -- over a cap: do not retry every frame
		end
		s.shell = s.shell or block(S.colors.shell, Vector3.one * S.shell)
		if s.shell then
			s.shell.CFrame = CFrame.new(s.base + UP * (DIE / 2))
			s.shell.Transparency = 1 - S.shellOpacity * opacity
		end
		drawChevrons(s, age, opacity, reduced)
	else -- a refresh re-telegraphs: the ring and glow wait for the new strike
		for _, p in s.chevrons do
			p.Transparency = 1
		end
		if s.shell then
			s.shell.Transparency = 1
		end
	end
	return false
end

local function onSurge(r, clock: number)
	if wired("XE14") then
		return
	end
	local key = r.Seat .. ":" .. r.Su
	local s = surges[key]
	if s == nil then
		s = { base = pad(r.Su, r.Seat, arenaOf(r)), seat = r.Seat, cell = r.Su, chevrons = {} }
		surges[key] = s
	end
	local start
	start, strikeBusy = Styles.strikeSlot(clock, strikeBusy)
	s.t0, s.strikeAt, s.struck, s.untilAt = clock, start - clock, false, r.SuAt
end

-- Loop -----------------------------------------------------------------------------------------------------------------

local function releaseAll()
	for _, ring in rings do
		freeRing(ring)
	end
	for _, set in tethers do
		freeSet(set)
	end
	for _, m in mints do
		freeMint(m)
	end
	for _, s in surges do
		freeSurge(s)
	end
	for _, t in transients do
		t.release()
	end
	table.clear(rings)
	table.clear(tethers)
	table.clear(mints)
	table.clear(surges)
	table.clear(transients)
	handle = nil
end

local function step(): boolean
	local clock = os.clock()
	local server = MatchClock.Now()
	local reduced = isReduced()
	local low = Fx.Tier(reduced) == "Low"
	for _, ring in rings do
		drawRing(ring, clock, reduced)
	end
	for key, set in tethers do
		if drawSet(set, clock, low, reduced) then
			freeSet(set)
			tethers[key] = nil
		end
	end
	for _, m in mints do
		drawMint(m, server)
	end
	for key, s in surges do
		if drawSurge(s, clock, server, low, reduced) then
			freeSurge(s)
			surges[key] = nil
		end
	end
	for i = #transients, 1, -1 do
		local t = transients[i]
		if t.update(clock, low, reduced) then
			t.release()
			table.remove(transients, i)
		end
	end
	return next(rings) == nil
		and next(tethers) == nil
		and next(mints) == nil
		and next(surges) == nil
		and #transients == 0
end

local function ensureLoop()
	if handle == nil or handle.isDone() then
		handle = Fx.Run(step, releaseAll) -- nil over the global cap: state waits, the next record retries
	end
end

local function onBatch(batch)
	if not SettingsLogic.get("projectileEffects") then
		return
	end
	local clock = os.clock()
	local reduced = isReduced()
	local low = Fx.Tier(reduced) == "Low"
	local any = false
	for _, r in batch.F or {} do
		local id = r.Type
		if id == "E11" and r.Reap and r.Cell then
			onReaper(r, clock)
			any = true
		elseif id == "XE13" and r.Cell then
			onMint(r, clock, reduced)
			any = true
		elseif id == "XE14" and r.Su and r.SuAt then
			onSurge(r, clock)
			any = true
		end
		if (id == "XE12" and r.Cell) or r.Sh then
			onTether(r, clock, low)
			any = true
		end
	end
	if any then
		ensureLoop()
	end
end

local function mergeCue(typeId: string, seat: number, cell: number, arena)
	local cue = Cues[typeId]
	local top = pad(cell, seat, arena) + UP * (DIE + 0.2)
	local own = not wired(typeId)
	if own then
		EmitterLayers.Play(cue.merge, CFrame.new(top), isReduced(), K)
	end
	local key = seat .. ":" .. cell
	if rings[key] then
		rings[key].reap, rings[key].chunk, rings[key].shown = 0, false, -1 -- the server reset die.hits
	end
	if typeId ~= "XE13" or isReduced() or not own then
		return
	end
	local stamp
	local t0 = os.clock()
	local st = M.stamp
	table.insert(transients, {
		update = function(clock)
			local t = clock - t0
			if t >= st.press + st.hold then
				return true
			end
			stamp = stamp or mesh("Fx_Ring", M.coin)
			if stamp == nil then
				return true
			end
			local u = Fx.Easing.quadIn(t / st.press)
			local s = st.scale[1] + (st.scale[2] - st.scale[1]) * u
			stamp.CFrame = CFrame.new(top + UP * (st.from * (1 - u)))
			stamp.Size = Fx.Meshes.Fx_Ring.Size * (M.ringOuter * s)
			stamp.Transparency = if t > st.press then (t - st.press) / st.hold else 0
			return false
		end,
		release = function()
			free(stamp)
			stamp = nil
		end,
	})
	ensureLoop()
end

local function onState(snapshot)
	snap = snapshot
	if snapshot.Phase ~= "Playing" then
		EpicCues.Clear()
		table.clear(prevBoards)
		return
	end
	local arena = snapshot.Mode or snapshot.PlayerCount
	local mine = 0
	for _, seat in { snapshot.Seat or 1, 3 - (snapshot.Seat or 1) } do
		local board = boardOf(seat)
		if board then
			local before = prevBoards[seat] or {}
			if SettingsLogic.get("projectileEffects") then
				for cell, entry in board do
					if Styles.isMerge(before[cell], entry) then
						mergeCue(entry.T, seat, cell, arena)
					end
				end
			end
			if seat == snapshot.Seat then
				for _, entry in board do
					mine += if entry and entry.T == "XE13" then 1 else 0
				end
			end
		end
		prevBoards[seat] = board
	end
	MintHud.SetCap(mine)
	for key, ring in rings do
		if not holds(ring.seat, ring.cell, "E11") then
			freeRing(ring)
			rings[key] = nil
		end
	end
	for key, m in mints do
		if not holds(m.seat, m.cell, "XE13") then
			freeMint(m)
			mints[key] = nil
		end
	end
	for key, s in surges do
		if not holds(s.seat, s.cell, nil) then
			freeSurge(s)
			surges[key] = nil
		end
	end
end

-- Cancel every cue, give everything back (match end, effects switched off).
function EpicCues.Clear()
	if handle then
		handle.cancel()
	end
	releaseAll()
	MintHud.Clear()
end

-- Called once by EnemyView.Start with its live enemy table (id -> { part, fill, maxHp, dead ... }).
function EpicCues.Start(enemyTable)
	enemies = enemyTable
	local root = workspace:FindFirstChild("ClientWorld") or workspace
	local f = Instance.new("Folder")
	f.Name = "EpicFx"
	f.Parent = root
	folder = f
	MintHud.Start()
	NetClient.Enemies:Connect(onBatch)
	NetClient.State:Connect(onState)
	SettingsLogic.onChanged(function(id, value)
		if id == "projectileEffects" and not value then
			EpicCues.Clear()
		end
	end)
end

return EpicCues
