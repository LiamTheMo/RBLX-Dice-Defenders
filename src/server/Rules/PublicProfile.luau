-- Public profile card of a player in this server (the ViewPlayer remote). Pure: lookups are injected, no services.
-- PUBLIC fields only (whitelist below); gems, gold, items, settings, codes and purchases never leave the server.
local Progression = require(script.Parent.Parent.Config.Progression)
local Rating = require(script.Parent.Rating)
local Titles = require(script.Parent.Titles)

local PublicProfile = {}

PublicProfile.MAX_DICE = 5

local function num(v: any): number
	return if type(v) == "number" and v == v and v >= 0 and v < 2 ^ 31 then math.floor(v) else 0
end

local function str(v: any, max: number): string
	return if type(v) == "string" then string.sub(v, 1, max) else ""
end

-- The summary for one loaded profile. Never throws: a corrupt sub-table just leaves its fields at the defaults.
function PublicProfile.Build(userId: number, name: string, displayName: string, profile: any)
	local out = {
		UserId = userId,
		Name = str(name, 24),
		DisplayName = str(displayName, 40),
		Level = 1,
		TitleId = "",
		BestWave = num(profile.BestWave),
		RunsPlayed = num(profile.RunsPlayed),
		TopDice = {},
	}
	local okLevel, level = pcall(Progression.Level, profile.Xp, Progression.Account)
	if okLevel then
		out.Level = num(level)
	end
	local okTitle, title = pcall(Titles.Equipped, profile, out.Level, userId)
	if okTitle and type(title) == "string" then
		out.TitleId = str(title, 8)
	end
	local okRating, view = pcall(Rating.View, profile.Rating)
	if okRating and type(view) == "table" then
		out.Rating = {
			Rank = str(view.Rank, 16),
			Tier = num(view.Tier),
			DR = num(view.DR),
			Wins = num(view.Wins),
			Losses = num(view.Losses),
			BestStreak = num(view.BestStreak),
		}
	end
	-- "Top Used Dice" in the Profile menu is the equipped deck: same order, same cap rule.
	local deck, dice = profile.Deck, profile.Dice
	if type(deck) == "table" and type(dice) == "table" then
		for i = 1, #deck do
			local id = deck[i]
			local die = if type(id) == "string" then dice[id] else nil
			if type(die) == "table" and #out.TopDice < PublicProfile.MAX_DICE then
				table.insert(out.TopDice, { Id = str(id, 8), Level = math.max(1, num(die.Level)), Evo = num(die.Evo) })
			end
		end
	end
	return out
end

-- (true, summary) for a player currently in this server whose profile is loaded, else (false, "NotFound"), or (false, "Private")
-- when its owner switched the Public Profile setting off (the owner still sees their own).
-- getPlayer(userId) -> { Name, DisplayName }? ; getProfile(userId) -> profile?
function PublicProfile.View(userId: any, getPlayer: (number) -> any, getProfile: (number) -> any, viewerId: number?)
	if type(userId) ~= "number" or userId ~= userId then
		return false, "NotFound"
	end
	local player = getPlayer(userId)
	local profile = if player then getProfile(userId) else nil
	if player == nil or type(profile) ~= "table" then
		return false, "NotFound"
	end
	if userId ~= viewerId and type(profile.Settings) == "table" and profile.Settings.publicProfile == false then
		return false, "Private"
	end
	return true, PublicProfile.Build(userId, player.Name, player.DisplayName, profile)
end

-- RemoteGuard check: a Roblox user id.
function PublicProfile.Shape(userId: any): boolean
	return type(userId) == "number" and userId >= 1 and userId <= 2 ^ 53 and userId == math.floor(userId)
end

return PublicProfile
