-- Tap to hit: the server rule (Match.Tap), the break bar and its stun, the client's pure rules, and what an old Icicle pays.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Raids = require(Server.Config.Raids)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local TapLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.TapLogic)
local TAP = Balance.Tap

local function newState(coop: boolean?)
	local state = Match.New(1, Random.new(4), 0, Dice.Deck, if coop then Dice.Deck else nil)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	state.lives = 1e9
	return state
end

local function add(state, kind: string, seat: number?)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = 1e6,
		maxHp = 1e6,
		speed = 1,
		spawnAt = state.lastNow,
		dist = 0,
		seat = seat or 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function wait(state, seconds: number)
	for _ = 1, math.floor(seconds / 0.05 + 0.5) do
		Match.Step(state, state.lastNow + 0.05)
	end
end

local function tapUntilBroken(state, boss): number
	for n = 1, 500 do
		assert(Match.Tap(state, 1, "Boss", boss.id))
		if boss.brk == nil then
			return n
		end
		wait(state, TAP.Cooldown)
	end
	error("never broke")
end

test("a tap costs the boss a little health and waits for its cooldown; ordinary enemies cannot be tapped", function()
	local state = newState()
	local boss, grunt = add(state, "Boss"), add(state, "Grunt")
	expect(Match.Tap(state, 1, "Boss", boss.id), "tapped")
	expectEq(boss.maxHp - boss.hp, boss.maxHp * TAP.BossPct, "the damage")
	expectEq(select(2, Match.Tap(state, 1, "Boss", boss.id)), "Cooldown", "too soon")
	wait(state, TAP.Cooldown)
	expectEq(select(2, Match.Tap(state, 1, "Boss", grunt.id)), "Gone", "not a boss")
	boss.hp = 1
	expect(Match.Tap(state, 1, "Boss", boss.id), "tapped again")
	expectEq(boss.hp, 1, "a tap never kills")
	local record = state.out.H[state.out.Hidx[boss.id]]
	expect(math.abs(record.Bk - 2 / TAP.BreakTaps) < 1e-9, "the bar is replicated")
end)

test("a full bar stuns the boss, raises his damage for that time, and the next one is longer", function()
	local state = newState()
	local boss = add(state, "Boss")
	expectEq(tapUntilBroken(state, boss), TAP.BreakTaps, "taps of the first break")
	expect(boss.stunned and boss.wk.mul == TAP.StunMul, "stunned and open")
	wait(state, 0.05) -- the clock of the stun has begun
	local at = boss.dist
	wait(state, TAP.StunSeconds - 0.3)
	expect(math.abs(boss.dist - at) < 0.01, "he stands")
	local hp = boss.hp
	Match.Tap(state, 1, "Boss", boss.id)
	expect(math.abs(hp - boss.hp - boss.maxHp * TAP.BossPct * TAP.StunMul) < 1e-6, "more damage")
	expectEq(boss.brk, nil, "the bar rests meanwhile")
	wait(state, 0.6)
	expect(not boss.stunned and boss.wk == nil, "over")
	expectEq(tapUntilBroken(state, boss), TAP.BreakTaps * TAP.BreakGrow, "the second break")
end)

test("Co-op shares one bar that needs twice the taps", function()
	local state = newState(true)
	local boss = add(state, "Boss", 2)
	expect(Match.Tap(state, 1, "Boss", boss.id) and Match.Tap(state, 2, "Boss", boss.id), "both players, any lane")
	local record = state.out.H[state.out.Hidx[boss.id]]
	expect(math.abs(record.Bk - 1 / TAP.BreakTaps) < 1e-9, "2 of 40")
end)

test("in a Duel only the own lane's boss and dice can be tapped", function()
	local state = newState(true)
	state.mode = "Duel"
	local boss = add(state, "Boss", 2)
	expectEq(select(2, Match.Tap(state, 1, "Boss", boss.id)), "Gone", "the rival's boss")
	Match.Seat(state, 2).board[3] = { id = 1, type = "C01", pip = 1, lockedBy = boss.id, lockHits = 2 }
	expectEq(select(2, Match.Tap(state, 1, "Lock", Balance.BoardCells + 3)), "Gone", "the rival's die")
	expect(Match.Tap(state, 2, "Lock", Balance.BoardCells + 3), "the own die")
	expectEq(Match.Seat(state, 2).board[3].lockHits, 1, "one hit")
end)

