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
	expectEq(seen, 10, "ten uploaded World 1 models")
end)

test("King Ant wings are a separate translucent part", function()
	local w = EnemyAssets.Models.KingAnt.Wings
	expect(w ~= nil and w.AssetId > 0 and w.Texture > 0, "wings ids")
	expect(w.Transparency > 0.2 and w.Transparency < 0.6, "translucent")
	expect(w.Texture ~= EnemyAssets.Models.KingAnt.Texture, "own texture")
end)

test("bosses are much bigger than elites", function()
	expect(Worlds.TargetHeight.Boss >= Worlds.TargetHeight.Brute * 2.5, "boss at least 2.5x elite")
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

test("role target heights are ordered fast < normal < elite < boss; own-model variants stay inside the role band", function()
	local T = Worlds.TargetHeight
	expect(T.Runner < T.Grunt and T.Grunt < T.Brute and T.Brute < T.Boss, "target order")
	for w = 1, Worlds.Count do
		for _, v in Worlds.Info[w].Variants do
			expect(math.abs(Worlds.ScaleFor(v, 5) * 5 - T[v.Role] * v.Scale) < 1e-6, "ScaleFor " .. v.Id)
			if EnemyAssets.Models[v.Model] then -- a model with its own size: the fine-tune may not blur the hierarchy (+-10%)
				expect(v.Scale >= 0.9 and v.Scale <= 1.1, "fine-tune range " .. v.Id)
			end
		end
	end
	expect(T.Runner * 1.1 < T.Grunt * 0.9 and T.Grunt * 1.1 < T.Brute * 0.9 and T.Brute * 1.1 < T.Boss * 0.9, "bands do not overlap")
end)
