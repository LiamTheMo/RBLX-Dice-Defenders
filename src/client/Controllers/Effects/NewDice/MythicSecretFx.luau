-- M02 Eclipse / S02 Doomsday ability effects (ND\reports\V5.md). Client-only garnish driven by the server's marker records
-- (F records with Id = 0, Damage = 0: Ec0/EcOn/EcOff, Dm/Ds), the Ecl flag on boosted shots and the State snapshot's
-- boards. Damage, the +50%/+25% bonus and the Doomsday chunks are server-stamped; nothing here is read by gameplay.
-- Data + pure curves: StylesMythicSecret. Everything is pooled (Fx parts/beams/emitters, own plate/gui/glow pools) and drawn
-- by ONE shared Fx loop; Clear(), Fx.Clear() or the loop ending hands every object back. No uploads, built-in textures.
--   Eclipse  status: 2 celestial rings orbit each die (<= 4 dice), timer arc (BillboardGui ring, fills over the cooldown)
--            trigger: lane plates dim to 0.45, corona = halo + rim rings expand 0.4 s then pulse each 1 s (sparks), fade 0.5
--            hit: Ecl shots give the enemy a red Highlight + "+50%" ("+25%" dimmer on bosses), <= 8 at once
--   Doomsday status: countdown skull (BillboardGui ring, fills 29 s); telegraph: one tapering spiral sigil (5 Beams) draws in over 1 s +
--            red sky tint (ColorCorrection, <= 0.35, reduced 0.2); strike: lane-wide shock ring 0.25 s + embers, every
--            health bar shows a red chunk draining 0.5 s, the server's victim count (Ds) under the skull
-- Quality: Low tier (phone or reduced motion) drops halo, sparks and Highlights, sigil fades instead of drawing.
-- Reduced motion: no orbit, no pulses, static corona radius, short fades, tint <= 0.2, no shake anywhere (none is used).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Layout = require(ReplicatedStorage.Shared.Layout)
local DiceVisuals = require(script.Parent.Parent.Parent.Dice.Visuals)
local Fx = require(script.Parent.Parent.FxLib)
local FxCore = require(script.Parent.Parent.FxCore)
local EmitterLayers = require(script.Parent.Parent.EmitterLayers)
local S = require(script.Parent.StylesMythicSecret)
local DiceWiring = require(script.Parent.Parent.DiceWiring)

local ECL, DOOM, C = S.Eclipse, S.Doomsday, S.Colors
local UP = Vector3.new(0, 1, 0)
local TAU = math.pi * 2
local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)
local ROUTE_TOP = Layout.Y - 0.8 -- the maps' route cap
local LANE_WIDTH = 6.5
local RING_DICE = 4 -- Eclipse dice that get celestial rings (2 Fx_Ring each)
local GUI_PX = 34 -- status ring size in pixels (constant on screen, readable at 844x390)
local STROKE = 3
local SIGIL_TURN = math.rad(430)

local MythicSecretFx = {}

local dice = {} -- "seat:cell" -> die state
local lanes = {} -- lane key -> { plates = { Part } }
local glows = {} -- enemy entry -> glow
local shocks = {} -- strike shock rings in flight
local handle = nil
local reduced = false
local eclEnd = -math.huge -- latest Eclipse window end seen (any die)
local pulseGate = S.newFlashGate(1 / 3) -- <= 3 Eclipse pulses per second across every die
local strikeGate = S.newFlashGate(1 / 3) -- Doomsday strike flashes: own gate so a pulse never drops them
local timing = {} -- "seat:cell" -> { type, ecl, dm }: marker timings survive an effects-off Clear (markers come once a cycle)
local folder: Folder? = nil
local sky: ColorCorrectionEffect? = nil

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function getFolder(): Folder
	if folder == nil or folder.Parent == nil then
		local root = workspace:FindFirstChild("ClientWorld") or workspace
		local f = Instance.new("Folder")
		f.Name = "MythicSecretFx"
		f.Parent = root
		folder = f
	end
	return folder :: Folder
end

-- Pools ---------------------------------------------------------------------------------------------------------------------

