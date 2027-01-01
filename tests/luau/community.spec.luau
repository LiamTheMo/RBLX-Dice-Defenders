-- Free Rewards (the Rewards NPC): the menu shows exactly what the server pays, and only the required tasks open the claim.
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Server = game:GetService("ServerScriptService").Server
local CommunityLogic = require(Controllers.Community.CommunityLogic)
local Balance = require(Server.Config.Balance)
local Codes = require(Server.Config.Codes)

test("the menu shows every reward the server pays, with the same amounts", function()
	local gift = Codes.ById.community
	local pays = {
		Gem = gift.Gems,
		Coin = gift.Gold,
		TraitCrystal = gift.TraitCrystals,
		RaidToken = gift.RaidTokens,
	}
	for id, n in gift.Items do
		pays[id] = n
	end
	for _, chip in CommunityLogic.REWARDS do
		local key = chip.Id or chip.Kind
		expectEq(chip.Text, "x" .. tostring(pays[key]), key)
		pays[key] = nil
	end
	expectEq(next(pays), nil, "nothing paid that is not shown")
	expectEq(CommunityLogic.GROUP, Balance.CommunityGroupId, "same group")
end)

test("progress counts the required tasks only: notifications never gate the claim", function()
	local n, total = CommunityLogic.progress({ Notify = true })
	expect(n == 0 and total == 2, "the optional task does not count")
	n = CommunityLogic.progress({ Group = true, Favorite = true })
	expectEq(n, 2, "both required done")
end)
