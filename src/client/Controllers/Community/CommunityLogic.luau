-- The Rewards NPC's gift as the menu shows it. Display copies of the server's values (Config/Codes "community", Balance.CommunityGroupId);
-- community.spec holds the two together.
local CommunityLogic = {}

CommunityLogic.GROUP = 33284082
CommunityLogic.REWARDS = {
	{ Kind = "Gem", Text = "x1000", Label = "Gems", Plain = true },
	{ Kind = "Coin", Text = "x1500", Label = "Gold", Plain = true },
	{ Kind = "TraitCrystal", Text = "x10", Label = "Trait Crystals", Plain = true },
	{ Kind = "Item", Id = "PotionRoll", Text = "x2", Label = "Roll Potion", Rarity = "Rare", Plain = true },
	{ Kind = "Item", Id = "TabletEpic", Text = "x10", Label = "Epic Shards", Plain = true },
	{ Kind = "RaidToken", Text = "x25", Label = "Raid Tokens", Plain = true },
}
-- The two required tasks open the claim. The optional ones never do: Roblox asks games not to require notifications, and many players
-- (by age or device) cannot turn them on. The reward only needs the favorite: a like cannot be seen, and paying for likes is not allowed.
CommunityLogic.TASKS = {
	{
		Id = "Group",
		Title = "Join the group",
		Need = "Be part of the community",
		Done = "Joined!",
		Button = "JOIN",
		Required = true,
	},
	{
		Id = "Favorite",
		Title = "Like and Favorite the game",
		Need = "Thank you for the support!",
		Done = "Favorited!",
		Button = "FAVORITE",
		Required = true,
	},
	{
		Id = "Notify",
		Title = "Turn on notifications",
		Need = "Optional: hear about new updates",
		Done = "Turned on!",
		Off = "Optional: already on, or not available for you",
		Button = "TURN ON",
	},
}

-- How many of the required tasks are done, and how many there are.
function CommunityLogic.progress(done: { [string]: boolean }): (number, number)
	local n, total = 0, 0
	for _, task in CommunityLogic.TASKS do
		if task.Required then
			total += 1
			n += if done[task.Id] then 1 else 0
		end
	end
	return n, total
end

return CommunityLogic
