-- World 2 (Frost Peaks) enemy wiring: the per-world boss roll, Info/Display rows, baked walk data shape and strides.

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Admin = require(Server.Rules.Admin)
local Dice = require(Server.Config.Dice)
local Bosses = require(Shared.Bosses)
local Display = require(Shared.Display)
local BossWalk = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.BossWalk)

local W1 = { "GoblinKing", "CursedKing", "CourtJester" }
local W2 = { "AvalancheKing", "BlizzardShaman", "IceDragon" }

-- The pre-world roll, verbatim: World 1 must give the same variants for the same seeds.
local function oldRoll(runId: number, n: number, previous: string?): string
	local pool = {}
	for _, id in W1 do
		if id ~= previous then
			table.insert(pool, id)
		end
	end
	return pool[Random.new(runId * 131 + n):NextInteger(1, #pool)]
end

test("World 1 rolls are unchanged for the same seeds (world omitted, 1 and invalid)", function()
	for runId = 1, 200 do
		local previous
		for n = 1, 8 do
			local want = oldRoll(runId, n, previous)
			expectEq(Bosses.Roll(runId, n, previous), want, "default")
			expectEq(Bosses.Roll(runId, n, previous, 1), want, "world 1")
			expectEq(Bosses.Roll(runId, n, previous, 7), want, "invalid world")
			previous = want
		end
	end
end)

test("World 2 rolls stay in World 2, never repeat, reach all three", function()
	local seen = {}
	for runId = 1, 300 do
		local previous
		for n = 1, 10 do
			local v = Bosses.Roll(runId, n, previous, 2)
			expect(table.find(W2, v) ~= nil, "world 2 variant " .. v)
			expect(v ~= previous, "no repeat")
			expectEq(Bosses.Roll(runId, n, previous, 2), v, "pure")
			seen[v] = true
			previous = v
		end
	end
	for _, id in W2 do
		expect(seen[id], "rolled " .. id)
	end
end)

test(
	"a World 2 match plans and spawns only World 2 bosses; a previous variant of the other world is ignored",
	function()
		local state = Match.New(5, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 2)
		expect(table.find(W2, state.nextBossVariant) ~= nil, "first boss")
		state.wave, state.waveState = 1, "Prep"
		for _, entry in Match.BossPlan(state, 4) do
			expect(table.find(W2, entry.Variant) ~= nil, "plan " .. entry.Variant)
		end
		expect(table.find(W1, Match.New(5, Random.new(1), 0, Dice.Deck).nextBossVariant) ~= nil, "world 1 stays")
		expect(table.find(W2, Bosses.Roll(1, 2, "GoblinKing", 2)) ~= nil, "foreign previous")
	end
)

test("Info and Display rows exist for every variant and nothing needs an ability", function()
	for _, id in Bosses.All do
		local info = Bosses.Info[id]
		expect(info ~= nil and info.Name ~= "" and info.Portrait ~= nil, "info " .. id)
		expectEq(Display.Enemies[id].Name, info.Name, "display name " .. id)
		expectEq(Display.Enemies[id].Color, info.Color, "display colour " .. id)
		expect(Bosses.IsVariant(id) and Admin.BossShape(5, "Boss", id, false), "admin accepts " .. id)
		expect(BossWalk.Has(id), "walk " .. id)
	end
	for _, id in W2 do
		expect(Bosses.Ability[id] == nil and #Bosses.Info[id].Abilities == 0, "no ability " .. id)
	end
	for kind, name in Display.W2Kinds do
		expect(Display.Enemies[name] ~= nil and BossWalk.Has(name), "W2 kind " .. kind)
		expectEq(Display.EnemyKey(kind, nil, 2), name, "key w2 " .. kind)
		expectEq(Display.EnemyKey(kind, nil, 1), kind, "key w1 " .. kind)
	end
	expectEq(Display.EnemyKey("Boss", "IceDragon", 2), "IceDragon", "boss key")
end)

test("baked walk data: frames, joint counts, 7 numbers per frame, stride per layout", function()
	local want = {
		SnowSlime = { 24, 7 },
		FrostBandit = { 18, 13 },
		GlacierGuard = { 28, 16 },
		AvalancheKing = { 36, 18 },
		BlizzardShaman = { 30, 16 },
		IceDragon = { 36, 19 },
	}
	for name, w in want do
		local data = BossWalk.Data[name]
		expectEq(data.Frames, w[1], "frames " .. name)
		local joints = 0
		for joint, list in data.Joints do
			joints += 1
			expectEq(#list, data.Frames * 7, name .. "." .. joint)
		end
		expectEq(joints, w[2], "joints " .. name)
		for arena, factor in { Solo = 1.4994, Coop = 2.259, Duel = 1.708 } do
			expect(math.abs(BossWalk.Stride(name, arena) - data.Stride * factor) < 1e-9, "stride " .. name .. arena)
		end
	end
end)