local plates = FxCore.newPool(function()
	local p = Instance.new("Part")
	p.Name = "EclipseDim"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = C.eclDark
	p.Transparency = 1
	return p
end, function(p: Part)
	p.Parent = nil
	p.Transparency = 1
end, 9)

local function key(t: number, v: number)
	return NumberSequenceKeypoint.new(t, v)
end

local function ring(parent: Instance, color: Color3, transparency: number, z: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = STROKE
	stroke.Transparency = transparency
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = f
	f.Parent = parent
	return f, stroke
end

-- One half of a radial fill: a full ring clipped to the left/right half, revealed by a hard-edged UIGradient rotation.
local function half(parent: Instance, right: boolean): (UIStroke, UIGradient)
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Size = UDim2.fromScale(0.5, 1)
	clip.Position = UDim2.fromScale(if right then 0.5 else 0, 0)
	clip.ZIndex = 3
	clip.Parent = parent
	local f, stroke = ring(clip, WHITE, 0, 3)
	f.Size = UDim2.new(2, -2 * STROKE, 1, -2 * STROKE)
	f.Position = UDim2.new(if right then -1 else 0, STROKE, 0, STROKE)
	local g = Instance.new("UIGradient")
	g.Transparency = if right
		then NumberSequence.new({ key(0, 0), key(0.5, 0), key(0.501, 1), key(1, 1) })
		else NumberSequence.new({ key(0, 1), key(0.5, 1), key(0.501, 0), key(1, 0) })
	g.Parent = stroke
	return stroke, g
end

local function dot(parent: Instance, size: UDim2, pos: UDim2, color: Color3, round: boolean): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = 4
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
	end
	f.Parent = parent
	return f
end

-- Status billboard: track ring + radial fill (+ the stylised skull mask and the victim count for Doomsday).
local radials = FxCore.newPool(function()
	local att = Instance.new("Attachment")
	att.Name = "MythicStatus"
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(GUI_PX, GUI_PX + 16)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Adornee = att
	gui.Parent = att
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(GUI_PX, GUI_PX)
	holder.Parent = gui
	local track, trackStroke = ring(holder, C.eclDark, 0.25, 2)
	track.Size = UDim2.new(1, -2 * STROKE, 1, -2 * STROKE)
	track.Position = UDim2.fromOffset(STROKE, STROKE)
	local rStroke, rGrad = half(holder, true)
	local lStroke, lGrad = half(holder, false)
	local skull = Instance.new("Frame")
	skull.BackgroundTransparency = 1
	skull.Size = UDim2.fromScale(1, 1)
	skull.Parent = holder
	local head = dot(skull, UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.5, 0.45), C.doomBone, true)
	local jaw = dot(skull, UDim2.fromScale(0.3, 0.14), UDim2.fromScale(0.5, 0.66), C.doomBone, false)
	dot(head, UDim2.fromScale(0.28, 0.32), UDim2.fromScale(0.3, 0.5), C.doomBody, true)
	dot(head, UDim2.fromScale(0.28, 0.32), UDim2.fromScale(0.7, 0.5), C.doomBody, true)
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Size = UDim2.new(1, 16, 0, 16)
	count.Position = UDim2.fromOffset(-8, GUI_PX)
	count.Font = Enum.Font.GothamBlack
	count.TextSize = 14
	count.TextColor3 = C.doomRed
	count.TextStrokeColor3 = Color3.new(0, 0, 0)
	count.TextStrokeTransparency = 0
	count.ZIndex = 5
	count.Parent = gui
	return {
		att = att,
		track = trackStroke,
		r = rStroke,
		l = lStroke,
		rg = rGrad,
		lg = lGrad,
		skull = skull,
		head = head,
		jaw = jaw,
		count = count,
	}
end, function(h)
	h.att.Parent = nil
	h.count.Visible = false
end, 32)

local function setFill(h, p: number, color: Color3)
	local angle = math.clamp(p, 0, 1) * 360
	h.r.Enabled, h.l.Enabled = angle > 0.5, angle > 180
	h.r.Color, h.l.Color = color, color
	h.rg.Rotation = math.min(angle, 180)
	h.lg.Rotation = math.clamp(angle - 180, 0, 180)
end

