--!nonstrict
-- BossSfxStage (file name kept: boss_sfx_loop.luau): a button panel that plays ONE boss ability at a time, for recording and sound design.
-- Client presentation only (no server, no match, no save, no reward). TEST PLACE ONLY: install as a LocalScript named BossSfxLoop under
-- StarterPlayer.StarterPlayerScripts. It does NOT touch the lobby state, the camera or the lobby UI: the player spawns in the normal lobby.
-- Three bosses stand on a small platform (client-side folder Workspace.BossSfxStage, created at Play, gone at Stop) at the Layout origin
-- (x = 1000, EnemyView puts every enemy on Layout's route, so the stage cannot sit at the lobby spawn). The panel's "Go to bosses" button
-- moves the character there, "Back to spawn" returns. Synthetic Enemies batches go through the REAL client path (NetClient.Enemies -> EnemyView
-- -> BossAbilityPlayer / BossClipDirector / BossFxRegistry), like tools/studio/boss_demo_driver.luau. A real State snapshot (which clears
-- EnemyView) is followed by a silent re-spawn of the three bosses.
-- KEYS: B show/hide the panel, T timing overlay. Each beat is printed "[SFXLOOP] +<s since the press> T=<s since start> <boss> <ability> <BEAT>".
-- Script-callable: script:SetAttribute("Cmd", "<n>|KingAnt WingGale"). Action ids: an ability id (objects: "BroodSac" = break variant,
-- "BroodSac:expire"), Entrance, Phase2, Phase3, Stagger, Hold, Death, All, Reset.
-- Timing per ability (docs/BOSS_SFX_TIMING.md): windup at +pre (0.5 s, 1.2 s with minions), cast / impact at +pre+CastAt (BossAbilityLib),
-- objects are hit from cast+1.2 s every 0.5 s then break (or expire at cast+Object.Seconds), the slot ends 1.5 s after its last beat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Controllers = player.PlayerScripts:WaitForChild("Client"):WaitForChild("Controllers")
local NetClient = require(Controllers.NetClient)
local MatchClock = require(Controllers.MatchClock)
local EnemyRig = require(Controllers.EnemyRig)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Lib = require(ReplicatedStorage.Shared.BossAbilityLib)

local GAP = 1.5
local MAXHP = 1e6
local ARENA = "Coop"

local BOSSES = {
	{
		name = "KingAnt", title = "King Ant", variant = "GoblinKing", look = "W1B1", minion = "W1N1", seat = 1, point = Vector2.new(-26, -12),
		stagger = "BroodSac", hold = "Chrysalis",
		slots = { { "WingGale" }, { "BroodSac", "break" }, { "BroodSac", "expire" }, { "Chrysalis", "break" }, { "Chrysalis", "expire" }, { "Updraft" }, { "Devour" }, { "HiveFrenzy" } },
	},
	{
		name = "MageOrc", title = "Mage Orc", variant = "CursedKing", look = "W1B2", minion = "W1N2", seat = 1, point = Vector2.new(0, 4),
		stagger = "GravityHymn", hold = "WarChant",
		slots = { { "GravityHymn", "break" }, { "GravityHymn", "expire" }, { "RaiderCall" }, { "HellfireMeteor", "break" }, { "HellfireMeteor", "expire" }, { "WarChant", "break" }, { "WarChant", "expire" }, { "HexBarrier" } },
	},
	{
		name = "CrimsonKnight", title = "Crimson Knight", variant = "CourtJester", look = "W1B3", minion = "W1N3", seat = 1, point = Vector2.new(-10, -12),
		stagger = "ParryStance", hold = "ParryStance",
		slots = { { "BladeRush" }, { "ShadowRanks" }, { "ParryStance", "break" }, { "ParryStance", "expire" }, { "VowMark", "break" }, { "VowMark", "expire" }, { "CrimsonFury" } },
	},
}

local STAGE0 = os.clock()
local spawnCFrame
local nextId, objectCount = 20000, 0
local copies = {}
local ring = {}
local overlayLabel
local connections = {}

local function emit(batch)
	NetClient.Enemies:Fire(batch)
end

local function lib(ab)
	return Lib.Abilities[ab]
end

-- The stage: a client-only platform with the board pads under the bosses (Workspace.BossSfxStage, destroyed with the script).
local stageFolder
local function buildStage()
	stageFolder = Instance.new("Folder")
	stageFolder.Name = "BossSfxStage"
	local function slab(size, pos, color)
		local p = Instance.new("Part")
		p.Anchored, p.Size, p.Position, p.Color, p.Material = true, size, pos, color, Enum.Material.SmoothPlastic
		p.Parent = stageFolder
	end
	slab(Vector3.new(110, 1, 70), Layout.COOP_ORIGIN + Vector3.new(-10, Layout.Y - 0.8 - 0.5, 2), Color3.fromRGB(150, 138, 124))
	for cell = 1, 15 do
		local c = Layout.CellPosition(cell, 1, ARENA)
		slab(Vector3.new(4.6, 0.2, 4.6), Vector3.new(c.X, Layout.Y - 0.8 + 0.1, c.Z), Color3.fromRGB(60, 48, 44))
	end
	stageFolder.Parent = workspace
end

local function distOf(seat, point)
	local target = Layout.COOP_ORIGIN + Vector3.new(point.X, 0, point.Y)
	local bestD, best = 0, math.huge
	for d = 0, Layout.PathLength, 0.25 do
		local p = Layout.PositionAt(d, seat, ARENA)
		local e = (Vector3.new(p.X, 0, p.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude
		if e < best then
			best, bestD = e, d
		end
	end
	return bestD
end

-- ===== one boss =====
local Copy = {}
Copy.__index = Copy

function Copy:log(e, pressT)
	local line = string.format("+%7.3f T=%8.3f %s %s %s", os.clock() - pressT, os.clock() - STAGE0, self.name, e.ab, e.beat)
	print("[SFXLOOP] " .. line)
	table.insert(ring, line)
	if #ring > 20 then
		table.remove(ring, 1)
	end
	if overlayLabel and overlayLabel.Visible then
		overlayLabel.Text = table.concat(ring, "\n")
	end
end

function Copy:spawnRecord(id, kind, variant, look, hp, dist, special)
	return {
		Id = id, Kind = kind, Variant = variant, Look = look, SpawnAt = MatchClock.Now() - dist / 1e-6, Speed = 1e-6,
		MaxHp = hp, Hp = hp, Seat = self.seat, PlayerCount = 2, Arena = ARENA, Special = special,
	}
end

function Copy:spawn(silent) -- a fresh boss at its spot with its Entrance clip (born now, parked in the same batch); silent: no entrance
	self:leaveAll()
	self:leaveBoss()
	nextId += 1
	self.id, self.hp = nextId, MAXHP
	local rec = self:spawnRecord(self.id, "Boss", self.def.variant, self.def.look, MAXHP, 0, true)
	-- born AT its own spot (an entrance Fx anchors where the boss stands when it spawns, the lane start would be the portal):
	-- 1 s old (inside the 3 s entrance window) and already travelled self.dist, then parked by the H record of the same batch
	local age = if silent then 10 else 1
	rec.SpawnAt, rec.Speed = MatchClock.Now() - age, self.dist / age
	emit({ S = { rec }, H = { { Id = self.id, Hp = MAXHP, Speed = 1e-6, SpawnAt = MatchClock.Now() - self.dist / 1e-6 } } })
end

function Copy:leaveAll()
	local list = {}
	for _, id in self.minions do
		table.insert(list, { Id = id, Why = "Leave" })
	end
	table.clear(self.minions)
	if #list > 0 then
		emit({ R = list })
	end
end

function Copy:leaveBoss()
	if self.id then
		emit({ R = { { Id = self.id, Why = "Leave" } } })
		self.id = nil
	end
end

function Copy:addMinions(n)
	for i = 1, n do
		nextId += 1
		table.insert(self.minions, nextId)
		emit({ S = { self:spawnRecord(nextId, if i % 2 == 0 then "Runner" else "Grunt", nil, self.def.minion, 1e5, self.dist - (4 + 3 * i), false) } })
	end
end

function Copy:castInfo(ab)
	local d = self.dist
	if ab == "WingGale" then
		return { Cells = { 3, 13 }, Seconds = 4, Also = { { Op = "Swap", Cells = { 1, 5, 9, 14 } } } }
	elseif ab == "Updraft" or ab == "Devour" then
		return { Seconds = 2, Ids = table.clone(self.minions), Count = #self.minions }
	elseif ab == "HiveFrenzy" then
		return { From = d, Distance = 0.15 * Layout.PathLength, Also = { { Op = "Haste", Mul = 1.4, Seconds = 6 } } }
	elseif ab == "GravityHymn" then
		return { Cells = { 2, 6, 10, 14 }, Seconds = 8 }
	elseif ab == "HellfireMeteor" then
		return { Cells = { 3, 7, 11, 13 }, Delay = 2.5, StrikeAt = MatchClock.Now() + 2.5, Pips = 1 }
	elseif ab == "BladeRush" then
		return { From = d, Distance = 0.12 * Layout.PathLength, Also = { { Op = "Slash", Cells = { 6, 7, 8, 9, 10 }, Seconds = 4 } } }
	elseif ab == "VowMark" then
		return { Cells = { 8 }, Delay = 7, Pips = 2, Seat = self.seat }
	elseif ab == "CrimsonFury" then
		return { Also = { { Op = "Haste", Mul = 1.4, Seconds = 6 } } }
	end
	return {}
end

function Copy:windup(ab)
	local l = lib(ab)
	local at = MatchClock.Now() + l.CastAt
	self.pending[ab] = at
	emit({ A = { { Id = self.id, Ability = ab, Phase = "windup", At = at, Info = { Lead = l.CastAt, Clip = l.ClipSeconds, Phase = 1 } } } })
end

function Copy:object(ab, op, hitsLeft)
	local spec = lib(ab).Object
	if op == "spawn" then
		objectCount += 1
		self.objects[ab] = objectCount
	end
	if self.objects[ab] == nil then
		return
	end
	local view = {
		Op = op, ObjectId = self.objects[ab], Kind = spec.Kind, Mode = "Persist",
		Hits = if op == "hit" then hitsLeft or 1 else (if op == "break" then 0 else spec.Hits),
		MaxHits = spec.Hits, Anchor = spec.Anchor, Seat = self.seat, Arena = ARENA,
		ExpireAt = MatchClock.Now() + spec.Seconds,
	}
	if spec.Anchor == "Route" then
		view.Dist = self.dist + 9
	elseif spec.Anchor == "Cell" then
		view.Cell = 8
	else
		view.Socket = 1
	end
	emit({ A = { { Id = self.id, Ability = ab, Phase = "object", At = MatchClock.Now(), Info = view } } })
	if op == "break" or op == "expire" then
		self.objects[ab] = nil
	end
end

function Copy:cast(ab)
	local at = self.pending[ab] or MatchClock.Now()
	self.pending[ab] = nil
	local info = self:castInfo(ab)
	local spec = lib(ab).Object
	if spec then
		info.ObjectId = objectCount + 1
	end
	emit({ A = { { Id = self.id, Ability = ab, Phase = "cast", At = at, Info = info } } })
	if ab == "BroodSac" or ab == "RaiderCall" or ab == "ShadowRanks" then
		self:addMinions(1)
	end
	if spec then
		self:object(ab, "spawn")
	end
	if ab == "HexBarrier" then
		emit({ A = { { Id = self.id, Ability = "GlacialArmor", Phase = "state", At = MatchClock.Now(), Info = { Shield = 0.3 } } } })
	end
end

function Copy:state(ab, op, arg)
	local rec
	if op == "shield" then
		rec = { Id = self.id, Ability = "GlacialArmor", Phase = "state", At = MatchClock.Now(), Info = { Shield = arg or 0 } }
	elseif op == "ward_end" and ab == "Updraft" then
		local list = {}
		for _, id in self.minions do
			table.insert(list, { Id = id, Ability = ab, Phase = "state", At = MatchClock.Now(), Info = { Op = "ward_end" } })
		end
		if #list > 0 then
			emit({ A = list })
		end
		return
	else
		rec = {
			Id = self.id, Ability = ab, Phase = "state", At = MatchClock.Now(),
			Info = { Op = op, Cells = if op == "strike" and ab == "VowMark" then { 8 } elseif op == "strike" then { 3, 7, 11, 13 } else { 4 }, Pips = 1, Seat = self.seat, Arena = ARENA },
		}
	end
	emit({ A = { rec } })
end

function Copy:setHp(frac)
	self.hp = MAXHP * frac
	emit({ H = { { Id = self.id, Hp = self.hp, Over = 0 } } })
end

function Copy:clearUp()
	for ab in table.clone(self.objects) do
		self:object(ab, "expire")
	end
	self:leaveAll()
end

-- Compiles items into a sorted event list { t, beat, ab, fn, seq } and its length. Items: { "entrance" } { "ability", id, variant }
-- { "phase", 2|3 } { "stagger" } { "hold" } { "death" }.
function Copy:compile(items)
	local ev, cur, seq = {}, 0, 0
	local c = self
	local function at(off, beat, ab, fn)
		seq += 1
		table.insert(ev, { t = cur + off, beat = beat, ab = ab, fn = fn, seq = seq })
	end
	local function ability(ab, variant)
		local l = lib(ab)
		local spec = l.Object
		local needMinions = ab == "Updraft" or ab == "Devour"
		local pre = if needMinions then 1.2 else 0.5
		if needMinions then
			at(0, "SETUP", ab, function() c:addMinions(3) end)
		end
		local tc = pre + l.CastAt
		at(pre, "WINDUP", ab, function() c:windup(ab) end)
		at(tc, "CAST", ab, function() c:cast(ab) end)
		at(tc, "IMPACT", ab, nil)
		local last = pre + l.ClipSeconds
		at(last, "END", ab, nil)
		if spec then
			at(tc, "OBJ_SPAWN", ab, nil)
			if ab == "ParryStance" then
				at(tc + 0.6, "REFLECT", ab, function() c:state(ab, "reflect") end)
			end
			if variant == "expire" then
				local te = tc + spec.Seconds
				at(te, "OBJ_EXPIRE", ab, function() c:object(ab, "expire") end)
				if ab == "HellfireMeteor" or ab == "VowMark" then
					at(te, "STRIKE", ab, function() c:state(ab, "strike") end)
				end
				last = math.max(last, te + 1.0)
			else
				local hs, st = 1.2, 0.5
				if spec.Seconds <= 3 then
					hs, st = 0.4, 0.3
				end
				for i = 1, spec.Hits - 1 do
					at(tc + hs + st * (i - 1), "OBJ_HIT", ab, function() c:object(ab, "hit", spec.Hits - i) end)
				end
				local tb = tc + hs + st * (spec.Hits - 1)
				at(tb, "OBJ_BREAK", ab, function() c:object(ab, "break") end)
				last = math.max(last, tb + 0.8)
			end
		end
		if ab == "Updraft" then
			at(tc + 2, "WARD_END", ab, function() c:state(ab, "ward_end") end)
			last = math.max(last, tc + 2.5)
		elseif ab == "HexBarrier" then
			at(tc + 2, "SHIELD_DOWN_1", ab, function() c:state(ab, "shield", 0.15) end)
			at(tc + 4, "SHIELD_BROKEN", ab, function() c:state(ab, "shield", 0) end)
			last = math.max(last, tc + 4.5)
		end
		at(last + 0.1, "CLEAR", ab, function() c:clearUp() end)
		cur += last + GAP
	end
	for _, it in items do
		local kind = it[1]
		if kind == "ability" then
			ability(it[2], it[3])
		elseif kind == "entrance" then
			at(0, "SPAWN", "Entrance", function() c:spawn() end)
			at(1.5, "END", "Entrance", nil)
			cur += 1.5 + GAP + 1.0 -- the entrance VFX run to ~2.6 s
		elseif kind == "phase" then
			local name, frac, secs = if it[2] == 2 then "Phase2" else "Phase3", if it[2] == 2 then 0.6 else 0.3, if it[2] == 2 then 1.6 else 2.0
			at(0.3, "HP_" .. frac, name, function() c:setHp(frac) end)
			at(0.3 + secs, "END", name, nil)
			cur += 0.3 + secs + GAP
		elseif kind == "stagger" or kind == "hold" then
			local ab = if kind == "stagger" then self.def.stagger else self.def.hold
			at(0, "OBJ_SPAWN", ab, function() c:object(ab, "spawn") end)
			if kind == "stagger" then
				at(0.6, "OBJ_BREAK", ab, function() c:object(ab, "break") end)
				at(0.6 + 1.4, "END", "Stagger", nil)
				at(2.1, "CLEAR", ab, function() c:clearUp() end)
				cur += 0.6 + 1.4 + GAP
			else
				at(4, "OBJ_EXPIRE", ab, function() c:object(ab, "expire") end)
				at(4 + 0.8, "END", "Hold", nil)
				at(4.9, "CLEAR", ab, function() c:clearUp() end)
				cur += 4.8 + GAP
			end
		elseif kind == "death" then
			at(0.3, "KILL", "Death", function() c:emitKill() end)
			at(2.3, "END", "Death", nil)
			at(3.4, "LEAVE", "Death", function() c:leaveBoss() end)
			at(3.6, "RESPAWN", "Entrance", function() c:spawn() end)
			cur += 3.6 + 1.5 + GAP + 1.0
		end
	end
	table.sort(ev, function(a, b)
		return if a.t == b.t then a.seq < b.seq else a.t < b.t
	end)
	return ev, cur
end

function Copy:emitKill()
	emit({ R = { { Id = self.id, Why = "Kill" } } })
end

local function itemsFor(def, id)
	local ability, variant = string.match(id, "^(%w+):?(%w*)$")
	if id == "Entrance" then
		return { { "entrance" } }
	elseif id == "Phase2" then
		return { { "phase", 2 } }
	elseif id == "Phase3" then
		return { { "phase", 3 } }
	elseif id == "Stagger" or id == "Hold" then
		return { { string.lower(id) } }
	elseif id == "Death" then
		return { { "death" } }
	elseif id == "All" then
		local items, n = { { "entrance" } }, #def.slots
		local p2, p3 = math.floor(n / 3), math.floor(2 * n / 3)
		for k = 0, n - 1 do
			if k == p2 then
				table.insert(items, { "phase", 2 })
			elseif k == p3 then
				table.insert(items, { "phase", 3 })
			end
			table.insert(items, { "ability", def.slots[k + 1][1], def.slots[k + 1][2] })
		end
		table.insert(items, { "death" })
		return items
	elseif lib(ability) then
		return { { "ability", ability, if variant == "expire" then "expire" else "break" } }
	end
	return nil
end

-- Runs an action once; ignored while this boss is already playing one. Returns true when it started.
function Copy:press(id)
	if id == "Reset" then
		self.gen += 1
		self.busy = false
		self.pending = {}
		self:clearUp()
		self:spawn()
		self.onBusy(nil)
		return true
	end
	local items = itemsFor(self.def, id)
	if items == nil or self.busy or (self.id == nil and id ~= "Entrance") then
		return false
	end
	local ev, len = self:compile(items)
	self.busy = true
	self.onBusy(id)
	local gen, pressT = self.gen, os.clock()
	task.spawn(function()
		for _, e in ev do
			while os.clock() - pressT < e.t do
				task.wait()
			end
			if self.gen ~= gen then
				return
			end
			self:log(e, pressT)
			if e.fn then
				local ok, err = pcall(e.fn)
				if not ok then
					warn("[SFXLOOP] error in " .. self.name .. " " .. e.ab .. " " .. e.beat .. ": " .. tostring(err))
				end
			end
		end
		while os.clock() - pressT < len do
			task.wait()
		end
		if self.gen == gen then
			self.busy = false
			self.onBusy(nil)
		end
	end)
	return true
end

local function newCopy(def)
	local self = setmetatable({
		def = def, name = def.name, seat = def.seat, minions = {}, objects = {}, pending = {}, gen = 0, busy = false, onBusy = function() end,
	}, Copy)
	self.dist = distOf(def.seat, def.point)
	self.pos = Layout.PositionAt(self.dist, def.seat, ARENA)
	return self
end

-- ===== camera, GUI, panel, keys =====
local function label(a: string): string
	local name, variant = string.match(a, "^(%w+):?(%w*)$")
	local l = lib(name)
	local text = if l then l.Name else name
	return if variant == "expire" then text .. " (expire)" elseif l and l.Object then text .. " (break)" else text
end

local function teleport(c, boss) -- moves the character in front of a boss (or back to the spawn), facing it
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return
	end
	if boss then
		local at = boss.pos + Vector3.new(0, 0, 28)
		root.CFrame = CFrame.lookAt(at + Vector3.new(0, 3, 0), boss.pos + Vector3.new(0, 3, 0))
	else
		root.CFrame = spawnCFrame
	end
end

local panel, panelGui, toggle
local function makePanel()
	panelGui = Instance.new("ScreenGui")
	panelGui.Name, panelGui.ResetOnSpawn, panelGui.DisplayOrder = "BossSfxPanel", false, 1000
	toggle = Instance.new("TextButton")
	toggle.AnchorPoint, toggle.Position, toggle.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(150, 22)
	toggle.Text, toggle.TextSize, toggle.Font, toggle.TextColor3 = "Boss SFX stage [B]", 12, Enum.Font.GothamMedium, Color3.new(1, 1, 1)
	toggle.BackgroundColor3, toggle.BackgroundTransparency = Color3.fromRGB(20, 20, 26), 0.2
	toggle.Parent = panelGui
	panel = Instance.new("Frame")
	panel.BackgroundColor3, panel.BackgroundTransparency = Color3.fromRGB(12, 12, 16), 0.15
	panel.AnchorPoint, panel.Position, panel.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 30), UDim2.new(0.62, 0, 0, 3 * 40 + 36)
	panel.Visible = false
	panel.Parent = panelGui
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	local top = Instance.new("TextButton")
	top.Text, top.TextSize, top.Font, top.TextColor3 = "Go to the bosses", 12, Enum.Font.GothamMedium, Color3.new(1, 1, 1)
	top.BackgroundColor3, top.Position, top.Size = Color3.fromRGB(40, 70, 110), UDim2.fromOffset(6, 4), UDim2.fromOffset(130, 24)
	top.Parent = panel
	top.Activated:Connect(function()
		teleport(nil, copies[1])
	end)
	local back = top:Clone()
	back.Text, back.Position = "Back to spawn", UDim2.fromOffset(142, 4)
	back.Parent = panel
	back.Activated:Connect(function()
		teleport(nil, nil)
	end)
	overlayLabel = Instance.new("TextLabel")
	overlayLabel.BackgroundColor3, overlayLabel.BackgroundTransparency = Color3.new(0, 0, 0), 0.35
	overlayLabel.TextColor3, overlayLabel.Font, overlayLabel.TextSize = Color3.new(1, 1, 1), Enum.Font.Code, 14
	overlayLabel.TextXAlignment, overlayLabel.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	overlayLabel.Position, overlayLabel.Size = UDim2.new(1, -640, 0, 40), UDim2.fromOffset(620, 310)
	overlayLabel.Visible, overlayLabel.Text = false, ""
	overlayLabel.Parent = panelGui
	for row, c in copies do
		local def = c.def
		local y = 34 + (row - 1) * 40
		local title = Instance.new("TextButton") -- the boss name also teleports the character in front of it
		title.BackgroundTransparency, title.Text, title.TextColor3 = 1, def.title .. " >", Color3.fromRGB(255, 214, 90)
		title.Font, title.TextSize = Enum.Font.GothamBold, 13
		title.Position, title.Size = UDim2.fromOffset(6, y), UDim2.fromOffset(110, 36)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = panel
		title.Activated:Connect(function()
			teleport(nil, c)
		end)
		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency, list.BorderSizePixel = 1, 0
		list.Position, list.Size = UDim2.fromOffset(118, y), UDim2.new(1, -124, 0, 36)
		list.AutomaticCanvasSize, list.CanvasSize, list.ScrollBarThickness = Enum.AutomaticSize.X, UDim2.new(), 3
		list.ScrollingDirection = Enum.ScrollingDirection.X
		list.Parent = panel
		local layout = Instance.new("UIListLayout")
		layout.FillDirection, layout.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 4)
		layout.Parent = list
		local ids = { "Entrance" }
		for _, s in def.slots do
			table.insert(ids, if s[2] == "expire" then s[1] .. ":expire" else s[1])
		end
		for _, extra in { "Phase2", "Phase3", "Stagger", "Hold", "Death", "All", "Reset" } do
			table.insert(ids, extra)
		end
		local buttons = {}
		for _, id in ids do
			local b = Instance.new("TextButton")
			b.AutomaticSize, b.Size = Enum.AutomaticSize.X, UDim2.fromOffset(0, 26)
			local special = ({ Phase2 = "Phase 2", Phase3 = "Phase 3", Death = "Death + respawn", All = "Play all in order", Reset = "Reset boss" })[id]
			b.Text = " " .. (special or (if lib((string.match(id, "^(%w+)"))) then label(id) else id)) .. " "
			b.TextColor3, b.Font, b.TextSize = Color3.new(1, 1, 1), Enum.Font.GothamMedium, 12
			b.BackgroundColor3 = if id == "Reset" then Color3.fromRGB(120, 50, 50) elseif id == "All" then Color3.fromRGB(40, 90, 60) else Color3.fromRGB(45, 48, 62)
			b.Parent = list
			buttons[id] = { button = b, base = b.BackgroundColor3 }
			b.Activated:Connect(function()
				c:press(id)
			end)
		end
		c.onBusy = function(active)
			for id, entry in buttons do
				entry.button.BackgroundColor3 = if id == active then Color3.fromRGB(230, 140, 30) elseif active and id ~= "Reset" then Color3.fromRGB(28, 28, 34) else entry.base
				entry.button.TextTransparency = if active and id ~= active and id ~= "Reset" then 0.5 else 0
			end
		end
	end
	panelGui.Parent = player:WaitForChild("PlayerGui")
end

local function cleanup()
	for _, cn in connections do
		cn:Disconnect()
	end
	for _, c in copies do
		c.gen += 1
		pcall(function()
			c:clearUp()
			c:leaveBoss()
		end)
	end
	if panelGui then
		panelGui:Destroy()
	end
	if stageFolder then
		stageFolder:Destroy()
	end
end
script.Destroying:Connect(cleanup)

task.spawn(function()
	local t0 = os.clock()
	while not (workspace:FindFirstChild("ClientWorld") and workspace.ClientWorld:FindFirstChild("Enemies")) and os.clock() - t0 < 30 do
		task.wait(0.25)
	end
	task.wait(3) -- the game's controllers (EnemyView) are up
	-- the server loads the uploaded boss models async: spawning earlier showed the legacy GoblinKing instead of the ant
	t0 = os.clock()
	while os.clock() - t0 < 40 do
		local pending = false
		for _, def in BOSSES do
			pending = pending or EnemyRig.Pending("Boss", def.look)
		end
		if not pending then
			break
		end
		task.wait(0.25)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	spawnCFrame = if root then root.CFrame else CFrame.new(0, 3, 22)
	buildStage()
	for _, def in BOSSES do
		table.insert(copies, newCopy(def))
	end
	makePanel()
	local byName = {}
	for _, c in copies do
		byName[c.name] = c
	end
	table.insert(connections, script:GetAttributeChangedSignal("Cmd"):Connect(function()
		local boss, action = string.match(tostring(script:GetAttribute("Cmd")), "^%d*|?(%w+) (%S+)$")
		if boss and byName[boss] then
			byName[boss]:press(action)
		end
	end))
	-- a real State snapshot makes EnemyView clear every enemy: put the bosses back (silently, no entrance)
	-- A lobby State snapshot (Phase ~= "Playing") makes EnemyView clear every enemy: show it a "Playing" copy instead. The other
	-- listeners (lobby UI) keep the real snapshot. Fallback: if a clear still happens, the bosses are put back (no entrance).
	for _, conn in NetClient.State._connections do
		local source = debug.info(conn._fn, "s")
		if string.find(source, "EnemyView", 1, true) then
			local original = conn._fn
			conn._fn = function(snapshot)
				local copy = table.clone(snapshot)
				copy.Phase = "Playing"
				original(copy)
			end
		end
	end
	table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			panel.Visible = not panel.Visible
		elseif input.KeyCode == Enum.KeyCode.T then
			overlayLabel.Visible = not overlayLabel.Visible
			overlayLabel.Text = table.concat(ring, "\n")
		end
	end))
	for _, c in copies do
		c:press("Entrance")
	end
	print("[SFXLOOP] stage ready at x=1000: panel top centre (B), T overlay, 'Go to the bosses' teleports")
end)
