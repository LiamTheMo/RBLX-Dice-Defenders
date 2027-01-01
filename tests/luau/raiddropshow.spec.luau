-- Every Secret die a boss or a raid can drop has its film, and the particles of the films are ones the engine takes.
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local FilmsReady = require(Controllers.Play.DropFilms.Ready)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local Raids = require(game:GetService("ServerScriptService").Server.Config.Raids)

test("every Secret die a boss drops has its cutscene", function()
	local seen = 0
	for _, id in require(game:GetService("ServerScriptService").Server.Config.Balance).BossDice do
		expect(FilmsReady[id], id)
	end
	for _, raid in Raids.List or Raids do
		for _, d in type(raid) == "table" and raid.Dice or {} do
			if Display.Dice[d.Id].Rarity == "Secret" then
				seen += 1
				expect(FilmsReady[d.Id], d.Id)
			end
		end
	end
	expect(seen >= 2, "both raids have one")
end)

test("every particle picture is there", function()
	local Fx = require(Controllers.Play.RaidDropFx)
	local textures = require(Controllers.Effects.FxCore).EMITTER_TEXTURES
	for _, key in Fx.Textures do
		expect(textures["FxTex_" .. key], key)
	end
end)

test("every particle curve is one the engine takes: two to twenty keys, from 0 to 1", function()
	local anything = setmetatable({}, {
		__index = function(self)
			return self
		end,
	})
	local function keys(list)
		if type(list) == "table" and #list > 0 then
			expect(
				#list >= 2 and #list <= 20 and list[1].Time == 0 and list[#list].Time == 1,
				`a curve of {#list} keys`
			)
			for i = 2, #list do
				expect(list[i].Time >= list[i - 1].Time, "keys in order")
			end
		end
		return list
	end
	Enum = anything
	NumberSequence, ColorSequence = { new = keys }, { new = keys }
	NumberSequenceKeypoint = {
		new = function(t, v)
			return { Time = t, Value = v }
		end,
	}
	ColorSequenceKeypoint = NumberSequenceKeypoint
	NumberRange = {
		new = function(a, b)
			expect(b == nil or a <= b, `range {a} to {b}`)
			return a
		end,
	}
	local Fx = require(Controllers.Play.RaidDropFx)
	local made = 0
	local stage = {
		at = function() end,
		emitter = function()
			made += 1
			return {}
		end,
	}
	for name in Fx.Effects do
		Fx.Build(stage, { { 1, name, Vector3.zero, Color = Color3.new(1, 0, 0), To = 5 } })
	end
	expect(made > 40, "every layer was built")
end)