local glowPool = FxCore.newPool(function()
	local hl = Instance.new("Highlight")
	hl.Name = "EclipseGlow"
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = C.eclRed
	hl.OutlineColor = C.eclRed
	hl.Enabled = false
	local gui = Instance.new("BillboardGui")
	gui.Name = "EclipseTag"
	gui.Size = UDim2.fromOffset(48, 20)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 16
	label.TextColor3 = C.eclRed
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	return { hl = hl, gui = gui, label = label }
end, function(g)
	g.hl.Enabled = false
	g.hl.Adornee = nil
	g.hl.Parent = nil
	g.gui.Adornee = nil
	g.gui.Parent = nil
end, ECL.glowCap)

local function part(mesh: string, color: Color3): MeshPart?
	return Fx.Part(mesh, { Parent = getFolder(), Color = color, Material = NEON, Transparency = 1 })
end

local function releaseList(list)
	for i = #list, 1, -1 do
		Fx.Release(list[i])
		list[i] = nil
	end
end

-- Lane geometry -------------------------------------------------------------------------------------------------------------

-- Lanes an Eclipse window darkens: the target lane only in Duel, every lane otherwise (the server boosts the same set).
local function eclipseLanes(arena: any, seat: number): (string, { number })
	local name = Layout.ArenaOf(arena)
	if name == "Duel" then
		return "Duel:" .. seat, { seat }
	elseif name == "Coop" then
		return "Coop", { 1, 2 }
	end
	return "Solo", { 1 }
end

