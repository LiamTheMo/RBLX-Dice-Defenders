-- Lobby leaderboards (Workspace.Lobby_v3.Leaderboards): top 100 by Dice Rating and by best wave (with its mode).
-- Writes: DR(player, dr) after a Duel settles, Wave(player, wave, mode) after a run settles, and both once on load.
-- Reads: every REFRESH_SECONDS one GetSortedAsync per board; the rows go to ReplicatedStorage.Leaderboards.<Board> as JSON
-- ([{U = userId, N = name, V = value, M = "Solo"|"Coop"|nil}]) which the client draws on the map's SurfaceGuis.
-- Nothing here yields the caller or throws.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Rewards = require(script.Parent.Parent.Rules.Rewards)
local Rules = require(script.Parent.Parent.Rules.Leaderboard)
local ProfileService = require(script.Parent.ProfileService)
local ShopService = require(script.Parent.ShopService)

local LeaderboardService = {}

local REFRESH_SECONDS = 120
local SUFFIX = if RunService:IsStudio() then "_Studio" else "" -- test progress never touches the live boards

local stores = {} -- "DR" | "Wave" -> OrderedDataStore, or nil when unavailable (Studio without API access)
local closedStores = {} -- "Wave" | "Wave2" -> the previous season's store (read only), when there is one
local closedWaves = {} -- board -> the closed season's top waves, read once per server (it never changes)
local values: Folder
local names = {} -- userId -> name, resolved once per server

local function nameOf(userId: number): string
	if names[userId] == nil then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok then name else "Player"
	end
	return names[userId]
end

function LeaderboardService.DR(player: Player, dr: number)
	local store = stores.DR
	if store == nil then
		return
	end
	task.spawn(pcall, store.SetAsync, store, tostring(player.UserId), dr)
end

function LeaderboardService.Wave(player: Player, wave: number, mode: string?, world: number?)
	if world ~= nil and world >= 3 then
		return -- worlds 3 and 4 have no board yet
	end
	local store = if world == 2 then stores.Wave2 else stores.Wave -- Moonlit Mountain has its own board
	if store == nil then
		return
	end
	task.spawn(pcall, store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Rules.NextWave(old, wave, mode)
	end)
end

-- The closed season's top waves for `board`, cached; nil when the read failed (tried again next time).
local function finalWaves(board: string): { number }?
	if closedWaves[board] == nil then
		local ok, waves = pcall(function()
			local out = {}
			for _, entry in closedStores[board]:GetSortedAsync(false, Rules.Size):GetCurrentPage() do
				table.insert(out, (Rules.DecodeWave(entry.value)))
			end
			return out
		end)
		closedWaves[board] = if ok then waves else nil
	end
	return closedWaves[board]
end

-- Attribute BoardRank<board>: the player's placement on the closed season's board (0 = unplaced, unset = unknown). The NPC pays from it.
local function placeOnClosedBoards(player: Player)
	for board, store in closedStores do
		local waves = finalWaves(board)
		local ok, mine = pcall(store.GetAsync, store, tostring(player.UserId))
		if waves and ok and player.Parent then
			player:SetAttribute(
				"BoardRank" .. board,
				Rules.Rank(waves, if mine then Rules.DecodeWave(mine) else 0) or 0
			)
		end
	end
end

function LeaderboardService.Claimed(profile): boolean
	return profile.BoardClaims[Rules.Season - 1] == true
end

local function handleClaim(player: Player): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent == nil then
		return false, "NotLoaded"
	end
	if Rules.Season < 2 or LeaderboardService.Claimed(profile) then
		return false, "AlreadyClaimed"
	end
	local bundles, known = {}, false
	for board in closedStores do
		local rank = player:GetAttribute("BoardRank" .. board)
		known = known or rank ~= nil
		local tier = Rules.TierOf(rank)
		if tier then
			table.insert(bundles, tier.Bundle)
		end
	end
	if #bundles == 0 then
		return false, if known then "NoPlacement" else "NotReady"
	end
	local before = Analytics.Snap(profile)
	local holdings = ShopService.Holdings(profile)
	local ok, code = Rewards.Apply(profile, Rules.Merge(bundles))
	if not ok then
		return false, code
	end
	profile.BoardClaims[Rules.Season - 1] = true
	Analytics.Settle(
		player,
		profile,
		before,
		Analytics.Reason.CodeRedeem,
		{ fields = { "board_s" .. (Rules.Season - 1) } }
	)
	ShopService.FireGain(player, profile, holdings)
	ProfileService.MarkChanged(player)
	return true, nil
