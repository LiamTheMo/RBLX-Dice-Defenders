-- Boss ability library + kits (docs/BOSS_ABILITIES_V2.md, BOSS_ABILITY_AUTHORING.md): every boss of every world has a valid ability list,
-- every id resolves, phases pick deterministically (and equally for both Duel lanes), and the new ops and breakable objects work in Match.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Server.Config.Balance)
local Match = require(Server.Rules.Match)
local BossPrims = require(Server.Rules.BossPrims)
local Board = require(Server.Rules.Board)
local BossAbilities = require(Server.Rules.BossAbilities)
local Dice = require(Server.Config.Dice)
local Layout = require(Shared.Layout)
local Bosses = require(Shared.Bosses)
local Kits = require(Shared.BossKits)
local Lib = require(Shared.BossAbilityLib)
local Worlds = require(Shared.Worlds)

local DT = 0.05

test("the data validates: every op, object, mark, phase and assignment", function()
	local errors = Kits.Validate()
	expectEq(table.concat(errors, "; "), "", "no data errors")
end)

test("every boss of every world has a kit, every ability id resolves, every library entry is used", function()
	local used = {}
	for w = 1, Worlds.Count do
		for _, variant in Bosses.ByWorld[w] do
			local kitName = Kits.KitOf(w, variant)
			expect(kitName ~= nil and Kits.Kits[kitName] ~= nil, `world {w} {variant} has a kit`)
			for _, phase in Kits.Kits[kitName].Phases do
				for _, id in phase.Abilities do
					expect(Kits.Ability(kitName, id) ~= nil, `{kitName}.{id} resolves`)
					used[id] = true
				end
			end
		end
		for _, boss in Worlds.Info[w].ByRole.Boss do -- a boss look's ability field is a rolled variant that has a kit in its world
			expect(Kits.KitOf(w, boss.Ability) ~= nil, "look " .. boss.Id)
		end
	end
	for _, kit in Kits.Kits do -- a retired kit (OrcWarlord, replaced by CrimsonKnight on W1B3) still keeps its abilities in use
		for _, phase in kit.Phases do
			for _, id in phase.Abilities do
				used[id] = true
			end
		end
	end
	for id in Lib.Abilities do
		expect(used[id], "library entry in use: " .. id)
	end
	for _, id in { "PortalSummon", "HammerLock", "DiceShuffle", "GlacialArmor", "WhiteoutPillars", "WhiteoutDive" } do
		expect(Lib.Abilities[id] ~= nil, "legacy ability kept: " .. id)
	end
end)

