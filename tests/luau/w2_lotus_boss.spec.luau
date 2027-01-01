-- World 2's last boss shares a legacy variant with World 4. Exercise the real match scheduler.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local BossAbilities = require(Server.Rules.BossAbilities)
local Dice = require(Server.Config.Dice)
local Kits = require(Shared.BossKits)

local function start(id)
	local state = Match.New(1, Random.new(4), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 2)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	for cell = 1, 15 do
		Board.Summon(state.board, cell, "C01", state.nextDieId)
		state.nextDieId += 1
		state.board[cell].pip = if cell <= 2 then 6 else 1
	end
	local ab = BossAbilities.New("IceDragon", state.lastNow, 5, state.world)
	ab.cfg = Kits.Ability(ab.kitName, id)
	ab.castAt = state.lastNow + ab.cfg.CastAt + 0.025
	local boss = {
		id = state.nextEnemyId,
		kind = "Boss",
		hp = 1e9,
		maxHp = 1e9,
		seat = 1,
		speed = 0.0001,
		spawnAt = state.lastNow - 300000,
		dist = 30,
		ability = ab,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, boss)
	return state, boss
end

local function run(state, seconds)
	for _ = 1, math.round(seconds * 20) do
		Match.Step(state, state.lastNow + 0.05)
	end
end

local function count(state, field)
	local n = 0
	for _, die in state.board do
		if die[field] then
			n += 1
		end
	end
	return n
end

local function destroy(state, kind, hits)
	local obj = state.objects[1]
	expectEq(obj.kind, kind, "breakable")
	expectEq(obj.hits, hits, "initial hits")
	for _ = 1, hits do
		expect(Match.ObjectHit(state, obj.id), kind)
	end
	expectEq(#state.objects, 0, "removed")
end

test("Lotus Oracle phases only replace the World 2 IceDragon kit", function()
	local name = Kits.KitOf(2, "IceDragon")
	expectEq(name, "LotusOracle", "World 2")
	expectEq(Kits.KitOf(4, "IceDragon"), "SeamShifter", "World 4")
	for phase, id in { "FrostFans", "RimeNeedles", "PaleGarden" } do
		local index, opener = Kits.Pick(name, (phase - 1) * 0.4, 0)
		expectEq(index, phase, "phase")
		expectEq(opener, id, "opener")
	end
end)

test("Frost Fans locks a column and Frozen Lotus releases three slows on break", function()
	local fans = start("FrostFans")
	run(fans, 1.25)
	expectEq(count(fans, "bossSilence"), 3, "one column")
	for cell = 1, 5 do
		expectEq(fans.board[cell].bossSilence, fans.board[cell + 5].bossSilence, "second row")
		expectEq(fans.board[cell].bossSilence, fans.board[cell + 10].bossSilence, "third row")
	end
	local state = start("FrozenLotus")
	run(state, 1.4)
	expectEq(count(state, "bSlow"), 3, "slowed")
	destroy(state, "LotusBud", 3)
	expectEq(count(state, "bSlow"), 0, "freed")
end)

test("Rime Needles tracks both strongest dice until strike or core break", function()
	for _, broken in { false, true } do
		local state = start("RimeNeedles")
		run(state, 1.55)
		expectEq(#state.marks, 2, "marks")
		if broken then
			destroy(state, "NeedleCore", 4)
		end
		run(state, 7.1)
		for cell = 1, 2 do
			expectEq(state.board[cell].pip, if broken then 6 else 5, "pip cost")
		end
		expectEq(#state.objects, 0, "no core")
		expectEq(#state.marks, 0, "no marks")
	end
end)

test("Winter Mirror reflects once per threshold and breaking the socket ends protection", function()
	local state, boss = start("WinterMirror")
	run(state, 1.15)
	expectEq(boss.ward.mul, 0.4, "damage multiplier")
	boss.ward.taken = 0.031 * boss.maxHp
	run(state, 0.1)
	expectEq(count(state, "bossSilence"), 1, "reflection")
	destroy(state, "IceMirror", 4)
	run(state, 0.1)
	expect(boss.ward == nil and boss.stunned, "ward gone and stunned")
end)

test("Pale Garden is interruptible throughout its windup", function()
	for _, broken in { false, true } do
		local state = start("PaleGarden")
		run(state, 0.15)
		if broken then
			destroy(state, "GardenHeart", 3)
		end
		run(state, 3.6)
		expectEq(count(state, "bossSilence"), if broken then 0 else 5, "silenced")
	end
end)
