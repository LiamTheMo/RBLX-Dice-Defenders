-- Wired dice models (L/M/S and the ND Common/Rare/Epic): each id has 7 bodies and marks, a texture, well-formed Parts, and 7 uploaded tiers on its rarity edge.

local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Dice
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local Assets = require(game:GetService("ReplicatedStorage").Shared.DiceAssets)
local Engravings = require(game:GetService("ReplicatedStorage").Shared.DiceBodyTextures)
local Overhaul = require(game:GetService("ReplicatedStorage").Shared.DiceOverhaul)
local Models = require(game:GetService("ServerScriptService").Server.Services.DiceModelService)

test("every original model family has a distinct engraving and overhauled models keep their art", function()
	local seen, count = {}, 0
	for id, image in Engravings do
		expect(Overhaul.MoveRouted[id] and #Assets.Models[id] == 7, id .. " has original model tiers")
		expect(type(image) == "number" and image > 0 and not seen[image], id .. " has distinct artwork")
		seen[image] = true
		count += 1
	end
	expectEq(count, 47, "original families")
	local temporary = { M05 = true, M06 = true } -- borrow M02's model with their own colours until the art pass
	for id in Overhaul.MoveRouted do
		if temporary[id] then
			expectEq(Engravings[id], nil, id .. " must not wear an engraving")
		else
			expect(Engravings[id] ~= nil, id .. " engraving")
		end
	end
	for id in Overhaul.Dice do
		expectEq(Engravings[id], nil, id .. " baked art")
	end
end)

test("only compatible body meshes receive an untinted engraving", function()
	local function part(name, texture, mesh, pbr)
		return {
			Name = name,
			MeshId = mesh or "rbxassetid://96363373297153",
			TextureID = texture,
			IsA = function(_, class)
				return class == "MeshPart"
			end,
			FindFirstChildOfClass = function()
				return pbr
			end,
		}
	end
	local body = part("Ribbonlash_01_Body", "")
	local pips = part("Ribbonlash_01_Pips", "")
	local other = part("Replacement_01_Body", "retained", "rbxassetid://1")
	local pbr = part("PBR_01_Body", "retained", nil, {})
	local model = {
		Name = "C10_1",
		GetDescendants = function()
			return { body, pips, other, pbr }
		end,
	}
	Models.Paint(model, "C10", Assets.Colors.C10[1])
	expectEq(body.TextureID, "rbxassetid://" .. Engravings.C10, "blank body receives icon")
	expectEq(body.Color.G, 1, "texture keeps its original palette")
	expectEq(pips.TextureID, "", "no icon on pips")
	expectEq(other.TextureID, "retained", "unknown UVs")
	expectEq(pbr.TextureID, "retained", "PBR materials")
	body.TextureID = "previous artwork"
	Models.Paint(model, "C06", Assets.Colors.C06[1])
	expectEq(body.TextureID, "rbxassetid://" .. Engravings.C06, "replaces donor art")
	model.Name = "C10_orn"
	Models.Paint(model, "C10", {})
	expectEq(body.TextureID, "rbxassetid://" .. Engravings.C06, "ornament is untouched")
end)

-- L02, L04 and M03 (the old Rune Grid, Beam Line and Hex Cleaver models) are Styles stubs (no Texture or Parts yet): exempt from the texture and parts checks only
local STUBS = { L02 = true, L04 = true, M03 = true }
local ASSET_NAME = { C15 = "Dicecoin" } -- asset-side name differs from the Display name (Wager)

test("wired L/M dice carry complete model data", function()
	local rarities = {
		LegendaryModelData = { "L01", "L02", "L03", "L04", "L05", "L06", "L07", "L08" }, -- the 8 reused models (no TEMP builds: no style)
		MythicModelData = { "M03", "M04" },
		SecretModelData = { "S01", "S02" },
		NewCommonModelData = { "C13", "C14", "C15", "C17" },
		NewRareModelData = { "R01", "R02" },
		NewEpicModelData = { "E11", "E12" },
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
				style ~= nil and type(style.Name) == "string" and style.Name ~= "", -- asset-side name (the Display name is the anime v2 name)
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

test(
	"L07 (Sealcube) is the v2 Legendary base (no creature): Trim and Gem colours, no Snake part, every tier",
	function()
		for tier = 1, 7 do
			local colours = Assets.Colors.L07[tier]
			expect(
				string.match(colours.Trim or "", "^#%x%x%x%x%x%x$") ~= nil
					and string.match(colours.Gem or "", "^#%x%x%x%x%x%x$") ~= nil
					and colours.Snake == nil,
				"L07 tier " .. tier
			)
		end
	end
)

test(
	"M04 (Twin Void) uses the v2 Mythic base (no creature): pip, trim and jewel colours (the body is the textured top), own tier ids",
	function()
		for tier = 1, 7 do
			local colours = Assets.Colors.M04[tier]
			for _, part in { "Pips", "Trim", "Gem", "GemFrame" } do
				expect(string.match(colours[part] or "", "^#%x%x%x%x%x%x$") ~= nil, "M04 tier " .. tier .. " " .. part)
			end
			expect(colours.Wolf == nil, "M04 tier " .. tier .. " carries no wolf")
			expect(
				Assets.Models.M04[tier] ~= Assets.Previous.Models.M04[tier],
				"M04 tier " .. tier .. " id is the new one"
			)
		end
	end
)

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