-- Path segments as dim plates; shared segments (co-op junction) once; corners covered once (end extended, next start trimmed).
local function laneSegments(arena: any, seats: { number })
	local out, seen = {}, {}
	for _, seat in seats do
		local path = Layout.Path(seat, arena)
		for i = 2, #path do
			local a, b = path[i - 1], path[i]
			local id = ("%.2f,%.2f,%.2f,%.2f"):format(a.X, a.Z, b.X, b.Z)
			if not seen[id] then
				seen[id] = true
				local dir = (b - a).Unit
				local s = a + dir * (if i == 2 then 0 else LANE_WIDTH / 2)
				local e = b + dir * (if i == #path then 0 else LANE_WIDTH / 2)
				local mid = (s + e) / 2
				mid = Vector3.new(mid.X, ROUTE_TOP + 0.06, mid.Z)
				table.insert(out, { cf = CFrame.lookAt(mid, mid + dir), len = (e - s).Magnitude })
			end
		end
	end
	return out
end

-- Centre of one seat's route (bounding box), the largest sigil radius that stays inside it, and the shock reach.
local function laneCentre(seat: number, arena: any): (Vector3, number, number)
	local path = Layout.Path(seat, arena)
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in path do
		x0, x1 = math.min(x0, p.X), math.max(x1, p.X)
		z0, z1 = math.min(z0, p.Z), math.max(z1, p.Z)
	end
	local c = Vector3.new((x0 + x1) / 2, Layout.PadTop + 0.2, (z0 + z1) / 2)
	local reach = 0
	for _, p in path do
		reach = math.max(reach, (Vector3.new(p.X, c.Y, p.Z) - c).Magnitude)
	end
	return c, math.min(x1 - x0, z1 - z0) / 2 * 0.95, reach + 3
end

-- Die state ------------------------------------------------------------------------------------------------------------------

local function releaseSigil(d)
	local s = d.sigil
	if s then
		for _, h in s.beams do
			Fx.ReleaseBeam(h)
		end
		Fx.Release(s.circle)
		d.sigil = nil
	end
end

local function releaseDie(k: string)
	local d = dice[k]
	if d == nil then
		return
	end
	releaseList(d.rings)
	releaseList(d.corona)
	releaseSigil(d)
	if d.radial then
		radials.release(d.radial)
		d.radial = nil
	end
	dice[k] = nil
end

local function getDie(typ: string, cell: number, seat: number, arena: any)
	local k = seat .. ":" .. cell
	local d = dice[k]
	if d and d.type == typ then
		return d
	end
	releaseDie(k)
	local size = DiceVisuals.Size(typ)
	local c = Layout.CellPosition(cell, seat, arena)
	d = {
		type = typ,
		cell = cell,
		seat = seat,
		arena = arena,
		k = FxCore.scale(size),
		size = size,
		base = Vector3.new(c.X, Layout.PadTop, c.Z),
		center = Vector3.new(c.X, Layout.PadTop + size / 2, c.Z),
		onBoard = false,
		rings = {},
		corona = {},
		pulses = 0,
	}
	local kept = timing[k]
	if kept and kept.type == typ then
		d.ecl, d.dm = kept.ecl, kept.dm
		d.pulses = if d.ecl then S.pulsesDue(serverNow() - d.ecl.t0) else 0 -- no replayed pulses
	end
	dice[k] = d
	return d
end

-- A die only known from markers (not on a board this client draws) is dropped once its timelines have run out.
local function expired(d, now: number): boolean
	local ecl = d.ecl == nil or now > d.ecl.t0 + ECL.telegraph + ECL.active + ECL.fade + ECL.cooldown + 0.5
	local doom = (d.dm == nil or now > d.dm + 1.5) and d.sigil == nil
	return ecl and doom
end

-- Drawing --------------------------------------------------------------------------------------------------------------------

-- Returns true when this call gave the die its celestial rings (the caller counts them against RING_DICE).
local function drawStatus(d, now: number, mayRing: boolean): boolean
	if d.radial == nil then
		d.radial = radials.borrow()
		if d.radial then
			d.radial.att.Parent = workspace.Terrain
			d.radial.att.WorldPosition = d.center + UP * (d.size / 2 + 1.6)
			d.radial.skull.Visible = d.type == "S02"
		end
	end
	local h = d.radial
	if d.type == "M02" then
		local t = if d.ecl then now - d.ecl.t0 else math.huge
		local active = t >= 0 and t < ECL.telegraph + ECL.active + ECL.fade
		if h then
			h.track.Color = if active then C.eclGold else C.eclDark
			setFill(h, if d.ecl then S.arc(t) else 0, C.eclGold)
		end
		-- celestial rings: always on (capped), counter-orbiting tilted ellipses
		local gave = false
		if #d.rings == 0 and mayRing and not DiceWiring.Handles("M02", "pre") then -- the new pre draws the orbit
			for i, diameter in ECL.rings do
				local p = part("Fx_Ring", if i == 1 then C.eclGold else C.eclOrange)
				if p == nil then
					break
				end
				local dd = diameter * d.k
				p.Size = Vector3.new(dd, 0.08, dd)
				p.Transparency = if i == 1 then 0.2 else 0.4
				table.insert(d.rings, p)
			end
			gave = #d.rings > 0
		end
		local yaw = if reduced then 0 else (now * ECL.orbit % 1) * TAU
		for i, p in d.rings do
			local sign = if i == 1 then 1 else -1
			p.CFrame = CFrame.new(d.center)
				* CFrame.Angles(0, sign * yaw + (i - 1) * math.pi / 3, 0)
				* CFrame.Angles(sign * ECL.ringTilt, 0, 0)
		end
		return gave
	end
	if h then
		local fill = if d.dm then S.doomFill(now, d.dm) else 0
		local tele = d.dm ~= nil and now >= d.dm - DOOM.telegraph and now < d.dm
		h.track.Color = C.doomBody
		setFill(h, fill, C.doomRed)
		local bone = if tele then C.doomBone:Lerp(C.doomRed, 0.6) else C.doomBone
		h.head.BackgroundColor3, h.jaw.BackgroundColor3 = bone, bone
		h.count.Visible = d.countUntil ~= nil and now < d.countUntil
		h.count.Text = d.countText or ""
	end
	return false
end

local function drawEclipse(d, now: number, low: boolean, laneAlpha, laneInfo)
	local ecl = d.ecl
	if ecl == nil or DiceWiring.Handles("M02", "proc") then -- the new proc draws the dim, corona and pulses
		return
	end
	local t = now - ecl.t0
	local a = S.laneDim(t, reduced)
	if a > 0 then
		local lk, seats = eclipseLanes(d.arena, d.seat)
		laneAlpha[lk] = math.max(laneAlpha[lk] or 0, a)
		laneInfo[lk] = { arena = d.arena, seats = seats }
	end
	local radius, op = S.corona(t, reduced)
	if radius == nil then
		releaseList(d.corona)
		return
	end
	if #d.corona == 0 then
		local rim = part("Fx_Ring", C.eclGold)
		if rim then
			table.insert(d.corona, rim)
			local halo = if low then nil else part("Fx_Ring", C.eclOrange)
			if halo then
				table.insert(d.corona, halo)
			end
		end
	end
	for i, p in d.corona do
		local dd = 2 * radius * (if i == 1 then 1 else 1.1)
		p.Size = Vector3.new(dd, if i == 1 then 0.06 else 0.04, dd)
		p.CFrame = CFrame.new(d.base + UP * (if i == 1 then 0.08 else 0.05))
		p.Transparency = 1 - op * (if i == 1 then 0.9 else 0.4)
	end
	if not reduced then
		local due = S.pulsesDue(t)
		while d.pulses < due do
			d.pulses += 1
			if pulseGate(now) then
				EmitterLayers.Play(S.Cues.eclipsePulse, CFrame.new(d.base + UP * 0.3), reduced, d.k)
			end
		end
	end
end

local function buildSigil(d, dm: number)
	releaseSigil(d)
	local centre, radius = laneCentre(d.seat, d.arena)
	local s = {
		forDm = dm,
		tele0 = dm - DOOM.telegraph,
		strikeAt = nil,
		beams = {},
		pieces = {},
		circle = nil,
		centre = centre,
	}
	s.radius = radius
	local own = not DiceWiring.Handles("S02", "telegraph") -- the new telegraph draws the sigil; tint + countdown stay here
	s.circle = if own then part("Fx_Ring", C.doomRed) else nil
	local pieces = if own then S.sigilSpiral(radius * 0.94, radius * 0.56, SIGIL_TURN, d.cell * 0.7, 1.1, 0.12) else {}
	for _, arc in pieces do
		local h = Fx.Beam(workspace.Terrain, workspace.Terrain, {
			Color = C.doomGold,
			Width0 = arc.w0,
			Width1 = arc.w1,
			Segments = 16,
			CurveSize0 = arc.c0,
			CurveSize1 = arc.c1,
			LightEmission = 1,
			Transparency = 1,
		})
		if h == nil then
			break
		end
		h.beam.Color = ColorSequence.new(C.doomGold, C.doomRed)
		local lift = Vector3.new(0, S.SIGIL_LIFT, 0)
		local p0 = centre + lift + Vector3.new(arc.p0.x, 0, arc.p0.z)
		local p1 = centre + lift + Vector3.new(arc.p1.x, 0, arc.p1.z)
		h.a0.WorldCFrame = CFrame.fromMatrix(p0, Vector3.new(arc.d0.x, 0, arc.d0.z), UP)
		h.a1.WorldCFrame = CFrame.fromMatrix(p1, Vector3.new(arc.d1.x, 0, arc.d1.z), UP)
		table.insert(s.beams, h)
		table.insert(s.pieces, arc)
	end
	d.sigil = s
end

-- Returns this die's sky tint opacity.
local function drawDoom(d, now: number, still: boolean): number
	local dm = d.dm
	if dm and now >= S.sigilBuildAt(dm) and now < dm + 1.5 and (d.sigil == nil or d.sigil.forDm ~= dm) then
		buildSigil(d, dm)
	end
	local s = d.sigil
	if s == nil then
		return 0
	end
	if s.strikeAt == nil and now > s.tele0 + DOOM.telegraph + 0.6 then
		s.strikeAt = s.tele0 + DOOM.telegraph -- strike marker lost: fade on the clock
	end
	local draw, op = S.sigil(now, s.tele0, s.strikeAt, still)
	for i, h in s.beams do
		local pc = s.pieces[i]
		local seq = {}
		for _, k in S.drawKeys(math.clamp((draw - pc.f0) / (pc.f1 - pc.f0), 0, 1), op * 0.9) do
			table.insert(seq, key(k[1], k[2]))
		end
		h.beam.Transparency = NumberSequence.new(seq)
	end
	if s.circle then
		local dd = 2 * s.radius * (0.85 + 0.15 * draw)
		s.circle.Size = Vector3.new(dd, 0.1, dd)
		s.circle.CFrame = CFrame.new(s.centre)
		s.circle.Transparency = 1 - op * draw * 0.8
	end
	local tint = S.tint(now, s.tele0, s.strikeAt, reduced)
	if s.strikeAt and now > s.strikeAt + DOOM.shock + math.max(DOOM.sigilFadeOut, DOOM.tintOut) then
		releaseSigil(d)
	end
	return tint
end

local function drawShocks(now: number)
	for i = #shocks, 1, -1 do
		local s = shocks[i]
		local u, op = S.shock(now - s.t0)
		if u == nil then
			releaseList(s.parts)
			table.remove(shocks, i)
		else
			for j, p in s.parts do
				local dd = 2 * s.reach * u * (if j == 1 then 1 else 0.85)
				p.Size = Vector3.new(dd, if j == 1 then 0.4 else 0.2, dd)
				p.CFrame = CFrame.new(s.centre + UP * (0.1 + 0.02 * j))
				p.Transparency = 1 - op * (if j == 1 then 0.9 else 0.6)
			end
		end
	end
end

local function drawLanes(laneAlpha, laneInfo)
	for lk, a in laneAlpha do
		local lane = lanes[lk]
		if lane == nil then
			local info = laneInfo[lk]
			lane = { plates = {}, segs = laneSegments(info.arena, info.seats) }
			lanes[lk] = lane
		end
		if #lane.plates == 0 then
			for _, seg in lane.segs do
				local p = plates.borrow()
				if p == nil then
					break
				end
				p.Size = Vector3.new(LANE_WIDTH, 0.1, seg.len)
				p.CFrame = seg.cf
				p.Parent = getFolder()
				table.insert(lane.plates, p)
			end
		end
		for _, p in lane.plates do
			p.Transparency = 1 - a
		end
	end
	for lk, lane in lanes do
		if laneAlpha[lk] == nil then
			for _, p in lane.plates do
				plates.release(p)
			end
			lanes[lk] = nil
		end
	end
end

local function setSky(a: number)
	if a <= 0.001 then
		if sky then
			sky.Enabled = false
		end
		return
	end
	if sky == nil or sky.Parent == nil then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DoomsdayTint"
		cc.Parent = Lighting
		sky = cc
	end
	local cc = sky :: ColorCorrectionEffect
	cc.TintColor = WHITE:Lerp(C.doomRed, math.min(a, DOOM.tintCap))
	cc.Enabled = true
end

local function drawGlows(now: number, low: boolean)
	for e, g in glows do
		local gone = e.part == nil or e.part.Parent == nil
		local fade = if now > g.untilT then 1 - (now - g.untilT) / 0.25 else 1
		if gone or fade <= 0 then
			glowPool.release(g)
			glows[e] = nil
		elseif now >= g.from then
			local boss = e.kind == "Boss"
			local pulse = if reduced then 0 else 0.08 * math.sin(now * TAU)
			g.hl.Enabled = not low
			g.hl.FillTransparency = 1 - ((if boss then 0.25 else 0.45) + pulse) * fade
			g.hl.OutlineTransparency = 1 - (if boss then 0.5 else 0.85) * fade
			g.gui.Enabled = true
			g.label.TextTransparency = 1 - fade * (if boss then 0.75 else 1)
			g.label.TextStrokeTransparency = 1 - fade * (if boss then 0.6 else 1)
		else
			g.hl.Enabled = false
			g.gui.Enabled = false
		end
	end
end

local function releaseAll()
	for k in dice do
		releaseDie(k)
	end
	for lk, lane in lanes do
		for _, p in lane.plates do
			plates.release(p)
		end
		lanes[lk] = nil
	end
	for e, g in glows do
		glowPool.release(g)
		glows[e] = nil
	end
	for i = #shocks, 1, -1 do
		releaseList(shocks[i].parts)
		shocks[i] = nil
	end
	setSky(0)
	handle = nil
end

local function step(_dt: number): boolean
	local now = serverNow()
	local low = Fx.Tier(reduced) == "Low"
	local laneAlpha, laneInfo = {}, {}
	local tint = 0
	local ringBudget = RING_DICE
	for _, d in dice do
		if #d.rings > 0 then
			ringBudget -= 1
		end
	end
	for k, d in dice do
		if not d.onBoard and expired(d, now) then
			releaseDie(k)
			continue
		end
		if d.onBoard and drawStatus(d, now, ringBudget > 0) then
			ringBudget -= 1
		end
		if d.type == "M02" then
			drawEclipse(d, now, low, laneAlpha, laneInfo)
		else
			tint = math.max(tint, drawDoom(d, now, reduced or low))
		end
	end
	drawLanes(laneAlpha, laneInfo)
	drawShocks(now)
	drawGlows(now, low)
	setSky(tint)
	return next(dice) == nil and next(glows) == nil and #shocks == 0 and next(lanes) == nil and tint <= 0
end

local function ensureLoop(): boolean
	if handle and not handle.isDone() then
		return true
	end
	handle = Fx.Run(step, releaseAll) -- nil over the global cap: nothing is borrowed until a later call gets a slot
	return handle ~= nil
end

-- Doomsday strike: shock ring across the lane, embers, red chunks draining from every bar, the server's victim count.
local function strike(d, record, now: number, enemies)
	if d.sigil and d.sigil.strikeAt == nil then
		d.sigil.strikeAt = S.strikeTime(d.dm, now) -- the server's Dm, not the (late) marker receipt
	end
	d.countUntil = if (record.Ds or 0) > 0 then now + DOOM.countShow else nil -- nothing hit: no "x0"
	d.countText = "x" .. tostring(record.Ds) -- the server's victim count only; the client never works out who was hit
	local centre, _, reach = laneCentre(d.seat, d.arena)
	local s = { t0 = now, centre = centre, reach = reach, parts = {} }
	local own = not DiceWiring.Handles("S02", "proc") -- the new strike draws the shock ring; the bar chunks stay here
	for j, color in if own then { C.doomRed, C.doomGold } else {} do
		local p = part("Fx_Ring", color)
		if p == nil or (j == 2 and Fx.Tier(reduced) == "Low") then
			Fx.Release(p)
			break
		end
		table.insert(s.parts, p)
	end
	table.insert(shocks, s)
	if own and strikeGate(now) then
		EmitterLayers.Play(S.Cues.doomStrike, CFrame.new(centre), reduced, 1)
	end
	local duel = Layout.ArenaOf(d.arena) == "Duel"
	local info = TweenInfo.new(DOOM.drain, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, DOOM.drainDelay)
	for _, e in enemies or {} do
		if e.fill and e.fill.Parent and not (duel and e.seat ~= d.seat) then
			local ghost = e.doomGhost
			if ghost == nil then
				ghost = Instance.new("Frame")
				ghost.Name = "DoomChunk"
				ghost.BorderSizePixel = 0
				ghost.BackgroundColor3 = C.doomRed
				ghost.ZIndex = 2
				e.fill.ZIndex = 3 -- bar back 1 < chunk 2 < green fill 3
				ghost.Parent = e.fill.Parent -- dies with the enemy's bar
				e.doomGhost = ghost
			end
			if e.doomTween then
				e.doomTween:Cancel()
			end
			ghost.Size = e.fill.Size -- F runs before H: still the pre-strike hp; the red part left after H is the chunk
			e.doomTween = TweenService:Create(ghost, info, { Size = UDim2.fromScale(0, 1) })
			e.doomTween:Play()
		end
	end
end

-- API (EnemyView) ---------------------------------------------------------------------------------------------------------

-- A marker record (Id = 0, Damage = 0; no enemy). enemies = EnemyView's id -> entry table (bars for the chunk drain).
function MythicSecretFx.Marker(record, reducedMotion: boolean, enemies)
	local typ = record.Type
	if (typ ~= "M02" and typ ~= "S02") or (record.Cell or 0) < 1 then
		return
	end
	reduced = reducedMotion == true
	local now = serverNow()
	local d = getDie(typ, record.Cell, record.Seat or 1, record.Arena or record.PlayerCount)
	local looping = ensureLoop() -- timings are kept even when the loop has no slot; only the strike burst needs it
	if record.Ec0 then
		d.ecl = { t0 = record.Ec0, on = record.EcOn, off = record.EcOff }
		d.pulses = 0
		eclEnd = math.max(eclEnd, record.EcOff or 0)
	end
	if record.Dm then
		if record.Ds ~= nil and looping then
			strike(d, record, now, enemies)
		end
		d.dm = record.Dm
	end
	timing[(record.Seat or 1) .. ":" .. record.Cell] = { type = typ, ecl = d.ecl, dm = d.dm }
end

-- An Ecl shot (boosted by an Eclipse window): red glow + "+50%" ("+25%" on bosses) from when it lands to the window end.
function MythicSecretFx.Boost(e, reducedMotion: boolean, flight: number?)
	if e == nil or e.part == nil then
		return
	end
	reduced = reducedMotion == true
	if not ensureLoop() then
		return
	end
	local now = serverNow()
	local g = glows[e]
	if g == nil then
		g = glowPool.borrow()
		if g == nil then
			return -- cap: 8 glows
		end
		glows[e] = g
		g.hl.Adornee = if e.rig and e.rig.model then e.rig.model else e.part
		g.hl.Parent = getFolder()
		g.gui.Adornee = e.part
		g.gui.StudsOffset = Vector3.new(0, (e.size or 2.4) / 2 + 2.4, 0)
		g.gui.Enabled = false
		g.gui.Parent = getFolder()
		g.label.Text = if e.kind == "Boss" then ECL.bossText else ECL.bonusText
		g.from = now + (flight or 0)
	end
	g.untilT = math.max(eclEnd, now + (flight or 0) + ECL.glowTail)
end

-- Merge cue, dispatched by BoardView's single merge hook.
function MythicSecretFx.Merge(id: string, cf: CFrame, reducedMotion: boolean, k: number?)
	if S.Merge[id] then
		EmitterLayers.Play(S.Merge[id], cf, reducedMotion, k)
	end
end

-- State snapshot: which Eclipse/Doomsday dice stand on the boards this client draws (accents follow the board).
-- nil / not Playing clears everything.
function MythicSecretFx.Sync(snapshot, reducedMotion: boolean)
	reduced = reducedMotion == true
	if snapshot == nil or snapshot.Phase ~= "Playing" then
		MythicSecretFx.Clear()
		if snapshot ~= nil then
			table.clear(timing) -- match over; nil (effects off) keeps the timings for when effects come back
		end
		return
	end
	local seat = snapshot.Seat or 1
	local arena = snapshot.Mode or snapshot.PlayerCount
	local boards = { { snapshot.Board, seat } }
	if snapshot.PartnerBoard then
		table.insert(boards, { snapshot.PartnerBoard, 3 - seat })
	end
	local present, described = {}, {}
	for _, pair in boards do
		local board, s = pair[1], pair[2]
		described[s] = true
		for cell = 1, Layout.COLS * Layout.ROWS do
			local entry = board and board[cell]
			if entry and (entry.T == "M02" or entry.T == "S02") then
				local k = s .. ":" .. cell
				present[k] = true
				local d = getDie(entry.T, cell, s, arena)
				d.onBoard = true
			end
		end
	end
	for k, d in dice do
		if described[d.seat] and not present[k] then
			releaseDie(k) -- sold / merged away: its window, sigil and accents end at once
		end
	end
	for k in timing do
		local seatOf = tonumber(string.match(k, "^(%d+):"))
		if described[seatOf] and not present[k] then
			timing[k] = nil -- a new die in that cell starts its own timeline
		end
	end
	if next(dice) then
		ensureLoop()
	end
end

-- Match end / effects off: every pooled object goes back now.
function MythicSecretFx.Clear()
	if handle then
		handle.cancel() -- runs releaseAll through the loop
	end
	releaseAll()
	eclEnd = -math.huge
end

-- Diagnostics for the Studio pass (live pooled objects).
function MythicSecretFx.Stats()
	local n = 0
	for _ in dice do
		n += 1
	end
	return { dice = n, plates = plates.live(), radials = radials.live(), glows = glowPool.live(), shocks = #shocks }
end

return MythicSecretFx
