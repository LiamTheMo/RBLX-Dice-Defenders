-- World 1 enemy models (docs/ENEMY_W1_CHECK.md): every W1 look has an uploaded model, baked walk data and an extras row.

local Shared = game:GetService("ReplicatedStorage").Shared
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Worlds = require(Shared.Worlds)
local EnemyAssets = require(Shared.EnemyAssets)
local BossWalk = require(Controllers.BossWalk)
local EnemyFxData = require(Controllers.Effects.EnemyFxData)

test("each World 1 look has an uploaded model, walk data and extras", function()
	local seen = 0
	for _, look in Worlds.Info[1].ById do
		local entry = EnemyAssets.Models[look.Model]
		if entry then
			seen += 1
			expectEq(entry.Variant, look.Id, "registry variant of " .. look.Model)
			expect(entry.AssetId > 0 and entry.Texture > 0, "asset ids " .. look.Model)
			expect(BossWalk.Has(look.Model), "walk data " .. look.Model)
			expect(BossWalk.Data[look.Model].Stride > 0, "stride " .. look.Model)
			expect(EnemyFxData[look.Id] ~= nil, "extras row " .. look.Id)
		end
	end
	expectEq(seen, 39, "twelve uploaded World 1 models, the raids' own and the figures of the drop films")
end)

test("King Ant animates both wings and pinions in its main rig", function()
	expect(EnemyAssets.Models.KingAnt.Wings == nil, "no duplicate wing mesh")
	local walk = BossWalk.Data.KingAnt
	for _, bone in { "Wing_L", "Wing_R", "Pinion_L", "Pinion_R" } do
		local track = walk.Joints[bone]
		expect(track ~= nil and #track == walk.Frames * 7, "complete wing track " .. bone)
	end
end)

test("bosses are much bigger than elites", function()
	expect(Worlds.TargetHeight.Boss >= Worlds.TargetHeight.Brute * 1.9, "boss at least ~2x elite")
end)

test("extras rows only name real looks", function()
	for id in EnemyFxData do
		local ok = false
		for w = 1, Worlds.Count do
			ok = ok or Worlds.Info[w].ById[id] ~= nil
		end
		expect(ok, "look " .. id)
	end
end)

test("role target heights are ordered fast < normal < elite < boss with explicit double-size variants", function()
	local T = Worlds.TargetHeight
	expect(T.Runner < T.Grunt and T.Grunt < T.Brute and T.Brute < T.Boss, "target order")
	for w = 1, Worlds.Count do
		for _, v in Worlds.Info[w].Variants do
			expect(math.abs(Worlds.ScaleFor(v, 5) * 5 - T[v.Role] * v.Scale) < 1e-6, "ScaleFor " .. v.Id)
			if EnemyAssets.Models[v.Model] then
				local enlarged = v.Id == "W1N2"
					or v.Id == "W1N3"
					or v.Id == "W1E2"
					or v.Id == "W1E3"
					or (w == 2 and (v.Role == "Grunt" or v.Role == "Brute"))
				if enlarged then
					expectEq(v.Scale, 2, "requested scale " .. v.Id)
				elseif w >= 3 and v.Role == "Grunt" then
					expectEq(v.Scale, 1.25, "requested scale " .. v.Id)
				else
					expect(v.Scale >= 0.9 and v.Scale <= 1.1, "fine-tune range " .. v.Id)
				end
			end
		end
	end
	expect(
		T.Runner * 1.1 < T.Grunt * 0.9 and T.Grunt * 1.1 < T.Brute * 0.9 and T.Brute * 1.1 < T.Boss * 0.9,
		"bands do not overlap"
	)
end)

test("the three World 1 bosses scale to the boss target from their native height", function()
	for _, id in { "W1B1", "W1B2", "W1B3" } do
		local look = Worlds.Looks[id]
		expect(look ~= nil and look.Role == "Boss", "boss look " .. id)
		expect(
			math.abs(Worlds.ScaleFor(look, 9.04) * 9.04 - Worlds.TargetHeight.Boss * look.Scale) < 1e-6,
			"scaled height " .. id
		)
	end
end)

test("every boss look resolves to its own model, never another boss's", function()
	local owner = {}
	for w = 1, Worlds.Count do
		for _, v in Worlds.Info[w].Variants do
			if v.Role == "Boss" then
				expect(owner[v.Model] == nil, "model shared by two boss looks: " .. v.Model)
				owner[v.Model] = v.Id
				if w == 1 then
					local entry = EnemyAssets.Models[v.Model]
					expect(
						entry ~= nil and entry.Variant == v.Id,
						"W1 boss " .. v.Id .. " has its own EnemyAssets entry"
					)
					expect(
						v.Model ~= v.Ability and EnemyAssets.Models[v.Ability] == nil,
						"legacy variant is not an uploaded model: " .. v.Id
					)
				end
			end
		end
	end
end)

test("Scout Ant wings and the raid boss own assets", function()
	local scout = EnemyAssets.Models.ScoutAnt
	expect(scout.Wings ~= nil and scout.Wings.AssetId > 0 and scout.Wings.Texture ~= scout.Texture, "Scout Ant wings")
	expect(scout.Wings.Transparency > 0.2 and scout.Wings.Transparency < 0.6, "translucent Scout Ant wings")
	local raid = Worlds.Looks.RB1
	expectEq(Worlds.Look(1, "Boss", "HexEmperor", 1, 1), "RB1", "the raid boss has its own look in World 1")
	expectEq(table.find(Worlds.Info[1].ByRole.Boss, raid), nil, "but is never one of its bosses")
	expectEq(EnemyAssets.Models[raid.Model].Variant, raid.Id, "registry")
	expect(BossWalk.Has(raid.Model), "walk")
	expect(EnemyFxData.RB1 ~= nil, "extras")
end)
