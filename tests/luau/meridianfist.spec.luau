-- W2B2. Drive production Match steps, including the breakable hit API and emitted markers.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local Kits = require(Shared.BossKits)

local function advance(state, seconds)
	for _ = 1, math.round(seconds / 0.05) do
		Match.Step(state, state.lastNow + 0.05)
	end
end

local function begin(id)
	local state = Match.New(1, Random.new(4), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 2)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 1e8 } }, 1, math.huge
	for cell = 1, 8 do
		Board.Summon(state.board, cell, "C01", state.nextDieId)
		state.nextDieId += 1
		state.board[cell].pip = 1 + cell % 6
	end
	expect(Match.AdminSpawn(state, "Boss", "BlizzardShaman"), "spawn boss")
	local boss = state.enemies[1]
	expectEq(boss.ability.kitName, "MeridianFist", "world 2 kit")
	local cfg = Kits.Ability(boss.ability.kitName, id)
	boss.ability.cfg, boss.ability.castAt = cfg, cfg.CastAt + 0.025
	return state, boss
end

local function breakObject(state, hits)
	local obj = Match.ObjectsView(state)[1]
	expectEq(obj.Hits, hits, "required hits")
	for _ = 1, hits do
		expect(Match.ObjectHit(state, obj.ObjectId), "hit accepted")
	end
	expectEq(#Match.ObjectsView(state), 0, "removed on break")
end

local function markers(state, id, suffixes)
	local seen = {}
	for _, event in Match.TakeOut(state).A do
		if event.Ability == id and event.Info.Mk then
			seen[event.Info.Mk] = true
		end
	end
	for _, suffix in suffixes do
		expect(seen["B." .. id .. "." .. suffix], suffix)
	end
end

test("Meridian Fist is isolated to World 2 and phases open in order", function()
	expectEq(Kits.KitOf(4, "BlizzardShaman"), "EmberColossus", "world 4 unchanged")
	for i, id in { "MeridianCompass", "PulseStep", "FaultlineKick" } do
		expectEq(select(2, Kits.Pick("MeridianFist", (i - 1) * 0.35, 0)), id, "phase opener")
	end
end)

test("Meridian Compass slows three dice and one seal releases them all", function()
	local state = begin("MeridianCompass")
	advance(state, 2)
	local slowed = 0
	for i = 1, 8 do
		local die = state.board[i]
		if die.bSlow == 0.6 then
			slowed += 1
		end
	end
	expectEq(slowed, 3, "slow count")
	breakObject(state, 3)
	for i = 1, 8 do
		local die = state.board[i]
		expect(not die.bSlowUntil or die.bSlowUntil <= state.lastNow, "slow removed")
	end
	markers(state, "MeridianCompass", { "windup", "object", "cast", "break" })
end)

test("Sky Hammer silences the highest three dice", function()
	local state = begin("SkyHammer")
	advance(state, 1.6)
	for i = 1, 8 do
		local die = state.board[i]
		expectEq((die.lockedUntil or 0) > state.lastNow, i >= 3 and i <= 5, "top targets")
	end
	markers(state, "SkyHammer", { "windup", "cast" })
end)

test("Faultline Kick swaps two distinct pairs without changing pips", function()
	local state = begin("FaultlineKick")
	local original = table.clone(state.board)
	advance(state, 1.5)
	local moved = 0
	for cell = 1, 8 do
		local die = state.board[cell]
		if die ~= original[cell] then
			moved += 1
			expectEq(state.board[die.id], original[cell], "reciprocal swap")
		end
		expectEq(die.pip, 1 + die.id % 6, "pip retained")
	end
	expectEq(moved, 4, "swapped count")
	markers(state, "FaultlineKick", { "windup", "cast" })
end)

test("Pulse Step accelerates nearby enemies unless the core is interrupted", function()
	for _, interrupt in { false, true } do
		local state, boss = begin("PulseStep")
		expect(Match.AdminSpawn(state, "Brute"), "spawn escort")
		local escort = state.enemies[2]
		advance(state, 0.25)
		if interrupt then
			local hp = boss.hp
			breakObject(state, 4)
			expectEq(hp - boss.hp, boss.maxHp * 0.03, "counter damage")
			expect(boss.stunned and boss.stunUntil >= state.lastNow + 1.49, "stun")
		end
		advance(state, 3)
		expectEq(escort.rush, if interrupt then nil else 1.5, "haste")
		markers(
			state,
			"PulseStep",
			if interrupt then { "object", "break", "cancel" } else { "object", "expire", "cast" }
		)
	end
end)
