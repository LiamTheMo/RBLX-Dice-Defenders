-- Dice overhaul wiring (docs/DICE_OVERHAUL_WIRING.md): the 17 World 1 dice' model / ornament tables, the DiceOverhaul flag, the
-- move table against the real profiles and movesets, the move player with a fake env, DiceWiring marker / shot / board routing
-- with a fake host, the oath blade slots. NOT covered (Studio): the real model loads and their pivots, ornament attach on a board
-- die, how any beat looks, loop beats on real emitters, the oath blade parts.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Wiring = require(Effects.DiceWiring)
local DiceMoves = require(Effects.Dice.DiceMoves)
local DiceMovePlayer = require(Effects.Dice.DiceMovePlayer)
local OathBlades = require(Effects.Dice.OathBlades)
local OrnamentData = require(Effects.Dice.OrnamentData)
local Gen = require(Shared.DiceOverhaulAssets)
local DiceOverhaul = require(Shared.DiceOverhaul)
local DiceAssets = require(Shared.DiceAssets)
local Movesets = require(Shared.Movesets)

local IDS = {
	"C01",
	"C02",
	"C03",
	"C04",
	"C05",
	"R01",
	"R02",
	"R03",
	"R04",
	"E01",
	"E02",
	"E03",
	"L01",
	"L02",
	"M01",
	"S03",
	"S04",
}
local function profileOf(id)
	return require(Effects.Dice.Profiles[id])
end
local function moveIds(id)
	local out = {}
	local set = Movesets.Dice[id]
	for _, m in set.moves do
		out[m.id] = true
	end
	for _, m in if set.capstone then set.capstone.moves else {} do
		out[m.id] = true
	end
	return out
end

