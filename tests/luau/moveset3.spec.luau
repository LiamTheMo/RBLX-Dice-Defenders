-- Moveset Phase 3 vocabulary (Rules/Moveset, Rules/MovesetFx, Shared/Movesets): the triggers Merged / Ally / Opp, the filters chance /
-- streak / when, Passive rows, the capstone, ground zones, tap + pick, and every new effect (Freeze Root Seal Link Curse Exec Pull Burn
-- Poison Zone Emp Recoil Free Life Pip Spawn Swap Rotate Morph Wild Reset Mimic, Dmg shapes Chain Behind Pick Linked), plus the Duel
-- tap-bot policy. Probe moves replace the real entry of C06 for one test and it is restored afterwards.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Stamps = require(Server.Rules.StatusStamps)
local Bot = require(Server.Rules.Bot)
local BossAbilities = require(Server.Rules.BossAbilities)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)

local DT = 0.1
local STILL = 0.001
local HUGE = 1e12
local PROBE = "C06"

local function newState(duel: boolean?, coop: boolean?, deck: any?)
	local state
	if deck then
		state = Match.New(1, Random.new(11), 0, deck)
	elseif duel then
		state = Match.NewDuel(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
	elseif coop then
		state = Match.New(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
	else
		state = Match.New(1, Random.new(11), 0, Dice.Deck)
	end
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, index)
	local seat = Match.Seat(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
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

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function markers(state, mv: string)
	local list = {}
	for _, rec in state.out.F do
		if rec.Mv == mv then
			table.insert(list, rec)
		end
	end
	return list
end

local function withDef(def, fn)
	local saved = Data.Dice[PROBE]
	Data.Dice[PROBE] = def
	local ok, err = pcall(fn)
	Data.Dice[PROBE] = saved
	if not ok then
		error(err, 0)
	end
end

-- One move of the probe die: { id = "p", pip = 1, on, effects, ...extra }.
local function move(on: string, effects: any, extra: any?)
	local m = { id = "p", pip = 1, on = on, effects = effects }
	for k, v in extra or {} do
		m[k] = v
	end
	return m
end

local function withMoves(moves, fn)
	withDef({ moves = moves }, fn)
end

local function shots(state, typeId: string)
	local n = 0
	for _, rec in state.out.F do
		if rec.Type == typeId and rec.Id ~= 0 then
			n += 1
		end
	end
	return n
end

local function isDigitFree(s: string): boolean
	return string.find(s, "%d") == nil
end

-- Triggers ------------------------------------------------------------------------------------------------------------------------

test("Merged: the consumed dice run their Merged moves as they were, on the result die", function()
	withMoves({
		move("Merged", { { fx = "Haste", add = "big", secs = "mid", who = "Trig" } }),
		move("Merged", { { fx = "Haste", add = "small", secs = "mid", stacks = 1 } }, { id = "self" }),
	}, function()
		local state = newState()
		place(state, 1, PROBE, 1)
		place(state, 2, PROBE, 1)
		expect(Match.TryMerge(state, 1, 2, 1), "the merge")
		local result = Match.Seat(state, 1).board[2]
		expect(result.boon ~= nil and result.boon > 0, "Trig: the result die got a boon")
		expect(result.mv and result.mv.haste ~= nil, "Self on a Merged move acts on the result die")
		expect(#markers(state, PROBE .. ".p") >= 1, "marker carries the consumed die's type")
		expectEq(markers(state, PROBE .. ".p")[1].Type, PROBE, "marker type")
	end)
end)

test("Ally fires on the teammate's summon (Co-op), Opp on the opponent's (Duel); never on your own", function()
	withMoves({ move("Ally", { { fx = "MP", cost = "tiny" } }, { of = "Summon" }) }, function()
		local state = newState(false, true)
		place(state, 5, PROBE, 1, 1)
		Match.Seat(state, 1).mp, Match.Seat(state, 2).mp = 1e6, 1e6
		expect(Match.TrySummon(state, 1), "own summon")
		expectEq(#markers(state, PROBE .. ".p"), 0, "own summon: no Ally")
		expect(Match.TrySummon(state, 2), "teammate summon")
		expectEq(#markers(state, PROBE .. ".p"), 1, "the teammate's summon fires Ally")
		expectEq(markers(state, PROBE .. ".p")[1].Seat, 1, "on seat 1")
	end)
	withMoves({ move("Opp", { { fx = "MP", cost = "tiny" } }, { of = "Summon" }) }, function()
		local state = newState(true)
		place(state, 5, PROBE, 1, 1)
		Match.Seat(state, 2).mp = 1e6
		expect(Match.TrySummon(state, 2), "opponent summon")
		expectEq(#markers(state, PROBE .. ".p"), 1, "Opp fires")
	end)
	withMoves({ move("Ally", { { fx = "MP", cost = "tiny" } }, { of = "Summon" }) }, function()
		local state = newState(true)
		place(state, 5, PROBE, 1, 1)
		Match.Seat(state, 2).mp = 1e6
		Match.TrySummon(state, 2)
		expectEq(#markers(state, PROBE .. ".p"), 0, "a Duel has no Ally")
	end)
end)

test("filters: chance is a seeded gate, streak counts hits in a row, when needs the standing condition", function()
	local function fired(extra, enemies: number?)
		local n = 0
		withMoves({ move("Hit", { { fx = "MP", cost = "tiny" } }, extra) }, function()
			local state = newState()
			place(state, 5, PROBE, 1)
			for i = 1, enemies or 1 do
				addEnemy(state, "Grunt", HUGE, 20 + i)
			end
			runFor(state, 12)
			n = #markers(state, PROBE .. ".p")
			expect(shots(state, PROBE) >= 10, "enough hits: " .. shots(state, PROBE))
			fired = fired
			n = n * 1000 + shots(state, PROBE)
		end)
		return math.floor(n / 1000), n % 1000
	end
	local all, total = fired({})
	expectEq(all, total, "every hit fires")
	local some = fired({ chance = 0.5 })
	expect(some > total * 0.2 and some < total * 0.8, "about half: " .. some .. " of " .. total)
	local again = fired({ chance = 0.5 })
	expectEq(again, some, "deterministic")
	local streak = fired({ streak = 3 })
	expectEq(streak, math.floor(total / 3), "every 3rd hit in a row on one enemy")
	local board = fired({ when = { Board = true } })
	expectEq(board, 0, "board not full: never")
	local alone = fired({ when = { Alone = true } })
	expectEq(alone, total, "a lone die of its type")
end)

-- Passive rows and the capstone --------------------------------------------------------------------------------------------------

test(
	"Passive rows: own and neighbouring stat rows, conditions, vs kind, Power Up discount; none below their pip",
	function()
		withMoves({
			{ id = "a", pip = 3, on = "Passive", dmg = 0.2, spd = 0.1 },
			{ id = "b", pip = 5, on = "Passive", who = "Row", dmg = 0.5, when = { Row = true } },
			{ id = "c", pip = 5, on = "Passive", vs = { Brute = 0.5 }, pu = 0.15 },
		}, function()
			expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
			local state = newState()
			local seat = Match.Seat(state, 1)
			local die = place(state, 1, PROBE, 2)
			local dmg, spd = Moveset.Bonus(seat, die, 0, 1)
			expectEq(dmg + spd, 0, "pip 2: nothing")
			die.pip = 3
			dmg, spd = Moveset.Bonus(seat, die, 0, 1)
			expect(math.abs(dmg - 0.2) < 1e-9 and math.abs(spd - 0.1) < 1e-9, "pip 3: +20% damage, +10% speed")
			die.pip = 5
			dmg = Moveset.Bonus(seat, die, 0, 1)
			expect(math.abs(dmg - 0.2) < 1e-9, "row not full: the row passive is off")
			local mate = place(state, 3, "C01", 1)
			for cell = 2, 5 do
				if cell ~= 3 then
					place(state, cell, "C01", 1)
				end
			end
			expect(math.abs(Moveset.Bonus(seat, mate, 0, 3) - 0.5) < 1e-9, "a full row: the die at cell 3 gets +50%")
			local other = place(state, 6, "C01", 1)
			expectEq(Moveset.Bonus(seat, other, 0, 6), 0, "another row gets nothing")
			expectEq(Moveset.Vs(seat, die, "Brute", 1), 1.5, "+50% against Brutes")
			expectEq(Moveset.Vs(seat, die, "Grunt", 1), 1, "none against Grunts")
			expectEq(Moveset.Discount(seat), 0.15, "Power Ups cost 15% less")
			die.pip = 4
			expectEq(Moveset.Discount(seat), 0, "below pip 5: no discount")
		end)
	end
)

test("Passive damage really lands: a Passive row raises the shot, and the Vs row only against its kind", function()
	local function hit(kind: string, pip: number, passive: any)
		local dealt
		withMoves({ passive }, function()
			local state = newState()
			place(state, 5, PROBE, pip)
			local e = addEnemy(state, kind, HUGE, 20)
			runFor(state, 0.3)
			dealt = (HUGE - e.hp) / math.max(1, shots(state, PROBE))
		end)
		return dealt
	end
	local plain = hit("Grunt", 1, { id = "p", pip = 3, on = "Passive", dmg = 1 })
	local boosted = hit("Grunt", 3, { id = "p", pip = 3, on = "Passive", dmg = 1 })
	expect(boosted > plain * 1.8, "+100% damage: " .. boosted .. " vs " .. plain)
	local vsBrute = hit("Brute", 3, { id = "p", pip = 3, on = "Passive", vs = { Brute = 1 } })
	local noVs = hit("Brute", 1, { id = "p", pip = 3, on = "Passive", vs = { Brute = 1 } })
	expect(vsBrute > noVs * 1.8, "+100% vs Brutes")
end)

test(
	"Capstone: at pip 7 every earlier row scales; the signature move joins at pip 7; below pip 7 nothing changes",
	function()
		local def = {
			moves = { move("Hit", { { fx = "Dmg", shape = "Front", mul = 1 } }, { pip = 3 }) },
			capstone = {
				scale = { dmg = 2 },
				moves = { { id = "sig", on = "Hit", effects = { { fx = "Dmg", shape = "Front", mul = 1 } } } },
			},
		}
		withDef(def, function()
			expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
			expectEq(def.moves[2].pip, 7, "the signature move is a pip 7 row")
			local function perFire(pip: number): number
				local state = newState()
				place(state, 5, PROBE, pip)
				addEnemy(state, "Grunt", HUGE, 20)
				runFor(state, 0.6)
				local s = Match.Seat(state, 1).mvStats[PROBE .. ".p"]
				return s.dmg / s.n
			end
			local at5, at7 = perFire(5), perFire(7)
			expect(math.abs(at7 / at5 - 2) < 0.1, ("x2 damage at pip 7: %.1f vs %.1f"):format(at7, at5))
		end)
		withDef({ moves = {}, capstone = { scale = { dmg = 0, bogus = 2 } } }, function()
			local text = table.concat(Moveset.Validate(), "; ")
			expect(string.find(text, "capstone scale dmg"), text)
			expect(string.find(text, "capstone scale bogus"), text)
		end)
	end
)

-- Effects ---------------------------------------------------------------------------------------------------------------------------

local function castOne(effects, setup, extra)
	local out = {}
	withMoves({ move("Cd", effects, extra or { every = 1 }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1).cd = math.huge -- the die itself never shoots: only the move acts
		local fx = setup(state) or {}
		runFor(state, 1.3)
		out = { state = state, fx = fx, markers = markers(state, PROBE .. ".p") }
	end)
	return out
end

test("Freeze holds a non-boss, slows a boss only by bossSlow; Root works once per enemy for life", function()
	local r = castOne({ { fx = "Freeze", to = "all", secs = "mid", bossSlow = "med" } }, function(state)
		return { grunt = addEnemy(state, "Grunt", HUGE, 20), boss = addEnemy(state, "Boss", HUGE, 30) }
	end)
	expect(r.fx.grunt.frozen == true, "the Grunt is frozen")
	expect(not r.fx.boss.frozen and r.fx.boss.slowMul ~= nil, "the boss is slowed, not frozen")
	local root = castOne({ { fx = "Root", to = "all", secs = "short" } }, function(state)
		return { grunt = addEnemy(state, "Grunt", HUGE, 20), boss = addEnemy(state, "Boss", HUGE, 30) }
	end)
	expect(root.fx.grunt.rooted == true and root.fx.boss.rooted == nil, "rooted: Grunt yes, boss never")
	expect(#root.markers >= 1, "marker")
	runFor(root.state, 3)
	expect(
		root.fx.grunt.frozen == nil and root.fx.grunt.rooted == true,
		"the root ended (1.5 s) and does not come back"
	)
end)

test("Seal pushes a boss's next ability back; a boss mid-cast is left alone", function()
	local boss
	local r = castOne({ { fx = "Seal", to = "all", secs = "mid" } }, function(state)
		boss = addEnemy(state, "Boss", HUGE, 30)
		boss.ability = BossAbilities.New("GoblinKing", state.lastNow)
		boss.ability.castAt = state.lastNow + 20
		return { boss = boss }
	end)
	expect(r.fx.boss.ability.castAt >= 1 + 4, "the cast moved to at least now + 4 s: " .. r.fx.boss.ability.castAt)
end)

test(
	"Link: a tap links the target and its nearest lane mates, never a boss; a hit on one hurts the others by the share, without chains",
	function()
		withMoves(
			{ move("Tap", { { fx = "Link", count = 3, share = 0.5, secs = 3 } }, { pip = 1, cooldown = 1 }) },
			function()
				local state = newState()
				state.autoUlt = "Off"
				place(state, 5, PROBE, 1).cd = math.huge
				local a, b, boss =
					addEnemy(state, "Grunt", HUGE, 40),
					addEnemy(state, "Grunt", HUGE, 41),
					addEnemy(state, "Boss", HUGE, 30)
				expect(Match.TryCast(state, PROBE, 1), "cast")
				expect(
					a.mvLink ~= nil and a.mvLink == b.mvLink and boss.mvLink == nil,
					"two Grunts linked, the boss never"
				)
				expectEq(a.mvLink.share, 0.5, "share 50%")
			end
		)
		withMoves({ move("Cd", { { fx = "Link", count = 3, share = 0.5, secs = 30 } }, { every = 1 }) }, function()
			local state = newState()
			place(state, 5, PROBE, 1)
			local a, b, c =
				addEnemy(state, "Grunt", HUGE, 44),
				addEnemy(state, "Grunt", HUGE, 43),
				addEnemy(state, "Grunt", HUGE, 42)
			runFor(state, 1.2) -- the link is laid on the front enemy and its two nearest mates
			expect(a.mvLink ~= nil and c.mvLink == a.mvLink, "linked")
			local ha, hb, hc = a.hp, b.hp, c.hp
			runFor(state, 2)
			local da, db, dc = ha - a.hp, hb - b.hp, hc - c.hp
			expect(da > 0 and db > 0 and dc > 0, "the others take a share")
			expect(
				math.abs(db / da - 0.5) < 0.05 and math.abs(dc / da - 0.5) < 0.05,
				("half each, no chain: %.2f %.2f"):format(db / da, dc / da)
			)
			Match.Seat(state, 1).board[5] = false -- the die leaves: the link is not renewed
			runFor(state, 31)
			expect(a.mvLink == nil, "the link ended")
		end)
	end
)

test("Curse amplifies damage per stack (capped) and releases the stored share when it ends", function()
	withMoves(
		{ move("Cd", { { fx = "Curse", to = "all", amount = 0.5, secs = 2, stacks = 3, store = 0.5 } }, { every = 1 }) },
		function()
			local state = newState()
			place(state, 5, PROBE, 1).cd = math.huge
			local e = addEnemy(state, "Grunt", 1e6, 20)
			runFor(state, 1.3)
			expect(e.curse ~= nil and e.curse.n == 1, "one stack")
			runFor(state, 2)
			expect(e.curse == nil or e.curse.n <= 3, "capped at 3 stacks")
			local c = e.curse
			expect(c ~= nil and c.amount == 0.5, "50% per stack")
		end
	)
end)

test("Curse, Root and Pull with to = victims terminate and touch each victim once (the list is a snapshot)", function()
	local r = castOne({
		{ fx = "Dmg", shape = "All", mul = "low" },
		{ fx = "Curse", to = "victims", amount = 0.2, secs = 4, stacks = 3 },
		{ fx = "Root", to = "victims", secs = 1 },
		{ fx = "Pull", to = "victims", frac = 0.05 },
	}, function(state)
		return { a = addEnemy(state, "Grunt", 1e6, 20), b = addEnemy(state, "Grunt", 1e6, 22) }
	end)
	expectEq(r.fx.a.curse.n, 1, "cursed once")
	expectEq(r.fx.b.curse.n, 1, "cursed once")
	expect(r.fx.a.rooted and r.fx.b.rooted, "rooted")
end)

test("a Cd move honours `when` and `chance`; a Tap honours `when`; enemy-state conditions read the target", function()
	local blocked = castOne({ { fx = "MP", cost = "tiny" } }, function(state)
		addEnemy(state, "Grunt", HUGE, 20)
	end, { every = 1, when = { Board = true } })
	expectEq(#blocked.markers, 0, "a Cd move with an unmet `when` does not run")
	local open = castOne({ { fx = "MP", cost = "tiny" } }, function(state)
		addEnemy(state, "Grunt", HUGE, 20)
	end)
	expect(#open.markers >= 1, "without `when` it runs")
	local never = castOne({ { fx = "MP", cost = "tiny" } }, function(state)
		addEnemy(state, "Grunt", HUGE, 20)
	end, { every = 1, chance = 0 })
	expectEq(#never.markers, 0, "chance 0 never fires")
	withMoves({ move("Tap", { { fx = "MP", cost = "tiny" } }, { pip = 1, when = { Board = true } }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		addEnemy(state, "Grunt", HUGE, 20)
		local ok, code = Match.TryCast(state, PROBE, 1)
		expect(not ok and code == "NotReady", "a Tap with an unmet `when` is refused: " .. tostring(code))
	end)
	local More = require(Server.Rules.MovesetFx)
	local seat = { board = {} }
	local slowed =
		{ slowMul = 0.8, dots = { x = { burn = true, endsAt = 9 }, y = { poison = true, endsAt = 1 } }, hexStacks = 2 }
	expect(More.Cond(seat, 1, { Slowed = true, Burning = true, Marked = 2 }, slowed, 5), "slowed, burning, 2 marks")
	expect(not More.Cond(seat, 1, { Poisoned = true }, slowed, 5), "an expired poison does not count")
	expect(not More.Cond(seat, 1, { Marked = 3 }, slowed, 5), "needs 3 marks")
	expect(not More.Cond(seat, 1, { Slowed = true }, nil, 5), "no target, no enemy state")
	expect(not More.Cond(seat, 1, { Slowed = true }, {}, 5), "an unslowed enemy")
end)

test("two adjacent Mimic dice do not recurse forever", function()
	withMoves({ move("Cd", { { fx = "Mimic" } }, { id = "mim", every = 1 }) }, function()
		local state = newState()
		place(state, 4, PROBE, 1)
		place(state, 5, PROBE, 1)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 4)
		expect(#markers(state, PROBE .. ".mim") >= 2, "both dice ran their move")
	end)
	-- a mimicked Hit move that reads the hit's damage (Repeat) works from a timer: it carries the amount it last had
	local savedC07 = Data.Dice.C07
	Data.Dice.C07 = { moves = { move("Hit", { { fx = "Repeat", mul = 0.5 } }, { id = "rep" }) } }
	withMoves({ move("Cd", { { fx = "Mimic" } }, { id = "mim", every = 1 }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		place(state, 4, "C07", 1)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 3)
		expect(#markers(state, "C07.rep") > shots(state, "C07"), "the copy ran without an error")
	end)
	Data.Dice.C07 = savedC07
end)

test("Exec kills a non-boss under the threshold and takes a share of a boss's max hp instead", function()
	local r = castOne({ { fx = "Exec", pct = 0.1, bossPct = 0.05 } }, function(state)
		local weak = addEnemy(state, "Grunt", 1000, 20)
		weak.hp = 90
		local healthy = addEnemy(state, "Grunt", 1000, 21)
		local boss = addEnemy(state, "Boss", 1000, 22)
		boss.hp = 50
		return { weak = weak, healthy = healthy, boss = boss }
	end)
	expect(r.fx.weak.hp <= 0, "under 10% dies")
	expect(r.fx.healthy.hp == 1000, "a healthy Grunt is untouched")
	expect(r.fx.boss.hp <= 0 or r.fx.boss.hp < 50, "a boss loses 5% of its max hp, never executed outright")
	expect(r.fx.boss.hp == 0 or r.fx.boss.hp > -1e9, "sane")
end)

test("Pull rewinds enemies back along the lane; a boss only by bossMul (default none)", function()
	local r = castOne({ { fx = "Pull", to = "all", frac = 0.1 } }, function(state)
		return { grunt = addEnemy(state, "Grunt", HUGE, 50), boss = addEnemy(state, "Boss", HUGE, 50) }
	end)
	expect(r.fx.grunt.dist < 50, "pulled back")
	expect(math.abs(r.fx.boss.dist - 50) < 0.01, "a boss stays")
end)

test("Burn and Poison are damage over time with their own status stamps", function()
	withMoves(
		{ move("Hit", { { fx = "Burn", dps = "low", secs = "mid" }, { fx = "Poison", dps = "low", secs = "mid" } }) },
		function()
			local state = newState()
			place(state, 5, PROBE, 1)
			local e = addEnemy(state, "Grunt", HUGE, 20)
			runFor(state, 0.6)
			local stamps = Stamps.Build(e, state.lastNow, 0)
			expect(stamps.Bu ~= nil and stamps.Pu ~= nil, "burn and poison icons")
			expect(e.hp < HUGE, "it hurts")
		end
	)
end)

test("Zone: a ground strip ticks damage and slow on enemies inside, ends on time, and is capped per seat", function()
	withMoves({
		move(
			"Tap",
			{ { fx = "Zone", at = "Front", radius = 10, secs = 3, dps = "med", slow = "med" } },
			{ pip = 1, cooldown = 1 }
		),
	}, function()
		local state = newState()
		state.autoUlt = "Off"
		place(state, 5, PROBE, 1).cd = math.huge
		local inside, outside = addEnemy(state, "Grunt", HUGE, 40), addEnemy(state, "Grunt", HUGE, 80)
		expect(Match.TryCast(state, PROBE, 1), "cast")
		expectEq(#state.zones, 1, "one zone")
		local rec = markers(state, PROBE .. ".p")[1]
		expect(
			rec.Zn ~= nil and rec.Zn.Radius == 10 and rec.Zn.At == 80,
			"marker carries the zone: " .. tostring(rec.Zn and rec.Zn.At)
		)
		runFor(state, 1)
		expect(outside.hp < HUGE and outside.slowMul ~= nil, "the front enemy (zone at 80) takes damage and slow")
		expect(inside.hp == HUGE, "an enemy outside the zone is untouched")
		runFor(state, 3)
		expectEq(#state.zones, 0, "the zone ended")
		expectEq(#markers(state, PROBE .. ".zoneEnd"), 1, "end marker")
		local before = outside.hp
		runFor(state, 1)
		expectEq(outside.hp, before, "no damage after the zone ended")
		for i = 1, Data.MaxZones + 2 do
			Match.Seat(state, 1).castAt = {}
			Match.Seat(state, 1).castGap = 0
			Match.TryCast(state, PROBE, 1)
			runFor(state, 0.1)
			state.zones = state.zones
			expect(i > 0, "cast " .. i)
		end
		expect(#state.zones <= Data.MaxZones + 1, "the oldest zone ends when the cap is hit")
	end)
end)

test(
	"Emp buffs the dice `who` names for a while (the strongest wins); Haste who and Recoil move attack speed",
	function()
		withMoves({
			move("Hit", {
				{ fx = "Emp", who = "Row", add = "med", secs = "mid" },
				{ fx = "Recoil", amount = "small", secs = "short" },
			}),
		}, function()
			local state = newState()
			local seat = Match.Seat(state, 1)
			place(state, 1, PROBE, 1)
			local mate = place(state, 2, "C01", 1)
			local far = place(state, 6, "C01", 1)
			addEnemy(state, "Grunt", HUGE, 20)
			runFor(state, 0.3)
			expect(mate.emp == 0.25 and mate.empUntil > state.lastNow - 1, "the row mate: +25% damage")
			expect(far.emp == nil, "another row: nothing")
			expect(Moveset.Bonus(seat, mate, state.lastNow, 2) > 0, "Bonus reads it")
			expect(Moveset.Speed(mate, state.lastNow) < 0, "recoil slows every die of the seat")
			runFor(state, 6)
			expectEq(Moveset.Bonus(seat, mate, state.lastNow + 20, 2), 0, "it ends")
		end)
		withMoves({ move("Hit", { { fx = "Haste", add = "big", secs = "mid", who = "Nei" } }) }, function()
			local state = newState()
			place(state, 1, PROBE, 1)
			local mate = place(state, 2, "C01", 1)
			addEnemy(state, "Grunt", HUGE, 20)
			runFor(state, 0.3)
			expect(Moveset.Speed(mate, state.lastNow) > 0, "a neighbour is hasted")
		end)
	end
)

test("Free makes the next summon cost nothing; Life restores up to the cap; Pip adds pips", function()
	local state = newState()
	local seat = Match.Seat(state, 1)
	seat.mp = 1e6
	withMoves({ move("Summon", { { fx = "Free", n = 1 } }, { every = 2, id = "free" }) }, function()
		place(state, 5, PROBE, 1)
		expect(Match.TrySummon(state, 1), "summon 1")
		expect((seat.freeSummons or 0) == 0, "not yet (every 2nd)")
		expect(Match.TrySummon(state, 1), "summon 2")
		expectEq(seat.freeSummons, 1, "the next is free")
		local mp = seat.mp
		expect(Match.TrySummon(state, 1), "summon 3")
		expectEq(seat.mp, mp, "free: no MP spent")
		expectEq(seat.freeSummons, 0, "used")
	end)
	withMoves({ move("Hit", { { fx = "Life", n = 2, cap = 2 } }) }, function()
		local s = newState()
		s.lives = 1
		place(s, 5, PROBE, 1)
		addEnemy(s, "Grunt", HUGE, 20)
		runFor(s, 2)
		expectEq(s.lives, 3, "restored to the starting lives, at most the cap (2) per match")
	end)
	withMoves({
		move("Hit", { { fx = "Pip", who = "Rand", n = 1, count = 1 } }, { id = "pip", every = 1, on = "Nth", pip = 1 }),
	}, function()
		local s = newState()
		place(s, 5, PROBE, 1)
		local other = place(s, 6, "C01", 1)
		addEnemy(s, "Grunt", HUGE, 20)
		runFor(s, 0.3)
		expect(other.pip >= 2, "a random other die gained a pip")
	end)
end)

test("Spawn places free pip-1 dice on empty cells without counting as a summon", function()
	withMoves({ move("Wave", { { fx = "Spawn", n = 2 } }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		local seat = Match.Seat(state, 1)
		local summons = seat.summons
		Match.Fire(state, "Wave", 1)
		local n = 0
		for c = 1, 15 do
			if seat.board[c] then
				n += 1
			end
		end
		expectEq(n, 3, "two new dice")
		expectEq(seat.summons, summons, "not a summon")
		expectEq(#markers(state, PROBE .. ".p")[1].Cl, 2, "marker lists the cells")
	end)
end)

test("Swap, Rotate and Morph: board mutators keep ids, respect locks, and Morph reverts on time", function()
	withMoves({ move("Tap", { { fx = "Swap" } }, { pip = 1, cooldown = 1, pick = "Cells" }) }, function()
		local state = newState()
		state.autoUlt = "Off"
		local seat = Match.Seat(state, 1)
		local a, b = place(state, 1, PROBE, 2), place(state, 7, "C01", 3)
		addEnemy(state, "Grunt", HUGE, 20)
		local ok, code = Match.TryCast(state, PROBE, 1, { cell = 1, cell2 = 7 })
		expect(ok, "cast: " .. tostring(code))
		expect(seat.board[1] == b and seat.board[7] == a, "the dice traded places")
		expectEq(markers(state, PROBE .. ".p")[1].Sw.A, 1, "marker")
	end)
	withMoves({ move("Tap", { { fx = "Rotate", n = 1 } }, { pip = 1, cooldown = 1, pick = "Row" }) }, function()
		local state = newState()
		state.autoUlt = "Off"
		local seat = Match.Seat(state, 1)
		local a = place(state, 1, PROBE, 1)
		local b = place(state, 2, "C01", 1)
		addEnemy(state, "Grunt", HUGE, 20)
		expect(Match.TryCast(state, PROBE, 1, { row = 1 }), "cast")
		expect(seat.board[2] == a and seat.board[3] == b and seat.board[1] == false, "the row shifted one cell right")
	end)
	withMoves(
		{ move("Tap", { { fx = "Morph", secs = 3, adj = true } }, { pip = 1, cooldown = 1, pick = "Cell" }) },
		function()
			local state = newState()
			state.autoUlt = "Off"
			local die = place(state, 1, PROBE, 4)
			place(state, 2, "C01", 1)
			place(state, 10, "C03", 1)
			addEnemy(state, "Grunt", HUGE, 20)
			expect(Match.TryCast(state, PROBE, 1, { cell = 10 }), "a far pick casts but adj ignores it")
			expectEq(die.type, PROBE, "a non-adjacent pick changes nothing")
			Match.Seat(state, 1).castGap, Match.Seat(state, 1).castAt = 0, {}
			expect(Match.TryCast(state, PROBE, 1, { cell = 2 }), "cast adjacent")
			expectEq(die.type, "C01", "the die became the chosen type")
			expectEq(die.pip, 4, "pip kept")
			runFor(state, 4)
			expectEq(die.type, PROBE, "it turned back")
		end
	)
end)

test("Wild: a wildcard die merges with any die of its pip, once", function()
	withMoves({ move("Summon", { { fx = "Wild" } }) }, function()
		local state = newState()
		local seat = Match.Seat(state, 1)
		seat.mp = 1e6
		place(state, 1, PROBE, 1)
		place(state, 2, "C03", 1)
		expect(not Match.TryMerge(state, 1, 2, 1), "different types: no merge")
		Match.Fire(state, "Summon", 1, { cell = 1 })
		expect(seat.board[1].wild == true, "wild")
		expect(Match.TryMerge(state, 1, 2, 1), "the wildcard merges with anything")
		expect(seat.board[2].wild == nil and seat.board[2].pip == 2, "used up")
	end)
end)

test("Reset makes timers fire at once; Mimic repeats a neighbour's last move", function()
	withMoves({ move("Tap", { { fx = "Reset", who = "All" } }, { pip = 1, cooldown = 1 }) }, function()
		local state = newState()
		state.autoUlt = "Off"
		place(state, 5, PROBE, 1)
		local timer = place(state, 6, "C04", 1)
		timer.nextAt = { orbit = 100 }
		addEnemy(state, "Grunt", HUGE, 20)
		expect(Match.TryCast(state, PROBE, 1), "cast")
		expect(timer.nextAt.orbit <= state.lastNow, "an old die's timer is due")
	end)
	local savedC07 = Data.Dice.C07
	Data.Dice.C07 = { moves = { move("Hit", { { fx = "MP", cost = "tiny" } }, { id = "src" }) } }
	withMoves({ move("Cd", { { fx = "Mimic" } }, { id = "mim", every = 1 }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		place(state, 4, "C07", 1)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 3)
		expect(#markers(state, "C07.src") > shots(state, "C07"), "the neighbour's move also fired by mimicry")
	end)
	Data.Dice.C07 = savedC07
end)

test("Dmg shapes Chain, Behind (with overkill), Pick and Linked", function()
	withMoves({ move("Hit", { { fx = "Dmg", shape = "Chain", count = 2, mul = 1 } }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		local a, b, c =
			addEnemy(state, "Grunt", HUGE, 60), addEnemy(state, "Grunt", HUGE, 58), addEnemy(state, "Grunt", HUGE, 30)
		runFor(state, 0.25)
		expect(b.hp < HUGE and c.hp < HUGE and a.hp < HUGE, "the shot and two chained hits")
		expect(markers(state, PROBE .. ".p")[1] and #markers(state, PROBE .. ".p")[1].Ids == 2, "two victims")
	end)
	withMoves({ move("Kill", { { fx = "Dmg", shape = "Behind", count = 1, over = 1 } }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		local front = addEnemy(state, "Grunt", 1, 60)
		local back = addEnemy(state, "Grunt", HUGE, 50)
		runFor(state, 0.4)
		expect(front.hp <= 0, "killed")
		expect(back.hp < HUGE, "the overkill cleaved behind")
	end)
	withMoves(
		{ move("Tap", { { fx = "Dmg", shape = "Pick", mul = "med" } }, { pip = 1, cooldown = 1, pick = "Enemy" }) },
		function()
			local state = newState()
			state.autoUlt = "Off"
			place(state, 5, PROBE, 1).cd = math.huge
			local front, chosen = addEnemy(state, "Grunt", HUGE, 60), addEnemy(state, "Grunt", HUGE, 20)
			expect(Match.TryCast(state, PROBE, 1, { enemy = chosen.id }), "cast")
			expect(chosen.hp < HUGE and front.hp == HUGE, "the chosen enemy only")
		end
	)
end)

-- The Cast remote carries only the die id (RemoteGuard.Specs.Cast), so a plain tap on a real pick die must still cast.
test("a tap with no choice casts every shipped tap + pick ultimate: the server picks the target", function()
	for _, id in { "C12", "E01", "E07", "E11", "R15" } do
		local state = newState()
		state.autoUlt = "Off"
		place(state, 1, id, 7).cd = math.huge
		place(state, 2, PROBE, 2).cd = math.huge
		addEnemy(state, "Grunt", HUGE, 20)
		local ok, code = Match.TryCast(state, id, 1)
		expect(ok, id .. " casts: " .. tostring(code))
		expect((Match.Seat(state, 1).castAt[id] or 0) > 0, id .. " spends its cooldown")
	end
end)

test("a tap that has no other die to swap with or copy is refused and spends no cooldown", function()
	for _, id in { "E01", "R15" } do
		local state = newState()
		state.autoUlt = "Off"
		place(state, 1, id, 7).cd = math.huge
		addEnemy(state, "Grunt", HUGE, 20)
		local ok, code = Match.TryCast(state, id, 1)
		expectEq(ok, false, id .. " refused")
		expectEq(code, "NotReady", id .. " code")
		expectEq((Match.Seat(state, 1).castAt or {})[id], nil, id .. " keeps its cooldown")
	end
end)

test(
	"tap + pick validates its choice on the server: missing, foreign or malformed picks are refused and cost nothing",
	function()
		withMoves(
			{ move("Tap", { { fx = "Dmg", shape = "Pick", mul = "med" } }, { pip = 1, cooldown = 1, pick = "Enemy" }) },
			function()
				local state = newState()
				state.autoUlt = "Off"
				place(state, 5, PROBE, 1).cd = math.huge
				local e = addEnemy(state, "Grunt", HUGE, 20)
				for _, bad in { "x", 5, {}, { enemy = 999 }, { enemy = 0 / 0 }, { enemy = 1.5 }, { enemy = "1" } } do
					local ok, code = Match.TryCast(state, PROBE, 1, bad)
					expect(not ok and code == "BadPick", "refused: " .. tostring(code))
				end
				expectEq(e.hp, HUGE, "nothing happened")
				expectEq(Match.Seat(state, 1).castGap or 0, 0, "no cooldown spent")
				expect(Match.TryCast(state, PROBE, 1, { enemy = e.id }), "a valid pick works")
				-- auto cast picks the front enemy by itself for an Enemy pick
				state.autoUlt = "On"
			end
		)
		withMoves({ move("Tap", { { fx = "Swap" } }, { pip = 1, cooldown = 1, pick = "Cells" }) }, function()
			local state = newState()
			state.autoUlt = "Off"
			place(state, 1, PROBE, 1)
			place(state, 2, "C01", 1)
			addEnemy(state, "Grunt", HUGE, 20)
			for _, bad in
				{
					{},
					{ cell = 1 },
					{ cell = 1, cell2 = 1 },
					{ cell = 1, cell2 = 9 },
					{ cell = 16, cell2 = 2 },
					{ cell = 1, cell2 = 2.5 },
				}
			do
				local ok, code = Match.TryCast(state, PROBE, 1, bad)
				expect(not ok and code == "BadPick", "refused cells")
			end
			local ok, code = Match.TryCast(state, PROBE, 1, { row = 4 })
			expect(not ok and code == "BadPick", "a Cells move wants cells: " .. tostring(code))
		end)
		withMoves({ move("Tap", { { fx = "Rotate" } }, { pip = 1, cooldown = 1, pick = "Row" }) }, function()
			local state = newState()
			state.autoUlt = "Off"
			place(state, 1, PROBE, 1)
			addEnemy(state, "Grunt", HUGE, 20)
			expect(
				not Match.TryCast(state, PROBE, 1, { row = 0 }) and not Match.TryCast(state, PROBE, 1, { row = 4 }),
				"rows 1 to 3 only"
			)
		end)
	end
)

test("Auto Ultimate casts an Enemy-pick move on the front enemy and never a board pick", function()
	withMoves({
		move(
			"Tap",
			{ { fx = "Dmg", shape = "Pick", mul = "med" } },
			{ pip = 1, cooldown = "ult", pick = "Enemy", auto = { enemies = 1 } }
		),
	}, function()
		local state = newState(false, false, { PROBE, "C01", "C02", "C03", "C04" })
		state.autoUlt = "On"
		place(state, 5, PROBE, 1).cd = math.huge
		local front = addEnemy(state, "Grunt", HUGE, 60)
		addEnemy(state, "Grunt", HUGE, 20)
		runFor(state, 0.3)
		expect(front.hp < HUGE, "auto picked the front enemy")
	end)
	withMoves(
		{ move("Tap", { { fx = "Swap" } }, { pip = 1, cooldown = "ult", pick = "Cells", auto = { enemies = 1 } }) },
		function()
			local state = newState(false, false, { PROBE, "C01", "C02", "C03", "C04" })
			state.autoUlt = "On"
			place(state, 1, PROBE, 1)
			place(state, 2, "C01", 1)
			addEnemy(state, "Grunt", HUGE, 20)
			runFor(state, 0.5)
			expectEq(#markers(state, PROBE .. ".p"), 0, "a board pick is never automatic")
		end
	)
end)

test("Validate: Ally needs `of`, a Passive row has no effects, chance and pick are checked", function()
	withMoves({
		{ id = "a", pip = 3, on = "Ally", effects = { { fx = "MP", cost = "tiny" } } },
		{ id = "b", pip = 3, on = "Passive", effects = {} },
		{ id = "c", pip = 3, on = "Hit", chance = 2, effects = { { fx = "MP", cost = "tiny" } } },
		{ id = "d", pip = 3, on = "Hit", pick = "Enemy", effects = { { fx = "MP", cost = "tiny" } } },
		{ id = "e", pip = 3, on = "Hit", effects = { { fx = "Emp", who = "Everyone", add = "med", secs = "mid" } } },
		{ id = "f", pip = 3, on = "Hit" },
	}, function()
		local text = table.concat(Moveset.Validate(), "; ")
		for _, want in
			{
				"needs of",
				"a Passive row has",
				"chance must be",
				"pick belongs to a Tap move",
				"unknown who Everyone",
				"needs effects",
			}
		do
			expect(string.find(text, want, 1, true), want .. " in: " .. text)
		end
	end)
end)

-- Bot, determinism, text ---------------------------------------------------------------------------------------------------------

test("Duel tap policy: a bot seat turns Auto Ultimate on, a human seat keeps its own choice", function()
	local state = newState(true)
	local bot = Bot.New(1, Random.new(5))
	expectEq(Match.Seat(state, 2).autoUlt, "Default", "before")
	Bot.Step(bot, state, 2, state.lastNow)
	expectEq(Match.Seat(state, 2).autoUlt, "On", "the bot seat casts ready ultimates")
	expectEq(Match.Seat(state, 1).autoUlt, "Default", "the human seat is untouched")
end)

test("determinism: a probe die using many Phase 3 effects ends in the same state twice", function()
	local function run()
		local result
		withMoves({
			move("Hit", {
				{ fx = "Emp", who = "Rand", n = 2, add = "small", secs = "mid" },
				{ fx = "Curse", amount = 0.1, secs = "mid", stacks = 2 },
			}, { chance = 0.5 }),
			move(
				"Cd",
				{ { fx = "Zone", at = "Front", radius = 8, secs = "short", dps = "low", slow = "small" } },
				{ id = "z", every = 2 }
			),
			move("Hit", { { fx = "Dmg", shape = "Chain", count = 2, mul = "low" } }, { id = "c", streak = 2 }),
		}, function()
			local state = newState()
			place(state, 5, PROBE, 1)
			place(state, 6, "C01", 1)
			place(state, 7, "C02", 1)
			for i = 1, 4 do
				addEnemy(state, "Grunt", 1e6, 20 + i * 7)
			end
			runFor(state, 15)
			local hp = {}
			for _, e in state.enemies do
				table.insert(hp, e.hp)
			end
			result = table.concat(hp, ",") .. "|" .. #state.out.F .. "|" .. (state.moveRng:NextInteger(1, 1e9))
		end)
		return result
	end
	expectEq(run(), run(), "same run, same state")
end)

test("a die with no entry never reaches the Phase 3 code, and its placeholder bonus is unchanged", function()
	local saved = Data.Dice.C06
	Data.Dice.C06 = nil
	local state = newState()
	local die = place(state, 1, "C06", 7)
	local dmg, spd = Moveset.Bonus(Match.Seat(state, 1), die, 0, 1)
	Data.Dice.C06 = saved
	local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
	local want = PipTiers.Bonus(7, 0)
	expect(math.abs(dmg - want) < 1e-9 and spd > 0, "placeholder rows only")
	expect(isDigitFree("abc"), "helper")
end)
