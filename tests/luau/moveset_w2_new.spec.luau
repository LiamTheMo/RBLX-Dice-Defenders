-- World 2 movesets C08 Feral, C09 Corvid, C10 Ribbonlash, R07 Taiko, R08 Bamboo, E05 Penance, E06 Scargale, L03 Lunaris, M02 Solstice, the
-- L04 Dream Rail train / doze patch and the E07 rescue fix (docs/DICE_MOVESETS_W2_NEW.md): every entry validates, rows show their
-- numbers inside the word limits with original wording, each ability fires at its pip on a small deterministic Match.Step scenario with the
-- documented numbers, bosses get the reduced effect, and edge cases (empty lane, boss only) do not crash.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local More = require(Server.Rules.MovesetFx)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local Balance = require(Server.Config.Balance)
local Formulas = require(Server.Rules.Formulas)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local Layout = require(Shared.Layout)

local IDS = { "C08", "C09", "C10", "R07", "R08", "E05", "E06", "L03", "M02" }
local DT = 0.1
local STILL = 0.001
local HUGE = 1e12

local function newState(coop: boolean?, deck: { string }?)
	local state = Match.New(1, Random.new(11), 0, deck or Dice.Deck, if coop then deck or Dice.Deck else nil)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, quiet, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	if quiet then
		seat.board[cell].cd = math.huge -- the die's own shots stay quiet
	end
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist, seat)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = seat or 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

-- A dead enemy that is NOT in the lane list (so the match loop never sees it): the trigger of a hand-fired KillA / Leak.
local function corpse(state, kind: string, dist: number)
	local enemy = { id = state.nextEnemyId, kind = kind, hp = 0, maxHp = 1, speed = STILL, dist = dist, seat = 1 }
	state.nextEnemyId += 1
	return enemy
end

local function runFor(state, seconds: number)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

-- Steps until `die.hits` reaches n (at most 40 s), so an Nth / Atk move has just fired when it returns.
local function untilHits(state, die, n: number)
	local t, guard = state.lastNow, 0
	while (die.hits or 0) < n and guard < 400 do
		t += DT
		guard += 1
		Match.Step(state, t)
	end
end

local function fired(state, id: string): { [string]: number }
	local out = {}
	for _, rec in state.out.F do
		if rec.Mv and rec.Type == id then
			local name = rec.Mv:sub(#id + 2)
			out[name] = (out[name] or 0) + 1
		end
	end
	return out
end

local function lastRecord(state, mv: string)
	local found
	for _, rec in state.out.F do
		if rec.Mv == mv then
			found = rec
		end
	end
	return found
end

local function lost(enemy): number
	return enemy.maxHp - enemy.hp
end

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

local function boardCount(state, index: number?): number
	local n = 0
	for cell = 1, Balance.BoardCells do
		if Match.Seat(state, index or 1).board[cell] then
			n += 1
		end
	end
	return n
end

-- One die alone (own shots on unless `quiet`), at a pip and evolution; the caller adds the enemies.
local function solo(id: string, pip: number, evo: number?, quiet: boolean?)
	local state = newState()
	Match.SetEvo(state, 1, { [id] = evo or 0 })
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, id, pip, quiet)
	if not quiet then
		die.cd = 0
	end
	return state, die
end

local function laneLen(): number
	return Layout.PathLength
end

local function dotsOf(enemy, word: string, flag: string?): number
	local n = 0
	for key, d in enemy.dots or {} do
		if key:find(word, 1, true) and (flag == nil or d[flag]) then
			n += 1
		end
	end
	return n
end

local function stat(state, key: string)
	return (Match.Seat(state, 1).mvStats or {})[key] or { n = 0, dmg = 0 }
end

-- Data and text ---------------------------------------------------------------------------------------------------------------------

test(
	"the nine entries validate (and so does every other entry), with rows at pip 3, 5 and 7 and one Tap at most",
	function()
		expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
		for _, id in IDS do
			local def = Data.Dice[id]
			expect(def ~= nil, id .. " has an entry")
			local pips, taps = {}, 0
			for _, move in def.moves do
				pips[move.pip] = true
				taps += if move.on == "Tap" then 1 else 0
			end
			expect(pips[3] and pips[5] and pips[7], id .. " has rows at pip 3, 5 and 7")
			expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone scale")
			expect(taps <= 1, id .. " has at most one Tap")
		end
	end
)

test("pip rows come from the data: numbers, word limits, original wording (shards, no franchise words)", function()
	local EVO = { L03 = 1, M02 = 2, L04 = 1 }
	local BANNED = {
		"tablet",
		"breathing",
		"demon",
		"hashira",
		"nichirin",
		"slayer",
		"inosuke",
		"nezuko",
		"mitsuri",
		"tengen",
		"gyomei",
		"kokushibo",
		"tanjiro",
		"sound style",
		"moon style",
	}
	for _, id in { "C08", "C09", "C10", "R07", "R08", "E05", "E06", "L03", "L04", "M02" } do
		local e = PipAbilities.Dice[id]
		expect(e.legacy == nil, id .. " is not a legacy row")
		expectEq(e.base, Dice.Types[id].description, id .. " base is the Dice description")
		expect(id == "L04" or digits(e.base), id .. " base shows a number")
		local keys = { "pip3", "pip5", "pip7" }
		for stage = 1, EVO[id] or 0 do
			table.insert(keys, "evo" .. stage)
		end
		for _, key in keys do
			expectEq(e.Source[key], "data", id .. "." .. key .. " is generated from the data")
			expect(digits(e[key]) and PipText.words(e[key]) <= 30, id .. "." .. key .. ": " .. e[key])
			expect(not e[key]:find("%.%."), id .. "." .. key .. " has a doubled full stop")
			for _, word in BANNED do
				expect(not string.find(string.lower(e[key]), word, 1, true), id .. "." .. key .. " says " .. word)
			end
		end
		expectEq(e.evo1 ~= nil, EVO[id] ~= nil and EVO[id] >= 1, id .. " evo1 row")
		expectEq(e.evo2 ~= nil, EVO[id] == 2, id .. " evo2 row")
		expect(e.pip7:find("^All earlier effects") ~= nil, id .. " pip7 opens with the capstone scale")
		for _, move in Data.Dice[id].moves do
			local line = PipText.line(move, Data.Tags)
			expect(PipText.words(line) <= 14, id .. "." .. move.id .. " is over 14 words: " .. line)
			expect(not line:find("?", 1, true), id .. "." .. move.id .. " has an unfilled placeholder: " .. line)
			expect(move.on == "Passive" or digits(line), id .. "." .. move.id .. " shows a number: " .. line)
			if move.txt then
				expect(
					not digits((move.txt:gsub("{[^}]*}", ""))),
					id .. "." .. move.id .. " writes a number in its txt"
				)
			end
		end
		for _, word in BANNED do
			expect(not string.find(string.lower(e.base), word, 1, true), id .. " base says " .. word)
		end
	end
end)

