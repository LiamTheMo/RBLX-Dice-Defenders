-- Wired dice models (L/M/S and the ND Common/Rare/Epic): each id has 7 bodies and marks, a texture, well-formed Parts, and 7 uploaded tiers on its rarity edge.

local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Dice
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local Assets = require(game:GetService("ReplicatedStorage").Shared.DiceAssets)

-- L03-L06 and M03-M05 are Styles stubs (no Texture or Parts yet): exempt from the texture and parts checks only
local STUBS = { L03 = true, L04 = true, L05 = true, L06 = true, M03 = true, M04 = true, M05 = true }
local ASSET_NAME = { C09 = "Dicecoin" } -- asset-side name differs from the Display name (Wager)

test("wired L/M dice carry complete model data", function()
	local rarities = {
		LegendaryModelData = { "L01", "L02", "L03", "L04", "L05", "L06", "L07", "L08", "L09", "L10", "L11" },
		MythicModelData = { "M01", "M02", "M03", "M04", "M05" },
		SecretModelData = { "S01", "S02" },
		NewCommonModelData = { "C08", "C09", "C10", "C11" },
		NewRareModelData = { "R06", "R07" },
		NewEpicModelData = { "E11", "E12", "E13", "E14" },
	}
	for module, ids in rarities do
		local data = require(Dice[module])
		local count = 0
		for _ in data.Styles do
			count += 1
		end
		expect(count == #ids, module .. " holds exactly its style ids")
		for _, typeId in ids do
			local style = data.Styles[typeId]
			expect(
				style ~= nil and style.Name == (ASSET_NAME[typeId] or Display.Dice[typeId].Name),
				typeId .. " style matches Display"
			)
			local ids = Assets.Models[typeId]
			expect(ids ~= nil and #ids == 7, typeId .. " has 7 uploaded tiers")
			for _, assetId in ids or {} do
				expect(type(assetId) == "number" and assetId > 0, typeId .. " tier asset id")
			end
			expect(
				(Assets.EdgeById[typeId] or Assets.Edge[typeId:sub(1, 1)]) == 4,
				typeId .. " authored at the 4-stud scale"
			)
			local bodies, marks = style.Bodies or data.Bodies, style.Marks or data.Marks
			expect(#bodies == 7 and #marks == 7, typeId .. " has 7 bodies and marks")
			expect(STUBS[typeId] or type(style.Texture) == "string", typeId .. " texture")
			local parts = data.Parts[typeId]
			if STUBS[typeId] then
				continue
			end
			local plain = table.find({ "C", "R" }, typeId:sub(1, 1)) ~= nil -- Common/Rare carry the texture only, no jewel parts
			expect(parts ~= nil and (plain or (parts.Gem ~= nil and parts.Trim ~= nil)), typeId .. " has Gem and Trim")
			for name, part in parts do
				expect(
					string.match(part.Color, "^#%x%x%x%x%x%x$") ~= nil and #part.Mesh > 0,
					typeId .. " part " .. name
				)
				expect(name ~= "ChamferedBody" and name ~= "Pips" and name ~= "Stars", typeId .. " part name clash")
			end
		end
	end
end)

test("creature dice carry per-part colours for the grey Roblox import", function()
	for typeId, creature in { L01 = "Snake", M01 = "Wolf", S01 = "Dragon" } do
		for tier = 1, 7 do
			local colours = Assets.Colors[typeId][tier]
			expect(
				string.match(colours[creature] or "", "^#%x%x%x%x%x%x$") ~= nil and colours.Trim ~= nil,
				typeId .. " tier " .. tier .. " colours " .. creature
			)
		end
	end
end)

test("a die with no icon degrades to the tinted roll glyph", function()
	local Sprites = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Sprites)
	local QuestLogic =
		require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.QuestLog.QuestLogic)
	for id, info in Display.Dice do
		local art, tint = QuestLogic.dieArt(id)
		expect(type(art) == "string" and art ~= "", id .. " always resolves an image")
		if Sprites.DieArt[id] == nil then
			expect(
				art == Sprites.Icon.Roll and tint == info.Color,
				id .. " falls back to the Display-tinted roll glyph"
			)
		end
	end
end)

test("every die renders at DICE_SIZE: edge * scale = 4", function()
	local Visuals = require(Dice.Visuals)
	for typeId in Assets.Models do
		local edge = Assets.EdgeById[typeId] or Assets.Edge[typeId:sub(1, 1)]
		expect(edge == 4, typeId .. " edge")
		expect(Visuals.Size(typeId) / edge == 1, typeId .. " model scale is 1")
		-- applyModel scales the model by anchor size / edge
		expect(edge * (Visuals.Size(typeId) / edge) == 4, typeId .. " rendered size")
	end
end)