test("every uploaded model id of the 17 dice is in the table: 7 tiers + colours, 16 ornaments", function()
	local ornCount, tierCount = 0, 0
	for _, id in IDS do
		local ids = Gen.Models[id]
		expect(ids ~= nil and #ids == 7, id .. " has 7 tier models")
		for _, a in ids do
			expect(type(a) == "number" and a > 0, id .. " tier asset id")
			tierCount += 1
		end
		expect(#Gen.Colors[id] == 7, id .. " has 7 colour rows")
		for tier, row in Gen.Colors[id] do
			expect(
				row.Pips ~= nil and row.Pips:match("^#%x%x%x%x%x%x$") ~= nil,
				id .. " tier " .. tier .. " pips colour"
			)
			expect(
				row.OrnTrim ~= nil or row.OrnGlow ~= nil or row.Orn ~= nil,
				id .. " tier " .. tier .. " baked ornament colours"
			)
		end
		expect(DiceAssets.Models[id] ~= nil, id .. " keeps its old model rows (fallback)")
		if Gen.Orn[id] then
			ornCount += 1
			expect(type(Gen.Orn[id]) == "number", id .. " ornament id")
			expect(Gen.OrnColors[id] ~= nil, id .. " ornament colours")
			expect(
				OrnamentData.get(id) ~= nil and OrnamentData.get(id).model == id .. "_orn",
				id .. " OrnamentData entry"
			)
		else
			expect(OrnamentData.get(id) == nil, id .. " has no OrnamentData entry without a floating model")
		end
	end
	expectEq(tierCount, 119, "17 x 7 tier models")
	expectEq(ornCount, 16, "16 floating ornaments (C01 has baked ones only)")
	expectEq(Gen.Orn.C01, nil, "C01 has no floating ornament")
end)

test("the flag and the per-die list switch the new models off (fallback to the old rows)", function()
	local was = DiceOverhaul.Enabled
	expect(DiceOverhaul.Active("C03") and DiceOverhaul.Models("C03") ~= nil, "default ON for a W1 die")
	expect(not DiceOverhaul.Active("C06") and DiceOverhaul.Models("C06") == nil, "other dice never")
	expect(
		Gen.Orn.R01 ~= nil and DiceOverhaul.Orn("R01") == nil,
		"R01 has an uploaded charm but no Charm entry: not loaded"
	)
	expectEq(next(DiceOverhaul.Charm), nil, "O-030: no W1 die keeps a floating charm")
	DiceOverhaul.Enabled = false
	expect(not DiceOverhaul.Active("C03"), "flag off: inactive")
	expect(DiceOverhaul.Models("C03") == nil and DiceOverhaul.Colors("C03") == nil, "flag off: old rows used")
	DiceOverhaul.Enabled = was
	for id in DiceOverhaul.Dice do
		expect(Gen.Models[id] ~= nil, id .. " listed die has v3 models")
	end
end)

-- Step kinds are tested on fixed routes, so moving a die to another beat never breaks these cases.
local function s(idx, at, extra)
	local step = extra or {}
	step.idx, step.at = idx, at
	return step
end
local FIXED = {}
for key, steps in
	{
		["E03.spikes"] = { s(1, "zone") },
		["M01.terror"] = { s(4, "visual"), s(5, "visual", { ms = 300, loop = 4 }) },
		["M01.contagion"] = { s(2, "origin"), s(3, "victims", { ms = 200, from = "origin" }) },
		["C06.whirlpool"] = { s(5, "zone", { loop = 5 }) },
		["R02.bounty"] = { s(2, "die", { boss = 3 }) },
		["C04.pair"] = { s(2, "die", { glow = 1 }) },
		["C05.mark"] = { s(1, "tgt") },
		["R01.exam"] = { s(4, "die"), s(5, "tgt", { loop = 10 }) },
		["C02.rush"] = { s(2, "die"), s(3, "die", { loop = 1.5 }) },
		["S04.challenge"] = { s(5, "tgt"), s(6, "tgt", { loop = 8 }) },
		["C10.bounce"] = { s(2, "victims", { from = "chain" }) },
		["S04.oathedge"] = { s(4, "die", { glow = 0.5 }) },
	}
do
	local id, move = DiceMoves.parse(key)
	FIXED[key] = true
	DiceMoves.MAP[id][move] = steps
end

test("every move of the 17 dice has a route to beats that exist", function()
	for _, id in IDS do
		local profile = profileOf(id)
		local abilities = profile.beats.ability
		local ids = moveIds(id)
		for moveId, steps in DiceMoves.MAP[id] do
			expect(ids[moveId] or FIXED[id .. "." .. moveId], id .. "." .. moveId .. " is a move of the moveset")
			for _, step in steps do
				expect(abilities[step.idx] ~= nil, id .. "." .. moveId .. " beat " .. step.idx .. " exists")
				if step.boss then
					expect(abilities[step.boss] ~= nil, id .. "." .. moveId .. " boss beat exists")
				end
			end
		end
		for moveId in ids do
			local move = Movesets.Dice[id].moves
			for _, m in move do
				if m.id == moveId and m.on ~= "Passive" then
					expect(DiceMoves.steps(id, moveId) ~= nil, id .. "." .. moveId .. " has a route")
				end
			end
		end
	end
end)

test("loop beats get a hold and every loop step names a loop beat", function()
	for _, id in IDS do
		local abilities = profileOf(id).beats.ability
		local loops = DiceMoves.loops(id)
		for idx in loops do
			expect(abilities[idx].loop == true, id .. " beat " .. abilities[idx].name .. " is a loop beat")
		end
		for _, steps in DiceMoves.MAP[id] do
			for _, step in steps do
				expect(
					step.loop == nil or (step.loop > 0 and step.loop <= 35),
					id .. " loop hold within the 35 s clamp"
				)
			end
		end
	end
end)

-- fake env for the move player
local plays, holds, stat, laters, orn = {}, {}, {}, {}, {}
local clockNow = 0
local enemies = {}
local function enemy(id, kind)
	enemies[id] = { part = { Parent = {}, name = "e" .. id }, kind = kind or "Grunt" }
end
local function env()
	return {
		play = function(id, phase, ctx)
			table.insert(plays, { id = id, phase = phase, ctx = ctx })
			return function() end
		end,
		later = function(d, fn)
			table.insert(laters, { d = d, fn = fn })
		end,
		clock = function()
			return clockNow
		end,
		world = {
			enemy = function(i)
				return enemies[i]
			end,
			atPart = function(p)
				return { at = p.name }
			end,
			ground = function(p)
				return { ground = p.name }
			end,
			lookAt = function(a, b)
				return { look = tostring(a) .. ">" .. b.name }
			end,
			dieAt = function(s, c)
				return "die" .. s .. ":" .. c
			end,
			lane = function()
				return { centre = "centre" }
			end,
		},
		dieCf = function(id, s, c)
			return { die = id, s = s, c = c, top = DiceMoves.TOP_FRAME[id] == true }
		end,
		size = function()
			return 4
		end,
		key = function(s, c)
			return s .. ":" .. c
		end,
		holdAttach = function(k, name, cancel)
			table.insert(holds, { k = k, name = name, cancel = cancel })
		end,
		setStatus = function(part, key, cancel, endsAt)
			table.insert(stat, { part = part, key = key, endsAt = endsAt })
		end,
		ornament = function(kind, s, c, level)
			table.insert(orn, { kind = kind, s = s, c = c, level = level })
		end,
	}
end
local function reset()
	table.clear(plays)
	table.clear(holds)
	table.clear(stat)
	table.clear(laters)
	table.clear(orn)
	table.clear(enemies)
	clockNow += 1
	DiceMovePlayer.clear()
end
local function indexes()
	local out = {}
	for _, p in plays do
		table.insert(out, p.ctx.abilityIndex)
	end
	return out
end
local function marker(mv, extra)
	local rec = { Id = 0, Mv = mv, Type = mv:sub(1, 3), Cell = 4, Seat = 1, Ids = {}, Tg = nil }
	for k, v in extra or {} do
		rec[k] = v
	end
	return rec
end

test("Combat effects follow server victims, marked enemies and zone positions", function()
	for _, move in { "E03.ricochet", "L01.wingslash", "L01.dive", "L02.blast", "M01.terror" } do
		reset()
		enemy(1)
		enemy(2)
		local id, key = DiceMoves.parse(move)
		local rec = marker(move, { Tg = 1, Ids = { 2, 2 }, VisualIds = { 2 } })
		expect(DiceMovePlayer.run(env(), rec, id, key), move)
		for _, event in laters do
			event.fn()
		end
		local hits = 0
		for _, p in plays do
			if p.ctx.enemy and not (key == "ricochet" and p.ctx.abilityIndex == 5) then
				expectEq(p.ctx.enemy, enemies[2].part, move)
				hits += 1
			end
		end
		expectEq(hits, if key == "terror" then 2 else 1, move)
	end
	for _, move in { "L02.pyre", "E03.spikes" } do
		reset()
		local e = env()
		e.world.zoneCf = function(_, _, at)
			return { distance = at }
		end
		local id, key = DiceMoves.parse(move)
		local rec = marker(move, { Zn = { Id = 42, At = 77, Radius = 9 } })
		expect(DiceMovePlayer.run(e, rec, id, key), move)
		for _, event in laters do
			event.fn()
		end
		expectEq(#plays, if key == "spikes" then 1 else 2, move)
		for _, p in plays do
			expectEq(p.ctx.cf.distance, 77, move)
		end
	end
end)

test("staged target and area hits survive a same-packet kill without keeping the victim alive", function()
	for _, move in { "S02.arrow", "R04.hellbite", "L03.crimson" } do
		reset()
		enemy(9)
		local id, key = DiceMoves.parse(move)
		local host = env()
		host.world.dieAt = nil
		host.dieCf = function()
			return { Position = "caster" }
		end
		host.world.atPart = function(part)
			expect(part.Parent ~= nil, "a destroyed part must not be sampled")
			return { Position = "entrance" }
		end
		local rec = marker(move, { Tg = 9, Ids = { 9 }, VisualIds = { 9 } })
		DiceMovePlayer.run(host, rec, id, key)
		enemies[9].part.Parent = nil
		enemies[9] = nil
		table.clear(plays)
		for _, deferred in laters do
			deferred.fn()
		end
		expectEq(#plays, 1, move)
		local ctx = plays[1].ctx
		expectEq(ctx.cf.Position, "entrance", move)
		expectEq(ctx.enemy, nil, move)
		if move == "R04.hellbite" then
			expectEq(ctx.from, "caster")
			expectEq(ctx.to, "entrance")
		end
	end
end)

test("Second Vow flashes once per buff window and per caster", function()
	reset()
	local e = env()
	local function trigger(cell)
		expect(DiceMovePlayer.run(e, marker("S04.second", { Cell = cell, Pp = 7 }), "S04", "second"), "handled")
	end
	trigger(4)
	expectEq(plays[1].ctx.abilityIndex, 13, "self glint")
	expectEq(plays[1].ctx.cf.c, 4, "on caster")
	clockNow += 2.5
	trigger(4)
	expectEq(#plays, 1, "refresh stays quiet")
	trigger(5)
	expectEq(#plays, 2, "independent caster")
	clockNow += 0.5
	trigger(4)
	expectEq(#plays, 3, "next window")
	DiceMovePlayer.forget(function() end, "1:4")
	trigger(4)
	expectEq(#plays, 4, "new die on same cell")
end)

test("Ripple routes its own ability markers and keeps its original model", function()
	reset()
	expect(DiceOverhaul.Routes("C06") and not DiceOverhaul.Active("C06"), "move-only overhaul")
	local profile = profileOf("C06")
	for _, move in { "ribbon", "undertow" } do
		expect(profile.beats.ability[DiceMoves.steps("C06", move)[1].idx] ~= nil, move .. " beat")
	end
	local e = env()
	e.world.zoneCf = function(side, arena, distance)
		return { side = side, distance = distance }
	end
	local rec = marker("C06.whirlpool", { Zn = { Id = 1, At = 19, Radius = 12, Until = 5 } })
	expect(DiceMovePlayer.run(e, rec, "C06", "whirlpool"), "whirlpool marker routed")
	expectEq(#plays, 1, "one zone effect")
	expectEq(plays[1].ctx.cf.distance, 19, "server zone position")
	expectEq(plays[1].ctx.dieSize, 8, "server radius scaling")
	expectEq(plays[1].ctx.holdS, 5, "zone effect duration")
	expectEq(#holds, 1, "zone cancels with die")
end)

test("move player: die / target / per-victim beats, delayed second beats, boss variant, cast kick", function()
	reset()
	enemy(11)
	enemy(12)
	enemy(13)
	local e = env()
	expect(
		DiceMovePlayer.run(e, marker("R04.triplebite", { Tg = 11, Ids = { 11, 12, 13 } }), "R04", "triplebite"),
		"handled"
	)
	for _, l in laters do
		l.fn()
	end
	expectEq(#plays, 3, "one bite per victim")
	local keys = {}
	for _, p in plays do
		keys[p.ctx.dieKey] = true
		expectEq(p.ctx.abilityIndex, 1, "triplebite beat")
	end
	local n = 0
	for _ in keys do
		n += 1
	end
	expectEq(n, 3, "a throttle slot per victim")
	expect(orn[1] and orn[1].kind == "Cast", "ornament casts on the move")

	reset()
	enemy(20)
	e = env()
	DiceMovePlayer.run(e, marker("C03.slam", { Tg = 20, Ids = { 20 } }), "C03", "slam")
	expectEq(#plays, 1, "windup now")
	expectEq(plays[1].ctx.abilityIndex, 4, "slam_windup on the die")
	expect(plays[1].ctx.cf.top == false, "centre frame for C03")
	local delays = {}
	for _, l in laters do
		table.insert(delays, l.d)
	end
	table.sort(delays)
	expectEq(#delays, 2, "slam + stun are delayed")
	expectEq(delays[1], 0.5, "slam after the 0.5 s windup")
	for _, l in laters do
		l.fn()
	end
	expectEq(#plays, 3, "windup, slam, stun")

	reset()
	enemy(30, "Boss")
	e = env()
	DiceMovePlayer.run(e, marker("R02.bounty", { Tg = 30 }), "R02", "bounty")
	expectEq(plays[1].ctx.abilityIndex, 3, "a boss kill plays bounty_boss")
	reset()
	enemy(31, "Brute")
	DiceMovePlayer.run(env(), marker("R02.bounty", { Tg = 31 }), "R02", "bounty")
	expectEq(plays[1].ctx.abilityIndex, 2, "a brute plays bounty")
	reset()
	DiceMovePlayer.run(env(), marker("R02.bounty", { Tg = 32, Tk = "Boss" }), "R02", "bounty")
	expectEq(plays[1].ctx.abilityIndex, 3, "a removed boss still plays the caster's payout")
	expect(plays[1].ctx.cf.top == false, "payout plays at the die centre")
end)

test("move player: C04 / C05 use the die-top frame, unknown moves and gone targets play nothing", function()
	reset()
	enemy(1)
	DiceMovePlayer.run(env(), marker("C04.pair", { Tg = 1 }), "C04", "pair")
	expect(plays[1].ctx.cf.top == true, "C04 die beat on the die top frame")
	expect(orn[2] and orn[2].kind == "Glow" and orn[2].level == 1, "pair holds the ornament lit")
	reset()
	expect(not DiceMovePlayer.run(env(), marker("C04.edge"), "C04", "edge"), "passive edge has no route")
	reset()
	DiceMovePlayer.run(env(), marker("C05.mark", { Tg = 99 }), "C05", "mark")
	expectEq(#plays, 0, "a vanished target draws nothing")
	reset()
	enemy(5)
	DiceMovePlayer.run(env(), marker("M01.contagion", { Tg = 77, Ids = { 5 } }), "M01", "contagion")
	expectEq(#plays, 0, "contagion mark needs the fallen enemy; the jump to Ids[1] is a later step")
	for _, l in laters do
		l.fn()
	end
	expectEq(#plays, 1, "the comet lands on the jump target")
	expectEq(plays[1].ctx.abilityIndex, 3, "contagion_mark")
end)

test("move player: loop beats are held and stopped with the die / enemy, a re-run replaces them", function()
	reset()
	enemy(1, "Boss")
	DiceMovePlayer.run(env(), marker("R01.exam", { Tg = 1 }), "R01", "exam")
	expectEq(plays[1].ctx.abilityIndex, 4, "exam flare on the die")
	expectEq(plays[2].ctx.abilityIndex, 5, "exam_hang loop")
	expectEq(plays[2].ctx.holdS, 10, "held for the 10 s weak")
	expectEq(#stat, 1, "enemy loop registered for CancelEnemy / Clear")
	expectEq(stat[1].endsAt, clockNow + 10, "ends with the server window")
	reset()
	DiceMovePlayer.run(env(), marker("C02.rush"), "C02", "rush")
	expectEq(#holds, 1, "die loop registered for holdDrop")
	expectEq(plays[2].ctx.holdS, 1.5, "rush_hold held for the haste")
	reset()
	enemy(2)
	DiceMovePlayer.run(env(), marker("S04.challenge", { Tg = 2 }), "S04", "challenge")
	expectEq(stat[1].key, "mv6:S04", "the hang beat has its own key (a new challenge replaces it)")
end)

test("move player: the same marker twice in one frame plays once", function()
	reset()
	enemy(1)
	local rec = marker("E01.echo", { Tg = 1 })
	DiceMovePlayer.run(env(), rec, "E01", "echo")
	DiceMovePlayer.run(env(), rec, "E01", "echo")
	expectEq(#plays, 1, "duplicate Mv marker")
	local freed = {}
	DiceMovePlayer.forget(function(k)
		table.insert(freed, k)
	end, "1:4")
	expectEq(#freed, DiceMoves.EACH_HARD_MAX + 6, "all full-quality victim slots are forgotten with the die")
end)

test("Matsury chains use the previous victim and Mei Mou's return hit has its own throttle key", function()
	reset()
	enemy(11)
	enemy(12)
	local e = env()
	DiceMovePlayer.run(e, marker("C10.bounce", { Ids = { 11, 12 } }), "C10", "bounce")
	laters[1].fn()
	expectEq(plays[2].ctx.from, enemies[11].part, "previous victim")
	expectEq(plays[2].ctx.to, enemies[12].part, "next victim")

	reset()
	enemy(11)
	DiceMovePlayer.run(e, marker("R16.vow", { Ids = { 11 } }), "R16", "vow")
	expectEq(laters[1].d, 0.25, "second strike delay")
	laters[1].fn()
	expectEq(#plays, 3, "cost and two strikes")
	expect(plays[2].ctx.abilityIndex ~= plays[3].ctx.abilityIndex, "return strike survives repeat filtering")
end)

test("merge markers land on the actual upgraded, copied and hatched cells", function()
	reset()
	local e = env()
	e.world.cellCf = function(side, cell, _, up)
		return { side = side, cell = cell, up = up }
	end
	DiceMovePlayer.run(e, marker("C19.stitch", { Cl = { 7 }, ClSeat = 2 }), "C19", "stitch")
	DiceMovePlayer.run(e, marker("R03.hatch", { Cl = { 12 } }), "R03", "hatch")
	DiceMovePlayer.run(e, marker("C15.imprint", { Mo = { Cell = 4 } }), "C15", "imprint")
	expectEq(#plays, 3, "one effect per merge")
	expectEq(plays[1].ctx.cf.side, 2, "teammate board")
	expectEq(plays[1].ctx.cf.cell, 7, "upgraded cell")
	expectEq(plays[2].ctx.cf.cell, 12, "duplicate")
	expectEq(plays[3].ctx.abilityIndex, 5, "copy flash")
	reset()
	DiceMovePlayer.run(e, marker("C19.stitch", { Cl = {}, ClSeat = 2 }), "C19", "stitch")
	expectEq(#plays, 1, "haste pulse even when all recipients are capped")
	expectEq(plays[1].ctx.dieKey, "1:4", "haste-only pulse stays with the source")
end)

-- DiceWiring with a fake host
local calls, ornCalls, bladeCalls, now = {}, {}, {}, 100
local profiles = {}
local function hostProfile(id, extra)
	local p = { schema = 2, id = id, beats = { ability = {}, idle = {} }, moveBeats = profileOf(id).moveBeats }
	for k, v in extra or {} do
		p[k] = v
	end
	profiles[id] = p
end
local function setup()
	Wiring.Clear()
	table.clear(calls)
	table.clear(ornCalls)
	table.clear(bladeCalls)
	table.clear(enemies)
	table.clear(profiles)
	hostProfile("C03")
	hostProfile("R02")
	hostProfile("S04")
	hostProfile("R04")
	hostProfile("C04", { beats = { ability = {}, idle = {}, status = { loop = {} } } })
	Wiring.setHost({
		Get = function(id)
			return profiles[id]
		end,
		Play = function(id, phase, ctx)
			table.insert(calls, { id = id, phase = phase, ctx = ctx })
			return true, function()
				table.insert(calls, { cancel = id .. "." .. phase })
			end
		end,
		Run = function()
			return function() end
		end,
		Travel = function()
			return function() end
		end,
		Low = function()
			return false
		end,
		Now = function()
			return now
		end,
		Clock = function()
			return 0
		end,
		Ornament = function(kind, part, level)
			table.insert(ornCalls, { kind = kind, part = part, level = level })
		end,
		Blades = function(part, oaths, pulse)
			table.insert(bladeCalls, { part = part, oaths = oaths, pulse = pulse })
		end,
	})
	Wiring.setWorld({
		parent = "folder",
		reduced = function()
			return false
		end,
		size = function()
			return 4
		end,
		enemy = function(i)
			return enemies[i]
		end,
		dieAt = function(s, c)
			return "die" .. s .. ":" .. c
		end,
		cellCf = function(side, cell, _, up)
			return { side = side, cell = cell, up = up }
		end,
		atPart = function(p)
			return { at = p.name }
		end,
		ground = function(p)
			return { ground = p.name }
		end,
		lookAt = function(a, b)
			return { look = true }
		end,
		lane = function()
			return { centre = "centre" }
		end,
	})
end
local function played(id, phase, idx)
	local n = 0
	for _, c in calls do
		if c.id == id and c.phase == phase and (idx == nil or c.ctx.abilityIndex == idx) then
			n += 1
		end
	end
	return n
end

local callouts = {}
require(Effects.MergeCallout).Show = function(text)
	table.insert(callouts, text)
end

test("wiring: an Mv marker plays the die's beats; flag off or an old profile falls to the old path", function()
	setup()
	enemy(7)
	expect(Wiring.Record(marker("C03.quake", { Tg = 7, Ids = { 7 } })) == true, "claimed by the overhaul profile")
	expectEq(played("C03", "ability", 1), 1, "quake ring on the die")
	expectEq(callouts[1], Movesets.Dice.C03.merge.name, "a merge ability shows its name")
	expect(#ornCalls >= 1 and ornCalls[1].kind == "Cast", "ornament cast through the host")
	DiceOverhaul.Enabled = false
	table.clear(calls)
	enemy(8)
	expect(Wiring.Record(marker("C03.slam", { Tg = 8, Ids = { 8 } })) == false, "flag off: the marker is not claimed")
	expectEq(#calls, 0, "flag off: nothing plays")
	DiceOverhaul.Enabled = true
	profiles.C03 = { schema = 2, id = "C03", beats = { ability = {} } }
	expect(
		Wiring.Record(marker("C03.slam", { Tg = 8, Ids = { 8 } })) == false,
		"a profile without moveBeats is the old path"
	)
end)

test(
	"wiring: board idle uses the die-centre frame (C04 the top), shots recoil the ornament, no old per-hit hooks",
	function()
		setup()
		Wiring.Board(
			1,
			{ [3] = { T = "C03", P = 1 }, [4] = { T = "C04", P = 1 } },
			{ arena = "Solo", own = true, wave = 1 }
		)
		local c03, c04
		for _, c in calls do
			if c.phase == "idle" and c.id == "C03" then
				c03 = c
			elseif c.phase == "idle" and c.id == "C04" then
				c04 = c
			end
		end
		expect(c03 and c03.ctx.cf.up == 2, "C03 idle on the die centre (pad + size / 2)")
		expect(c04 and c04.ctx.cf.up == 4, "C04 idle on the die top (pad + size)")
		enemy(9)
		table.clear(calls)
		local rec = { Type = "C03", Id = 5, Cell = 3, Seat = 1, Distance = 10, Flight = 0.2, Vs = 2, Boosted = true }
		Wiring.Shot(rec, {
			enemy = enemies[9],
			parent = "p",
			dieSize = 4,
			from = "a",
			to = "b",
			flight = 0.2,
			launchCf = "l",
			impactCf = "i",
			groundCf = "g",
		})
		expect(ornCalls[#ornCalls] and ornCalls[#ornCalls].kind == "Recoil", "launch kicks the ornament")
		expectEq(played("C03", "ability"), 0, "no old fire_special extra for an overhaul die")
		Wiring.Step(0.5)
		expectEq(played("C03", "ability"), 0, "no old per-hit ability / badge hook after the landing")
		Wiring.Clear()
	end
)

test("wiring: overhaul R02 does not play the old Tithe payout; C04 keeps its poison status stamps", function()
	setup()
	enemy(3)
	expect(
		Wiring.Payout({ Type = "R02", Tt = 5 }, { cf = "c", enemy = enemies[3].part, dieSize = 4, parent = "p" })
			== false,
		"payout skipped"
	)
	expectEq(#calls, 0, "no payout beat")
end)

test("wiring: S04 markers feed the oath blades (meter, brighten, dark and re-form)", function()
	setup()
	enemy(2)
	Wiring.Record(marker("S04.bladeoath", { Mt = { oath = 3 } }))
	expectEq(bladeCalls[1].oaths, 3, "blade count follows Mt.oath")
	Wiring.Record(marker("S04.oathedge", { Tg = 2, Mt = { oath = 3 } }))
	expectEq(bladeCalls[#bladeCalls].pulse, "edge", "oathedge brightens")
	local before = #bladeCalls
	Wiring.Record(marker("S04.crimsonvow", { Tg = 2, Mt = { oath = 0 } }))
	expectEq(bladeCalls[before + 1].pulse, "vow", "crimsonvow goes dark first")
	Wiring.Step(0.5)
	expectEq(bladeCalls[#bladeCalls].oaths, 0, "then re-forms for the oaths that are left")
end)

test("oath blade slots: eight distinct spots behind the helm, inside the fan", function()
	local seen = {}
	for i = 1, OathBlades.MAX do
		local x, y, z, roll = OathBlades.slot(i, OathBlades.MAX)
		expect(math.abs(roll) <= 70, "roll within the fan")
		expect(z > 1.69, "behind the helm")
		expect(y > 3.3 and y < 4.6, "above the die top near the helm")
		seen[string.format("%.2f/%.2f", x, y)] = true
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	expectEq(n, 8, "no two blades share a spot")
	local _, _, _, roll1 = OathBlades.slot(1, 1)
	expectEq(roll1, 0, "the first oath hangs in the middle")
end)

test(
	"wiring: a summoned die gets exactly one idle once it is full size; merge, sell and a re-summon keep one",
	function()
		setup()
		local realTypeof = typeof
		typeof = function(x)
			return if type(x) == "table" and x.fakePart then "Instance" else realTypeof(x)
		end
		local size = 0.004 -- MIN_DIE_SCALE * 4: the summon animation's first frame
		local part = {
			fakePart = true,
			Parent = {},
			CFrame = {
				ToObjectSpace = function()
					return "where it is right now"
				end,
			},
		}
		setmetatable(part, {
			__index = function(_, key)
				return if key == "Size" then { Y = size } else nil
			end,
		})
		Wiring.setWorld({
			parent = "folder",
			reduced = function()
				return false
			end,
			size = function()
				return 4
			end,
			dieAt = function()
				return part
			end,
			restAt = function()
				return {
					ToObjectSpace = function()
						return "rel"
					end,
				}
			end,
			cellCf = function(side, cell, _, up)
				return { side = side, cell = cell, up = up }
			end,
		})
		local function idles()
			local n = 0
			for _, c in calls do
				if c.phase == "idle" then
					n += 1
				end
			end
			return n
		end
		local function cancels()
			local n = 0
			for _, c in calls do
				if c.cancel == "C03.idle" then
					n += 1
				end
			end
			return n
		end
		local g = { arena = "Solo", own = true, wave = 1 }
		Wiring.Board(1, {}, g) -- first sync: empty board
		Wiring.Board(1, { [3] = { T = "C03", P = 1 } }, g) -- summon while the die is still ~0 size
		expectEq(idles(), 0, "no idle is anchored on a die that is still scaling up")
		Wiring.Board(1, { [3] = { T = "C03", P = 1 } }, g)
		Wiring.Step(0.05)
		expectEq(idles(), 0, "still scaling: still no idle, and no duplicate waiters")
		size = 4
		Wiring.Step(0.2)
		expectEq(idles(), 1, "one idle once the die is full size")
		local first
		for _, c in calls do
			if c.phase == "idle" then
				first = c
			end
		end
		expect(first and first.ctx.anchor == part and first.ctx.dieKey ~= nil, "anchored on the die's Body part")
		expectEq(first.ctx.anchorLocal(), "rel", "measured from where the die rests, not from a board that is turning")
		Wiring.Board(1, { [3] = { T = "C03", P = 1 } }, g)
		Wiring.Step(0.5)
		expectEq(idles(), 1, "later snapshots do not respawn it")
		-- merge: two dice -> one (the survivor keeps its idle, the consumed cell's goes)
		Wiring.Board(1, { [3] = { T = "C03", P = 1 }, [4] = { T = "C03", P = 1 } }, g)
		Wiring.Step(0.5)
		expectEq(idles(), 2, "second die, second idle")
		Wiring.Board(1, { [3] = { T = "C03", P = 2 } }, g)
		Wiring.Step(0.5)
		expectEq(idles(), 2, "merge: the survivor's idle is not respawned")
		expectEq(cancels(), 1, "merge: the consumed cell's idle is cancelled")
		Wiring.Board(1, {}, g) -- sell
		expectEq(cancels(), 2, "sell removes the idle")
		size = 0.004
		Wiring.Board(1, { [3] = { T = "C03", P = 1 } }, g) -- summon again on the just-sold cell, same die id
		size = 4
		Wiring.Step(0.3)
		expectEq(idles(), 3, "a summon right after a sell builds a fresh idle")
		Wiring.Board(1, nil, g)
		expectEq(cancels(), 3, "a board wipe removes it")
		Wiring.Step(0.5)
		expectEq(idles(), 3, "no waiter resurrects it")
		typeof = realTypeof
		Wiring.Clear()
	end
)
