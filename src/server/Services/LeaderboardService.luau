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
local SETTLE_SECONDS = 60 -- after a season ends: time for every server's last runs to reach its boards before they are ranked
local SUFFIX = if RunService:IsStudio() then "_Studio" else "" -- test progress never touches the live boards

local stores = {} -- "DR" | a Rules.WaveBoards name -> OrderedDataStore, or nil when unavailable (Studio without API access)
local closedStores = {} -- a Rules.WaveBoards name -> the previous season's store (read only), when there is one
local closedWaves = {} -- board -> the closed season's top waves, read once per server (it never changes)
local values: Folder
local season, seasonEnds = 0, 0 -- the running Wave season (open)
local names = {} -- userId -> name, resolved once per server

local function nameOf(userId: number): string
	if names[userId] == nil then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok then name else "Player"
	end
	return names[userId]
end

-- Opens the running season's boards, and the season before it (read only) to pay placements from.
local function open()
	season, seasonEnds = Rules.SeasonAt(os.time())
	table.clear(closedWaves)
	for _, board in Rules.WaveBoards do
		for of, into in { [season] = stores, [season - 1] = closedStores } do
			local ok, store =
				pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Rules.StoreName(board, of) .. SUFFIX)
			into[board] = if ok then store else nil
		end
	end
	values:SetAttribute("Season", season) -- the client's countdown and menu
	values:SetAttribute("SeasonEnds", seasonEnds)
end

local placeOnClosedBoards

-- The season ended: move on to the next one and place everyone here on the boards that just closed.
local function sync()
	if os.time() < seasonEnds then
		return
	end
	open()
	for _, player in Players:GetPlayers() do
		for _, board in Rules.WaveBoards do
			player:SetAttribute("BoardRank" .. board, nil) -- last season's rank must not be paid again
		end
		ProfileService.MarkChanged(player) -- Meta: the new season's reward is not claimed yet
		task.delay(SETTLE_SECONDS, function()
			if player.Parent then
				placeOnClosedBoards(player)
			end
		end)
	end
end

function LeaderboardService.DR(player: Player, dr: number)
	local store = stores.DR
	if store == nil or Rules.Exempt[tostring(player.UserId)] then
		return
	end
	task.spawn(pcall, store.SetAsync, store, tostring(player.UserId), dr)
end

function LeaderboardService.Wave(player: Player, wave: number, mode: string?, world: number?)
	sync()
	local board = Rules.WaveBoards[world or 1]
	local store = if board then stores[board] else nil
	if store == nil or Rules.Exempt[tostring(player.UserId)] then
		return
	end
	task.spawn(pcall, store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Rules.NextWave(old, wave, mode)
	end)
end

-- The closed season's top waves for `board`, cached; nil when the read failed (tried again next time).
local function finalWaves(board: string): { number }?
	if closedWaves[board] == nil then
		local at = season
		local ok, waves = pcall(function()
			local out = {}
			for _, entry in Rules.Ranked(closedStores[board]:GetSortedAsync(false, Rules.Size):GetCurrentPage()) do
				table.insert(out, (Rules.DecodeWave(entry.value)))
			end
			return out
		end)
		if season ~= at then
			return nil -- it ended while reading: these are an older season's waves
		end
		closedWaves[board] = if ok then waves else nil
	end
	return closedWaves[board]
end

-- Attribute BoardRank<board>: the player's placement on the closed season's board (0 = unplaced, unset = unknown). The NPC pays from it.
function placeOnClosedBoards(player: Player)
	local at = season
	for _, board in Rules.WaveBoards do
		local store = closedStores[board]
		if store == nil then
			continue
		end
		if Rules.Exempt[tostring(player.UserId)] then
			player:SetAttribute("BoardRank" .. board, 0)
			continue
		end
		local waves = finalWaves(board)
		local ok, mine = pcall(store.GetAsync, store, tostring(player.UserId))
		if season ~= at then
			return -- it ended while reading: sync places the player again
		end
		if waves and ok and player.Parent then
			player:SetAttribute(
				"BoardRank" .. board,
				Rules.Rank(waves, if mine then Rules.DecodeWave(mine) else 0) or 0
			)
		end
	end
end

function LeaderboardService.Claimed(profile): boolean
	return profile.BoardClaims[season - 1] == true
end

local function handleClaim(player: Player): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent == nil then
		return false, "NotLoaded"
	end
	sync()
	if LeaderboardService.Claimed(profile) then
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
	profile.BoardClaims[season - 1] = true
	Analytics.Settle(player, profile, before, Analytics.Reason.CodeRedeem, { fields = { "board_s" .. (season - 1) } })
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
		return Rules.Ranked(all)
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
				if board ~= "DR" then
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
	for _, board in { "DR", table.unpack(Rules.WaveBoards) } do
		local value = Instance.new("StringValue")
		value.Name = board
		value.Value = "[]"
		value.Parent = values
	end
	local ok, dr = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, Rules.StoreName("DR", 1) .. SUFFIX)
	stores.DR = if ok then dr else nil
	open()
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
		-- a season's Wave boards start empty: only runs played in it count
		task.spawn(placeOnClosedBoards, player)
	end)
	task.spawn(function()
		while true do
			sync()
			for _, board in { "DR", table.unpack(Rules.WaveBoards) } do
				if stores[board] then
					refresh(board)
				end
			end
			task.wait(math.clamp(seasonEnds - os.time(), 1, REFRESH_SECONDS))
		end
	end)
end

return LeaderboardService
