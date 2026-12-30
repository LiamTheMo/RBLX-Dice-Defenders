-- Lobby follower dice: slot layout, smoothing, LOD, attribute encode/parse (ownership), entitlement cap.
local Logic = require(game:GetService("ReplicatedStorage").Shared.LobbyFollowerLogic)
local Config = require(game:GetService("ServerScriptService").Server.Config.LobbyFollowers)

local function dist(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

test("slot offsets for N=0..5 sit behind, below the name tag and never overlap", function()
	for n = 0, 5 do
		local o = Logic.slotOffsets(n)
		expectEq(#o, n, "count " .. n)
		for i, p in o do
			expect(p.z > 0.5, "behind the root n=" .. n .. " slot " .. i)
			expect(p.y > -1 and p.y < 1.2, "height")
			for j = i + 1, n do
				expect(dist(p, o[j]) > Logic.DIE_SIZE * 2, "no overlap n=" .. n)
			end
			expect(math.abs(p.x) > 0 or n % 2 == 1, "centred slot only for odd n")
		end
	end
	expectEq(#Logic.slotOffsets(9), 5, "clamped to MAX_SLOTS")
end)

test("world target follows the character yaw", function()
	local o = { x = 0, y = 2, z = 4 }
	local x, y, z = Logic.worldTarget(10, 5, 0, 0, o) -- facing -Z: behind is +Z
	expect(math.abs(x - 10) < 1e-6 and y == 7 and math.abs(z - 4) < 1e-6, "yaw 0")
	local yaw = Logic.yawOf(1, 0) -- facing +X: behind is -X
	local bx, _, bz = Logic.worldTarget(0, 0, 0, yaw, o)
	expect(math.abs(bx + 4) < 1e-6 and math.abs(bz) < 1e-6, "facing +X puts dice at -X")
end)

test("smoothing converges and never overshoots", function()
	local cur = 0
	for _ = 1, 120 do
		cur = Logic.step(cur, 10, 1 / 60, 3)
		expect(cur <= 10, "no overshoot")
	end
	expect(10 - cur < 0.1, "converged")
	expect(Logic.alpha(1 / 60, 5) < Logic.alpha(1 / 60, 1), "later slots lag more")
end)

test("lod: local always full, nearest 6 full, far hidden, low quality local only", function()
	local entries = { { dist = 200, isLocal = true } }
	for i = 1, 8 do
		table.insert(entries, { dist = i * 5, isLocal = false })
	end
	table.insert(entries, { dist = 90, isLocal = false })
	local l = Logic.lod(entries, false)
	expectEq(l[1], "full", "local")
	local full = 0
	for i = 2, 9 do
		if l[i] == "full" then
			full += 1
		end
	end
	expectEq(full, 6, "6 nearest others")
	expectEq(l[8], "lite", "7th nearest in range")
	expectEq(l[10], "off", "beyond range")
	local low = Logic.lod(entries, true)
	expectEq(low[1], "full", "local on Low")
	expectEq(low[2], "lite", "others lite on Low")
end)

test("encode keeps only owned dice in slot order, capped; parse rejects garbage", function()
	local owned = { Dice = { C01 = {}, R02 = {}, E03 = {}, L01 = {} }, Items = {} }
	expectEq(Logic.encode({ "C01", "R02", "E03", "L01", "X99" }, owned, 3), "C01,R02,E03", "cap 3")
	expectEq(Logic.encode({ "C01", "X99", "R02" }, owned, 3), "C01,R02", "unowned dropped")
	expectEq(Logic.encode({ "C01", "R02", "E03", "L01" }, owned, 5), "C01,R02,E03,L01", "cap 5")
	expectEq(Logic.encode(nil, owned, 3), "", "no deck")
	expectEq(#Logic.parse("C01,C01,R02"), 2, "distinct")
	expectEq(#Logic.parse("A,B,C,D,E,F,G"), 5, "max 5")
	expectEq(#Logic.parse(42), 0, "non string")
	expectEq(#Logic.parse(string.rep("A,", 100)), 0, "too long")
	expectEq(#Logic.parse("ABCDEFGHIJ"), 0, "id too long")
end)

test("traits travel with the ids and survive a full deck", function()
	local owned = { Dice = { C01 = { Trait = "Sharp3" }, R02 = {}, E03 = { Trait = "" } }, Items = {} }
	local value = Logic.encode({ "C01", "R02", "E03" }, owned, 5)
	expectEq(value, "C01:Sharp3,R02,E03", "only a real trait is written")
	local ids, traits = Logic.parse(value)
	expectEq(table.concat(ids, ","), "C01,R02,E03", "ids")
	expect(traits.C01 == "Sharp3" and traits.R02 == nil and traits.E03 == nil, "traits by die")
	expectEq(#Logic.parse(":x,,C01:"), 1, "no id is skipped, an empty trait is fine")
	local longest = ""
	for id in require(game:GetService("ReplicatedStorage").Shared.TraitDefs).ById do
		longest = if #id > #longest then id else longest
	end
	local deck, all = { "C01", "C02", "C03", "C04", "C05" }, {}
	for _, id in deck do
		all[id] = { Trait = longest }
	end
	expectEq(
		#Logic.parse(Logic.encode(deck, { Dice = all, Items = {} }, 5)),
		5,
		"five dice with the longest trait still fit"
	)
end)

test("entitlement: 3 dice, all 5 with the Display All pass", function()
	expectEq(Config.maxFollowerDice(false), 3, "default")
	expectEq(Config.maxFollowerDice(true), 5, "owner")
end)