test("Config patches: the new cores (shots, cascade, slow) are as designed and the anchors hold", function()
	local T = Dice.Types
	expect(T.C08.base == 75 and T.C08.shots == 2 and T.C08.spread == true, "Feral: two spread slashes of 75")
	expect(T.C10.base == 110 and #T.C10.cascade == 2 and T.C10.cascade[2] == 0.4, "Ribbonlash: front plus 40% behind")
	expect(T.E05.base == 2800 and #T.E05.cascade == 2 and T.E05.cascade[2] == 0.3, "Penance: front plus 30% behind")
	expect(T.E06.base == 1000 and T.E06.shots == 3 and T.E06.spread == true, "Scargale: three spread blades of 1000")
	expect(T.R08.slow == 0.10 and T.R08.slowDuration == 1.5, "Bamboo: 10% slow for 1.5s")
	expect(T.C09.base == 150 and T.R07.base == 710 and T.L03.base == 16000 and T.M02.base == 30000, "other cores kept")
	expect(T.C08.base * T.C08.shots * T.C08.rate == 150, "Feral keeps the Common anchor")
	expect(T.E06.base * T.E06.shots * T.E06.rate == 3000, "Scargale about the Epic anchor")
end)

-- Engine fix --------------------------------------------------------------------------------------------------------------------------

test(
	"E07 rescue (latent bug): a Lane move's default recipient is the enemy that crossed; a boss is not pulled",
	function()
		local len = laneLen()
		local s = solo("E07", 3, 0, true)
		local grunt = addEnemy(s, "Grunt", HUGE, len * 0.86)
		runFor(s, 0.3)
		expectEq(fired(s, "E07").rescue, 1, "rescue fired at 85%")
		expect(grunt.dist < len * 0.7, "the enemy is pulled back 20% of the lane: " .. grunt.dist / len)
		runFor(s, 0.5)
		expectEq(fired(s, "E07").rescue, 1, "once per enemy: no loop")
		local b = solo("E07", 3, 0, true)
		local boss = addEnemy(b, "Boss", HUGE, len * 0.86)
		runFor(b, 0.3)
		expect(boss.dist >= len * 0.85, "a boss is never pulled (bossMul 0)")
		-- default recipients of event moves are unchanged
		local e = solo("E03", 5, 0, true)
		local target = addEnemy(e, "Boss", HUGE, 70)
		Match.Fire(e, "Spawn", 1, { enemy = target })
		expect(target.weak ~= nil, "a Spawn move still hits its enemy")
	end
)

-- C08 Feral ---------------------------------------------------------------------------------------------------------------------------

test(
	"C08: two spread slashes, scissor every 5th hit, ambush at 25% (6s cd), gore on crit, hide vs Runners, charge",
	function()
		local base = Dice.Types.C08.base
		local s0, d0 = solo("C08", 1)
		local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 70)
		untilHits(s0, d0, 1)
		expectEq(lost(a), base, "one slash each")
		expectEq(lost(b), base, "one slash each")
		-- scissor: the 5th shot (3rd attack) hits the toughest and the weakest for 80%
		local s1, d1 = solo("C08", 3)
		addEnemy(s1, "Grunt", HUGE * 2, 20)
		addEnemy(s1, "Grunt", HUGE, 16)
		addEnemy(s1, "Grunt", 5e11, 12)
		untilHits(s1, d1, 3)
		expectEq(fired(s1, "C08").scissor, 1, "scissor on the 5th hit")
		expectEq(stat(s1, "C08.scissor").dmg, 2 * math.floor(base * 0.8), "80% each")
		-- ambush: 200% on the enemy that reaches 25% of the lane; 6s cooldown between two
		local s2 = solo("C08", 3, 0, true)
		local first = addEnemy(s2, "Grunt", HUGE, laneLen() * 0.26)
		local second = addEnemy(s2, "Grunt", HUGE, laneLen() * 0.27)
		runFor(s2, 0.3)
		expectEq(lost(second), 2 * base, "the front crosser takes 200%")
		expectEq(lost(first), 0, "the cooldown holds the next one")
		runFor(s2, 6)
		expectEq(lost(first), 2 * base, "ambushed after the cooldown")
		-- gore: bleed on crit
		local s3, d3 = solo("C08", 5)
		s3.critChance = 100
		local victim = addEnemy(s3, "Grunt", HUGE, 20)
		untilHits(s3, d3, 1)
		expect(dotsOf(victim, "gore") == 1, "a crit bleeds")
		-- hide: +12% damage, +40% against Runners
		local seat = Match.Seat(s3, 1)
		expect(math.abs(select(1, Moveset.Bonus(seat, d3)) - 0.12) < 1e-9, "+12% damage")
		expect(
			math.abs(Moveset.Vs(seat, d3, "Runner") - 1.4) < 1e-9 and Moveset.Vs(seat, d3, "Grunt") == 1,
			"+40% vs Runner only"
		)
		-- charge: every 6th attack rushes the front for 250%, bleeds, knocks back (not bosses)
		local s4, d4 = solo("C08", 7)
		local front = addEnemy(s4, "Grunt", HUGE, 20)
		untilHits(s4, d4, 6)
		expectEq(fired(s4, "C08").charge, 1, "charge on the 6th attack")
		expect(math.abs(stat(s4, "C08.charge").dmg - base * 1.12 * 2.5) <= 2, "250% of the (hide-boosted) hit")
		expect(dotsOf(front, "charge") == 1 and front.dist < 20 - 1, "it bleeds and is knocked back")
		local s5, d5 = solo("C08", 7)
		local boss = addEnemy(s5, "Boss", HUGE, 20)
		untilHits(s5, d5, 6)
		expect(boss.dist >= 19.9 and dotsOf(boss, "charge") == 1, "a boss is bled, not knocked back")
	end
)

-- C09 Corvid ---------------------------------------------------------------------------------------------------------------------------

test("C09: mark every 6s, peck every 3rd hit, wave buff, boss warning, flock; capstone scales the buffs", function()
	local base = Dice.Types.C09.base
	local early = solo("C09", 5, 0, true)
	addEnemy(early, "Grunt", HUGE, 90)
	runFor(early, 6.2)
	expectEq(fired(early, "C09").mark, nil, "no mark below pip 7")
	local s = solo("C09", 7, 0, true)
	local weakE, strongE = addEnemy(s, "Grunt", 1e6, 90), addEnemy(s, "Grunt", HUGE, 60)
	runFor(s, 6.2)
	expectEq(fired(s, "C09").mark, 1, "mark at 6s")
	expect(strongE.weak ~= nil and math.abs(strongE.weak.mul - 1.18) < 1e-9, "the toughest takes +18%")
	expect(weakE.weak == nil, "only the toughest")
	local p, dp = solo("C09", 3)
	addEnemy(p, "Grunt", HUGE, 90)
	local frail = addEnemy(p, "Grunt", 5e11, 60)
	untilHits(p, dp, 3)
	expectEq(fired(p, "C09").peck, 1, "peck on the 3rd hit")
	expectEq(lost(frail), base, "the weakest enemy takes the peck for 100%")
	-- caw: wave start, all dice +10%, teammate +15% (Solo: the own board is the teammate row, the strongest wins)
	local w = solo("C09", 5, 0, true)
	local other = place(w, 9, "C01", 1, true)
	Match.Fire(w, "Wave", nil, nil)
	expect(other.emp == 0.15, "Solo: the strongest of +10% and +15% wins")
	local wc = newState(true)
	place(wc, 5, "C09", 5, true)
	local mine, mate = place(wc, 9, "C01", 1, true), place(wc, 3, "C01", 1, true, 2)
	Match.Fire(wc, "Wave", 1, nil)
	expect(mine.emp == 0.10 or mine.emp == 0.15, "Co-op: own dice at least +10%: " .. tostring(mine.emp))
	expect(mate.emp == 0.15, "Co-op: the teammate's dice +15%")
	-- warn: boss spawn, +20% attack speed on every die
	local bo = addEnemy(w, "Boss", HUGE, 60)
	Match.Fire(w, "Spawn", 1, { enemy = bo })
	expect(math.abs(Moveset.Speed(other, w.lastNow) - 0.2) < 1e-9, "every die +20% attack speed")
	local gr = addEnemy(w, "Grunt", HUGE, 60)
	other.boon, other.boonUntil = nil, nil
	Match.Fire(w, "Spawn", 1, { enemy = gr })
	expectEq(Moveset.Speed(other, w.lastNow), 0, "a Grunt spawn is not a warning")
	-- flock + capstone
	local f = solo("C09", 7, 0, true)
	local o2 = place(f, 9, "C01", 1, true)
	for i = 1, 3 do
		addEnemy(f, "Grunt", HUGE, 100 - i * 10)
	end
	expect(Match.TryCast(f, "C09", 1), "flock casts")
	expectEq(#lastRecord(f, "C09.flock").Ids, 4, "4 crows")
	expectEq(stat(f, "C09.flock").dmg, 4 * math.floor(base * 0.65 * 1.5), "65% each, x1.5 from the capstone")
	for _, e in f.enemies do
		expect(e.weak ~= nil and math.abs(e.weak.mul - (1 + 0.13 * 1.5)) < 1e-9, "every enemy +13% x1.5")
	end
	expect(math.abs(Moveset.Speed(o2, f.lastNow) - 0.13 * 1.5) < 1e-9, "dice +13% x1.5 attack speed")
	local f3 = solo("C09", 3, 0, true)
	addEnemy(f3, "Grunt", HUGE, 90)
	expect(Match.TryCast(f3, "C09", 1), "flock casts from pip 3")
	local c = solo("C09", 7, 0, true)
	local e = addEnemy(c, "Grunt", HUGE, 60)
	runFor(c, 6.2)
	expect(math.abs(e.weak.mul - 1.18) < 1e-9, "pip 7: the mark is x1.5 (+18%)")
	local oc = place(c, 9, "C01", 1, true)
	Match.Fire(c, "Wave", nil, nil)
	expect(math.abs(oc.emp - 0.225) < 1e-9, "pip 7: the wave buff is x1.5")
end)

-- C10 Ribbonlash -----------------------------------------------------------------------------------------------------------------------

test("C10: cascade core, sweep, bounce, carry the overkill, supple, heartstring and its once-a-match life", function()
	local base = Dice.Types.C10.base
	local s0, d0 = solo("C10", 1)
	local a, b, c = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80), addEnemy(s0, "Grunt", HUGE, 70)
	untilHits(s0, d0, 1)
	expectEq(lost(a), base, "front 100%")
	expectEq(lost(b), math.floor(base * 0.4), "the enemy behind 40%")
	expectEq(lost(c), 0, "and no one else")
	local s1, d1 = solo("C10", 3)
	for i = 1, 6 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s1, d1, 3)
	expectEq(fired(s1, "C10").sweep, 1, "sweep on the 3rd hit")
	expectEq(#lastRecord(s1, "C10.sweep").Ids, 4, "4 enemies behind")
	local s2, d2 = solo("C10", 3)
	s2.critChance = 100
	for i = 1, 5 do
		addEnemy(s2, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s2, d2, 1)
	expectEq(#lastRecord(s2, "C10.bounce").Ids, 3, "a crit bounces through 3 enemies")
	-- carry: the 3 enemies behind take half the overkill
	local s3, d3 = solo("C10", 5)
	addEnemy(s3, "Grunt", 10, 90)
	local behind = {}
	for i = 1, 4 do
		behind[i] = addEnemy(s3, "Grunt", HUGE, 90 - i * 10)
	end
	untilHits(s3, d3, 1)
	expect(fired(s3, "C10").carry == 1, "carry fired on the kill")
	expect(lost(behind[1]) > lost(behind[2]) and lost(behind[3]) >= 50, "enemies behind take half the overkill")
	expectEq(lost(behind[4]), 0, "only the 3 nearest")
	local sp = solo("C10", 5, 0, true)
	local dmg, spd = Moveset.Bonus(Match.Seat(sp, 1), Match.Seat(sp, 1).board[5])
	expect(math.abs(dmg - 0.1) < 1e-9 and math.abs(spd - 0.05) < 1e-9, "supple +10% / +5%")
	-- heartstring: lash all 150% and restore a life, once per match
	local h = solo("C10", 7, 0, true)
	local x, y = addEnemy(h, "Grunt", HUGE, 90), addEnemy(h, "Grunt", HUGE, 60)
	h.lives = Balance.StartLives - 2
	Match.Fire(h, "Leak", 1, { enemy = corpse(h, "Grunt", 100) })
	expectEq(h.lives, Balance.StartLives - 1, "one life restored")
	expectEq(lost(x), math.floor(base * 1.5), "150% on all")
	expectEq(lost(y), math.floor(base * 1.5), "150% on all")
	runFor(h, 61)
	Match.Fire(h, "Leak", 1, { enemy = corpse(h, "Grunt", 100) })
	expectEq(h.lives, Balance.StartLives - 1, "the life comes back once a match")
	expectEq(lost(x), 2 * math.floor(base * 1.5), "but the lash lands again")
	local full = solo("C10", 7, 0, true)
	addEnemy(full, "Grunt", HUGE, 90)
	Match.Fire(full, "Leak", 1, { enemy = corpse(full, "Grunt", 100) })
	expect(full.lives <= Balance.StartLives, "never above the starting lives")
	-- capstone scales the pip 3 rows: +100% targets
	local cp, dc = solo("C10", 7)
	for i = 1, 10 do
		addEnemy(cp, "Grunt", HUGE, 120 - i * 8)
	end
	untilHits(cp, dc, 3)
	expectEq(#lastRecord(cp, "C10.sweep").Ids, 8, "pip 7: 8 enemies behind")
end)

-- R07 Taiko -----------------------------------------------------------------------------------------------------------------------------

test("R07: drum splash, finale every 4th hit with a short stun, beat meter, encore, tempo, score", function()
	local base = Dice.Types.R07.base
	local s0, d0 = solo("R07", 1)
	local t0 = addEnemy(s0, "Grunt", HUGE, 90)
	local near = addEnemy(s0, "Grunt", HUGE, 86)
	local far = addEnemy(s0, "Grunt", HUGE, 60)
	untilHits(s0, d0, 1)
	expectEq(lost(t0), base, "100% on the target")
	expectEq(lost(near), math.floor(base * 0.35), "35% within 6 studs")
	expectEq(lost(far), 0, "none outside")
	-- finale
	local s1, d1 = solo("R07", 3)
	local f = addEnemy(s1, "Grunt", HUGE, 90)
	local n1 = addEnemy(s1, "Grunt", HUGE, 80)
	local boss = addEnemy(s1, "Boss", HUGE, 78)
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "R07").finale, 1, "finale on the 4th hit")
	expect(f.stunned == true and n1.stunned == true, "the blast stuns the target and its neighbours")
	expect(not boss.stunned and lost(boss) > 0, "a boss takes the blast and is never stunned")
	-- cadence: kills give beats (max 4)
	local s2, d2 = solo("R07", 3)
	addEnemy(s2, "Grunt", 1, 90)
	addEnemy(s2, "Grunt", HUGE, 60)
	untilHits(s2, d2, 1)
	expectEq(Match.Seat(s2, 1).meters.R07.beat, 1, "a kill is a beat")
	Match.Seat(s2, 1).meters.R07.beat = 4
	addEnemy(s2, "Grunt", 1, 95)
	untilHits(s2, d2, 2)
	expectEq(Match.Seat(s2, 1).meters.R07.beat, 4, "capped at 4")
	-- encore: the splash grows 10% per beat
	local function splash(beats: number)
		local s, d = solo("R07", 5)
		Match.Seat(s, 1).meters = { R07 = { beat = beats } }
		addEnemy(s, "Grunt", HUGE, 90)
		local ne = addEnemy(s, "Grunt", HUGE, 86)
		untilHits(s, d, 1)
		return lost(ne)
	end
	local s0b, s4b = splash(0), splash(4)
	expect(s4b > s0b, "more beats, more splash: " .. s0b .. " / " .. s4b)
	-- tempo: a merge quickens this row only
	local t = solo("R07", 5, 0, true)
	local mate = place(t, 4, "C01", 1, true)
	local away = place(t, 5 + Layout.COLS, "C01", 1, true)
	Match.Fire(t, "MergeA", 1, { cell = 9 })
	expect(math.abs(Moveset.Speed(mate, t.lastNow) - 0.2) < 1e-9, "the row +20% attack speed")
	expectEq(Moveset.Speed(away, t.lastNow), 0, "another row is not quickened")
	-- score: needs a full meter, three blasts and a stun on all; auto cast on a full meter
	local c = solo("R07", 7, 0, true)
	local g1, g2 = addEnemy(c, "Grunt", HUGE, 90), addEnemy(c, "Grunt", HUGE, 40)
	local bo = addEnemy(c, "Boss", HUGE, 60)
	Match.Seat(c, 1).meters = { R07 = { beat = 3 } }
	local ok, code = Match.TryCast(c, "R07", 1)
	expect(not ok and code == "NotReady", "3 beats is not enough")
	Match.Seat(c, 1).meters.R07.beat = 4
	expect(Match.TryCast(c, "R07", 1), "score casts")
	expectEq(lost(g1), 3 * (2 * base), "three blasts of 200%")
	expectEq(lost(bo), 3 * (2 * base), "the boss takes them too")
	expect(g1.stunned and g2.stunned and not bo.stunned, "everything but the boss is stunned")
	expectEq(Match.Seat(c, 1).meters.R07.beat, 0, "the meter is spent after the last blast")
	local au = newState(false, { "R07", "C01", "C02", "C03", "C04" })
	Match.Seat(au, 1).autoUlt = "On"
	place(au, 5, "R07", 7, true)
	addEnemy(au, "Grunt", HUGE, 90)
	Match.Seat(au, 1).meters = { R07 = { beat = 4 } }
	runFor(au, 0.3)
	expectEq(fired(au, "R07").score, 1, "auto cast on a full meter")
	-- capstone: radius x1.25 on the finale
	local w, dw = solo("R07", 7)
	addEnemy(w, "Grunt", HUGE, 90)
	local edge = addEnemy(w, "Grunt", HUGE, 90 - 14) -- inside 12 x 1.25 = 15, outside 12
	untilHits(w, dw, 4)
	expect(lost(edge) > 0 and edge.stunned == true, "the pip 7 finale reaches 15 studs")
end)

-- R08 Bamboo ----------------------------------------------------------------------------------------------------------------------------

test("R08: claw slow, bite root at 50% (not bosses, once, 5s cd), spark burn, bloodfire, nap, rage", function()
	local base = Dice.Types.R08.base
	local len = laneLen()
	local s0, d0 = solo("R08", 1)
	local t = addEnemy(s0, "Grunt", HUGE, 90)
	untilHits(s0, d0, 1)
	expect(t.slowMul ~= nil and math.abs(t.slowMul - 0.9) < 1e-9, "the claw slows 10%")
	local s1 = solo("R08", 3, 0, true)
	local a = addEnemy(s1, "Grunt", HUGE, len * 0.52)
	local b = addEnemy(s1, "Grunt", HUGE, len * 0.51)
	runFor(s1, 0.3)
	expectEq(lost(a), math.floor(base * 0.8), "80% bite")
	expect(a.frozen == true and a.rooted == true, "rooted")
	expectEq(lost(b), 0, "the cooldown holds the next crosser")
	local s1b = solo("R08", 3, 0, true)
	local boss = addEnemy(s1b, "Boss", HUGE, len * 0.52)
	runFor(s1b, 0.3)
	expect(
		lost(boss) == math.floor(base * 0.8) and not boss.frozen and boss.rooted == nil,
		"a boss is bitten, never rooted"
	)
	-- spark
	local s2low, d2low = solo("R08", 5)
	addEnemy(s2low, "Grunt", HUGE, 40)
	untilHits(s2low, d2low, 4)
	expectEq(fired(s2low, "R08").spark, nil, "no spark below pip 7")
	local s2, d2 = solo("R08", 7)
	local front = addEnemy(s2, "Grunt", HUGE, 40)
	local mate = addEnemy(s2, "Grunt", HUGE, 36)
	untilHits(s2, d2, 4)
	expectEq(fired(s2, "R08").spark, 1, "spark on the 4th hit")
	expect(dotsOf(front, "spark", "burn") == 1 and dotsOf(mate, "spark", "burn") == 1, "it burns everything it hits")
	-- bloodfire: a burning enemy dies (real kill) and bursts
	local s3, d3 = solo("R08", 5)
	local doomed = addEnemy(s3, "Grunt", 1, 40)
	doomed.dots = { x = { dps = 1, endsAt = s3.lastNow + 30, burn = true } }
	local nearby = addEnemy(s3, "Grunt", HUGE, 35)
	local faraway = addEnemy(s3, "Grunt", HUGE, 20)
	untilHits(s3, d3, 1)
	expectEq(fired(s3, "R08").bloodfire, 1, "a burning kill bursts")
	expect(lost(nearby) >= math.floor(base * 0.6) and lost(faraway) == 0, "60% within 8 studs")
	expect(dotsOf(nearby, "bloodfire", "burn") == 1, "the burst burns")
	local s4, d4 = solo("R08", 5)
	addEnemy(s4, "Grunt", 1, 40)
	local calm = addEnemy(s4, "Grunt", HUGE, 35)
	untilHits(s4, d4, 1)
	expectEq(fired(s4, "R08").bloodfire, nil, "a plain kill does not burst")
	expect(lost(calm) == 0, "and hurts no one")
	-- nap and calm
	local s5 = solo("R08", 5, 0, true)
	Match.Fire(s5, "Clear", 1, nil)
	local die = Match.Seat(s5, 1).board[5]
	expect(die.emp == 0.2 and math.abs(die.empUntil - (s5.lastNow + 40)) < 1e-6, "+20% for 40s after a clear")
	expect(
		math.abs(select(1, Moveset.Bonus(Match.Seat(s5, 1), die, s5.lastNow)) - (0.12 + 0.2)) < 1e-9,
		"calm +12% plus the nap"
	)
	-- rage
	local s6 = solo("R08", 7, 0, true)
	local e1, e2 = addEnemy(s6, "Grunt", HUGE, 90), addEnemy(s6, "Boss", HUGE, 60)
	expect(Match.TryCast(s6, "R08", 1), "rage casts")
	expect(Match.Seat(s6, 1).board[5].emp == 0.5, "this die +50%")
	expect(dotsOf(e1, "rage", "burn") == 1 and dotsOf(e2, "rage", "burn") == 1, "all enemies burn")
end)

-- E05 Penance ------------------------------------------------------------------------------------------------------------------------------

test("E05: cascade core, toll curse on the 3rd hit in a row, drag, quake, vigil, weight, absolution", function()
	local base = Dice.Types.E05.base
	local s0, d0 = solo("E05", 1)
	local a, b = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80)
	untilHits(s0, d0, 1)
	expectEq(lost(a), base, "front 100%")
	expectEq(lost(b), math.floor(base * 0.3), "behind 30%")
	-- toll
	local s1, d1 = solo("E05", 3)
	local victim = addEnemy(s1, "Grunt", HUGE, 90)
	untilHits(s1, d1, 3)
	expect(victim.curse ~= nil and victim.curse.n == 1, "the 3rd hit on one enemy curses it")
	expect(math.abs(victim.curse.amount - 0.08) < 1e-9 and victim.curse.store == 0.3, "+8%, 30% stored")
	untilHits(s1, d1, 6)
	expect(victim.curse ~= nil and victim.curse.n == 2, "a second stack on the 6th hit")
	runFor(s1, 0.05)
	expect(victim.curse.stored > 0, "the curse stores what it takes")
	-- the stored share is paid when the Curse ends
	local pay = solo("E05", 3, 0, true)
	local e = addEnemy(pay, "Grunt", HUGE, 60)
	e.curse = { n = 1, amount = 0.08, at = pay.lastNow + 1, store = 0.3, stored = 5000 }
	local hp = e.hp
	runFor(pay, 1.3)
	expect(hp - e.hp >= 5000 - 1, "the stored damage lands at the end")
	-- a different target resets the streak
	local sr, dr = solo("E05", 3)
	addEnemy(sr, "Grunt", 2 * base, 90)
	addEnemy(sr, "Grunt", HUGE, 70)
	untilHits(sr, dr, 3)
	local cursed = 0
	for _, en in sr.enemies do
		cursed += if en.curse then 1 else 0
	end
	expect(cursed <= 1, "never two curses from one streak")
	-- drag
	local sd, dd = solo("E05", 3)
	local dragged = addEnemy(sd, "Grunt", HUGE, 90)
	untilHits(sd, dd, 4)
	expectEq(fired(sd, "E05").drag, 1, "every 4th hit")
	expect(dragged.dist < 90 - 10, "dragged back")
	local sb, db = solo("E05", 3)
	local bossE = addEnemy(sb, "Boss", HUGE, 90)
	untilHits(sb, db, 4)
	expect(bossE.dist >= 89.9, "a boss is never dragged")
	-- quake
	local sq = solo("E05", 5, 0, true)
	local qf = addEnemy(sq, "Grunt", HUGE, 90)
	runFor(sq, 9.2)
	expectEq(fired(sq, "E05").quake, 1, "quake at 9s")
	expect(#(sq.zones or {}) == 1, "a ground strip")
	runFor(sq, 1)
	expect(lost(qf) > 0, "it hurts what stands in it")
	-- vigil and weight
	local sv = solo("E05", 5, 0, true)
	local brute, grunt, boss =
		addEnemy(sv, "Brute", HUGE, 60), addEnemy(sv, "Grunt", HUGE, 60), addEnemy(sv, "Boss", HUGE, 60)
	for _, en in { brute, grunt, boss } do
		Match.Fire(sv, "Spawn", 1, { enemy = en })
	end
	expect(brute.curse ~= nil and boss.curse ~= nil and grunt.curse == nil, "Brutes and Bosses are cursed on spawn")
	expect(math.abs(brute.curse.amount - 0.15) < 1e-9, "+15%")
	local seat = Match.Seat(sv, 1)
	local die = seat.board[5]
	expect(math.abs(select(1, Moveset.Bonus(seat, die)) - 0.15) < 1e-9, "weight +15%")
	expect(math.abs(Moveset.Vs(seat, die, "Brute") - 1.25) < 1e-9, "+25% against Brutes")
	-- absolution
	local sa = solo("E05", 7, 0, true)
	local front = addEnemy(sa, "Grunt", HUGE, 90)
	addEnemy(sa, "Grunt", HUGE, 50)
	expect(Match.TryCast(sa, "E05", 1), "absolution casts")
	expectEq(lost(front), base * 10, "1000% on the front enemy")
	expect(#(sa.zones or {}) == 1 and sa.zones[1].radius == 12 and sa.zones[1].slow ~= nil, "a wide slowing strip")
	local sr7 = solo("E05", 7, 0, true)
	addEnemy(sr7, "Grunt", HUGE, 90)
	runFor(sr7, 9.2)
	expect(sr7.zones[1] and sr7.zones[1].radius == 10, "pip 7: the quake strip is 25% wider")
end)

-- E06 Scargale -----------------------------------------------------------------------------------------------------------------------------

test(
	"E06: three spread blades, scent on crit, gash every 3rd attack, ripple repeats on weakened enemies, ruin",
	function()
		local base = Dice.Types.E06.base
		local s0, d0 = solo("E06", 1)
		local es = { addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 70), addEnemy(s0, "Grunt", HUGE, 50) }
		untilHits(s0, d0, 1)
		for _, e in es do
			expectEq(lost(e), base, "one blade each")
		end
		-- scent
		local s1, d1 = solo("E06", 3)
		s1.critChance = 100
		local target = addEnemy(s1, "Grunt", HUGE, 90)
		untilHits(s1, d1, 1)
		expect(target.weak ~= nil and math.abs(target.weak.mul - 1.2) < 1e-9, "the crit target takes +20%")
		expect(target.slowMul ~= nil and math.abs(target.slowMul - 0.8) < 1e-9, "and is slowed 20%")
		-- gash: every 3rd attack 500% on the toughest
		local s2, d2 = solo("E06", 3)
		addEnemy(s2, "Grunt", HUGE * 2, 90)
		addEnemy(s2, "Grunt", HUGE, 70)
		untilHits(s2, d2, 3)
		expectEq(fired(s2, "E06").gash, 1, "gash on the 3rd attack")
		expectEq(stat(s2, "E06.gash").dmg, base * 5, "500%")
		-- ripple: only on weakened enemies
		local s3, d3 = solo("E06", 5)
		local weakened = addEnemy(s3, "Grunt", HUGE, 90)
		weakened.weak = { mul = 1.2, at = s3.lastNow + 30 }
		untilHits(s3, d3, 1)
		expect(stat(s3, "E06.ripple").n >= 1 and stat(s3, "E06.ripple").dmg > 0, "the hit repeats on a weakened enemy")
		local s4, d4 = solo("E06", 5)
		addEnemy(s4, "Grunt", HUGE, 90)
		untilHits(s4, d4, 1)
		expectEq(stat(s4, "E06.ripple").n, 0, "not on a plain enemy")
		local seat = Match.Seat(s3, 1)
		local dmg, spd = Moveset.Bonus(seat, seat.board[5])
		expect(math.abs(dmg - 0.1) < 1e-9 and math.abs(spd - 0.15) < 1e-9, "gale +10% damage, +15% speed")
		-- ruin: all enemies 400%, +25% damage taken, own dice slower for 3s
		local s5 = solo("E06", 7, 0, true)
		local mate = place(s5, 9, "C01", 1, true)
		local r1, r2 = addEnemy(s5, "Grunt", HUGE, 90), addEnemy(s5, "Boss", HUGE, 50)
		expect(Match.TryCast(s5, "E06", 1), "ruin casts")
		expectEq(lost(r1), base * 4, "400%")
		expect(lost(r2) > 0 and r2.weak ~= nil and math.abs(r2.weak.mul - 1.25) < 1e-9, "all weakened")
		expect(math.abs(Moveset.Speed(mate, s5.lastNow) + 0.15) < 1e-9, "the self-cost: dice 15% slower")
		expectEq(Moveset.Speed(mate, s5.lastNow + 3.5), 0, "for 3s only")
		local ok, code = Match.TryCast(s5, "E06", 1)
		expect(not ok and code == "Cooldown", "30s cooldown")
	end
)

-- L03 Lunaris ------------------------------------------------------------------------------------------------------------------------------

test("L03: splits to 2 more, fan every 4th attack, reach on crit, moonmark (boss half), eclipse, Evo 1", function()
	local base = Dice.Types.L03.base
	local s0, d0 = solo("L03", 1)
	local a, b, c = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80), addEnemy(s0, "Grunt", HUGE, 70)
	untilHits(s0, d0, 1)
	expectEq(lost(a), base, "front 100%")
	expectEq(lost(b), math.floor(base * 0.2), "20% to the next")
	expectEq(lost(c), math.floor(base * 0.2), "20% to the next")
	local s1, d1 = solo("L03", 3)
	for i = 1, 5 do
		addEnemy(s1, "Grunt", HUGE, 100 - i * 10)
	end
	untilHits(s1, d1, 4)
	expectEq(fired(s1, "L03").fan, 1, "fan on the 4th attack")
	expectEq(#lastRecord(s1, "L03.fan").Ids, 4, "4 crescents")
	expectEq(stat(s1, "L03.fan").dmg, 4 * math.floor(base * 0.4), "40% each")
	local s2, d2 = solo("L03", 3)
	s2.critChance = 100
	for i = 1, 6 do
		addEnemy(s2, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s2, d2, 1)
	expectEq(#lastRecord(s2, "L03.reach").Ids, 4, "a crit pierces 4")
	-- moonmark: +25% on the toughest, half on a boss
	local early = solo("L03", 5, 0, true)
	addEnemy(early, "Grunt", HUGE, 90)
	runFor(early, 12.2)
	expectEq(fired(early, "L03").moonmark, nil, "no moonmark below pip 7")
	local s3 = solo("L03", 7, 0, true)
	local strong = addEnemy(s3, "Grunt", HUGE * 2, 90)
	addEnemy(s3, "Grunt", HUGE, 60)
	runFor(s3, 12.2)
	expectEq(fired(s3, "L03").moonmark, 1, "every 12s")
	expect(math.abs(strong.weak.mul - 1.25) < 1e-9, "+25%")
	local s3b = solo("L03", 7, 0, true)
	local bossE = addEnemy(s3b, "Boss", HUGE, 90)
	runFor(s3b, 12.2)
	expect(math.abs(bossE.weak.mul - 1.125) < 1e-9, "a boss takes half the mark")
	local seat = Match.Seat(s3, 1)
	local dmg, spd = Moveset.Bonus(seat, seat.board[5])
	expect(math.abs(dmg - 0.2) < 1e-9 and math.abs(spd - 0.1) < 1e-9, "pale +20% / +10%")
	-- capstone: split pierces 4 (x2), eclipse 8 crescents (x2) marking them
	local s4, d4 = solo("L03", 7)
	for i = 1, 6 do
		addEnemy(s4, "Grunt", HUGE, 100 - i * 8)
	end
	untilHits(s4, d4, 1)
	local hit = 0
	for _, e in s4.enemies do
		hit += if lost(e) > 0 then 1 else 0
	end
	expect(hit == 5, "pip 7 split reaches 4 behind the front enemy: " .. hit)
	local s5 = solo("L03", 7, 0, true)
	local weakling = addEnemy(s5, "Grunt", HUGE, 60)
	weakling.hp = HUGE * 0.11
	for i = 1, 3 do
		addEnemy(s5, "Grunt", HUGE, 60 + i)
	end
	expect(Match.TryCast(s5, "L03", 1), "eclipse casts")
	expectEq(#lastRecord(s5, "L03.eclipse").Ids, 8, "8 crescents")
	expect(weakling.hp > 0, "no execute below Evo 1")
	for _, e in s5.enemies do
		if lost(e) > 0 and e ~= weakling then
			expect(e.weak ~= nil and math.abs(e.weak.mul - 1.15) < 1e-9, "each hit enemy is marked +15%")
		end
	end
	-- Evo 1: bleeds all every 6s, the Tap finishes the weak, bosses lose 3%
	local e1 = solo("L03", 7, 1, true)
	local frail = addEnemy(e1, "Grunt", HUGE, 60)
	frail.hp = HUGE * 0.11
	local big = addEnemy(e1, "Grunt", HUGE, 70)
	local bo = addEnemy(e1, "Boss", HUGE, 50)
	runFor(e1, 6.2)
	expectEq(fired(e1, "L03").crimson, 1, "crimson every 6s at Evo 1")
	expect(dotsOf(big, "crimson") == 1 and dotsOf(bo, "crimson") == 1, "every enemy bleeds")
	local bossBefore = bo.hp
	expect(Match.TryCast(e1, "L03", 1), "eclipse at Evo 1")
	expect(frail.hp <= 0, "the weak foe falls")
	expect(bossBefore - bo.hp >= bo.maxHp * 0.03 - 2, "the boss loses at least 3%")
	local e0 = solo("L03", 7, 0, true)
	local b0 = addEnemy(e0, "Grunt", HUGE, 60)
	runFor(e0, 10.2)
	expectEq(fired(e0, "L03").crimson, nil, "no crimson below Evo 1")
	expect(dotsOf(b0, "crimson") == 0, "no bleed")
end)

-- L04 Dream Rail patch ------------------------------------------------------------------------------------------------------------------

test("L04: the train crosses every 8s (all 60%, pulls back, not bosses) and a doze every 5th hit stuns", function()
	local base = Dice.Types.L04.base
	for _, old in { "beam", "bore" } do
		for _, move in Data.Dice.L04.moves do
			expect(move.id ~= old, "the old Beam Line move " .. old .. " is gone")
		end
	end
	for _, keep in { "sync", "line", "fullbeam" } do
		local found = false
		for _, move in Data.Dice.L04.moves do
			found = found or move.id == keep
		end
		expect(found, keep .. " is kept")
	end
	local s = solo("L04", 3, 0, true)
	local g, bo = addEnemy(s, "Grunt", HUGE, 90), addEnemy(s, "Boss", HUGE, 90)
	runFor(s, 8.2)
	expectEq(fired(s, "L04").train, 1, "train at 8s")
	expectEq(lost(g), math.floor(base * 0.6), "all 60%")
	expectEq(lost(bo), math.floor(base * 0.6), "the boss too")
	expect(g.dist < 90 - 1 and bo.dist > 89.9, "pulled back 8% of the lane, not a boss")
	local z, dz = solo("L04", 3)
	local sleeper = addEnemy(z, "Grunt", HUGE, 90)
	local boss = addEnemy(z, "Boss", HUGE, 60)
	untilHits(z, dz, 5)
	expectEq(fired(z, "L04").doze, 1, "doze on the 5th hit")
	expect(sleeper.stunned == true and not boss.stunned, "the front enemy sleeps 1.5s, never a boss")
	local low = solo("L04", 2, 0, true)
	addEnemy(low, "Grunt", HUGE, 90)
	runFor(low, 9)
	expectEq(next(fired(low, "L04")), nil, "nothing below pip 3")
end)

-- M02 Solstice -----------------------------------------------------------------------------------------------------------------------------

test("M02: pierce and burn, four-fold step every 3rd attack, kindle, twelve, dawn, Evo 1 and Evo 2", function()
	local base = Dice.Types.M02.base
	local s0, d0 = solo("M02", 1)
	local a, b, c = addEnemy(s0, "Grunt", HUGE, 90), addEnemy(s0, "Grunt", HUGE, 80), addEnemy(s0, "Grunt", HUGE, 70)
	local far = addEnemy(s0, "Grunt", HUGE, 60)
	untilHits(s0, d0, 1)
	local tick = base * 0.06 * DT -- the burn ticks once inside the same step
	expect(math.abs(lost(a) - base) <= tick + 1, "front 100%: " .. lost(a))
	expect(math.abs(lost(b) - base * 0.15) <= tick + 1, "15% pierce: " .. lost(b))
	expect(math.abs(lost(c) - base * 0.15) <= tick + 1, "15% pierce: " .. lost(c))
	expectEq(lost(far), 0, "only 2 behind")
	expect(
		dotsOf(a, "slash", "burn") == 1 and dotsOf(b, "slash", "burn") == 1 and dotsOf(c, "slash", "burn") == 1,
		"the slash burns the target and everything it pierces"
	)
	expectEq(dotsOf(far, "slash"), 0, "and no one else")
	-- step
	local s1, d1 = solo("M02", 3)
	local front = addEnemy(s1, "Grunt", HUGE, 90)
	addEnemy(s1, "Grunt", HUGE, 60)
	untilHits(s1, d1, 3)
	expectEq(fired(s1, "M02").step, 1, "step on the 3rd attack")
	expectEq(stat(s1, "M02.step").dmg, 4 * math.floor(base * 0.2), "4 slashes of 20%")
	expect(dotsOf(front, "step", "burn") == 1, "burns")
	-- kindle
	local s2, d2 = solo("M02", 3)
	addEnemy(s2, "Grunt", 1, 90)
	addEnemy(s2, "Grunt", HUGE, 60)
	untilHits(s2, d2, 1)
	expect(math.abs(Moveset.Speed(d2, s2.lastNow) - 0.08) < 1e-9, "a kill: +8% attack speed")
	-- twelve and radiance
	local early, de = solo("M02", 5)
	addEnemy(early, "Grunt", HUGE, 90)
	untilHits(early, de, 12)
	expectEq(fired(early, "M02").twelve, nil, "no full dance below pip 7")
	local s3, d3 = solo("M02", 7)
	for i = 1, 3 do
		addEnemy(s3, "Grunt", HUGE, 100 - i * 20)
	end
	untilHits(s3, d3, 12)
	expectEq(fired(s3, "M02").twelve, 1, "the full dance on the 12th attack")
	expectEq(
		stat(s3, "M02.twelve").dmg,
		3 * math.floor(base * 1.15 * 1.8 + 1e-9),
		"180% of the radiance-boosted hit on every enemy"
	)
	local seat = Match.Seat(s3, 1)
	local dmg, spd = Moveset.Bonus(seat, seat.board[5])
	expect(math.abs(dmg - 0.15) < 1e-9 and math.abs(spd - 0.05) < 1e-9, "radiance")
	-- dawn
	local s4 = solo("M02", 7, 0, true)
	local g, bo = addEnemy(s4, "Grunt", HUGE, 90), addEnemy(s4, "Boss", HUGE, 60)
	expect(Match.TryCast(s4, "M02", 1), "dawn casts")
	expect(g.stunned == true and not bo.stunned, "stun all but bosses")
	expect(math.abs(lost(g) - HUGE * 0.08) < 4, "8% of max health: " .. lost(g))
	expect(math.abs(lost(bo) - HUGE * 0.01) < 4, "bosses 1%: " .. lost(bo))
	expect(dotsOf(g, "dawn", "burn") == 1 and dotsOf(bo, "dawn", "burn") == 1, "all burn")
	-- Evo 1 and 2
	local e1 = solo("M02", 7, 1, true)
	addEnemy(e1, "Grunt", HUGE, 90)
	e1.lives = Balance.StartLives - 1
	expect(Match.TryCast(e1, "M02", 1), "dawn at Evo 1")
	expectEq(e1.lives, Balance.StartLives, "restores 1 life")
	e1.lives = Balance.StartLives - 2
	Match.Seat(e1, 1).castAt, Match.Seat(e1, 1).castGap = {}, 0
	Match.TryCast(e1, "M02", 1)
	expectEq(e1.lives, Balance.StartLives - 2, "once a match")
	local eight, d8 = solo("M02", 7, 1)
	addEnemy(eight, "Grunt", HUGE, 90)
	untilHits(eight, d8, 8)
	expectEq(fired(eight, "M02").eight, 1, "the eightfold dance at Evo 1")
	local none, dn = solo("M02", 7, 0)
	addEnemy(none, "Grunt", HUGE, 90)
	untilHits(none, dn, 8)
	expectEq(fired(none, "M02").eight, nil, "not at Evo 0")
	local e2 = solo("M02", 7, 2, true)
	local weakling = addEnemy(e2, "Grunt", HUGE, 60)
	weakling.hp = HUGE * 0.19
	local healthy = addEnemy(e2, "Grunt", HUGE, 70)
	local boss2 = addEnemy(e2, "Boss", HUGE, 50)
	local before = boss2.hp
	expect(Match.TryCast(e2, "M02", 1), "dawn at Evo 2")
	expect(weakling.hp <= 0 and healthy.hp > 0, "the weak non-boss falls")
	expect(before - boss2.hp >= boss2.maxHp * 0.05 - 2, "a boss loses 5% more")
	local c2, dc2 = solo("M02", 7, 2)
	addEnemy(c2, "Grunt", HUGE, 90)
	untilHits(c2, dc2, 30)
	expect(stat(c2, "M02.clear").n >= 3, "about a third of the hits repeat at Evo 2: " .. stat(c2, "M02.clear").n)
	local c1, dc1 = solo("M02", 7, 1)
	addEnemy(c1, "Grunt", HUGE, 90)
	untilHits(c1, dc1, 20)
	expectEq(stat(c1, "M02.clear").n, 0, "no repeat below Evo 2")
end)

local function populate(state, bossOnly: boolean?)
	if not bossOnly then
		for i = 1, 8 do
			addEnemy(state, "Grunt", HUGE, 10 + i * 10)
		end
		addEnemy(state, "Brute", HUGE, 60)
	end
	addEnemy(state, "Boss", HUGE, 70)
	if not bossOnly then
		for i, kind in { "Grunt", "Brute", "Boss", "Grunt", "Brute", "Boss" } do
			addEnemy(state, kind, 1, 112 + i)
		end
	end
end

local function fireEvents(state, def)
	local boss, any
	for _, e in state.enemies do
		any = any or e
		if e.kind == "Boss" then
			boss = e
		end
	end
	for _, move in def.moves do
		for _ = 1, move.every or 1 do
			local on = move.on
			if on == "Spawn" then
				Match.Fire(state, "Spawn", 1, { enemy = if move.kinds and move.kinds.Boss then boss else any })
			elseif on == "Leak" or on == "KillA" then
				Match.Fire(state, on, 1, { enemy = any })
			elseif on == "Summon" or on == "MergeA" then
				Match.Fire(state, on, 1, { cell = 5 })
			elseif on == "Wave" or on == "Clear" or on == "PU" then
				Match.Fire(state, on, 1, nil)
			end
		end
	end
end

local function smoke(id: string, pip: number, evo: number, secs: number, bossOnly: boolean?)
	local state = newState(true)
	Match.SetEvo(state, 1, { [id] = evo })
	Match.Seat(state, 1).autoUlt = "Off"
	local die = place(state, 5, id, pip)
	die.cd = 0
	for cell = 1, 6 do
		if cell ~= 5 then
			place(state, cell, ({ "C01", "C02", "C03", "C04", "C05" })[cell % 5 + 1], 3)
		end
	end
	populate(state, bossOnly)
	state.critChance = 100
	runFor(state, secs)
	return state, die
end

test(
	"smoke: nothing fires below pip 3; at pip 7 every non-passive row fires; boss-only and empty lanes do not crash",
	function()
		for _, id in IDS do
			local def = Data.Dice[id]
			local low = smoke(id, 2, 2, 20)
			fireEvents(low, def)
			runFor(low, 1)
			local n = 0
			for _ in fired(low, id) do
				n += 1
			end
			local core = 0
			for _, move in def.moves do
				if (move.pip == 1 or move.evo ~= nil) and fired(low, id)[move.id] then -- an evolved die keeps its Evo moves at any pip
					core += 1
				end
			end
			expectEq(n, core, id .. " fires only its pip 1 core moves at pip 2")

			local state = smoke(id, 7, 2, 60)
			for _, move in def.moves do
				if move.on == "Tap" then
					local seat = Match.Seat(state, 1)
					if move.need then
						seat.meters = seat.meters or {}
						seat.meters[id] = seat.meters[id] or {}
						seat.meters[id][move.need.key] = def.meters[move.need.key].max
					end
					seat.castAt, seat.castGap = {}, 0
					expect(Match.TryCast(state, id, 1), id .. "." .. move.id .. " casts")
				end
			end
			fireEvents(state, def)
			runFor(state, 2)
			local got = fired(state, id)
			for _, move in def.moves do
				if move.on ~= "Passive" then
					expect(got[move.id] ~= nil, id .. "." .. move.id .. " fired at pip 7")
				end
			end

			smoke(id, 7, 2, 30, true) -- boss only
			local empty = newState() -- nothing on the lane at all
			Match.SetEvo(empty, 1, { [id] = 2 })
			place(empty, 5, id, 7).cd = 0
			runFor(empty, 25)
			fireEvents(empty, def)
			local ok, code = Match.TryCast(empty, id, 1)
			expect(ok == false or code == nil, id .. " empty lane cast")
		end
	end
)

test("determinism: two identical smoke runs of the nine dice end with the same marker counts", function()
	local function summary()
		local out = {}
		for _, id in IDS do
			local state = smoke(id, 7, 1, 25)
			fireEvents(state, Data.Dice[id])
			runFor(state, 1)
			local names = {}
			for name, n in fired(state, id) do
				table.insert(names, name .. "=" .. n)
			end
			table.sort(names)
			table.insert(out, id .. ":" .. table.concat(names, ","))
		end
		return table.concat(out, "|")
	end
	expectEq(summary(), summary(), "same result twice")
end)