end

-- The DR board is read to RANKED_TO entries so each player in the server can be told their own rank (attribute DRRank, shown as
-- "Top #n" in the 1v1 menu); only the first Rules.Size go to the lobby panels. Beyond RANKED_TO there is no exact rank (each page
-- read costs data store budget), so the attribute is cleared and the menu says so.
local RANKED_TO = 300

local function refresh(board: string)
	local store = stores[board]
	local ok, rows = pcall(function()
		local pages = store:GetSortedAsync(false, Rules.Size)
		local all = table.clone(pages:GetCurrentPage())
		if board == "DR" then
			while not pages.IsFinished and #all < RANKED_TO do
				pages:AdvanceToNextPageAsync()
				table.move(pages:GetCurrentPage(), 1, Rules.Size, #all + 1, all)
			end
		end
		return all
	end)
	if not ok then
		return
	end
	local out, rankOf = {}, {}
	for i, entry in rows do
		local userId = tonumber(entry.key)
		if userId then
			if board == "DR" and i <= RANKED_TO then
				rankOf[userId] = i
			end
			if i <= Rules.Size then
				local value, mode = entry.value, nil
				if board == "Wave" or board == "Wave2" then
					value, mode = Rules.DecodeWave(entry.value)
				end
				table.insert(out, { U = userId, N = nameOf(userId), V = value, M = mode })
			end
		end
	end
	values[board].Value = HttpService:JSONEncode(out)
	if board == "DR" then
		for _, player in Players:GetPlayers() do
			player:SetAttribute("DRRank", rankOf[player.UserId])
		end
	end
end

function LeaderboardService.Init()
	values = Instance.new("Folder")
	values.Name = "Leaderboards"
	for _, board in { "DR", "Wave", "Wave2" } do
		local value = Instance.new("StringValue")
		value.Name = board
		value.Value = "[]"
		value.Parent = values
		local ok, store = pcall(
			DataStoreService.GetOrderedDataStore,
			DataStoreService,
			Rules.StoreName(board, Rules.Season) .. SUFFIX
		)
		stores[board] = if ok then store else nil
		if board ~= "DR" and Rules.Season > 1 then
			local okOld, old = pcall(
				DataStoreService.GetOrderedDataStore,
				DataStoreService,
				Rules.StoreName(board, Rules.Season - 1) .. SUFFIX
			)
			closedStores[board] = if okOld then old else nil
		end
	end
	values.Parent = ReplicatedStorage
	Net.Handle("ClaimBoardRewards", handleClaim)
end

function LeaderboardService.Start()
	-- Seed on join: existing players' DR and BestWave reach the boards without playing again (wave mode unknown).
	ProfileService.Loaded:Connect(function(player, profile)
		local r = profile.Rating
		if profile.RunsPlayed > 0 or r.Wins + r.Losses + r.Draws > 0 then -- 0 DR counts, but only once they have played
			LeaderboardService.DR(player, r.DR)
		end
		if Rules.Season == 1 then -- later seasons start empty: only runs played in the season count
			LeaderboardService.Wave(player, profile.BestWave, nil)
			if (profile.BestWave2 or 0) > 0 then
				LeaderboardService.Wave(player, profile.BestWave2, nil, 2)
			end
		end
		task.spawn(placeOnClosedBoards, player)
	end)
	task.spawn(function()
		while true do
			for board in stores do
				refresh(board)
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return LeaderboardService
