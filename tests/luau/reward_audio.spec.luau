local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local assets = require(controllers.Effects.GameFeedbackAudioAssets)
local logic = require(controllers.RewardRevealLogic)

test("The reward bank uses 20 separate regions with exact lengths and silent guards", function()
	local previous, count = 0, 0
	local function region(key, duration)
		local cue = assets["Reveal" .. key]
		expectEq(cue.id, assets.RevealSlam1.id, key)
		expect(cue.warm >= 5 and cue.priority == 3 and cue.gain > 0, key)
		expectNear(cue.start - previous, 0.2, 1e-6, key)
		expectNear(cue.finish - cue.start, duration, 1e-6, key)
		count += 1
		previous = cue.finish
	end
	for i = 1, 3 do
		region("Slam" .. i, 0.3)
	end
	region("Whoosh", 0.14)
	region("Tick", 0.04)
	region("Total", 0.25)
	region("Coin", 0.45)
	region("Gem", 0.45)
	region("Crystal", 0.5)
	region("Xp", 0.4)
	region("Item", 0.45)
	region("Potion", 0.45)
	region("Die", 0.5)
	region("ChargeLegendary", 0.35 + 0.09)
	region("ChargeMythic", 0.45 + 0.09)
	region("ChargeSecret", 0.60 + 0.09)
	region("SlamLegendary", 1.2)
	region("SlamMythic", 1.5)
	region("SlamSecret", 1.8)
	region("Stamp", 0.35)
	expectEq(count, 20)
	expect(assets.RevealSlam1.id ~= assets.RewardScatter.id)
end)

-- Capture the card's individual beats without touching sound devices.
local active = {}
__defineModule(controllers.Effects.GameFeedbackAudio.__path, function()
	return {
		PlayShow = function(stage, name, _, pitch)
			expect(assets[name] and string.match(name, "^Reveal"), name)
			active[stage] = active[stage] or {}
			table.insert(active[stage], { name = name, pitch = pitch or 1 })
		end,
		StopShow = function(stage)
			active[stage] = nil
		end,
	}
end)
for _, node in
	{
		controllers.Effects.StoryMusic,
		controllers.Roll.Cutscene.RollMusicDuck,
		controllers.NetClient,
		controllers.Settings.SettingsLogic,
	}
do
	__defineModule(node.__path, function()
		return {}
	end)
end
local audio = require(controllers.UiSounds)

test("Impact cuts charge and air, rotates the three takes and keeps the rarity and material layers", function()
	local stage, previous = {}, nil
	for _, rarity in { "Legendary", "Mythic", "Secret" } do
		local card = { Kind = "Die", Rarity = rarity }
		audio.Reveal(stage, "Charge", card)
		expectEq(active[stage][1].name, "RevealCharge" .. rarity)
		if rarity ~= "Mythic" then -- skip straight to impact on the middle card
			audio.Reveal(stage, "Whoosh", card)
			expectEq(active[stage][2].name, "RevealWhoosh")
		end
		audio.Reveal(stage, "Slam", card)
		expectEq(#active[stage], 3)
		local take = active[stage][1].name
		expect(take ~= previous and string.match(take, "^RevealSlam[123]$"))
		previous = take
		expectEq(active[stage][2].name, "RevealDie")
		expectEq(active[stage][3].name, "RevealSlam" .. rarity)
		audio.StopReveal(stage)
		expectEq(active[stage], nil)
	end
end)

test("Real catalog materials, potions and currencies play their own layer and leave unrelated rewards alone", function()
	local stage = {}
	for _, kind in { "Coin", "Gem", "Crystal", "Xp" } do
		audio.Reveal(stage, "Slam", { Kind = kind })
		expectEq(active[stage][2].name, "Reveal" .. kind)
	end
	local items = { { Id = "W3Mat3", Kind = "Material", Name = "Material" } }
	for id, layer in
		{ TabletRare = "Item", W3Mat3 = "Item", PotionRoll = "Potion", PotionShard = "Potion", GoldPouch = "Coin" }
	do
		local card = logic.Cards({ { Kind = "Item", Id = id } }, items)[1]
		audio.Reveal(stage, "Slam", card)
		expectEq(active[stage][2].name, "Reveal" .. layer)
	end
	for _, kind in { "Item", "Weapon" } do
		audio.Reveal(stage, "Slam", { Kind = kind, Id = "Unknown" })
		expectEq(#active[stage], 1)
	end
end)

test("Five ticks rise in pitch and cleanup only stops the intended card", function()
	local stage, other, pitch = {}, {}, 0
	audio.Reveal(other, "Charge", { Rarity = "Secret" })
	for i = 1, 5 do
		audio.Reveal(stage, "Tick", {}, i)
		expect(active[stage][i].pitch > pitch)
		pitch = active[stage][i].pitch
	end
	audio.Reveal(stage, "Stamp", {})
	audio.Reveal(stage, "Total", {})
	expectEq(active[stage][6].name, "RevealStamp")
	expectEq(active[stage][7].name, "RevealTotal")
	audio.StopReveal(stage)
	expectEq(active[stage], nil)
	expectEq(active[other][1].name, "RevealChargeSecret")
end)
