-- The four worlds (docs/WORLD_REPLACEMENT.md): config shape, the pure variant pick, and the sim sending the same Look per slot.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Worlds = require(Shared.Worlds)
local Bosses = require(Shared.Bosses)
local FeatureLocks = require(Shared.FeatureLocks)
local Layout = require(Shared.Layout)
local Match = require(Server.Rules.Match)
local Stages = require(Server.Config.Stages)
local Inventory = require(Server.Config.Inventory)
local Dice = require(Server.Config.Dice)

local WANT = { Grunt = 3, Runner = 3, Brute = 3, Boss = 3 }

test("every world has its full variant list; unique ids and existing boss abilities", function()
	expectEq(Worlds.Count, 4, "four worlds")
	local seen = {}
	for w = 1, Worlds.Count do
		local info = Worlds.Info[w]
		expectEq(info.Id, w, "id " .. w)
		for role in WANT do
			expectEq(#(info.ByRole[role] or {}), WANT[role], `world {w} {role}`)
		end
		for _, v in info.ById do
			expect(not seen[v.Id], "unique " .. v.Id)
			seen[v.Id] = true
			expect(v.Id:sub(1, 2) == "W" .. w or table.find(info.Raid or {}, v), "id prefix " .. v.Id)
			expect(v.Scale > 0 and #v.Name > 0 and #v.Model > 0, "fields " .. v.Id)
			expect(Worlds.Looks[v.Id] == v, "flat index " .. v.Id)
		end
		for _, boss in info.ByRole.Boss do
			expect(Bosses.Info[boss.Ability] ~= nil, "boss ability exists " .. boss.Id)
		end
		for i, ability in Bosses.ByWorld[w] do
			expectEq(Worlds.BossPool[w][i], ability, `Bosses pool matches Worlds ({w})`)
			expect(info.BossLook[ability] ~= nil, "every pooled boss has a look")
		end
	end
end)

test("only world 4 is the event, and it is locked by default", function()
	for w = 1, 3 do
		expect(Worlds.Info[w].Event ~= true, "not an event " .. w)
	end
	expect(Worlds.Info[4].Event == true, "world 4 is the event")
	expect(not FeatureLocks.CanAccess("World4", false), "off for players by default")
	expect(FeatureLocks.CanAccess("World3", false), "world 3 is open to players")
	expect(FeatureLocks.CanAccess("Challenges", false) and FeatureLocks.CanAccess("Ranger", false), "both are open")
	expect(not FeatureLocks.CanAccess("Raids", false), "raids are unfinished: admins only")
	expect(not FeatureLocks.CanAccess("UpdateLog03", false), "the unreleased update's log: admins only")
	for _, rel in require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.UpdateLog.UpdateLogData) do
		expect(rel.Lock == nil or FeatureLocks.Definitions[rel.Lock] ~= nil, rel.Name .. " names a real lock")
	end
end)

test("stages and materials exist for all four worlds", function()
	expect(Stages.Valid(4, 6) and not Stages.Valid(5, 1), "stage ids")
	for w = 1, Worlds.Count do
		expectEq(#Stages.Material[w], 5, "five materials in world " .. w)
		for _, id in Stages.Material[w] do
			expect(Inventory.Items[id] ~= nil and Inventory.Items[id].Kind == "Material", "material item " .. id)
		end
	end
	expectEq(Inventory.Items.DkMat1.Name, "Rift Shard", "world 1 keeps its ids, new names")
	expectEq(Inventory.Items.FpMat5.Name, "Crescent Core", "world 2 keeps its ids, new names")
end)

test("Layout worlds: every world plays on its own map", function()
	for w, want in { 1, 2, 3, 4 } do
		Layout.SetWorld(w)
		expectEq(Layout.World(), want, "layout of " .. w)
	end
	Layout.SetWorld(1)
end)

test("Worlds.Look is deterministic, stays in its role pool, and uses every variant over a run", function()
	for w = 1, Worlds.Count do
		for _, role in { "Grunt", "Runner", "Brute" } do
			local got = {}
			for seq = 1, 200 do
				local a, b = Worlds.Look(w, role, nil, 77, seq), Worlds.Look(w, role, nil, 77, seq)
				expectEq(a, b, "same inputs, same look")
				expectEq(Worlds.Looks[a].Role, role, "role " .. a)
				got[a] = true
			end
			local n = 0
			for _ in got do
				n += 1
			end
			expectEq(n, WANT[role], `all {role} variants of world {w} appear`)
		end
	end
	expectEq(Worlds.Look(9, "Grunt", nil, 1, 1), nil, "unknown world")
	expectEq(Worlds.Look(1, "Nope", nil, 1, 1), nil, "unknown role")
	expectEq(Worlds.Look(1, "Boss", "IceDragon", 1, 1), nil, "another world's boss ability")
	expectEq(Worlds.Look(1, "Boss", "GoblinKing", 1, 1), "W1B1", "boss look follows its ability")
	expectEq(Worlds.Look(2, "Boss", "IceDragon", 1, 1), "W2B3", "world 2 boss look")
end)

local function collect(newState, steps)
	local state = newState()
	local spawned = {}
	for _ = 1, steps do
		Match.Step(state, state.lastNow + 0.1)
		for _, record in Match.TakeOut(state).S do
			table.insert(spawned, record)
		end
	end
	return spawned
end

test("the sim sends a Look on every spawn and it depends only on (world, run, slot), not the match rng", function()
	for w = 1, Worlds.Count do
		local a = collect(function()
			return Match.New(5, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, w)
		end, 300)
		local b = collect(function()
			return Match.New(5, Random.new(999), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, w)
		end, 300)
		expect(#a >= 8, "enemies spawned in world " .. w)
		local kinds = {}
		for i, rec in a do
			expect(rec.Look ~= nil and Worlds.Looks[rec.Look].Id:sub(1, 2) == "W" .. w, "look of world " .. w)
			expectEq(Worlds.Looks[rec.Look].Role, rec.Kind, "role matches the kind")
			expectEq(b[i] and b[i].Look, rec.Look, "same run id, same looks")
			kinds[rec.Kind] = true
		end
		expect(kinds.Grunt, "grunts seen")
	end
	local one = collect(function()
		return Match.New(5, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 1)
	end, 300)
	local other = collect(function()
		return Match.New(6, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 1)
	end, 300)
	local same = 0
	for i = 1, math.min(#one, #other) do
		same += if one[i].Look == other[i].Look then 1 else 0
	end
	expect(same < math.min(#one, #other), "another run id gives another sequence")
end)

test("Co-op lanes and Duel lanes share one Look per spawn slot, and the boss look follows the boss variant", function()
	for _, world in { 1, 2, 3, 4 } do
		local duel = collect(function()
			return Match.NewDuel(3, Random.new(3), 0, Dice.Deck, Dice.Deck, world)
		end, 500)
		expect(#duel >= 8 and #duel % 2 == 0, "duel pairs in world " .. world)
		for i = 1, #duel, 2 do
			expectEq(duel[i].Seat, 1, "lane one")
			expectEq(duel[i + 1].Seat, 2, "lane two")
			expectEq(duel[i].Look, duel[i + 1].Look, "same look in both lanes")
			expect(duel[i].Look ~= nil, "duel look set")
		end
		local coop = collect(function()
			return Match.New(3, Random.new(3), 0, Dice.Deck, Dice.Deck, nil, nil, nil, nil, nil, nil, world)
		end, 300)
		for i = 1, #coop, 2 do
			expectEq(coop[i].Look, coop[i + 1].Look, "co-op lanes share the look")
		end
	end
end)

test("Duel bosses: both lanes get one boss look, the one of the shared boss variant", function()
	local state = Match.NewDuel(4, Random.new(4), 0, Dice.Deck, Dice.Deck, 3)
	local boss = {}
	local now = 0
	for _ = 1, 4000 do
		now += 0.25
		Match.Step(state, now)
		for _, rec in Match.TakeOut(state).S do
			if rec.Kind == "Boss" then
				table.insert(boss, rec)
			end
		end
		if #boss >= 2 or state.phase ~= "Playing" then
			break
		end
		state.lives, state.partner.lives = 99, 99 -- only the boss look matters here
	end
	expectEq(#boss, 2, "a Duel boss spawned in each lane")
	expectEq(boss[1].Look, boss[2].Look, "same boss look in both lanes")
	expectEq(boss[1].Look, Worlds.Info[3].BossLook[boss[1].Variant], "look of the variant")
end)
