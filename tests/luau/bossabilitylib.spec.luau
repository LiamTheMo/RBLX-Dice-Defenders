-- Boss ability library + kits (docs/BOSS_ABILITIES_V2.md, BOSS_ABILITY_AUTHORING.md): every boss of every world has a valid ability list,
-- every id resolves, phases pick deterministically (and equally for both Duel lanes), and the new ops and breakable objects work in Match.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local BossAbilities = require(Server.Rules.BossAbilities)
local Dice = require(Server.Config.Dice)
local Layout = require(Shared.Layout)
local Bosses = require(Shared.Bosses)
local Kits = require(Shared.BossKits)
local Lib = require(Shared.BossAbilityLib)
local Worlds = require(Shared.Worlds)
local WeaponHit = require(Server.Rules.WeaponHit)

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
	for id in Lib.Abilities do
		expect(used[id], "library entry in use: " .. id)
	end
	for _, id in { "PortalSummon", "HammerLock", "DiceShuffle", "GlacialArmor", "WhiteoutPillars", "WhiteoutDive" } do
		expect(Lib.Abilities[id] ~= nil, "legacy ability kept: " .. id)
	end
end)

test("kit variety: 3-5 distinct abilities per boss, 3 phases and a breakable-object ability in every kit", function()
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
		expect(n >= 3 and n <= 5, `{name} has {n} abilities`)
		expectEq(#kit.Phases, 3, name .. " phases")
		expect(objects >= 1, name .. " has a breakable-object ability")
	end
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
		one:find("WarBanner") ~= nil and one:find("DiceShuffle") ~= nil and one:find("AntSwarm") ~= nil,
		"uses the whole kit: " .. one
	)
	expectEq(one:sub(1, 11), "DiceShuffle", "first cast is the signature")
	local long = BossAbilities.New("CourtJester", 0, 1, 1)
	long.cfg = Kits.Ability("OrcWarlord", "WarBanner") -- 3.8 s clip
	long.castAt = 3
	local events = BossAbilities.Tick(long, 100, 1)
	expect(events[1].Phase == "windup" and events[1].At == 0, "windup 3 s before the cast")
	expect(long.castAt - long.cfg.CastAt >= 3.8, "next windup starts after the clip ended")
end)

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
		local pos = Match.ObjectPosition(state, obj)
		expect(typeof(pos) == "Vector3", "has a world position")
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

test("Persist object expires: the seal lapses and OnExpire runs (lane enemies get faster)", function()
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
	expect(grunt.rush ~= nil and grunt.rush > 1, "OnExpire Haste reached the lane")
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
	expect(n >= 3, "ants walk out: " .. n)
	local s2, b2 = setup("AvalancheKing", "Encore", nil, 2)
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

test("object limits: silence is capped per seat, a dead boss removes its objects and frees dice", function()
	local state, boss = setup("CursedKing", "FrostSeal", 15)
	run(state, 1.3)
	local ab = boss.ability
	ab.cfg = Kits.Ability(ab.kitName, "FrostSeal")
	ab.castAt = state.lastNow + 1.2 + DT / 2
	ab.phase = "idle"
	run(state, 1.3)
	expect(#silenced(state) <= 6, "never more than 6 silenced: " .. #silenced(state))
	boss.hp = 0
	run(state, 0.2)
	expectEq(#state.objects, 0, "objects vanish with the boss")
	expectEq(#silenced(state), 0, "the seal is freed")
end)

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
	expect(table.concat(seq[1], ","):find("KnightMuster") ~= nil, "later phases follow the clock")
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

test("weapon swings break boss objects in reach (and only those)", function()
	local state = setup("CourtJester", "WarBanner")
	run(state, 0.1)
	local obj = state.objects[1]
	Layout.SetWorld(1)
	local pos = Match.ObjectPosition(state, obj)
	local weapon = { Reach = 6, ArcDeg = 120 }
	local far = WeaponHit.Resolve(state, 1, weapon, {}, { X = pos.X + 60, Z = pos.Z + 60 }, { X = 1, Z = 0 })
	expectEq(far.Objects, 0, "out of reach")
	local near = WeaponHit.Resolve(state, 1, weapon, {}, { X = pos.X - 3, Z = pos.Z }, { X = 1, Z = 0 })
	expectEq(near.Objects, 1, "in reach")
	expectEq(obj.hits, 2, "one hit counted")
end)
