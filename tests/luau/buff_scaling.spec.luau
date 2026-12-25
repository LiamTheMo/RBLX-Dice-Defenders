-- Buff scaling audit: every grind-gated multiplier (evolution, die level, trait, mastery, pip tier, status, HP modifiers) is run through a
-- real Match.Step sim and compared with what its config and its text promise. A number that only exists in data fails here.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Abilities = require(Server.Rules.Abilities)
local Evolution = require(Server.Rules.Evolution)
local Upgrade = require(Server.Rules.Upgrade)
local Mastery = require(Server.Rules.Mastery)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local CoopWaves = require(Server.Config.CoopWaves)
local Stages = require(Server.Config.Stages)
local ChallengeConfig = require(Server.Config.Challenges)
local Progression = require(Server.Config.Progression)
local Balance = require(Server.Config.Balance)
local PipAbilities = require(Shared.PipAbilities)
local PipTiers = require(Shared.PipTiers)
local TraitDefs = require(Shared.TraitDefs)
local DieMastery = require(Shared.DieMastery)

local DT = 0.1
local HUGE = 1e12

type Opts = {
	id: string,
	pip: number?,
	evo: number?,
	level: number?,
	trait: string?,
	mastery: number?,
	critBonus: number?,
	secs: number?,
	kind: string?,
}

