local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Art = require(Effects.Boss.WorldBossArt)
local Patterns = require(Effects.Boss.WorldBossPatterns)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local FxCore = require(Effects.FxCore)
local Layers = require(Effects.EmitterLayers)
local Textures = require(Effects.FxTextures)

local function uploaded(sprite)
	expect(Textures[sprite] and Textures[sprite].Texture ~= nil, sprite .. " uploaded")
end

local function check(spec, persistent)
	expectEq(FxCore.validateSpec(spec), nil, spec[1].texture)
	local low = 0
	for _, layer in spec do
		expectEq(Layers.validateExtras(layer), nil, layer.texture)
		uploaded(layer.texture)
		low += FxCore.scaleCount("Low", true, layer, layer.burst or 0)
		if not persistent then
			expectEq(layer.steady, nil, "no permanent layer on a one-shot")
		end
	end
	expect(low > 0, "at least one visible reduced-motion cue")
end

test("five actors and all 18 moves have consistent art routes", function()
	local actors, moves = 0, 0
	for look, actor in Patterns.Actors do
		actors += 1
		uploaded("FxTex_" .. actor.hand)
		expectEq(#actor.joints, 2, look)
		for id in Art.Looks[look].marks do
			moves += 1
			expect(Patterns.Moves[id] ~= nil, id)
			expectEq(Art.ByAbility[id], look, id)
		end
	end
	expectEq(actors, 5)
	expectEq(moves, 18)
end)

for look in Patterns.Actors do
	local art = Art.Looks[look]
	test(look .. " milestones and moving phase seals", function()
		for phase = 1, 3 do
			check(Patterns.Idle(art, 10, phase), true)
		end
		for _, stage in { "entry", 2, 3, "death" } do
			check(Patterns.Milestone(art, stage))
		end
	end)
	for id in art.marks do
		test(look .. " " .. id .. " cast and follow-through", function()
			local def = Lib.Abilities[id]
			local move = Patterns.Moves[id]
			for _, duration in { 0.1, def.CastAt } do
				local charge = Patterns.Charge(art, id, duration)
				expect(#charge <= 4, "two spare channels for animated limbs")
				check(charge, true)
			end
			check(Patterns.Cast(art, id))
			if def.Hits == "Board" then
				check(Patterns.Target(art, id))
			end
			local op = def.Ops[1]
			if move.action == "summon" then
				expectEq(op.Op, "Summon")
				local follow = Patterns.Follow(art, id, #op.Kinds, op.Gap)
				check(follow)
				expectEq(follow[1].at, (#op.Kinds - 1) * op.Gap)
			elseif move.action == "dash" then
				expectEq(op.Op, "Dive")
				check(Patterns.Follow(art, id, 3, 0.09))
			end
		end)
	end
end
