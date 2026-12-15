-- Moveset Phase 2 (Rules/Moveset event triggers, MovesetDuel pressure, shadows; Config/Movesets M01 and S02): every new trigger
-- and effect, the Duel griefing budget, teammate boons, status stamps, determinism and a full-match smoke.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Duel = require(Server.Rules.MovesetDuel)
local Stamps = require(Server.Rules.StatusStamps)
local Formulas = require(Server.Rules.Formulas)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local PipAbilities = require(game:GetService("ReplicatedStorage").Shared.PipAbilities)
local EnemyStatus = require(game:GetService("ReplicatedStorage").Shared.EnemyStatus)
local StatusIcons = require(game:GetService("ReplicatedStorage").Shared.StatusIcons)

local DT = 0.1
local STILL = 0.001
local HUGE = 1e12
local PROBE = "C06" -- specs swap probe moves in for its Config entry and restore the real one afterwards

local function setup(state)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function newState(deck)
	return setup(Match.New(1, Random.new(11), 0, deck or Dice.Deck))
end

local function newCoop()
	return setup(Match.New(1, Random.new(11), 0, Dice.Deck, Dice.Deck))
end

local function newDuel()
	return setup(Match.NewDuel(1, Random.new(11), 0, Dice.Deck, Dice.Deck))
end

local function seatOf(state, index)
	return Match.Seat(state, index)
end

