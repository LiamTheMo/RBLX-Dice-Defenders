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

local Rules = require(script.Parent.Parent.Rules.Leaderboard)
local ProfileService = require(script.Parent.ProfileService)

local LeaderboardService = {}

local REFRESH_SECONDS = 120
local SUFFIX = if RunService:IsStudio() then "_Studio" else "" -- test progress never touches the live boards

local stores = {} -- "DR" | "Wave" -> OrderedDataStore, or nil when unavailable (Studio without API access)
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
	local store = if world == 2 then stores.Wave2 else stores.Wave -- Frost Peaks has its own board
	if store == nil then
		return
	end
	task.spawn(pcall, store.UpdateAsync, store, tostring(player.UserId), function(old)
		return Rules.NextWave(old, wave, mode)
	end)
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
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, `DD_LB_{board}_v1{SUFFIX}`)
		stores[board] = if ok then store else nil
	end
	values.Parent = ReplicatedStorage
end

function LeaderboardService.Start()
	-- Seed on join: existing players' DR and BestWave reach the boards without playing again (wave mode unknown).
	ProfileService.Loaded:Connect(function(player, profile)
		local r = profile.Rating
		if profile.RunsPlayed > 0 or r.Wins + r.Losses + r.Draws > 0 then -- 0 DR counts, but only once they have played
			LeaderboardService.DR(player, r.DR)
		end
		LeaderboardService.Wave(player, profile.BestWave, nil)
		if (profile.BestWave2 or 0) > 0 then
			LeaderboardService.Wave(player, profile.BestWave2, nil, 2)
		end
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