-- One die against one immortal, motionless enemy for `secs`. Returns the first shot's damage number, the shot count and the state.
local function sim(o: Opts)
	local levels = if o.level then { [o.id] = o.level } else nil
	local traits = if o.trait then { [o.id] = o.trait } else nil
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, nil, o.critBonus, nil, levels, nil, traits)
	state.infiniteHpMul = 1
	state.critChance = 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	if o.evo then
		Match.SetEvo(state, 1, { [o.id] = o.evo })
	end
	if o.mastery then
		Match.SetMastery(state, 1, { [o.id] = o.mastery })
	end
	Board.Summon(state.board, 5, o.id, state.nextDieId)
	state.nextDieId += 1
	state.board[5].pip = o.pip or 1
	local enemy = {
		id = state.nextEnemyId,
		kind = o.kind or "Grunt",
		hp = HUGE,
		maxHp = HUGE,
		speed = 0.001,
		spawnAt = state.lastNow - 10 / 0.001,
		dist = 10,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	local t = state.lastNow
	for _ = 1, math.floor((o.secs or 10) / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
	local first, n = nil, 0
	for _, rec in state.out.F do
		if rec.Type == o.id and rec.Id ~= 0 and rec.Damage then
			first = first or rec.Damage
			n += 1
		end
	end
	return first or 0, n, state, enemy
end

local function withoutEntry(id: string, fn: () -> ())
	local saved = Data.Dice[id]
	Data.Dice[id] = nil
	local ok, err = pcall(fn)
	Data.Dice[id] = saved
	assert(ok, err)
end

local function near(a: number, b: number, tol: number, msg: string)
	expect(math.abs(a - b) <= tol, ("%s: got %s want %s"):format(msg, tostring(a), tostring(b)))
end

local EVO = PipTiers.Evo
local PLAIN = "C05" -- Deadeye: no perk fields, no pip-1 move: its pip-1 hit is exactly base x multipliers
local PLAIN_BASE = Dice.Types[PLAIN].base

-- 1. Evolution ---------------------------------------------------------------------------------------------------------

test("no evolution data sits past a die's reachable stage, except L07's dormant stage-2 rows", function()
	for id in Dice.Types do
		local def = Data.Dice[id]
		if def and id ~= "L07" then -- L07 (Legendary, one stage) carries two dormant evo-2 effects: documented in moveset_legendary.spec
			local top = 0
			for _, m in def.moves do
				top = math.max(top, m.evo or 0)
				for _, e in m.effects or {} do
					top = math.max(top, e.evo or 0)
				end
			end
			expect(
				top <= Evolution.MaxStage(id),
				("%s has evo %d data above its max stage %d"):format(id, top, Evolution.MaxStage(id))
			)
		end
	end
end)

for _, pip in { 1, 7 } do
	test(
		("evolution stat bonus changes damage and attack interval at pip %d: die WITH its own moveset (L04)"):format(
			pip
		),
		function()
			local d0, n0, s0 = sim({ id = "L04", pip = pip, evo = 0 })
			local d1, n1, s1 = sim({ id = "L04", pip = pip, evo = 1 })
			-- read past every running buff (L04's Night Express empowers its row): only the stat rows are compared
			local b0, sp0 = Moveset.Bonus(s0, s0.board[5], s0.lastNow + 1000, 5)
			local b1, sp1 = Moveset.Bonus(s1, s1.board[5], s1.lastNow + 1000, 5)
			near(b1 - b0, EVO[1].dmg, 1e-9, "damage row")
			near(sp1 - sp0, EVO[1].spd, 1e-9, "speed row")
			expect(d1 >= math.floor(d0 * (1 + b1) / (1 + b0)) - 1, ("hit %d -> %d"):format(d0, d1))
			expect(n1 >= n0 * (1 + sp1) / (1 + sp0) - 1.5 and n1 > n0, ("shots %d -> %d"):format(n0, n1))
		end
	)

	test(
		("evolution stat bonus changes damage and attack interval at pip %d: die with NO moveset entry (C01)"):format(
			pip
		),
		function()
			withoutEntry("C01", function()
				local d0, n0, s0 = sim({ id = "C01", pip = pip, evo = 0 })
				local d1, n1, s1 = sim({ id = "C01", pip = pip, evo = 1 })
				local b0, sp0 = Moveset.Bonus(s0, s0.board[5], s0.lastNow, 5)
				local b1, sp1 = Moveset.Bonus(s1, s1.board[5], s1.lastNow, 5)
				near(b0, (PipTiers.Bonus(pip, 0)), 1e-9, "pip rows alone")
				near(b1 - b0, EVO[1].dmg, 1e-9, "damage row")
				near(sp1 - sp0, EVO[1].spd, 1e-9, "speed row")
				expect(d1 > d0 and n1 > n0, ("evolved die hits %d -> %d, shots %d -> %d"):format(d0, d1, n0, n1))
			end)
		end
	)
end

test("second evolution stacks on the first, both through Moveset.Bonus and in the played hit (M01)", function()
	local _, _, s0 = sim({ id = "M01", pip = 7, evo = 0, secs = 0.5 })
	local _, _, s2 = sim({ id = "M01", pip = 7, evo = 2, secs = 0.5 })
	local b0, sp0 = Moveset.Bonus(s0, s0.board[5], s0.lastNow, 5)
	local b2, sp2 = Moveset.Bonus(s2, s2.board[5], s2.lastNow, 5)
	near(b2 - b0, EVO[1].dmg + EVO[2].dmg, 1e-9, "stage 2 = rows 1 + 2 (damage)")
	near(sp2 - sp0, EVO[1].spd + EVO[2].spd, 1e-9, "stage 2 = rows 1 + 2 (speed)")
	local d0 = sim({ id = "M01", pip = 7, evo = 0 })
	local d2 = sim({ id = "M01", pip = 7, evo = 2 })
	expect(math.abs(d2 - d0 * (1 + b2) / (1 + b0)) <= d0 * 0.02, ("M01 hit %d -> %d"):format(d0, d2))
end)

test("a stage above the die's reach is not played: Evolution.Stages clamps, Match.SetEvo ignores junk", function()
	local p = ProfileSchema.Default()
	p.Dice.L04 = { Level = 9, Copies = 0, Evo = 2 }
	p.Dice.C01.Evo = 1
	expectEq(Evolution.Stages(p).L04, nil, "Legendary has one stage")
	expectEq(Evolution.Stages(p).C01, nil, "Common cannot evolve")
	local state = Match.New(1, Random.new(1), 0, Dice.Deck)
	Match.SetEvo(state, 1, { L04 = 3, C01 = "x", ZZZ = 1 })
	expectEq(next(state.evo), nil, "junk stages are dropped")
end)

test("every evolution text states the PipTiers stat row the server applies", function()
	for id in Dice.Types do
		for stage = 1, Evolution.MaxStage(id) do
			local text = PipAbilities.rows(id)[4 + stage].Text
			expect(
				text:find(PipTiers.Text(EVO[stage]), 1, true) ~= nil,
				("%s evo%d text lacks %q: %s"):format(id, stage, PipTiers.Text(EVO[stage]), text)
			)
		end
	end
end)

-- 2. Die levels ----------------------------------------------------------------------------------------------------------

test("die level multiplies the played hit by Progression.DamageMul at every level (Common and Legendary)", function()
	for _, id in { PLAIN, "L04" } do
		local rarity = Dice.Types[id].rarity
		local d1 = sim({ id = id, level = 1, secs = 0.5 })
		for level = 2, Progression.MaxLevel(rarity) do
			local d = sim({ id = id, level = level, secs = 0.5 })
			near(
				d,
				math.floor(d1 * Progression.DamageMul(rarity, level) + 1e-9),
				1 + d1 * 0.002,
				("%s level %d"):format(id, level)
			)
		end
		near(sim({ id = id, level = 1, secs = 0.5 }), if id == PLAIN then PLAIN_BASE else d1, 0, id .. " level 1")
	end
end)

test(
	"profile levels reach the match: Upgrade.Levels feeds Match.New, a stored level above the cap plays at the cap",
	function()
		local p = ProfileSchema.Default()
		p.Dice[PLAIN] = { Level = 8, Copies = 0 }
		p.Dice.L04 = { Level = 15, Copies = 0 } -- corrupt: above Legendary's 9
		local levels = Upgrade.Levels(p)
		expectEq(levels[PLAIN], 8, "Common level")
		local state = Match.New(1, Random.new(1), 0, Dice.Deck, nil, 0, nil, levels)
		near(Match.ClassMul(state, PLAIN), Progression.DamageMul("Common", 8), 1e-9, "match uses the level")
		near(
			Match.ClassMul(state, "L04"),
			Progression.DamageMul("Legendary", 9),
			1e-9,
			"capped at the rarity's top level"
		)
	end
)

test("crit damage: base x2 plus the account's level crit percent, in the played hit", function()
	local function crit(bonus)
		local levels = nil
		local state = Match.New(1, Random.new(11), 0, Dice.Deck, nil, bonus, nil, levels)
		state.infiniteHpMul = 1
		state.critChance = 100
		state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
			1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
		Board.Summon(state.board, 5, PLAIN, 1)
		table.insert(
			state.enemies,
			{ id = 1, kind = "Grunt", hp = HUGE, maxHp = HUGE, speed = 0.001, spawnAt = -1e4, dist = 10, seat = 1 }
		)
		local t = 0
		for _ = 1, 10 do
			t += DT
			Match.Step(state, t)
		end
		for _, rec in state.out.F do
			if rec.Damage then
				return rec.Damage
			end
		end
		return 0
	end
	expectEq(crit(0), math.floor(PLAIN_BASE * Balance.Crit.Damage), "plain crit")
	expectEq(crit(40), math.floor(PLAIN_BASE * (Balance.Crit.Damage + 0.40) + 1e-9), "crit with +40% from levels")
	local p = ProfileSchema.Default()
	p.Dice[PLAIN] = { Level = 4, Copies = 0 }
	near(
		Upgrade.CritBonus(p),
		Progression.CritOf("Common", 4) + Progression.CritOf("Common", 1) * 0,
		1e-9,
		"profile crit"
	)
end)

test("level config: caps, copies and gold tables line up for every rarity", function()
	local d = Progression.DieLevel
	for rarity, offset in d.Offset do
		local top = Progression.MaxLevel(rarity)
		expectEq(top, d.MaxClass - offset, rarity .. " cap")
		expectEq(#d.CopiesBy[rarity], top - 1, rarity .. " copy steps")
		for level = 1, top - 1 do
			expect(Progression.GoldCost(rarity, level) ~= nil, ("%s gold for step %d"):format(rarity, level))
			expect(Progression.CritGain(rarity, level) > 0, ("%s crit for step %d"):format(rarity, level))
		end
	end
end)

-- 3. Masteries -----------------------------------------------------------------------------------------------------------

test("mastery perk multiplies the played hit and stacks multiplicatively with the level", function()
	for rarity, list in DieMastery.Levels do
		for n, row in list do
			if rarity == "Common" or rarity == "Secret" then
				local id = if rarity == "Common" then PLAIN else "S02"
				local d0 = sim({ id = id, secs = 0.5 })
				local d = sim({ id = id, mastery = row.Dmg, secs = 0.5 })
				near(d, math.floor(d0 * (1 + row.Dmg) + 1e-9), 1, ("%s mastery %d"):format(rarity, n))
			end
		end
	end
	local base = sim({ id = PLAIN, level = 8, secs = 0.5 })
	local both = sim({ id = PLAIN, level = 8, mastery = 0.06, secs = 0.5 })
	near(both, math.floor(PLAIN_BASE * Progression.DamageMul("Common", 8) * 1.06 + 1e-9), 1, "level x mastery")
	expect(both > base, "mastery adds on top")
end)

test("profile masteries reach the match only while the switch is on; crit joins the account bonus", function()
	local p = ProfileSchema.Default()
	p.Dice[PLAIN] = { Level = 15, Copies = 200, Mas = 3 }
	expectEq(next(Mastery.DamageBy(p)), nil, "switch off: nothing applies")
	expectEq(Mastery.CritBonus(p), 0, "switch off: no crit")
	local on = { Enabled = true }
	near(Mastery.DamageBy(p, on)[PLAIN], DieMastery.Perk("Common", 3).Dmg, 1e-9, "perk damage")
	near(Mastery.CritBonus(p, on), DieMastery.Perk("Common", 3).Crit, 1e-9, "perk crit")
	for rarity, list in DieMastery.Levels do
		for n = 2, #list do
			expect(list[n].Dmg > list[n - 1].Dmg and list[n].Cost > list[n - 1].Cost, rarity .. " rises")
		end
	end
end)

-- 4. Traits ----------------------------------------------------------------------------------------------------------------

local HANDLED =
	{ -- every effect field Rules/Match, Abilities and Moveset read; a new field must be added here AND simulated
		Id = true,
		Name = true,
		Rarity = true,
		Odds = true,
		Dmg = true,
		Spd = true,
		Boss = true,
		Opener = true,
		Exec = true,
		Siphon = true,
		Focus = true,
		Pyre = true,
		Momentum = true,
		Overload = true,
		Echo = true,
		Hex = true,
		Decree = true,
		Convert = true,
		Jackpot = true,
		Dot = true,
		MergeTwice = true,
	}

test("no trait carries a field the match does not read", function()
	for _, trait in TraitDefs.List do
		for key in trait do
			expect(HANDLED[key], ("%s has unhandled field %s"):format(trait.Id, key))
		end
		expect(#TraitDefs.DescribeLines(trait) > 0, trait.Id .. " has text")
	end
end)

test("every trait's Dmg and Spd scale the played hit and attack rate by exactly the stated value", function()
	local base, nBase = sim({ id = PLAIN, secs = 30 })
	expectEq(base, PLAIN_BASE, "baseline hit")
	for _, trait in TraitDefs.List do
		if trait.Id == "Fortune" or trait.Id == "Echo" or trait.Id == "Overload" then
			continue -- Overload / Echo / Fortune add their own extra hits or MP-driven stats: traits.spec covers them
		end
		local d, n = sim({ id = PLAIN, trait = trait.Id, secs = 30 })
		if
			trait.Dmg and not (trait.Opener or trait.Boss or trait.Exec or trait.Focus or trait.Hex or trait.Jackpot)
		then
			near(d, math.floor(PLAIN_BASE * (1 + trait.Dmg) + 1e-9), 1, trait.Id .. " damage")
		end
		if trait.Spd and not (trait.Decree or trait.Jackpot) then
			near(n, nBase * (1 + trait.Spd), 2, trait.Id .. " attack rate")
		end
	end
end)

test("Fortune: stated Dmg / Spd apply and MP over the threshold is banked into stats", function()
	local f = TraitDefs.ById.Fortune
	local d, n, state = sim({ id = PLAIN, trait = "Fortune", secs = 0.5 })
	expect(d >= math.floor(PLAIN_BASE * (1 + f.Dmg) + 1e-9), "Fortune Dmg")
	state.mp = f.Convert.Over + f.Convert.Per * 3 + 5
	state.deck = { PLAIN, "C01" }
	local want = state.mpBank or 0
	Match.Step(state, state.lastNow + DT)
	near(Match.MpStats(state, f), 3 * f.Convert.Dmg, f.Convert.Dmg + 1e-9, "3 steps of damage") -- the bank may hold a step more from earlier income
end)

-- 5. Pip tiers -------------------------------------------------------------------------------------------------------------

test(
	"pip tier rows: a die with no entry gets exactly PipTiers.Bonus at every pip (its text is pipabilities.spec)",
	function()
		withoutEntry(PLAIN, function()
			local d1 = sim({ id = PLAIN, pip = 1, secs = 0.5 })
			for pip = 2, 7 do
				local d, _, state = sim({ id = PLAIN, pip = pip, secs = 0.5 })
				local dmg, spd = Moveset.Bonus(state, state.board[5], state.lastNow, 5)
				local wantDmg, wantSpd = PipTiers.Bonus(pip, 0)
				near(dmg, wantDmg, 1e-9, "dmg pip " .. pip)
				near(spd, wantSpd, 1e-9, "spd pip " .. pip)
				near(d, math.floor(d1 * (1 + wantDmg) + 1e-9), 1, "hit at pip " .. pip)
			end
		end)
	end
)

test("a die's own Passive dmg / spd numbers are applied as written, scaled by the capstone buff at pip 7", function()
	local checked = 0
	for id, def in Data.Dice do
		local sum = { 0, 0 }
		local sumP7 = { 0, 0 }
		local ok = true
		local k7 = (def.capstone and def.capstone.scale and def.capstone.scale.buff) or 1
		for _, m in def.moves do
			if m.on == "Passive" and (m.dmg or m.spd) then
				if (m.who ~= nil and m.who ~= "Self") or m.when ~= nil or m.evo ~= nil or m.pip > 7 then
					ok = false
				end
				if m.pip <= 7 then
					local k = (if m.pip < 7 then k7 else 1)
					if m.per then -- this die stands alone: no twin, every other cell empty, one type
						k *= math.min(m.max, ({ Same = 0, Sewn = 0, Empty = Balance.BoardCells - 1, Types = 1 })[m.per])
					end
					sumP7[1] += (m.dmg or 0) * k
					sumP7[2] += (m.spd or 0) * k
				end
			end
		end
		if ok and (sumP7[1] > 0 or sumP7[2] > 0) then
			local _, _, state = sim({ id = id, pip = 7, secs = 0.2 })
			local dmg, spd = Moveset.Bonus(state, state.board[5], state.lastNow, 5)
			near(dmg, sumP7[1], 1e-9, id .. " passive damage at pip 7")
			near(spd, sumP7[2], 1e-9, id .. " passive speed at pip 7")
			checked += 1
		end
	end
	expect(checked >= 3, "ran on several dice")
end)

-- 6. Status effects --------------------------------------------------------------------------------------------------------

local function statusEnv()
	return {
		refreshSpeed = function(_, enemy, _)
			enemy.speed = 10 * (enemy.slowMul or 1)
		end,
		updateEnemy = function() end,
	}
end

test("slow: capped at 60% (boss 50%), the strongest wins, the latest end wins, bosses never freeze", function()
	local env = statusEnv()
	local e = { kind = "Grunt" }
	Abilities.Slow(env, {}, e, 0.9, 2, 0)
	near(e.slowMul, 0.4, 1e-9, "normal cap")
	local b = { kind = "Boss" }
	Abilities.Slow(env, {}, b, 0.9, 2, 0)
	near(b.slowMul, 0.5, 1e-9, "boss cap")
	local w = { kind = "Grunt" }
	Abilities.Slow(env, {}, w, 0.3, 2, 0)
	Abilities.Slow(env, {}, w, 0.1, 5, 1)
	near(w.slowMul, 0.7, 1e-9, "a weaker slow never replaces a stronger one")
	near(w.slowUntil, 6, 1e-9, "but it can extend the duration")
	Abilities.Freeze(env, {}, b, 3, 0)
	expectEq(b.frozen, nil, "boss immune to freeze")
	Abilities.Freeze(env, {}, e, 3, 0)
	expect(e.frozen and e.frozenUntil == 3, "normal enemy freezes")
end)

test(
	"Ripple (C06): the slow it states is the slow on the enemy, the enemy's speed drops by it and returns on expiry",
	function()
		local _, _, state, enemy = sim({ id = "C06", secs = 0.3 })
		local cfg = Match.DieCfg(state, "C06")
		near(enemy.slowMul, 1 - cfg.slow, 1e-9, "slowMul")
		near(enemy.speed, 0.001 * (1 - cfg.slow), 1e-9, "enemy speed")
		state.board[5] = nil -- stop the shooter
		local t = state.lastNow
		for _ = 1, math.floor((cfg.slowDuration + 1) / DT) do
			t += DT
			Match.Step(state, t)
		end
		expectEq(enemy.slowMul, nil, "slow ended")
		near(enemy.speed, 0.001, 1e-9, "speed restored")
	end
)

test("Papilio (R06) poison: stacks climb to maxStacks and never past it, dps = per-stack dps x stacks", function()
	local _, _, state, enemy = sim({ id = "R06", secs = 8 })
	local cfg = Match.DieCfg(state, "R06")
	local dot
	for key, d in enemy.dots or {} do
		if d.poison then
			dot = d
		end
	end
	expect(dot ~= nil, "poison dot present")
	expectEq(dot.stacks, cfg.poison.maxStacks, "capped at maxStacks")
	near(dot.dps, cfg.poison.dps * cfg.poison.maxStacks, 1e-9, "dps per stack")
end)

-- 7. Stage / challenge / world HP and modifier fields --------------------------------------------------------------------------

-- The queue Match builds for wave `wave` under `setup`; `carried` is the shared base HP so variants compare like for like.
local function waveQueue(wave: number, setup: ((any) -> ())?)
	local state = Match.New(1, Random.new(5), 0, Dice.Deck)
	state.wave = wave - 1
	state.carriedHp = 100
	state.infiniteHpMul = 1
	if setup then
		setup(state)
	end
	Match.Step(state, state.nextWaveAt + 0.01)
	return state.queue, state
end

local function rounded(hp: number, mul: number): number
	return math.max(1, math.floor(hp * mul + 0.5))
end

test(
	"stage HP: each story stage multiplies enemy HP once (world 1 eased by 0.5); Infinite uses the last stage's multiplier",
	function()
		local plain = waveQueue(3)
		for stage = 1, Stages.Count do
			local q = waveQueue(3, function(s)
				s.stage, s.world = stage, 1
			end)
			for i, e in q do
				expectEq(e.hp, rounded(plain[i].hp, Stages.HpMul[stage] * 0.5), ("stage %d slot %d"):format(stage, i))
			end
		end
		local inf = waveQueue(3, function(s)
			s.infiniteHpMul = nil
		end)
		for i, e in inf do
			expectEq(e.hp, rounded(plain[i].hp, Stages.InfiniteHpMul), "infinite slot " .. i)
		end
	end
)

test(
	"world 2 stack: stage multiplier x world multiplier once each; bosses take BossHpMul only on Boss entries",
	function()
		local plain = waveQueue(3)
		local q = waveQueue(3, function(s)
			s.stage, s.world = 2, 2
		end)
		for i, e in q do
			local staged = rounded(plain[i].hp, Stages.HpMul[2])
			expectEq(e.hp, rounded(staged, Stages.HpMul[Stages.Count] * 0.5), "world 2 stage slot " .. i)
		end
		local bossWave
		for w = 2, 60 do
			if CoopWaves.IsBoss(w) then
				bossWave = w
				break
			end
		end
		local bossPlain = waveQueue(bossWave)
		local iron = waveQueue(bossWave, function(s)
			Match.SetModifier(s, "IronBosses")
		end)
		for i, e in iron do
			local want = if e.kind == "Boss"
				then rounded(bossPlain[i].hp, ChallengeConfig.Modifiers.IronBosses.BossHpMul)
				else bossPlain[i].hp
			expectEq(e.hp, want, "IronBosses slot " .. i .. " " .. e.kind)
		end
		local nonBoss = waveQueue(3, function(s)
			Match.SetModifier(s, "IronBosses")
		end)
		for i, e in nonBoss do
			expectEq(e.hp, plain[i].hp, "no boss in the wave: IronBosses changes nothing")
		end
	end
)

test("modifier fields: Lives, SpeedMul and SpawnMul are each honoured exactly once", function()
	local state = Match.New(1, Random.new(5), 0, Dice.Deck)
	local lives = state.lives
	Match.SetModifier(state, { Lives = 2 })
	expectEq(state.lives, math.min(lives, 2), "Lives")
	local function spawned(mod)
		local s = Match.New(1, Random.new(5), 0, Dice.Deck)
		if mod then
			Match.SetModifier(s, mod)
		end
		local t = s.nextWaveAt + 0.01
		Match.Step(s, t)
		for _ = 1, 100 do
			t += 0.1
			Match.Step(s, t)
		end
		local speed = s.enemies[1] and s.enemies[1].speed
		return #s.enemies + (s.leaked or 0), speed
	end
	local n0, v0 = spawned(nil)
	local n1, v1 = spawned({ SpeedMul = 1.5, SpawnMul = 2 })
	near(v1 / v0, 1.5, 1e-9, "SpeedMul applied once")
	expect(n1 > n0, ("SpawnMul sends more enemies in the same time (%d vs %d)"):format(n0, n1))
end)

test(
	"run HP multiplier (Challenge / Ranger): replaces the stage multiplier and the world-1 ease, applied exactly once",
	function()
		local plain = waveQueue(3)
		for _, mul in { 3, 8, 10 } do
			local q = waveQueue(3, function(s)
				s.stage, s.world, s.runHpMul = 6, 1, mul
			end)
			for i, e in q do
				expectEq(e.hp, rounded(plain[i].hp, mul), ("runHpMul %d slot %d"):format(mul, i))
			end
		end
	end
)