test("the raid boss opens like after his last slash", function()
	local raid = Raids.List[3]
	local s = Match.New(7, Random.new(3), 0, Dice.Deck)
	s.stage = raid.Stage
	Match.SetModifier(s, raid.Modifier)
	Match.Step(s, 0.1)
	local t = 0.1
	while #s.enemies == 0 do
		t += 0.1
		Match.Step(s, t)
	end
	local boss = s.enemies[1]
	boss.brk = TAP.BreakTaps - 1
	expect(Match.Tap(s, 1, "Boss", boss.id), "tapped")
	expect(boss.openUntil > s.lastNow and boss.openMul == raid.Modifier.Fight.OpenMul, "open")
	expectEq(s.out.A[#s.out.A].Info.Broke, true, "the filled break bar is distinct from an ordinary opening")
	expect(boss.wk == nil, "never both raises at once")
	local open = boss.openUntil
	expect(open - s.lastNow > TAP.StunSeconds - 0.01, "for the stun's length")
	boss.breakRest, boss.brk = nil, TAP.BreakTaps * TAP.BreakGrow - 1
	Match.Step(s, s.lastNow + TAP.Cooldown)
	expect(Match.Tap(s, 1, "Boss", boss.id), "tapped while he is open")
	expect(math.abs(boss.openUntil - open - TAP.StunSeconds) < 1e-6, "a break during an opening adds to it")
end)

test("only a punch from the own match is replayed, never one heard from the lobby", function()
	expect(TapLogic.SameMatch(2, 2), "Co-op partner or 1v1 rival")
	expect(not TapLogic.SameMatch(1, 2), "another match on this server")
	expect(not TapLogic.SameMatch(nil, 2), "I am in the lobby")
	expect(not TapLogic.SameMatch(nil, nil), "both in the lobby")
end)

test("an owned Icicle is paid once, and weapons leave the profile", function()
	local p = ProfileSchema.Migrate({
		Version = 23,
		Gems = 100,
		Weapons = { Owned = { Icicle = true }, Equipped = "Icicle" },
	})
	expectEq(p.Gems, 100 + Balance.IcicleGems, "paid")
	expectEq((p :: any).Weapons, nil, "gone")
	expectEq(ProfileSchema.Migrate(p).Gems, 100 + Balance.IcicleGems, "not twice")
	expectEq(
		ProfileSchema.Migrate({ Version = 23, Gems = 100, Weapons = { Owned = {}, Equipped = "" } }).Gems,
		100,
		"nothing owned"
	)
end)

test("client: counter keys, picking, where the body stands", function()
	local kind, id = TapLogic.Parse("obj17", 15)
	expect(kind == "Object" and id == 17, "object")
	kind, id = TapLogic.Parse("lock2:3", 15)
	expect(kind == "Lock" and id == 18, "seat 2, cell 3")
	expectEq(TapLogic.Parse("portal1", 15), nil, "anything else")
	local spots = { { X = 100, Y = 100, R = 80 }, false, { X = 160, Y = 100, R = 10 } }
	expectEq(TapLogic.Pick(spots, 158, 100), 3, "the small one on top")
	expectEq(TapLogic.Pick(spots, 110, 100), 1, "the big one")
	expectEq(TapLogic.Pick(spots, 400, 100), nil, "nothing there")
	local bounds, o = { MinX = -10, MaxX = 10, MinZ = -10, MaxZ = 10 }, { X = 0, Z = 0 }
	local x, z = TapLogic.Stand({ X = 0, Z = 0 }, { X = 8, Z = 0 }, 4, bounds, o)
	expect(x == 4 and z == 0, "short of it, on this side")
	x, z = TapLogic.Stand({ X = 0, Z = 0 }, { X = 0, Z = -30 }, 4, bounds, o)
	expect(z == -10, "never past the walk bounds")
end)
