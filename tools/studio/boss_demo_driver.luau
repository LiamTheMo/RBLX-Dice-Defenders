--!nonstrict
-- Boss demo driver: plays the three World 1 bosses' abilities, objects, phases and death through the game's REAL client path
-- (synthetic Enemies batches fired into NetClient.Enemies -> EnemyView -> BossAbilityPlayer / BossClipDirector / BossFxRegistry).
-- Client presentation only: the server is not involved and nothing here changes a match, a save or a reward.
--
-- HOW TO RUN (Studio, the open main game place, Play mode):
--   1. Start Play. In the Client datamodel run once: Remotes.Start:InvokeServer(100000) (or use the lobby Play button, Solo).
--   2. Create a LocalScript under Players.LocalPlayer.PlayerScripts whose Source is this file (execute_luau, datamodel Client):
--        local s = Instance.new("LocalScript"); s.Name = "BossDemoDriver"; s.Source = <this file's text>
--        s.Parent = game.Players.LocalPlayer.PlayerScripts
--      It then runs in the game's real client context (shared module instances). Delete it when done (Play stop also removes it).
--   3. Keep the match alive (a no-dice match is lost in ~15 s): send the command "autosummon on" (summons dice on a loop).
--   4. Send commands by setting the attribute "Cmd" on the script to "<counter>|<verb> <args>" (the counter makes each value new), e.g.
--        s:SetAttribute("Cmd", "1|spawn KingAnt")   s:SetAttribute("Cmd", "2|do WingGale")   s:SetAttribute("Cmd", "3|demo KingAnt")
--      The script sets attribute "Status" to the last command's result.
--
-- VERBS (boss = KingAnt | MageOrc | CrimsonKnight):
--   spawn <boss>               boss entrance at the lane start, then parked mid-lane (replaces a live boss)
--   ants <n>                   n lane minions before the boss (Updraft / Devour victims)
--   windup <Ability> [lead]    windup record, cast due in `lead` seconds (default: the ability's CastAt)
--   cast <Ability>             the cast record of the pending windup (immediately)
--   do <Ability> [lead]        windup, wait, cast
--   obj <Ability> <op> [n]     object record: spawn | hit | break | expire (n = hits left on hit)
--   state <Ability> <op>       state record (reflect | ward_end | strike | clear | shield <fraction>)
--   hp <fraction>              boss hp (0.66 -> phase 2, 0.33 -> phase 3)
--   kill                       kill record (death clip + death VFX)
--   clear                      remove every synthetic enemy and boss effect (Phase leave not needed)
--   start / autosummon on|off  start a Solo run / keep it alive by summoning dice
--   demo <boss>                the whole show, ~2 s per beat: entrance, every ability, objects, phase 2, phase 3, death
--   stop                       abort a running demo

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Controllers = Players.LocalPlayer.PlayerScripts:WaitForChild("Client"):WaitForChild("Controllers")
local NetClient = require(Controllers.NetClient)
local MatchClock = require(Controllers.MatchClock)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Lib = require(ReplicatedStorage.Shared.BossAbilityLib)

local script = script
local BOSSES = {
	KingAnt = { variant = "GoblinKing", look = "W1B1", minion = "W1N1", abilities = { "WingGale", "BroodSac", "Chrysalis", "Updraft", "Devour", "HiveFrenzy" } },
	MageOrc = { variant = "CursedKing", look = "W1B2", minion = "W1N2", abilities = { "GravityHymn", "RaiderCall", "HellfireMeteor", "WarChant", "HexBarrier" } },
	CrimsonKnight = { variant = "CourtJester", look = "W1B3", minion = "W1N3", abilities = { "BladeRush", "ShadowRanks", "ParryStance", "VowMark", "CrimsonFury" } },
}
local ABILITY_BOSS = {}
for name, b in BOSSES do
	for _, a in b.abilities do
		ABILITY_BOSS[a] = name
	end
end

local MAXHP = 1e6
local PARK = 0.50 -- boss parked at this fraction of the route (0.5 = top middle of the lane, in front of the camera)
local nextId = 9000
local boss -- { name, def, id, hp }
local minions = {} -- ids
local pending = {} -- ability -> { at = match clock }
local objects = {} -- ability -> last object id
local objectCount = 0
local abort = false

local function seatArena()
	local last = NetClient.Last or {}
	return last.Seat or 1, last.Mode or last.PlayerCount, last.PlayerCount
end

local function emit(batch)
	NetClient.Enemies:Fire(batch)
end

local function status(text)
	script:SetAttribute("Status", text)
end

local function spawnRecord(id, kind, variant, look, hp, speed, dist, special)
	local seat, arena, count = seatArena()
	return {
		Id = id, Kind = kind, Variant = variant, Look = look,
		SpawnAt = MatchClock.Now() - dist / speed, Speed = speed, MaxHp = hp, Hp = hp,
		Seat = seat, PlayerCount = count, Arena = arena, Special = special,
	}
end

local function spawnBoss(name)
	local def = BOSSES[name]
	if boss then
		emit({ R = { { Id = boss.id, Why = "Leave" } } })
	end
	nextId += 1
	boss = { name = name, def = def, id = nextId, hp = MAXHP }
	-- born at the lane start with the real spawn time so the Entrance clip plays; then parked by an H record (speed ~ 0)
	local rec = spawnRecord(boss.id, "Boss", def.variant, def.look, MAXHP, 1e-6, 0, true)
	rec.SpawnAt = MatchClock.Now()
	emit({ S = { rec } })
	task.delay(0.4, function()
		if boss and boss.name == name then
			emit({ H = { { Id = boss.id, Hp = boss.hp, Speed = 1e-6, SpawnAt = MatchClock.Now() - PARK * Layout.PathLength / 1e-6 } } })
		end
	end)
	status("spawned " .. name)
end

local function bossDist()
	return PARK * Layout.PathLength
end

local function spawnMinions(n)
	local def = boss and boss.def or BOSSES.KingAnt
	for i = 1, n do
		nextId += 1
		table.insert(minions, nextId)
		local dist = bossDist() - (4 + 4 * i)
		emit({ S = { spawnRecord(nextId, if i % 2 == 0 then "Runner" else "Grunt", nil, def.minion, 1e5, 1e-6, dist, false) } })
	end
end

local function lib(ability)
	return Lib.Abilities[ability]
end

-- cast payloads (what the server's runOps puts in A.Info / A.Target), cells are board cells 1..15
local function castInfo(ability)
	local seat, arena = seatArena()
	local d = bossDist()
	if ability == "WingGale" then
		return { Cells = { 3, 13 }, Seconds = 4, Also = { { Op = "Swap", Cells = { 1, 5, 9, 14 } } } }
	elseif ability == "Updraft" or ability == "Devour" then
		return { Seconds = 2, Ids = table.clone(minions), Count = #minions }
	elseif ability == "HiveFrenzy" then
		return { From = d, Distance = 0.15 * Layout.PathLength, Also = { { Op = "Haste", Mul = 1.4, Seconds = 6 } } }
	elseif ability == "GravityHymn" then
		return { Cells = { 2, 6, 10, 14 }, Seconds = 8 }
	elseif ability == "HellfireMeteor" then
		return { Cells = { 3, 7, 11, 13 }, Delay = 2.5, StrikeAt = MatchClock.Now() + 2.5, Pips = 1 }
	elseif ability == "BladeRush" then
		return { From = d, Distance = 0.12 * Layout.PathLength, Also = { { Op = "Slash", Cells = { 6, 7, 8, 9, 10 }, Seconds = 4 } } }
	elseif ability == "VowMark" then
		return { Cells = { 8 }, Delay = 7, Pips = 2, Seat = seat }
	elseif ability == "CrimsonFury" then
		return { Also = { { Op = "Haste", Mul = 1.4, Seconds = 6 } } }
	end
	return {}
end

local function windup(ability, lead)
	local l = lib(ability)
	lead = lead or (l and l.CastAt) or 1
	local at = MatchClock.Now() + lead
	pending[ability] = { at = at, lead = lead }
	emit({ A = { { Id = boss.id, Ability = ability, Phase = "windup", At = at, Info = { Lead = lead, Clip = (l and l.ClipSeconds) or 1.8, Phase = 1 } } } })
end

local function object(ability, op, hitsLeft)
	local l = lib(ability)
	local spec = l and l.Object
	if not spec then
		return
	end
	local seat, arena = seatArena()
	if op == "spawn" then
		objectCount += 1
		objects[ability] = objectCount
	end
	local view = {
		Op = op, ObjectId = objects[ability], Kind = spec.Kind, Mode = "Persist",
		Hits = if op == "hit" then hitsLeft or 1 else (if op == "break" then 0 else spec.Hits),
		MaxHits = spec.Hits, Anchor = spec.Anchor, Seat = seat, Arena = arena,
		ExpireAt = MatchClock.Now() + spec.Seconds,
	}
	if spec.Anchor == "Route" then
		view.Dist = bossDist() + 4.5
	elseif spec.Anchor == "Cell" then
		view.Cell = 8
	else
		view.Socket = 1
	end
	emit({ A = { { Id = boss.id, Ability = ability, Phase = "object", At = MatchClock.Now(), Info = view } } })
end

local function cast(ability)
	local p = pending[ability]
	local at = p and p.at or MatchClock.Now()
	pending[ability] = nil
	local info = castInfo(ability)
	local l = lib(ability)
	local spec = l and l.Object
	if spec and spec.Mode == "Persist" then
		info.ObjectId = objectCount + 1 -- the object record that follows takes this id
	end
	emit({ A = { { Id = boss.id, Ability = ability, Phase = "cast", At = at, Info = info } } })
	if ability == "BroodSac" or ability == "RaiderCall" or ability == "ShadowRanks" then
		spawnMinions(1)
	end
	if spec and spec.Mode == "Persist" then
		object(ability, "spawn")
	end
	if ability == "HexBarrier" then
		emit({ A = { { Id = boss.id, Ability = "GlacialArmor", Phase = "state", At = MatchClock.Now(), Info = { Shield = 0.3 } } } })
	end
end

local function stateRecord(ability, op, arg)
	local seat, arena = seatArena()
	local rec
	if op == "shield" then
		rec = { Id = boss.id, Ability = "GlacialArmor", Phase = "state", At = MatchClock.Now(), Info = { Shield = tonumber(arg) or 0 } }
	elseif op == "ward_end" and ability == "Updraft" then
		local list = {}
		for _, id in minions do
			table.insert(list, { Id = id, Ability = ability, Phase = "state", At = MatchClock.Now(), Info = { Op = "ward_end" } })
		end
		emit({ A = list })
		return
	else
		rec = { Id = boss.id, Ability = ability, Phase = "state", At = MatchClock.Now(),
			Info = { Op = op, Cells = if op == "strike" and ability == "VowMark" then { 8 } elseif op == "strike" then { 3, 7, 11, 13 } else { 4 }, Pips = 1, Seat = seat, Arena = arena } }
	end
	emit({ A = { rec } })
end

local function setHp(frac)
	boss.hp = MAXHP * frac
	emit({ H = { { Id = boss.id, Hp = boss.hp, Over = 0 } } })
end

local function clearAll()
	local list = {}
	for _, id in minions do
		table.insert(list, { Id = id, Why = "Leave" })
	end
	if boss then
		table.insert(list, { Id = boss.id, Why = "Leave" })
	end
	emit({ R = list })
	minions, pending, objects = {}, {}, {}
	boss = nil
end

local function ensureBoss(name)
	if boss == nil or boss.name ~= name then
		spawnBoss(name)
		task.wait(1.2)
	end
end

local function doAbility(ability, lead)
	ensureBoss(ABILITY_BOSS[ability])
	if ability == "Updraft" or ability == "Devour" then
		if #minions == 0 then
			spawnMinions(4)
			task.wait(0.6)
		end
	end
	windup(ability, lead)
	task.wait(pending[ability].lead)
	cast(ability)
end

-- ===== the demo: ~2 s per beat =====
local BEAT = 2

local function beat(seconds)
	local t = os.clock() + (seconds or BEAT)
	while os.clock() < t do
		if abort then
			error("abort")
		end
		task.wait(0.1)
	end
end

local SHOW = {
	KingAnt = function()
		spawnBoss("KingAnt"); beat(4)
		doAbility("WingGale"); beat(3)
		doAbility("BroodSac"); beat(2); object("BroodSac", "hit", 3); beat(); object("BroodSac", "hit", 2); beat(); object("BroodSac", "break"); beat(3)
		doAbility("BroodSac"); beat(3); object("BroodSac", "expire"); beat(3)
		doAbility("Chrysalis"); beat(2); object("Chrysalis", "hit", 4); beat(); object("Chrysalis", "break"); beat(3)
		spawnMinions(4); beat(1)
		doAbility("Updraft"); beat(3); stateRecord("Updraft", "ward_end"); beat(3)
		doAbility("Devour"); beat(4)
		doAbility("HiveFrenzy"); beat(4)
		setHp(0.6); beat(4)
		setHp(0.3); beat(4)
		emit({ R = { { Id = boss.id, Why = "Kill" } } }); beat(6)
	end,
	MageOrc = function()
		spawnBoss("MageOrc"); beat(4)
		doAbility("GravityHymn"); beat(2); object("GravityHymn", "hit", 2); beat(); object("GravityHymn", "break"); beat(3)
		doAbility("RaiderCall"); beat(4)
		doAbility("HellfireMeteor"); beat(1); object("HellfireMeteor", "hit", 3); beat(1); object("HellfireMeteor", "break"); beat(3)
		doAbility("HellfireMeteor"); beat(1.5); object("HellfireMeteor", "expire"); stateRecord("HellfireMeteor", "strike"); beat(4)
		doAbility("WarChant"); beat(2); object("WarChant", "hit", 2); beat(); object("WarChant", "break"); beat(3)
		doAbility("HexBarrier"); beat(3); stateRecord("HexBarrier", "shield", 0.15); beat(2); stateRecord("HexBarrier", "shield", 0); beat(3)
		setHp(0.6); beat(4)
		setHp(0.3); beat(4)
		emit({ R = { { Id = boss.id, Why = "Kill" } } }); beat(6)
	end,
	CrimsonKnight = function()
		spawnBoss("CrimsonKnight"); beat(4)
		doAbility("BladeRush"); beat(5)
		doAbility("ShadowRanks"); beat(4)
		doAbility("ParryStance"); beat(2); stateRecord("ParryStance", "reflect"); beat(2); object("ParryStance", "hit", 2); beat(); object("ParryStance", "break"); beat(3)
		doAbility("VowMark"); beat(2); object("VowMark", "hit", 2); beat(); object("VowMark", "hit", 1); beat(); stateRecord("VowMark", "strike"); beat(3)
		doAbility("CrimsonFury"); beat(4)
		setHp(0.6); beat(4)
		setHp(0.3); beat(4)
		emit({ R = { { Id = boss.id, Why = "Kill" } } }); beat(6)
	end,
}

local autoSummon = false
task.spawn(function()
	while true do
		task.wait(0.7)
		if autoSummon then
			pcall(NetClient.Request, "Summon")
		end
	end
end)

local function run(cmd)
	local verb, a, b, c = table.unpack(string.split(cmd, " "))
	if verb == "spawn" then
		spawnBoss(a)
	elseif verb == "ants" then
		spawnMinions(tonumber(a) or 3)
	elseif verb == "windup" then
		ensureBoss(ABILITY_BOSS[a])
		windup(a, tonumber(b))
	elseif verb == "cast" then
		cast(a)
	elseif verb == "do" then
		doAbility(a, tonumber(b))
	elseif verb == "obj" then
		object(a, b, tonumber(c))
	elseif verb == "state" then
		stateRecord(a, b, c)
	elseif verb == "hp" then
		setHp(tonumber(a) or 1)
	elseif verb == "kill" then
		emit({ R = { { Id = boss.id, Why = "Kill" } } })
	elseif verb == "clear" then
		clearAll()
	elseif verb == "start" then
		return NetClient.Request("Start")
	elseif verb == "autosummon" then
		autoSummon = a == "on"
	elseif verb == "stop" then
		abort = true
	elseif verb == "demo" then
		abort = false
		local ok, err = pcall(SHOW[a])
		status(if ok then "demo done" else "demo ended: " .. tostring(err))
		return
	end
	status("ok " .. cmd)
end

local last
script:GetAttributeChangedSignal("Cmd"):Connect(function()
	local raw = script:GetAttribute("Cmd")
	if raw == last or type(raw) ~= "string" then
		return
	end
	last = raw
	local cmd = string.match(raw, "^%d+|(.*)$") or raw
	task.spawn(function()
		local ok, err = pcall(run, cmd)
		if not ok then
			status("ERR " .. tostring(err))
			warn("[BossDemoDriver] " .. tostring(err))
		end
	end)
end)

status("ready")
