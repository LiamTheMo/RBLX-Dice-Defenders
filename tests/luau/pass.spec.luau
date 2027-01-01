-- The Odyssey Pass (Rules/Pass, Config/Pass): XP, levels, both rows, the two paid products and the save.
local Server = game:GetService("ServerScriptService").Server
local Config = require(Server.Config.Pass)
local Pass = require(Server.Rules.Pass)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Claims = require(Server.Rules.Claims)
local Shop = require(Server.Rules.Shop)
local ShopConfig = require(Server.Config.Shop)

local NOW = Config.EndsAt - 1000

local function profile()
	return ProfileSchema.Default()
end

test("fifty levels, Tiamat at the end, no random die in either row", function()
	expectEq(#Config.Levels, 50)
	expectEq(Config.Levels[50][1].Dice.S12, 1)
	expect(Config.Levels[50][2].Shiny.S12, "Premium gets her Shiny look")
	for n, row in Config.Levels do
		for _, bundle in row do
			expect(
				bundle.RandomDie == nil and (bundle.Dice == nil or n == 50),
				"level " .. n .. ": Tiamat is the only die"
			)
		end
	end
end)

test("level 1 is there from the start and pays once", function()
	local p = profile()
	local lapis = p.Lapis
	local ok = Claims.Claim(p, "PASS", NOW, true)
	expect(ok, "claim")
	expectEq(p.Lapis, lapis + 40)
	local again, code = Claims.Claim(p, "PASS", NOW, true)
	expectEq(again, false)
	expectEq(code, "NotComplete")
	expectEq(p.Pass.Paid, 0, "the Premium row stays unclaimed")
end)

test(
	"a run gives XP per wave by mode, never more than its minutes allow, and stops at the end of the season",
	function()
		local p = profile()
		local wave, daily = Config.WaveXp, Config.QuestXp.Daily
		local function run(mode: string, seconds: number?, cleared: boolean?)
			return { Mode = mode, Seconds = seconds or 1e6, Cleared = cleared == true, Admin = true }
		end
		local seen = {}
		for seed = 1, 40 do
			local xp = Pass.Run(p, 10, nil, run("Infinite", nil, true), NOW, Random.new(seed))
			local n = 10 + Config.WinWaves
			expect(xp >= n * wave.Infinite[1] and xp <= n * wave.Infinite[2], "a won run: " .. xp)
			seen[xp] = true
			p.Pass.Xp = 0
		end
		expect(next(seen, next(seen)) ~= nil, "not the same amount every time")
		local ride = Pass.Run(p, 20, 1, run("Odyssey"), NOW)
		expect(ride >= 20 * wave.Odyssey[1] and ride <= 20 * wave.Odyssey[2], "an Odyssey")
		expectEq(Pass.Run(p, 10, 1, run("Infinite"), Config.EndsAt), 0)
		expectEq(
			Pass.Run(p, 20, 1, run("Odyssey", 30), NOW),
			Config.MaxPerMinute / 2,
			"half a minute gives half a minute's worth"
		)
		expectEq(Pass.Run(p, 20, 1, { Mode = "Duel", Seconds = 900, Admin = true }, NOW), 0, "no other mode pays")
		local last = 0
		for _, range in
			{ wave.Story[1], wave.Story[2], wave.Story[3], wave.Story[4], wave.Infinite, wave.Raid, wave.Odyssey }
		do
			expect(range[1] + range[2] > last, "the longer the mode, the more a wave gives")
			last = range[1] + range[2]
		end
		local quest = Pass.Quest(p, "Daily", NOW, true)
		expect(quest >= daily[1] and quest <= daily[2], "a daily quest")
		expectEq(Pass.Quest(p, nil, NOW, true), 0)
		for _ = 1, 400 do
			Pass.Run(p, 100, 1, run("Odyssey", nil, true), NOW)
		end
		expectEq(Pass.View(p).Level, 50)
		expectEq(p.Pass.Xp, 49 * Config.XpPerLevel, "never past the last level")
	end
)

test("Premium pays its row back to level 1; everything lands in one claim", function()
	local p = profile()
	p.Pass.Xp = 4 * Config.XpPerLevel -- level 5
	expect(Claims.Claim(p, "PASS", NOW, true), "free row")
	expectEq(p.Pass.Free, 5)
	local lapis = p.Lapis
	local io = {
		changed = function() end,
		save = function()
			return true
		end,
		warn = function() end,
	}
	expectEq(Shop.Process(p, ShopConfig.ById.PassPremium, "r1", io), "PurchaseGranted")
	expect(p.Pass.Premium, "bought")
	expect(Claims.Claim(p, "PASS", NOW, true), "premium row")
	expectEq(p.Lapis, lapis + 400, "levels 1 and 2 of the Premium row")
	expectEq(p.Pass.Paid, 5)
	local gems = p.Gems
	expectEq(Shop.Process(p, ShopConfig.ById.PassPremium, "r2", io), "PurchaseGranted")
	expectEq(p.Gems, gems + Config.OwnedGems, "bought twice: made good in Gems")
	expectEq(Shop.Process(p, ShopConfig.ById.PassSkip10, "r3", io), "PurchaseGranted")
	expectEq(Pass.View(p).Level, 15)
	p.Pass.Xp = 45 * Config.XpPerLevel -- level 46: only four are left to skip
	gems = p.Gems
	expectEq(Shop.Process(p, ShopConfig.ById.PassSkip10, "r4", io), "PurchaseGranted")
	expectEq(Pass.View(p).Level, 50)
	expectEq(p.Gems, gems + 6 * Config.SpareGems)
	expect(Claims.Claim(p, "PASS", NOW, true), "the rest")
	expectEq(p.Dice.S12.Copies, 2, "one free copy and two of Premium")
	expectEq(p.Items.ShinyS12, 1)
end)

test("the event lock closes the pass for players", function()
	local p = profile()
	local Locks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
	if Locks.CanAccess(Config.Lock, false) then
		return
	end
	local ok, code = Claims.Claim(p, "PASS", NOW, false)
	expectEq(ok, false)
	expectEq(code, "Locked")
	expectEq(Pass.Run(p, 10, 1, { Mode = "Raid", Seconds = 900 }, NOW), 0)
end)

test("a save keeps its pass and its Shiny choice; another season starts over", function()
	local p = profile()
	p.Pass = { Season = Config.Season, Xp = 2500, Premium = true, Free = 2, Paid = 1 }
	p.Dice.S12 = { Level = 1, Copies = 0, ShinyOff = true }
	local back = ProfileSchema.Migrate(p)
	expectEq(back.Pass.Xp, 2500)
	expectEq(back.Pass.Premium, true)
	expectEq(back.Pass.Paid, 1)
	expectEq(back.Dice.S12.ShinyOff, true)
	p.Pass.Season = "Old"
	expectEq(ProfileSchema.Migrate(p).Pass.Xp, 0)
	p.Pass = { Season = Config.Season, Xp = 0 / 0, Free = -3, Paid = 1e9 }
	local fixed = ProfileSchema.Migrate(p).Pass
	expectEq(fixed.Xp, 0)
	expectEq(fixed.Free, 0)
	expectEq(fixed.Paid, 50)
end)