-- Raid guards share one fight with the bosses after them: two abilities and one turn each.
local GUARDS = { CedarKeeper = true, ScorpionGuard = true, BlackFerryman = true }
test("kit variety: 3-6 distinct abilities per boss, 3 phases and a breakable-object ability in every kit", function()
	for name, kit in Kits.Kits do
		local seen, n, objects = {}, 0, 0
		for _, phase in kit.Phases do
			for _, id in phase.Abilities do
				if not seen[id] then
					seen[id], n = true, n + 1
					objects += if Lib.Abilities[id].Object then 1 else 0
				end
			end
		end
		expect(n >= (if GUARDS[name] then 2 else 3) and n <= 6, `{name} has {n} abilities`)
		expectEq(#kit.Phases, if GUARDS[name] then 2 else 3, name .. " phases")
		expect(objects >= 1, name .. " has a breakable-object ability")
	end
end)

test("World 1 bosses: World 1: the ant king and the orc shaman run their own kits", function()
	expectEq(Kits.KitOf(1, "GoblinKing"), "HiveSovereign", "W1B1 kit")
	expectEq(Kits.KitOf(1, "CursedKing"), "HexWarlord", "W1B2 kit")
	expectEq(Kits.KitOf(3, "GoblinKing"), "HighwayHag", "World 3 keeps its own kit")
	expectEq(select(2, Kits.Pick("HiveSovereign", 0, 0)), "WingGale", "ant signature")
	expectEq(select(2, Kits.Pick("HexWarlord", 0, 0)), "GravityHymn", "orc signature")
	expectEq(Worlds.Look(1, "Boss", "GoblinKing", 1, 1), "W1B1", "look follows the ability")
end)

test("overrides: a kit can retune an ability without touching the library", function()
	local original = Lib.Abilities.FrostSeal.Object.Hits
	Kits.Kits.FrostMatriarch.Overrides.FrostSeal = { Object = { Hits = 9 }, Ops = { [1] = { Dice = 2 } } }
	Kits.Flush()
	local tuned = Kits.Ability("FrostMatriarch", "FrostSeal")
	expectEq(tuned.Object.Hits, 9, "object hits")
	expectEq(tuned.Ops[1].Dice, 2, "op dice")
	expectEq(tuned.Ops[1].Seconds, 10, "untouched fields stay")
	expectEq(Lib.Abilities.FrostSeal.Object.Hits, original, "library unchanged")
	Kits.Kits.FrostMatriarch.Overrides.FrostSeal = nil
	Kits.Flush()
end)

test("Pick: phases follow progress, the list cycles in order, the first phase is the signature ability", function()
	local _, id1 = Kits.Pick("RiftWarden", 0, 0)
	expectEq(id1, "PortalSummon", "phase 1")
	for cast = 0, 5 do
		local _, id = Kits.Pick("RiftWarden", 0.2, cast)
		expectEq(id, "PortalSummon", "phase 1 never changes")
	end
	local p2, a, interval2 = Kits.Pick("RiftWarden", 0.5, 1)
	expectEq(p2, 2, "phase 2")
	expectEq(a, "KnightMuster", "second of phase 2")
	expectEq(interval2, 14, "kit interval")
	local p3, _, interval3 = Kits.Pick("RiftWarden", 0.9, 0)
	expectEq(p3, 3, "phase 3")
	expectEq(interval3, 11, "phase 3 is faster")
end)

test("scheduler: deterministic sequence across phases, next windup never before the clip ends", function()
	local function sequence()
		local st = BossAbilities.New("CourtJester", 0, 77, 1)
		local seen, now, progress = {}, 0, 0
		while now < 90 do
			now += 0.25
			progress = math.min(1, now / 90)
			for _, e in BossAbilities.Tick(st, now, progress) do
				if e.Phase == "cast" then
					table.insert(seen, e.Ability)
				end
			end
		end
		return table.concat(seen, ",")
	end
	local one = sequence()
	expectEq(one, sequence(), "pure")
	expect(
		one:find("ParryStance") ~= nil and one:find("VowMark") ~= nil and one:find("ShadowRanks") ~= nil,
		"uses the whole kit: " .. one
	)
	expectEq(one:sub(1, 10), "BladeRush,", "first cast is the signature")
	local long = BossAbilities.New("CourtJester", 0, 1, 1)
	long.cfg = Kits.Ability("OrcWarlord", "WarBanner") -- 3.8 s clip
	long.castAt = 3
	local events = BossAbilities.Tick(long, 100, 0) -- progress 0: no phase opener pre-empts the timed cast
	expect(events[1].Phase == "windup" and events[1].At == 0, "windup 3 s before the cast")
	expect(long.castAt - long.cfg.CastAt >= 3.8, "next windup starts after the clip ended")
end)

test(
	"phase openers always proc: a crossed HP threshold starts that phase's first ability as soon as nothing is playing",
	function()
		local st = BossAbilities.New("CourtJester", 0, 5, 1)
		local k = st.kit
		local function openerOf(i)
			return k.Phases[i].Abilities[1]
		end
		-- 1 s in, HP jumps past phase 2 and 3 at once: nothing is playing, so phase 2's opener starts now
		local ev = BossAbilities.Tick(st, 1, 1)
		expect(
			ev[1].Phase == "windup" and ev[1].At == 1 and ev[1].Ability == openerOf(2),
			"phase 2 opener starts at once"
		)
		-- while it plays, phase 3 waits; after the clip ends it fires in order
		local seen, now = {}, 1
		while now < 40 do
			now += 0.25
			for _, e in BossAbilities.Tick(st, now, 1) do
				if e.Phase == "cast" then
					table.insert(seen, e.Ability)
				end
			end
		end
		expectEq(seen[1], openerOf(2), "phase 2 opener lands first")
		expectEq(seen[2], openerOf(3), "then phase 3 opener, before the timed list")
		-- a boss that dies never finishes: the caller stops ticking, so no cast event exists (windup only)
		local dead = BossAbilities.New("CourtJester", 0, 5, 1)
		local ev2 = BossAbilities.Tick(dead, 1, 0.7)
		expect(#ev2 == 1 and ev2[1].Phase == "windup", "only the windup is emitted before the cast time")
	end
)

-- Match harness ---------------------------------------------------------------------------------------------------------

local function openMatch(state)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	state.lives = 1e9
	if state.partner then
		state.partner.lives = 1e9
	end
end

local function add(state, kind: string, variant: string?, dist: number, seat: number?, hp: number?)
	local speed = if kind == "Boss" then 3 else 4
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp or 1e9,
		maxHp = hp or 1e9,
		speed = speed,
		spawnAt = state.lastNow - dist / speed,
		dist = dist,
		seat = seat or 1,
		ability = if variant then BossAbilities.New(variant, state.lastNow, 5, state.world) else nil,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function park(state, enemy, dist: number)
	enemy.speed = 0.0001
	enemy.dist = dist
	enemy.spawnAt = state.lastNow - dist / enemy.speed
end

local function run(state, seconds: number)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		Match.Step(state, state.lastNow + DT)
	end
end

local function place(state, cell: number, pip: number, typeId: string?)
	Board.Summon(state.board, cell, typeId or "C01", state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip
	state.board[cell].cd = 0
end

-- A Solo match with a parked boss of `variant` whose next cast is forced to `abilityId` (windup begins on the next step).
local function setup(variant: string, abilityId: string, dice: number?, world: number?)
	local state = Match.New(1, Random.new(4), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, world)
	openMatch(state)
	for cell = 1, dice or 8 do
		place(state, cell, 1 + cell % 6)
	end
	local boss = add(state, "Boss", variant, 0)
	park(state, boss, 30)
	local ab = boss.ability
	ab.cfg = Kits.Ability(ab.kitName, abilityId)
	ab.castAt = state.lastNow + ab.cfg.CastAt + DT / 2
	return state, boss
end

local function records(state, filter)
	local list = {}
	for _, a in Match.TakeOut(state).A do
		if filter(a) then
			table.insert(list, a)
		end
	end
	return list
end

local function silenced(state): { number }
	local cells = {}
	for cell = 1, 15 do
		local die = state.board[cell]
		if die and die.lockedUntil and die.lockedUntil > state.lastNow then
			table.insert(cells, cell)
		end
	end
	return cells
end

test(
	"Silence + Persist object (FrostSeal): the 4 highest-pip dice are sealed, the crystal breaks in 4 hits and frees them",
	function()
		local state, boss = setup("CursedKing", "FrostSeal")
		run(state, 1.3)
		local sealed = silenced(state)
		expectEq(#sealed, 4, "4 dice silenced")
		for _, cell in sealed do
			expect(state.board[cell].pip >= 3, "the top pips go first: " .. state.board[cell].pip)
		end
		expectEq(#state.objects, 1, "one object")
		local obj = state.objects[1]
		expectEq(obj.kind, "IceCrystal", "kind")
		expectEq(obj.hits, 4, "hits")
		expect(table.find(sealed, obj.cell) ~= nil, "it stands on a sealed die")
		expectEq(#Match.ObjectsView(state), 1, "in the snapshot list")
		local hpBefore = boss.hp
		for _ = 1, 3 do
			expect(Match.ObjectHit(state, obj.id), "hit")
		end
		expectEq(#silenced(state), 4, "still sealed after 3 hits")
		expect(Match.ObjectHit(state, obj.id), "4th hit")
		expectEq(#silenced(state), 0, "freed")
		expectEq(#state.objects, 0, "object gone")
		expect(boss.hp < hpBefore and boss.hp > 0, "reward: a non-lethal bite of boss HP")
		expect(not Match.ObjectHit(state, obj.id), "a broken object cannot be hit again")
	end
)

test("Boss penalty sounds distinguish timers, struck dice, breaks and a boss leaving the lane", function()
	local cues =
		require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.CombatAudioCueData)
	for ability, def in
		{
			HairSnare = { "GoblinKing", "HairKnotTighten", 9, 1, 3 },
			HatTrick = { "CursedKing", "PhantomHatVanish", 9, 1, 3 },
			EmberToll = { "GoblinKing", "EmberTollCollect", 7, 2, 3 },
			FateSpiral = { "CourtJester", "FateStrike", 6, 3, 3 },
			PearlShell = { "AvalancheKing", "PearlShellExpire", 9, 1, 4 },
			RootLash = { "BlizzardShaman", "RootKnotExpire", 8, 1, 4 },
			LeechBuds = { "BlizzardShaman", "LeechBudDue", 7, 2, 4 },
			StitchedIdol = { "IceDragon", "SoulIdolExpire", 9, 1, 4 },
			WeighingCut = { "HexEmperor", "HexSealDue", 6, 3, 1 },
			BoneShrine = { "HexEmperor", "BoneShrineExpire", 10, 1, 1 },
		}
	do
		for _, result in { "expire", "breach", "break" } do
			local state, boss = setup(def[1], ability, 8, def[5])
			run(state, boss.ability.cfg.CastAt + 0.1)
			expectEq(#state.objects, 1, ability)
			if result == "breach" then
				boss.speed, boss.spawnAt = 1e6, state.lastNow - 1
			elseif result == "break" then
				local object = state.objects[1]
				for _ = 1, object.hits do
					expect(Match.ObjectHit(state, object.id))
				end
			end
			run(state, def[3])
			local matched = records(state, function(a)
				return cues.BossPenalty(a) == def[2]
			end)
			expectEq(#matched, if result == "expire" then def[4] else 0, ability .. " " .. result)
		end
	end
end)

test("Persist object expires: the seal lapses; OnExpire punishes only while players can break it", function()
	local state = setup("CursedKing", "FrostSeal")
	local grunt = add(state, "Grunt", nil, 10)
	park(state, grunt, 10)
	run(state, 1.3 + 10 + 0.5)
	expectEq(#state.objects, 0, "expired")
	expectEq(#silenced(state), 0, "dice free again")
	local kinds = records(state, function(a)
		return a.Phase == "object"
	end)
	local ops = {}
	for _, a in kinds do
		table.insert(ops, a.Info.Op)
	end
	expectEq(ops[1], "spawn", "spawn record first")
	expectEq(ops[#ops], "expire", "expire last")
	expect(kinds[#kinds].Info.TimedOut, "the client can distinguish OnExpire from quiet cleanup")
	expectEq(grunt.rush ~= nil, Balance.Tap.On, "OnExpire Haste")
end)

test(
	"Cancel object (WarBanner): breaking it before the cast cancels the ability and stuns the boss; leaving it lets the haste land",
	function()
		local function play(breakIt: boolean)
			local state, boss = setup("CourtJester", "WarBanner")
			local grunt = add(state, "Grunt", nil, 10)
			park(state, grunt, 10)
			run(state, 0.1)
			expectEq(#state.objects, 1, "the banner appears at the windup")
			local obj = state.objects[1]
			expect(obj.socket ~= nil, "on a pillar socket")
			local stunned = false
			if breakIt then
				for _ = 1, 3 do
					Match.ObjectHit(state, obj.id)
				end
				stunned = boss.stunned == true
			end
			run(state, 3.2)
			local cast
			for _, a in Match.TakeOut(state).A do
				if a.Phase == "cast" then
					cast = a
				end
			end
			return state, boss, grunt, cast, stunned
		end
		local _, _, grunt, cast, stunned = play(true)
		expect(cast.Info.Cancelled == true, "cancelled")
		expect(grunt.rush == nil, "no haste")
		expect(stunned, "reward: stun")
		local state2, _, grunt2, cast2 = play(false)
		expect(cast2.Info.Cancelled == nil, "lands")
		expect(grunt2.rush ~= nil and grunt2.rush > 1, "haste landed")
		expectEq(#state2.objects, 0, "the banner is consumed at the cast")
	end
)

test("Summon / Heal / ShieldAura / Swap / Shuffle Down ops", function()
	local state = setup("CourtJester", "AntSwarm", 0)
	run(state, 3)
	local n = 0
	for _, e in state.enemies do
		n += if e.summoned then 1 else 0
	end
	expect(n >= 2, "ants walk out: " .. n)
	local s2, b2 = setup("AvalancheKing", "Encore", 0, 2)
	local hurt = add(s2, "Grunt", nil, 28)
	hurt.maxHp, hurt.hp = 100, 10
	park(s2, hurt, 28)
	run(s2, 1.1)
	expectEq(hurt.hp, 35, "healed 25%")
	local s3 = setup("GoblinKing", "SashWhirl", 6)
	local before = {}
	for cell = 1, 15 do
		before[cell] = s3.board[cell] and s3.board[cell].pip or 0
	end
	run(s3, 1.1)
	local moved = 0
	for cell = 1, 15 do
		moved += if (s3.board[cell] and s3.board[cell].pip or 0) ~= before[cell] then 1 else 0
	end
	expect(moved >= 2, "dice traded cells")
	local s4 = setup("CursedKing", "IceShards", 8)
	local sum = 0
	for cell = 1, 8 do
		sum += s4.board[cell].pip
	end
	run(s4, 1.1)
	local after = 0
	for cell = 1, 8 do
		after += if s4.board[cell] then s4.board[cell].pip else 0
	end
	expect(after < sum, "pips only go down")
	local s5, b5 = setup("CursedKing", "WinterGuard")
	local g = add(s5, "Grunt", nil, 28)
	park(s5, g, 28)
	run(s5, 1.1)
	expect((g.shield or 0) > 0, "ShieldAura shields lane enemies")
	expect(b5.shield == nil, "but not the boss")
end)

test(
	"object limits: silence is capped per seat; a dead boss keeps a Persist seal until it breaks (KeepAfterBossDeath)",
	function()
		local state, boss = setup("CursedKing", "FrostSeal", 15)
		run(state, 1.3)
		local ab = boss.ability
		ab.cfg = Kits.Ability(ab.kitName, "FrostSeal")
		ab.castAt = state.lastNow + 1.2 + DT / 2
		ab.phase = "idle"
		run(state, 1.3)
		expect(#silenced(state) <= 6, "never more than 6 silenced: " .. #silenced(state))
		local kills = state.kills
		boss.hp = 0
		run(state, 0.2)
		expect(#state.objects >= 1, "the seals outlive the boss")
		expect(#silenced(state) > 0, "the dice stay sealed")
		for _, obj in table.clone(state.objects) do
			for _ = 1, obj.maxHits do
				Match.ObjectHit(state, obj.id)
			end
		end
		expectEq(#state.objects, 0, "all broken")
		expectEq(#silenced(state), 0, "the seal is freed")
		expect(boss.hp <= 0 and table.find(state.enemies, boss) == nil, "OnBreak BossHit never revives the boss")
		expectEq(state.kills, kills + 1, "and the boss is credited once")
	end
)

test("Duel: both lanes run the same ability sequence whatever their HP", function()
	local state = Match.NewDuel(9, Random.new(5), 0, Dice.Deck, Dice.Deck)
	openMatch(state)
	local a = add(state, "Boss", "GoblinKing", 0, 1, 1e9)
	local b = add(state, "Boss", "GoblinKing", 0, 2, 5e8)
	b.hp = 1e8 -- much weaker: HP would put it in a later phase, the Duel clock must not
	park(state, a, 20)
	park(state, b, 40)
	local seq = { {}, {} }
	for _ = 1, math.floor(80 / DT) do
		Match.Step(state, state.lastNow + DT)
		for _, r in Match.TakeOut(state).A do
			if r.Phase == "cast" then
				table.insert(seq[if r.Id == a.id then 1 else 2], r.Ability)
			end
		end
	end
	expect(#seq[1] >= 4, "enough casts")
	expectEq(table.concat(seq[1], ","), table.concat(seq[2], ","), "same sequence on both lanes")
	expect(
		table.concat(seq[1], ","):find(Kits.Kits[Kits.KitOf(1, "GoblinKing")].Phases[2].Abilities[1]) ~= nil,
		"later phases follow the clock"
	)
end)

test("determinism: the same run, boss and cast number pick the same dice (Silence Random)", function()
	local function cells()
		local state = setup("AvalancheKing", "RibbonBind", 12, 2)
		run(state, 1.4)
		return table.concat(silenced(state), ",")
	end
	expectEq(cells(), cells(), "same cells")
	expect(#cells() > 0, "something was silenced")
end)

test("taps break a boss object; an unknown one is gone", function()
	local state = setup("CourtJester", "WarBanner")
	run(state, 0.1)
	local obj = state.objects[1]
	local hits = obj.hits
	expectEq(select(2, Match.Tap(state, 1, "Object", obj.id + 99)), "Gone", "unknown id")
	expect(Match.Tap(state, 1, "Object", obj.id), "a tap counts")
	expectEq(select(2, Match.Tap(state, 1, "Object", obj.id)), "Cooldown", "not twice at once")
	expectEq(obj.hits, hits - 1, "one hit counted")
end)

-- World 1 rework: the new mechanics (Regen, Ward, Consume, Slow, Mark, Slash) and the three kits built on them -------------------------

local function opKinds(kitName: string): { [string]: boolean }
	local kinds = {}
	local function take(list: any)
		for _, op in list or {} do
			kinds[op.Op] = true
		end
	end
	for _, phase in Kits.Kits[kitName].Phases do
		for _, id in phase.Abilities do
			local a = Lib.Abilities[id]
			take(a.Ops)
			if a.Object then
				take(a.Object.OnBreak)
				take(a.Object.OnExpire)
			end
		end
	end
	return kinds
end

test("World 1 kits: each boss uses >= 4 op kinds, two of them new, and no two bosses share the same op set", function()
	local seen = {}
	for _, kitName in { "HiveSovereign", "HexWarlord", "CrimsonKnight" } do
		local kinds = opKinds(kitName)
		local names = {}
		for k in kinds do
			table.insert(names, k)
		end
		table.sort(names)
		local key = table.concat(names, ",")
		expect(#names >= 4, `{kitName} op kinds: {key}`)
		local new = 0
		for _, k in { "Regen", "Ward", "Consume", "Slow", "Mark", "Slash" } do
			new += if kinds[k] then 1 else 0
		end
		expect(new >= 3, `{kitName} uses new ops: {key}`)
		expect(seen[key] == nil, `{kitName} op set is unique`)
		seen[key] = kitName
	end
end)

local function chrysalis()
	local state, boss = setup("GoblinKing", "Chrysalis", 0)
	boss.maxHp, boss.hp = 1e6, 5e5
	run(state, 1.6)
	return state, boss
end

test(
	"Regen (Chrysalis): the boss heals 2% max HP per second while the cocoon stands, and stops when it breaks",
	function()
		local state, boss = chrysalis()
		expect(boss.regen ~= nil and #state.objects == 1, "regen and cocoon up")
		local at = boss.hp
		run(state, 2)
		local gain = boss.hp - at
		expect(gain > 0.035e6 and gain < 0.045e6, "~2% per second: " .. gain)
		local obj = state.objects[1]
		for _ = 1, obj.maxHits do
			Match.ObjectHit(state, obj.id)
		end
		run(state, 0.1)
		expect(boss.regen == nil, "regeneration ends with the cocoon")
		local after = boss.hp
		run(state, 2)
		expectEq(boss.hp, after, "no more healing")
		local s2, b2 = chrysalis()
		b2.hp = 5e5
		run(s2, 12)
		expect(b2.regen == nil, "it also times out")
		expect(b2.hp <= 5e5 + 0.2e6 + 1, "at most 10 s of regeneration")
	end
)

test("Ward (Updraft): the lane is airborne (no damage) for 2 s, sprints, and the boss is left out", function()
	local state, boss = setup("GoblinKing", "Updraft")
	local grunt = add(state, "Grunt", nil, 35) -- ahead of the boss: the dice shoot the furthest enemy
	grunt.hp, grunt.maxHp = 1e6, 1e6
	park(state, grunt, 35)
	run(state, 1.1)
	expect(grunt.ward ~= nil and grunt.ward.mul == 0, "airborne")
	expect(boss.ward == nil, "the boss does not fly")
	expect(grunt.rush ~= nil and grunt.rush > 1, "sprint speed")
	local hp = grunt.hp
	run(state, 1.5)
	expectEq(grunt.hp, hp, "untouchable while airborne")
	run(state, 1)
	expect(grunt.ward == nil, "landed")
	run(state, 1)
	expect(grunt.hp < hp, "damage lands again")
end)

test("Consume (Devour): the boss eats summoned ants and heals per ant, with no kill credit", function()
	local state, boss = setup("GoblinKing", "Devour", 0)
	boss.maxHp, boss.hp = 1000, 900 -- still phase 1: no phase opener pre-empts the forced cast
	local a, b = add(state, "Runner", nil, 20), add(state, "Runner", nil, 25)
	a.summoned, b.summoned = true, true
	park(state, a, 20)
	park(state, b, 25)
	local plain = add(state, "Grunt", nil, 22)
	park(state, plain, 22)
	local kills = state.kills
	run(state, 1.1)
	expectEq(boss.hp, 980, "+4% max HP per ant")
	expect(table.find(state.enemies, a) == nil and table.find(state.enemies, b) == nil, "both ants eaten")
	expect(table.find(state.enemies, plain) ~= nil, "wave enemies are left alone")
	expectEq(state.kills, kills, "no kill credit")
end)

test("Slow (Gravity Hymn): 4 dice attack slower until the rune breaks", function()
	local state = setup("CursedKing", "GravityHymn")
	run(state, 1.3)
	local slowed = {}
	for cell = 1, 15 do
		local die = state.board[cell]
		if die and die.bSlowUntil and die.bSlowUntil > state.lastNow then
			table.insert(slowed, cell)
		end
	end
	expectEq(#slowed, 4, "4 dice slowed")
	expectEq(#(Match.EffectsView(state) or {}), 4, "in the snapshot list")
	local obj = state.objects[1]
	expect(table.find(slowed, obj.cell) ~= nil, "the rune stands on a slowed die")
	for _ = 1, obj.maxHits do
		Match.ObjectHit(state, obj.id)
	end
	for _, cell in slowed do
		expect(state.board[cell].bSlowUntil == nil, "freed")
	end
	expect(Match.EffectsView(state) == nil, "nothing left to show")
end)

local function pips(state): { number }
	local list = {}
	for cell = 1, 15 do
		list[cell] = if state.board[cell] then state.board[cell].pip else 0
	end
	return list
end

test(
	"Mark (Hellfire Meteor): 4 cells are marked, then lose a pip (a 1-pip die is removed); breaking the core cancels it",
	function()
		local state = setup("CursedKing", "HellfireMeteor", 12)
		local before = pips(state)
		run(state, 1.6)
		expectEq(#state.marks, 4, "four marks")
		local view = Match.EffectsView(state)
		expect(view ~= nil and view[1].Kind == "mark" and view[1].Cell ~= nil, "mark visible with its cell")
		run(state, 3)
		expectEq(#state.marks, 0, "resolved")
		local after, down = pips(state), 0
		for cell = 1, 12 do
			expect(after[cell] >= 1, "no die removed")
			down += before[cell] - after[cell]
		end
		expect(down >= 1 and down <= 4, "pips dropped: " .. down)
		local s2 = setup("CursedKing", "HellfireMeteor", 12)
		local b2 = pips(s2)
		run(s2, 1.6)
		local obj = s2.objects[1]
		for _ = 1, obj.maxHits do
			Match.ObjectHit(s2, obj.id)
		end
		expectEq(#s2.marks, 0, "marks cleared with the core")
		run(s2, 3)
		for cell = 1, 12 do
			expectEq(s2.board[cell].pip, b2[cell], "nothing lost")
		end
	end
)

test(
	"Mark (Vow Mark): the strongest die loses 2 pips after 7 s unless the seal is broken; the strike still lands after the boss died",
	function()
		local state = setup("CourtJester", "VowMark", 8)
		run(state, 1.3)
		expectEq(#state.marks, 1, "one vow")
		local m = state.marks[1]
		local top = 0
		for cell = 1, 8 do
			top = math.max(top, state.board[cell].pip)
		end
		expectEq(m.die.pip, top, "on the highest die")
		local pip = m.die.pip
		run(state, 7.2)
		expectEq(m.die.pip, math.max(1, pip - 2), "two pips lower")
		local s2, boss = setup("CourtJester", "VowMark", 8)
		run(s2, 1.3)
		local m2 = s2.marks[1]
		local pip2 = m2.die.pip
		boss.hp = 0
		run(s2, 0.2)
		expectEq(#s2.marks, 1, "the vow outlives the boss while its seal stands")
		run(s2, 7)
		expectEq(m2.die.pip, math.max(1, pip2 - 2), "and still strikes")
		local s3, b3 = setup("CourtJester", "VowMark", 8)
		run(s3, 1.3)
		local m3 = s3.marks[1]
		local pip3 = m3.die.pip
		b3.hp = 0
		run(s3, 0.2)
		local seal = s3.objects[1]
		for _ = 1, seal.maxHits do
			Match.ObjectHit(s3, seal.id)
		end
		expectEq(#s3.marks, 0, "breaking the seal after the boss died clears the vow")
		run(s3, 7)
		expectEq(m3.die.pip, pip3, "nothing lost")
	end
)

test("LowerPips: 2 pips -> 1, a 1-pip die is removed, idempotent, empty cell is a no-op", function()
	local state = setup("CursedKing", "HellfireMeteor", 0)
	place(state, 1, 3)
	place(state, 2, 1)
	expectEq(BossPrims.LowerPips(state, state.board, 1, 2), 1, "3 -> 1")
	expectEq(BossPrims.LowerPips(state, state.board, 1, 1), 0, "a die at 1 pip is removed")
	expect(not state.board[1], "cell empty")
	expectEq(BossPrims.LowerPips(state, state.board, 1, 1), 0, "idempotent on the empty cell")
	expectEq(BossPrims.LowerPips(state, state.board, 2, 5), 0, "a big hit on a 1-pip die removes it too")
	expect(not state.board[2], "cell 2 empty")
	place(state, 3, 2)
	expectEq(BossPrims.LowerPips(state, state.board, 3, 2), 1, "2 pips with a 2-pip hit stops at 1")
	expect(state.board[3], "and survives")
end)

test(
	"Mark strike on a 1-pip die removes it (Removed in the strike); a pending mark on a removed die resolves quietly; Silence never removes",
	function()
		local state = setup("CursedKing", "HellfireMeteor", 0)
		for cell = 1, 15 do
			place(state, cell, 1)
		end
		run(state, 1.6)
		expectEq(#state.marks, 4, "four marks")
		local marked = {}
		for _, m in state.marks do
			table.insert(marked, m.die)
		end
		run(state, 3)
		local gone = 0
		for _, die in marked do
			gone += if table.find(state.board, die) == nil then 1 else 0
		end
		expectEq(gone, 4, "the four marked 1-pip dice are gone")
		expectEq(#state.marks, 0, "marks resolved")
		local empty = 0
		for cell = 1, 15 do
			empty += if state.board[cell] then 0 else 1
		end
		expectEq(empty, 4, "exactly four empty cells")
		local s2 = setup("GoblinKing", "WingGale", 0)
		for cell = 1, 15 do
			place(s2, cell, 1)
		end
		run(s2, 3)
		for cell = 1, 15 do
			expect(s2.board[cell], "silence / swap never remove")
		end
	end
)

test("Shuffle Down: a 1-pip die is removed (Pips = 0), a 2-pip die stops at 1", function()
	local state = setup("CursedKing", "IceShards", 0)
	for cell = 1, 15 do
		place(state, cell, if cell % 2 == 0 then 1 else 2)
	end
	run(state, 1.1)
	local removed, lowered = 0, 0
	for cell = 1, 15 do
		local die = state.board[cell]
		if not die then
			removed += 1
			expectEq(cell % 2, 0, "only a 1-pip die was removed")
		elseif cell % 2 == 1 and die.pip == 1 then
			lowered += 1
		end
	end
	expectEq(removed + lowered, 3, "3 dice hit")
end)

test("Slash (Blade Rush): the boss dashes and one whole board row goes silent", function()
	local state, boss = setup("CourtJester", "BladeRush", 15)
	local from = boss.dist
	run(state, 1.1)
	local sealed = silenced(state)
	expectEq(#sealed, 5, "a row of 5")
	local row = (sealed[1] - 1) // 5
	for _, cell in sealed do
		expectEq((cell - 1) // 5, row, "same row")
	end
	expect(boss.dist > from + 5, "it dashed: " .. boss.dist)
	local function cells()
		local s = setup("CourtJester", "BladeRush", 15)
		run(s, 1.1)
		return table.concat(silenced(s), ",")
	end
	expectEq(cells(), cells(), "deterministic")
end)

test(
	"Ward + Reflect (Parry Stance): a quarter damage, each 3% of life absorbed silences a die, the sword ends it",
	function()
		local state, boss = setup("CourtJester", "ParryStance", 12)
		boss.maxHp, boss.hp = 1e6, 1e6
		run(state, 1.1)
		expect(boss.ward ~= nil and boss.ward.mul == 0.25, "stance up")
		expectEq(#state.objects, 1, "the sword stands")
		boss.ward.taken = 0.07e6 -- two 3% shares absorbed
		run(state, 0.1)
		expectEq(#silenced(state), 2, "two dice stunned")
		expectEq(boss.ward.left, 2, "reflects are limited")
		local obj = state.objects[1]
		for _ = 1, obj.maxHits do
			Match.ObjectHit(state, obj.id)
		end
		run(state, 0.1)
		expect(boss.ward == nil, "stance ends when the sword breaks")
		expect(boss.stunned == true, "reward: the boss is stunned")
	end
)

-- Runs `seconds` and returns the S (spawn) records seen: summons are enemies that appear mid-wave.
local function spawned(state, seconds: number): { any }
	local list = {}
	for _ = 1, math.floor(seconds / DT + 0.5) do
		Match.Step(state, state.lastNow + DT)
		for _, rec in Match.TakeOut(state).S do
			table.insert(list, rec)
		end
	end
	return list
end

test("Brood Sac: the sac hatches 2 more runners when it expires, nothing when broken", function()
	local state = setup("GoblinKing", "BroodSac", 0)
	expectEq(#spawned(state, 3), 1, "the scout")
	expectEq(#spawned(state, 8), 2, "hatched")
	local s2 = setup("GoblinKing", "BroodSac", 0)
	expectEq(#spawned(s2, 3), 1, "the scout")
	local obj = s2.objects[1]
	for _ = 1, obj.maxHits do
		Match.ObjectHit(s2, obj.id)
	end
	expectEq(#spawned(s2, 9), 0, "a broken sac never hatches")
end)

test("Summon (Shadow Ranks): the knight is an armoured Brute", function()
	local state = setup("CourtJester", "ShadowRanks", 0)
	local list = spawned(state, 2.5)
	expect(#list == 1 and list[1].Kind == "Brute", "an armoured Brute")
end)

-- Objects of a dead boss (KeepAfterBossDeath) ---------------------------------------------------------------------------------

local function laterSummons(state, since: number)
	local list = {}
	for _, e in state.enemies do
		if e.summoned and e.bornAt > since then
			table.insert(list, e)
		end
	end
	return list
end

test(
	"dead boss: the egg sac stays, hatches 2 runners at its own spot on expiry and never holds the wave open",
	function()
		local state, boss = setup("GoblinKing", "BroodSac", 0)
		run(state, 3)
		local obj = state.objects[1]
		expect(obj.keep == true and obj.kind == "EggSac", "a kept egg sac")
		local at = state.lastNow
		boss.hp = 0
		run(state, 0.2)
		expect(table.find(state.enemies, boss) == nil, "the boss is gone")
		expectEq(#state.objects, 1, "the egg outlives the boss")
		expectEq(#Match.ObjectsView(state), 1, "still in the snapshot list")
		expect(Match.ObjectsView(state)[1].Keep == true, "the client is told it stays")
		run(state, 8)
		expectEq(#state.objects, 0, "expired")
		local hatched = laterSummons(state, at + 1)
		expectEq(#hatched, 2, "two runners hatched")
		for _, e in hatched do
			expect(
				e.kind == "Runner" and math.abs(e.dist - obj.dist) < 15,
				"at the egg: " .. e.dist .. " vs " .. obj.dist
			)
		end
		run(state, 0.2)
		expect(state.phase == "Playing", "the match goes on")
	end
)

test("dead boss: breaking the egg pays the same Sp, never hatches and cannot hurt the dead boss", function()
	local state, boss = setup("GoblinKing", "BroodSac", 0)
	run(state, 3)
	local obj = state.objects[1]
	local at = state.lastNow
	boss.hp = 0
	run(state, 0.2)
	local mp, kills = state.mp, state.kills
	for _ = 1, obj.maxHits do
		expect(Match.ObjectHit(state, obj.id), "hit")
	end
	expectEq(#state.objects, 0, "broken")
	expectEq(state.mp - mp, 15, "the same Sp as a normal break")
	expect(boss.hp <= 0 and state.kills == kills, "BossHit is a no-op on a dead boss")
	run(state, 9)
	expectEq(#laterSummons(state, at + 1), 0, "a broken egg never hatches")
end)

test("dead boss: an object that only serves the boss (Chrysalis regen, Parry Sword) ends with it", function()
	local state, boss = chrysalis()
	expect(boss.regen ~= nil and #state.objects == 1, "cocoon up")
	expect(state.objects[1].keep == false, "not kept")
	boss.hp = 0
	run(state, 0.2)
	expectEq(#state.objects, 0, "the cocoon goes with the boss")
	expect(boss.regen == nil and boss.hp <= 0, "no regeneration of the dead")
	local s2, b2 = setup("CourtJester", "ParryStance", 12)
	run(s2, 1.1)
	expect(b2.ward ~= nil and #s2.objects == 1, "sword up")
	b2.hp = 0
	run(s2, 0.2)
	expectEq(#s2.objects, 0, "the sword goes with the boss")
end)

test("dead boss: a Cancel object (the channel that must be broken before the cast) ends with the boss", function()
	local state, boss = setup("CourtJester", "WarBanner")
	run(state, 0.1)
	expectEq(#state.objects, 1, "the banner stands")
	expect(state.objects[1].keep == false, "never kept")
	boss.hp = 0
	run(state, 0.2)
	expectEq(#state.objects, 0, "removed with the boss: the cast never comes")
end)

test("dead boss: a boss that breached takes its objects away (only a death keeps them)", function()
	local state, boss = setup("GoblinKing", "BroodSac", 0)
	run(state, 3)
	expectEq(#state.objects, 1, "egg up")
	boss.speed, boss.spawnAt = 1e6, state.lastNow - 1 -- runs off the end of the lane
	run(state, 0.2)
	expectEq(#state.objects, 0, "the egg leaves with a boss that breached")
end)

test("dead boss: the War Chant totem keeps the allies' ward until it breaks", function()
	local state, boss = setup("CursedKing", "WarChant")
	local grunt = add(state, "Grunt", nil, 10)
	park(state, grunt, 28)
	run(state, 1.6)
	expect(grunt.ward ~= nil and #state.objects == 1, "ward and totem up")
	boss.hp = 0
	run(state, 0.5)
	expect(grunt.ward ~= nil, "the chant still covers the lane")
	local obj = state.objects[1]
	for _ = 1, obj.maxHits do
		Match.ObjectHit(state, obj.id)
	end
	run(state, 0.1)
	expect(grunt.ward == nil, "and ends when the totem breaks")
end)

test("Crescent Reaper targets the strongest pair, then frees all venom victims when the seed breaks", function()
	local state, boss = setup("AvalancheKing", "TwinReap", 15, 2)
	expectEq(boss.ability.kitName, "CrescentReaper", "World 2 assignment")
	run(state, boss.ability.cfg.CastAt + 0.3)
	for i, die in state.board do
		expectEq((die.lockedUntil or 0) > state.lastNow, i == 5 or i == 11, "highest pips at 5 and 11")
	end

	state, boss = setup("AvalancheKing", "VenomBloom", 15, 2)
	run(state, boss.ability.cfg.CastAt + 0.3)
	local seed = state.objects[1]
	expectEq(seed.kind, "VenomSeed", "a breakable seed")
	local slowed = 0
	for _, die in state.board do
		if die.sealId == seed.id then
			expectEq(die.bSlow, 0.55, "venom slow")
			slowed += 1
		end
	end
	expectEq(slowed, 3, "three sealed dice")
	for _ = 1, seed.maxHits do
		expect(Match.ObjectHit(state, seed.id), "hit the seed")
	end
	for _, die in state.board do
		expect((die.bSlowUntil or 0) <= state.lastNow, "breaking the seed cleanses every victim")
	end
end)

test("Reaping Guard loses its ward and regeneration together when the knot breaks", function()
	local state, boss = setup("AvalancheKing", "ReapingGuard", 15, 2)
	run(state, boss.ability.cfg.CastAt + 0.3)
	local knot = state.objects[1]
	expectEq(knot.kind, "ReaperKnot", "guard object")
	expect(boss.ward and boss.regen, "both effects active")
	for _ = 1, knot.maxHits do
		expect(Match.ObjectHit(state, knot.id), "hit the knot")
	end
	run(state, 0.2)
	expect(boss.ward == nil and boss.regen == nil, "both effects end")
end)

test("Crimson Gyre interrupts before both the row cut and poison, or lands both if left alone", function()
	for _, interrupt in { true, false } do
		local state, boss = setup("AvalancheKing", "CrimsonGyre", 15, 2)
		run(state, 0.3)
		local heart = state.objects[1]
		expectEq(heart.kind, "GyreHeart", "channel object")
		if interrupt then
			for _ = 1, heart.maxHits do
				expect(Match.ObjectHit(state, heart.id), "hit the heart")
			end
		end
		run(state, boss.ability.cfg.CastAt)
		local locks, slows = 0, 0
		local row = nil
		for i, die in state.board do
			if (die.lockedUntil or 0) > state.lastNow then
				row = row or (i - 1) // 5
				expectEq((i - 1) // 5, row, "one contiguous row")
				locks += 1
			end
			if (die.bSlowUntil or 0) > state.lastNow then
				slows += 1
			end
		end
		expectEq(locks, if interrupt then 0 else 5, "row slash")
		expectEq(slows, if interrupt then 0 else 2, "poison")
	end
end)

test(
	"KeepAfterBossDeath: every object ability has a deliberate decision (Cancel and boss-only: no; the rest: yes)",
	function()
		local expected = {
			FrostSeal = true,
			GravityHymn = true,
			WarChant = true,
			HellfireMeteor = true,
			VowMark = true,
			BroodSac = true,
			RibbonBind = true,
			WebTrap = true,
			HairSnare = true,
			EmberToll = true,
			TunnelHowl = false,
			HatTrick = true,
			FateSpiral = true,
			PearlShell = true,
			DrownedShore = false,
			RootLash = true,
			LeechBuds = true,
			LotusCannon = false,
			StitchedIdol = true,
			TrueForm = false,
			WeighingCut = true,
			CinderArrow = false,
			BoneShrine = true,
			TokenRain = true,
			JackpotPunch = false,
			LuckyDoors = true,
			VerdictSeal = true,
			ScalesOfLaw = false,
			IronDock = true,
			ChargeMarks = true,
			ThunderBeast = false,
			StormAnchor = true,
			Chrysalis = false,
			ParryStance = false,
			GateBulwark = false,
			WarBanner = false,
			DrumRoll = false,
			CocoonWeave = false,
			GrandFinale = false,
			Singularity = false,
			VenomBloom = true,
			ReapingGuard = false,
			CrimsonGyre = false,
			MeridianCompass = true,
			PulseStep = false,
			FrozenLotus = true,
			RimeNeedles = true,
			WinterMirror = false,
			PaleGarden = false,
			SapHeart = false,
			VenomSac = true,
			HeavenChain = true,
			DrownedLantern = true,
			GateLock = true,
			WakingMountain = false,
			FallingStars = true,
			MorningStar = false,
			CityGate = true,
			SunkenGate = true,
			DrownedStars = true,
			PaleStar = false,
		}
		local seen = 0
		for id, def in Lib.Abilities do
			if def.Object then
				seen += 1
				expect(type(def.Object.KeepAfterBossDeath) == "boolean", id .. ": the flag is resolved")
				expectEq(def.Object.KeepAfterBossDeath, expected[id], id .. ": decision")
			end
		end
		local n = 0
		for _ in expected do
			n += 1
		end
		expectEq(seen, n, "the table covers every object ability")
	end
)