local function place(state, cell, typeId, pip, index)
	local seat = seatOf(state, index or 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip or 1
	return seat.board[cell]
end

local function addEnemy(state, kind, hp, dist, speed, seat)
	speed = speed or STILL
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow - dist / speed,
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

-- Runs `fn` with `moves` as the probe die's whole moveset, then restores its real entry (the data table is plain, specs may inject).
local function withMoves(moves, fn)
	local saved = Data.Dice[PROBE]
	Data.Dice[PROBE] = { moves = moves }
	local ok, err = pcall(fn)
	Data.Dice[PROBE] = saved
	if not ok then
		error(err, 0)
	end
end

local function probe(event: string, extra: any?)
	local move = { id = "p", pip = 1, on = event, effects = { { fx = "MP", cost = "tiny" } } }
	for k, v in extra or {} do
		move[k] = v
	end
	return move
end

test("the move data is sound; M01 and S02 have the three pip rows, the Evo effects and written texts", function()
	expectEq(#Moveset.Validate(), 0, table.concat(Moveset.Validate(), "; "))
	for _, id in { "M01", "S02" } do
		local pips, evos = {}, {}
		for _, move in Data.Dice[id].moves do
			pips[move.pip] = true
			for _, e in move.effects or {} do
				evos[e.evo or 0] = true
			end
		end
		expect(pips[3] and pips[5] and pips[7], id .. " has Pip 3+, 5+ and 7 moves")
		expect(evos[1] or evos[2], id .. " has an Evo effect")
		local rows = PipAbilities.rows(id)
		expectEq(#rows, 6, id .. " base, 3 pip rows, Evo 1 and Evo 2")
		for i, row in rows do
			expect(not row.Locked and row.Text ~= "", id .. " row " .. i .. " is written")
			local words = 0
			for _ in string.gmatch(row.Text, "%S+") do
				words += 1
			end
			if i >= 2 then
				expect(words <= 30, ("%s row %d has %d words"):format(id, i, words))
			end
		end
	end
	expectEq(PipAbilities.rows("M01")[1].Text, Dice.Types.M01.description)
	expectEq(PipAbilities.rows("S02")[1].Text, Dice.Types.S02.description)
	for name in Duel.FX do
		expect(not string.find(name, "Life"), "no Duel move touches lives: " .. name)
	end
end)

test("Validate catches a bad event, evo, window stamp and tag", function()
	withMoves({
		{ id = "a", pip = 3, on = "Nope", effects = {} },
		{ id = "b", pip = 3, on = "KillA", effects = { { fx = "PctMax", pct = "huge", evo = 3 } } },
		{ id = "c", pip = 3, on = "Hit", after = { id = "a" }, effects = {} },
	}, function()
		local text = table.concat(Moveset.Validate(), "; ")
		expect(string.find(text, "unknown trigger Nope"), text)
		expect(string.find(text, "unknown pct tag huge"), text)
		expect(string.find(text, "effect evo must be 1 or 2"), text)
		expect(string.find(text, "after needs id and within"), text)
	end)
end)

-- Event triggers ---------------------------------------------------------------------------------

test("Wave and Clear fire when a wave starts and when it is cleared", function()
	withMoves({ probe("Wave", { id = "w" }), probe("Clear", { id = "c" }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		state.wave, state.waveState, state.nextWaveAt = 0, "Prep", 0
		runFor(state, 0.2)
		expectEq(#markers(state, PROBE .. ".w"), 1, "wave start")
		expectEq(#markers(state, PROBE .. ".c"), 0, "not cleared yet")
		state.queue, state.qi, state.enemies = {}, 1, {} -- nothing left: the wave clears
		runFor(state, 0.2)
		expectEq(#markers(state, PROBE .. ".c"), 1, "wave clear")
	end)
end)

test("Spawn fires per spawned enemy, and `kinds` makes it a boss-spawn trigger", function()
	withMoves({ probe("Spawn", { id = "s" }), probe("Spawn", { id = "b", kinds = { Boss = true } }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 1e9 }, { kind = "Boss", hp = 1e9 } }, 1, 0
		runFor(state, 6)
		expectEq(#markers(state, PROBE .. ".s"), 2, "both spawns")
		expectEq(#markers(state, PROBE .. ".b"), 1, "only the boss")
		local boss
		for _, e in state.enemies do
			if e.kind == "Boss" then
				boss = e
			end
		end
		expectEq(markers(state, PROBE .. ".b")[1].Tg, boss.id, "the marker names the spawned enemy")
	end)
end)

test("Summon, MergeA and PU fire on the seat's own actions", function()
	withMoves({ probe("Summon", { id = "s" }), probe("MergeA", { id = "m" }), probe("PU", { id = "u" }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		state.mp = 10000
		expect(Match.TrySummon(state, 1), "summon")
		expectEq(#markers(state, PROBE .. ".s"), 1)
		state.board[14], state.board[15] = false, false
		place(state, 14, "C01", 1)
		place(state, 15, "C01", 1)
		expect(Match.TryMerge(state, 14, 15, 1), "merge")
		expectEq(#markers(state, PROBE .. ".m"), 1)
		expect(Match.TryPowerUp(state, "C01", 1), "power up")
		expectEq(#markers(state, PROBE .. ".u"), 1)
		expect(not Match.TryPowerUp(state, "ZZZ", 1), "a refused action fires nothing")
		expectEq(#markers(state, PROBE .. ".u"), 1)
	end)
end)

test("KillA fires for any kill on the lane, every Nth counts, and Leak fires when a life is lost", function()
	withMoves({ probe("KillA", { id = "k", every = 2 }), probe("Leak", { id = "l" }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		place(state, 6, "C01", 1)
		for i = 1, 4 do
			addEnemy(state, "Grunt", 1, 20 + i)
		end
		runFor(state, 10)
		expect(state.kills >= 4, "four kills " .. state.kills)
		expectEq(#markers(state, PROBE .. ".k"), 2, "every 2nd kill")
		expectEq(#markers(state, PROBE .. ".l"), 0, "no leak yet")
		local lives = state.lives
		addEnemy(state, "Grunt", HUGE, Layout.PathLength - 0.05, 50)
		runFor(state, 0.5)
		expect(state.lives < lives, "a life was lost")
		expectEq(#markers(state, PROBE .. ".l"), 1, "leak fired once")
	end)
end)

test("phase: Nth fires on its own parity, so two moves alternate like blue and red shots", function()
	withMoves({
		probe("Nth", { id = "odd", every = 2, phase = 1 }),
		probe("Nth", { id = "even", every = 2 }),
	}, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		addEnemy(state, "Grunt", HUGE, 30)
		runFor(state, 12)
		local odd, even = #markers(state, PROBE .. ".odd"), #markers(state, PROBE .. ".even")
		expect(odd >= 3 and math.abs(odd - even) <= 1, ("alternating: %d odd, %d even"):format(odd, even))
	end)
end)

test("window stamps: `after` needs the earlier move within its window and consumes it", function()
	withMoves({
		probe("Hit", { id = "b", after = { id = "a", within = 2, consume = true } }),
		probe("Hit", { id = "a" }),
	}, function()
		local state = newState()
		local die = place(state, 5, PROBE, 1)
		addEnemy(state, "Grunt", HUGE, 30)
		for _ = 1, 200 do
			runFor(state, DT)
			if #markers(state, PROBE .. ".a") >= 2 then
				break
			end
		end
		local hits = #markers(state, PROBE .. ".a")
		expect(hits >= 2, "shots happened")
		expectEq(#markers(state, PROBE .. ".b"), hits - 1, "b fires on every shot after the first a")
		die.mv.fd.a = state.lastNow - 10 -- the stamp is stale
		local before = #markers(state, PROBE .. ".b")
		for _ = 1, 100 do
			runFor(state, DT)
			if #markers(state, PROBE .. ".a") > hits then
				break
			end
		end
		expectEq(#markers(state, PROBE .. ".b"), before, "a stale stamp does not count")
	end)
end)

test("a die with the window meter closed does not fire a `window` move", function()
	withMoves({ probe("KillA", { id = "w", window = "arise" }) }, function()
		local state = newState()
		place(state, 5, PROBE, 1)
		place(state, 6, "C01", 1)
		addEnemy(state, "Grunt", 1, 20)
		runFor(state, 2)
		expectEq(#markers(state, PROBE .. ".w"), 0, "closed")
		state.meters = { [PROBE] = { arise = HUGE } }
		addEnemy(state, "Grunt", 1, 25)
		runFor(state, 2)
		expectEq(#markers(state, PROBE .. ".w"), 1, "open")
	end)
end)

-- Effects ----------------------------------------------------------------------------------------

test(
	"S02 Doom Crown pip 3: a leak drains % of CURRENT hp from every enemy (a boss a quarter), once per 30 s",
	function()
		local state = newState()
		place(state, 5, "S02", 3)
		local grunt = addEnemy(state, "Grunt", 100000, 20)
		local boss = addEnemy(state, "Boss", 100000, 25)
		state.board[5].cd = HUGE -- the crown's own shots stay out of the numbers
		addEnemy(state, "Grunt", HUGE, Layout.PathLength - 0.05, 50)
		runFor(state, 0.3)
		local pct = Data.Tags.pct.med
		expect(math.abs(grunt.hp - 100000 * (1 - pct)) < 2, "grunt lost 4%: " .. grunt.hp)
		expect(math.abs(boss.hp - 100000 * (1 - pct * 0.25)) < 2, "boss lost 1%: " .. boss.hp)
		expectEq(#markers(state, "S02.doom"), 1)
		addEnemy(state, "Grunt", HUGE, Layout.PathLength - 0.05, 50)
		runFor(state, 0.3)
		expectEq(#markers(state, "S02.doom"), 1, "30 s cooldown holds")
		runFor(state, 31)
		addEnemy(state, "Grunt", HUGE, Layout.PathLength - 0.05, 50)
		runFor(state, 0.3)
		expectEq(#markers(state, "S02.doom"), 2, "and opens again")
		local below = newState()
		place(below, 5, "S02", 2)
		addEnemy(below, "Grunt", HUGE, Layout.PathLength - 0.05, 50)
		runFor(below, 0.3)
		expectEq(#markers(below, "S02.doom"), 0, "no row below pip 3")
	end
)

test(
	"M01 Twin Void pip 7: the Void Collapse beam takes % of MAX hp from all (boss tiny), and needs the tap pip",
	function()
		local state = newState()
		place(state, 5, "M01", 7)
		local grunt = addEnemy(state, "Grunt", 100000, 20)
		local boss = addEnemy(state, "Boss", 100000, 30)
		expect(Match.TryCast(state, "M01", 1), "cast")
		expect(math.abs(grunt.hp - 100000 * (1 - Data.Tags.pct.med)) < 2, "grunt " .. grunt.hp)
		expect(math.abs(boss.hp - 100000 * (1 - Data.Tags.pct.med * 0.1)) < 2, "boss " .. boss.hp)
		expectEq(#markers(state, "M01.collapse"), 1)
		expectEq(select(2, Match.TryCast(state, "M01", 1)), "Cooldown")
		local low = newState()
		place(low, 5, "M01", 5)
		addEnemy(low, "Grunt", 1000, 20)
		expectEq(select(2, Match.TryCast(low, "M01", 1)), "NotCastable", "pip 5 has no tap row")
	end
)

test(
	"Gather: blue shots pull the zone toward the target; the Evo 1 collapse gathers the whole lane, never a boss",
	function()
		local state = newState()
		place(state, 5, "M01", 3)
		local front = addEnemy(state, "Grunt", HUGE, 50)
		local near = addEnemy(state, "Grunt", HUGE, 44)
		local far = addEnemy(state, "Grunt", HUGE, 10)
		for _ = 1, 20 do
			runFor(state, DT)
			if #markers(state, "M01.gather") > 0 then
				break
			end
		end
		local rec = markers(state, "M01.gather")[1]
		expect(rec ~= nil, "blue fired")
		expect(
			math.abs(near.dist - (44 + (50 - 44) * Data.Tags.frac.small)) < 0.01,
			"near moved toward the front: " .. near.dist
		)
		expect(math.abs(near.speed * (state.lastNow - near.spawnAt) - near.dist) < 0.5, "spawnAt follows dist")
		expect(math.abs(far.dist - 10) < 0.01, "outside the radius")
		expect(math.abs(front.dist - 50) < 0.01, "the target is the center")
		expect(rec.Gt and math.abs(rec.Gt.At - 50) < 0.01, "the marker carries the gather center")
		local function collapse(evo)
			local s = newState()
			place(s, 5, "M01", 7)
			if evo then
				Match.SetEvo(s, 1, { M01 = evo })
			end
			local a, b = addEnemy(s, "Grunt", HUGE, 40), addEnemy(s, "Grunt", HUGE, 80)
			local boss = addEnemy(s, "Boss", HUGE, 70)
			Match.TryCast(s, "M01", 1)
			return a, b, boss
		end
		local a, b, boss = collapse(nil)
		expect(a.dist == 40 and b.dist == 80, "no Evo, no gather")
		a, b, boss = collapse(1)
		expect(a.dist > 40 and b.dist < 80, "Evo 1 gathers " .. a.dist .. " " .. b.dist)
		expect(a.dist <= 52.01 and b.dist >= 67.99, "at most maxShift per enemy")
		expectEq(boss.dist, 70, "a boss never moves")
	end
)

test("M01 5+: a red shot within 2 s of a blue one detonates purple; the purple row needs pip 5", function()
	local function run(pip)
		local state = newState()
		place(state, 5, "M01", pip)
		addEnemy(state, "Grunt", HUGE, 30)
		addEnemy(state, "Grunt", HUGE, 28)
		runFor(state, 8)
		return state
	end
	local s5, s3 = run(5), run(3)
	expect(#markers(s5, "M01.purple") >= 2, "purple fired " .. #markers(s5, "M01.purple"))
	expect(#markers(s5, "M01.purple") <= #markers(s5, "M01.red"), "never more than the red shots")
	expectEq(#markers(s3, "M01.purple"), 0, "pip 3 has none")
	expect(#markers(s3, "M01.red") >= 2 and #markers(s3, "M01.gather") >= 2, "pip 3 has blue and red")
end)

test("Shadow: a board-free ally that fights, is capped, never takes a cell, and fades with its wave", function()
	withMoves(
		{
			{
				id = "p",
				pip = 1,
				on = "Wave",
				effects = { { fx = "Shadow", cap = 2, capEvo = 4, mul = 0.25, wavesEvo = 3 } },
			},
		},
		function()
			local state = newState()
			place(state, 5, PROBE, 1)
			place(state, 6, "C01", 3) -- the strongest type on the board
			local enemy = addEnemy(state, "Grunt", HUGE, 30)
			local free = #Board.EmptyCells(state.board)
			state.board[5].cd, state.board[6].cd = HUGE, HUGE -- only the shadows shoot
			Match.Fire(state, "Wave", 1, nil)
			expect(state.out.F[#state.out.F].Sh ~= nil, "the marker names the shadow")
			Match.Fire(state, "Wave", 1, nil)
			Match.Fire(state, "Wave", 1, nil)
			expectEq(#state.shadows, 2, "capped at 2")
			expectEq(state.shadows[1].type, "C01", "a copy of the strongest type")
			expectEq(#Board.EmptyCells(state.board), free, "no cell is taken")
			runFor(state, 3)
			local hits = markers(state, PROBE .. ".shadowHit")
			expect(#hits >= 2 and hits[1].Damage > 0 and hits[1].Tg == enemy.id, "they hit the front enemy")
			expect(HUGE - enemy.hp > 0, "damage landed")
			state.wave += 1
			state.queue, state.qi, state.enemies = {}, 1, {}
			runFor(state, DT) -- one step: the clear; the next one would start a new wave (and fire the probe again)
			expectEq(#state.shadows, 0, "faded when the wave ended")
			expectEq(#markers(state, PROBE .. ".fade"), 2, "one fade marker each")
		end
	)
end)

test("Shadow at Evo 1 lasts 3 waves and the cap rises", function()
	local state = newState()
	place(state, 5, "S02", 5)
	Match.SetEvo(state, 1, { S02 = 1 })
	place(state, 6, "C01", 1)
	addEnemy(state, "Grunt", HUGE, 30)
	for i = 1, 40 do
		addEnemy(state, "Grunt", 1, 30 + i * 0.01)
	end
	runFor(state, 60)
	expectEq(#state.shadows, 6, "cap 6 at Evo 1: " .. #state.shadows)
	state.wave = state.wave + 1
	Match.Fire(state, "Clear", 1, nil)
	expectEq(#state.shadows, 6, "still there next wave")
	state.wave = state.wave + 3
	Match.Fire(state, "Clear", 1, nil)
	expectEq(#state.shadows, 0, "gone after 3 waves")
end)

test(
	"S02 pip 7: Arise opens a window; every kill then lets a shadow hit the front for a share of the dead one, no chains",
	function()
		local state = newState()
		place(state, 5, "S02", 7)
		expect(Match.TryCast(state, "S02", 1) == false, "no enemy: nothing to cast at")
		local dead = addEnemy(state, "Grunt", 1, 40)
		dead.maxHp = 2000
		local survivor = addEnemy(state, "Grunt", HUGE, 20)
		local weak = addEnemy(state, "Grunt", 5, 10) -- would die to a shadow hit: the army never chains
		weak.maxHp = 5
		expect(Match.TryCast(state, "S02", 1), "Arise cast")
		expect(state.meters.S02.arise > state.lastNow + 8, "a long window")
		runFor(state, DT)
		expect(dead.hp <= 0, "the crown killed the front one")
		local share = 2000 * Data.Tags.share.med
		expectEq(#markers(state, "S02.army"), 1, "exactly one shadow strike, its kill does not chain")
		expect(weak.hp <= 0 or survivor.hp < HUGE, "the shadow hit the new front enemy")
		expect(share == 100, "share of MAX hp: " .. share)
		local closed = newState()
		place(closed, 5, "S02", 7)
		closed.meters = nil
		addEnemy(closed, "Grunt", 1, 40)
		addEnemy(closed, "Grunt", HUGE, 20)
		runFor(closed, DT)
		expectEq(#markers(closed, "S02.army"), 0, "no window, no army")
	end
)

test("S02 pip 5: every 5th kill raises a shadow (a row of pip 5, not 3)", function()
	local function run(pip)
		local state = newState()
		place(state, 5, "S02", pip)
		for i = 1, 5 do
			addEnemy(state, "Grunt", 1, 20 + i)
		end
		addEnemy(state, "Grunt", HUGE, 10)
		runFor(state, 12)
		return state
	end
	expectEq(#markers(run(5), "S02.raise"), 1, "one raise per 5 kills")
	expectEq(#markers(run(3), "S02.raise"), 0, "pip 3 has none")
end)

test("percent damage: whole points, at least 1, scaled by Weak like any damage", function()
	local state = newState()
	place(state, 5, "M01", 7)
	local tiny = addEnemy(state, "Grunt", 10, 20)
	local weak = addEnemy(state, "Grunt", 100000, 30)
	weak.weak = { mul = 2, at = HUGE }
	Match.TryCast(state, "M01", 1)
	expect(tiny.hp <= 9 and tiny.hp == math.floor(tiny.hp), "min 1 whole point " .. tiny.hp)
	expect(math.abs(100000 - weak.hp - 100000 * Data.Tags.pct.med * 2) < 3, "Weak doubles it " .. weak.hp)
end)

-- Co-op teammate effects ----------------------------------------------------------------------------

local function tapProbe(effects)
	return { { id = "t", pip = 1, on = "Tap", cooldown = "quick", effects = effects } }
end

test("Co-op: MP, Boon and PipUp reach the teammate only, positive only; Solo falls back to your own seat", function()
	withMoves(
		tapProbe({
			{ fx = "MP", cost = "small", mate = true },
			{ fx = "Boon", add = "med", secs = "mid" },
			{ fx = "PipUp", n = 1 },
		}),
		function()
			local state = newCoop()
			place(state, 5, PROBE, 1, 1)
			local mateDie = place(state, 5, "C01", 2, 2)
			local ownDie = place(state, 6, "C01", 2, 1)
			addEnemy(state, "Grunt", HUGE, 20)
			local mp, own = state.partner.mp, state.mp
			expect(Match.TryCast(state, PROBE, 1), "cast")
			expect(state.partner.mp > mp and state.mp == own, "the teammate got the MP")
			expect(mateDie.pip == 3 and ownDie.pip == 2, "teammate die +1 pip")
			expectEq(Moveset.Speed(mateDie, state.lastNow), Data.Tags.buff.med, "boon on the teammate's dice")
			expectEq(Moveset.Speed(ownDie, state.lastNow), 0, "not on yours")
			local boon = mateDie.boonUntil
			runFor(state, 4.5)
			Match.TryCast(state, PROBE, 1)
			expectEq(Moveset.Speed(mateDie, state.lastNow), Data.Tags.buff.med, "never stacks with itself")
			expect(boon ~= nil and mateDie.boonUntil >= boon, "refreshed")
			local solo = newState()
			place(solo, 5, PROBE, 1)
			local other = place(solo, 6, "C01", 2)
			addEnemy(solo, "Grunt", HUGE, 20)
			local before = solo.mp
			Match.TryCast(solo, PROBE, 1)
			expect(solo.mp > before and other.pip == 3, "Solo: your own board and MP")
			expectEq(solo.board[5].pip, 1, "but never the caster itself")
		end
	)
end)

test("a Duel gives no teammate effects (there is only an opponent)", function()
	withMoves(
		tapProbe({
			{ fx = "MP", cost = "small", mate = true },
			{ fx = "Boon", add = "med", secs = "mid" },
			{ fx = "PipUp", n = 1 },
		}),
		function()
			local state = newDuel()
			place(state, 5, PROBE, 1, 1)
			local opp = place(state, 5, "C01", 2, 2)
			local own = place(state, 6, "C01", 2, 1)
			addEnemy(state, "Grunt", HUGE, 20)
			local mp1, mp2 = state.mp, state.partner.mp
			Match.TryCast(state, PROBE, 1)
			expect(state.mp == mp1 and state.partner.mp == mp2, "no MP moves")
			expect(opp.pip == 2 and own.pip == 2 and opp.boonUntil == nil, "no boon, no pips")
		end
	)
end)

-- Duel pressure -------------------------------------------------------------------------------------

test("Duel budget: immunity after a move, halving above the meter threshold, uptime capped at 30% of 10 s", function()
	local victim = { mp = 0 }
	local scale, secs = Duel.Allow(victim, "Lock", 1.5, 0)
	expect(scale == 1 and secs == 1.5, "first lock")
	expect(Duel.Allow(victim, "Lock", 1.5, 2) == nil, "immune to the same kind for 3 s after it ends")
	scale, secs = Duel.Allow(victim, "Lock", 1.5, 4.6)
	expect(scale == 1 and secs == 1.5, "open again " .. tostring(secs))
	expect(Duel.Allow(victim, "Lock", 1.5, 9.5) == nil, "uptime budget spent: 3 s in 10 s")
	expect(Duel.Allow(victim, "Lock", 1.5, 15) ~= nil, "and it recovers as the window slides")
	local fresh = { mp = 0 }
	Duel.Allow(fresh, "Swap", 0, 0)
	Duel.Allow(fresh, "PipDown", 0, 0)
	Duel.Allow(fresh, "Grunts", 0, 0)
	local half = Duel.Allow(fresh, "Drain", 0, 0)
	expectEq(half, 0.5, "the 4th move in a burst is halved")
	local later = Duel.Allow(fresh, "Haste", 0, 100)
	expectEq(later, 1, "the meter decays")
end)

local function duelCast(effects, setupFn)
	local result
	withMoves(tapProbe(effects), function()
		local state = newDuel()
		place(state, 5, PROBE, 1, 1)
		addEnemy(state, "Grunt", HUGE, 20, nil, 1)
		if setupFn then
			setupFn(state)
		end
		result = state
		expect(Match.TryCast(state, PROBE, 1), "cast")
	end)
	return result
end

test("Duel lock: locks unlocked opponent dice for a short time; the second cast is immune; lives untouched", function()
	local state = duelCast({ { fx = "DLock", n = 2, secs = "short" } }, function(s)
		for cell = 1, 4 do
			place(s, cell, "C01", 1, 2)
		end
	end)
	local locked = 0
	for _, die in state.partner.board do
		if die and die.lockedUntil and die.lockedUntil > state.lastNow then
			locked += 1
		end
	end
	expectEq(locked, 2)
	local rec = markers(state, PROBE .. ".t")[1]
	expect(rec.Pr and rec.Pr.Kind == "Lock" and rec.Pr.Seat == 2 and #rec.Pr.Cells == 2, "the Pr marker")
	expectEq(state.lives, state.partner.lives, "no life damage")
	runFor(state, 4.2)
	Match.TryCast(state, PROBE, 1)
	local again = 0
	for _, die in state.partner.board do
		if die and die.lockedUntil and die.lockedUntil > state.lastNow then
			again += 1
		end
	end
	expectEq(again, 0, "the same move cannot land again at once")
end)

test("Duel pip-down: lowers the highest pips by one, never below 1, never removes a die", function()
	local state = duelCast({ { fx = "DPipDown", n = 2 } }, function(s)
		place(s, 1, "C01", 5, 2)
		place(s, 2, "C02", 3, 2)
		place(s, 3, "C03", 1, 2)
	end)
	local b = state.partner.board
	expect(b[1].pip == 4 and b[2].pip == 2 and b[3].pip == 1, "highest first: " .. b[1].pip .. b[2].pip .. b[3].pip)
end)

test("Duel Grunts, drain and speed pressure; drain never goes below one summon", function()
	local state = duelCast({ { fx = "DGrunts", n = 3, hpMul = 0.5 }, { fx = "DDrain", cost = "big" } }, function(s)
		s.partner.mp = 100
	end)
	expectEq(#state.pending, 3, "three Grunts walk into their lane")
	expectEq(state.pending[1].seat, 2)
	expect(state.partner.mp >= Formulas.SummonCost(state.partner.summons), "never below one summon")
	expect(state.partner.mp < 100, "drained")
	local poor = duelCast({ { fx = "DDrain", cost = "big" } }, function(s)
		s.partner.mp = 1
	end)
	expectEq(poor.partner.mp, 1, "a poor seat loses nothing")
	local fast
	local state2 = duelCast({ { fx = "DHaste", amount = "med", secs = "short" } }, function(s)
		fast = addEnemy(s, "Grunt", HUGE, 30, 5, 2)
	end)
	expect(
		fast.rush and math.abs(fast.speed - 5 * (1 + Data.Tags.buff.med)) < 1e-6,
		"enemy speed pressure on their lane"
	)
	local mine = state2.enemies[1]
	expect(mine.rush == nil, "never on your own lane")
	runFor(state2, 2)
	expect(fast.rush == nil and math.abs(fast.speed - 5) < 1e-6, "and it ends")
end)

test("Duel silence stops the opponent's special moves and Tap, but not their base attack", function()
	withMoves({ probe("Hit", { id = "h" }) }, function()
		local state = newDuel()
		place(state, 5, PROBE, 1, 2)
		place(state, 6, "C01", 7, 1)
		addEnemy(state, "Grunt", HUGE, 20, nil, 2)
		runFor(state, 2)
		local free = #markers(state, PROBE .. ".h")
		expect(free >= 1, "fires normally")
		state.partner.silencedUntil = state.lastNow + 5
		runFor(state, 3)
		expectEq(#markers(state, PROBE .. ".h"), free, "silenced: no special move")
		local shots = 0
		for _, rec in state.out.F do
			if rec.Type == PROBE and rec.Id ~= 0 then
				shots += 1
			end
		end
		expect(shots > free, "the base attack kept shooting")
	end)
	local state = duelCast({ { fx = "DSilence", secs = "short" } })
	expect(state.partner.silencedUntil > state.lastNow, "DSilence silences the opponent seat")
	place(state, 5, "C03", 7, 2)
	addEnemy(state, "Grunt", HUGE, 20, nil, 2)
	expectEq(select(2, Match.TryCast(state, "C03", 2)), "Cooldown", "a silenced seat cannot tap")
end)

test("Duel swap exchanges two opponent dice (ids kept); no effect outside a Duel", function()
	local state = duelCast({ { fx = "DSwap" } }, function(s)
		place(s, 1, "C01", 4, 2)
		place(s, 2, "C02", 2, 2)
	end)
	local b = state.partner.board
	expect(b[1].type == "C02" and b[2].type == "C01" and b[1].pip == 2, "swapped")
	expect(b[1].id ~= b[2].id, "ids stay distinct")
	withMoves(
		tapProbe({
			{ fx = "DLock", n = 2, secs = "short" },
			{ fx = "DSilence", secs = "short" },
			{ fx = "DGrunts", n = 2 },
		}),
		function()
			local solo = newState()
			place(solo, 5, PROBE, 1)
			addEnemy(solo, "Grunt", HUGE, 20)
			expect(Match.TryCast(solo, PROBE, 1), "cast")
			expectEq(#solo.pending, 0, "no opponent, no Grunts")
		end
	)
end)

test(
	"Evo 2 effects need the stage: a Duel Collapse speeds the opponent lane only with Evo 2 (S02 Grunts likewise)",
	function()
		local function collapse(evo)
			local state = newDuel()
			place(state, 5, "M01", 7)
			state.evo = { M01 = evo, S02 = evo }
			local theirs = addEnemy(state, "Grunt", HUGE, 30, 5, 2)
			addEnemy(state, "Grunt", HUGE, 20, nil, 1)
			Match.TryCast(state, "M01", 1)
			return theirs
		end
		expect(collapse(2).rush ~= nil, "Evo 2 pressure")
		expect(collapse(1).rush == nil and collapse(0).rush == nil, "none below Evo 2")
		local function army(evo)
			local state = newDuel()
			place(state, 5, "S02", 7)
			state.evo = { S02 = evo }
			state.meters = { S02 = { arise = HUGE } }
			addEnemy(state, "Grunt", 1, 40, nil, 1)
			addEnemy(state, "Grunt", HUGE, 20, nil, 1)
			runFor(state, DT)
			return #state.pending
		end
		expectEq(army(2), 1, "a weaker copy walks into their lane")
		expectEq(army(1), 0)
		expectEq(army(0), 0)
	end
)

-- Statuses and replication -------------------------------------------------------------------------

test("Weak and Stun have status stamps, strip ids and icons", function()
	local enemy = { weak = { mul = 1.5, at = 20 }, stunUntil = 15 }
	local out = Stamps.Build(enemy, 10, 2)
	expectEq(out.Wk, 22, "weak end (with the pause offset)")
	expectEq(out.Sn, 17, "stun end")
	expectEq(Stamps.Build({ weak = { mul = 2, at = 5 } }, 10, 0).Wk, nil, "ended: no field")
	local st = {}
	EnemyStatus.Apply(st, out, true)
	local ids = {}
	for _, s in EnemyStatus.Active(st, 10, 6) do
		ids[s.id] = true
	end
	expect(ids.weak and ids.stun, "both show on the strip")
	expect(StatusIcons.weak.Glyph and StatusIcons.stun.Glyph, "icon data exists")
	local state = newState()
	place(state, 5, "C03", 7)
	local grunt = addEnemy(state, "Grunt", HUGE, 20)
	Match.TryCast(state, "C03", 1)
	local record
	for _, h in state.out.H do
		if h.Id == grunt.id then
			record = h
		end
	end
	expect(record and record.Sn and record.Sn > state.lastNow, "the H record carries the stun end")
end)

test("marker contract: every Mv record has Id 0, Seat, Type, Ids and (when set) the Pr / Sh / Gt extras", function()
	local state = newState()
	place(state, 5, "M01", 3)
	addEnemy(state, "Grunt", HUGE, 50)
	addEnemy(state, "Grunt", HUGE, 44)
	runFor(state, 3)
	local seen = 0
	for _, rec in state.out.F do
		if rec.Mv then
			seen += 1
			expect(rec.Id == 0 and rec.Seat == 1 and rec.Type == "M01" and type(rec.Ids) == "table", rec.Mv)
		end
	end
	expect(seen >= 2, "markers were emitted")
end)

-- Determinism and a full match -----------------------------------------------------------------------

local function smoke(deck, seconds)
	local state = Match.New(7, Random.new(7), 0, deck)
	state.infiniteHpMul, state.critChance = 1, 0
	local t = 0
	for step = 1, math.floor(seconds / DT) do
		t += DT
		if step % 5 == 0 then
			local empties = Board.EmptyCells(state.board)
			if #empties > 0 and state.mp >= Formulas.SummonCost(state.summons) then
				Match.TrySummon(state, 1)
			end
		end
		if step % 50 == 0 then
			for _, die in state.board do
				if die and die.pip < 7 then
					die.pip += 1 -- the sim-less shortcut to pip 7: the rows are what is under test
				end
			end
		end
		Match.Step(state, t)
		if state.phase ~= "Playing" then
			break
		end
	end
	return state
end

local function digest(state)
	local parts = { state.wave, state.kills, math.floor(state.damageDealt or 0), state.lives }
	for key, s in state.mvStats or {} do
		table.insert(parts, key .. "=" .. s.n .. "/" .. math.floor(s.dmg))
	end
	table.sort(parts, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return table.concat(parts, "|")
end

test("full-match smoke with M01 and S02: their moves fire, state stays sane, and two runs match exactly", function()
	local deck = { "M01", "S02", "C01", "C02", "C03" }
	local a, b = smoke(deck, 240), smoke(deck, 240)
	expectEq(digest(a), digest(b), "deterministic")
	expect(a.wave >= 3, "the match advanced: wave " .. a.wave)
	for _, id in { "M01.gather", "M01.red", "S02.raise" } do
		expect(a.mvStats and a.mvStats[id] and a.mvStats[id].n > 0, id .. " fired")
	end
	for _, rec in a.out.F do
		expect(rec.Mv == nil or type(rec.Mv) == "string", "marker names are strings")
	end
	expect(#(a.shadows or {}) <= 3, "the shadow cap holds")
end)

test("old behaviour holds: a deck without M01 / S02 emits no Phase 2 markers and creates no shadows", function()
	local state = smoke(Dice.Deck, 60)
	expect(state.shadows == nil, "no shadows")
	for _, rec in state.out.F do
		expect(rec.Sh == nil and rec.Pr == nil and rec.Gt == nil, "no extras")
	end
end)
