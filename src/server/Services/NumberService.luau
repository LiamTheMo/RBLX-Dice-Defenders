-- Hands out the numbers of rare dice and Shiny cards (Rules/Numbers) and tells every client how many exist (Shared/HowMany).
-- One DataStore key holds all counters, so one write counts everything that is new on this server and brings back what the others counted.
-- Admins get no numbers and are not counted. A number is lost, never doubled, when its player leaves in the second it is handed out.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Admin = require(script.Parent.Parent.Rules.Admin)
local HowMany = require(ReplicatedStorage.Shared.HowMany)
local Numbers = require(script.Parent.Parent.Rules.Numbers)
local ProfileService = require(script.Parent.ProfileService)

local NumberService = {}

local LOOK = 3 -- seconds between two looks for something new
local REFRESH = 60 -- seconds until the counters are read again when nothing was new
local STORE = if RunService:IsStudio() then "DD_Numbers_v1_Studio" else "DD_Numbers_v1"

local function round(store, read: boolean): boolean
	local claims, want = {}, {}
	for _, player in Players:GetPlayers() do
		local profile = ProfileService.Get(player)
		local missing = if profile and not Admin.IsAllowed(player.UserId) then Numbers.Missing(profile) else nil
		if missing then
			table.insert(claims, { Player = player, Profile = profile, Missing = missing })
			for id, n in missing do
				want[id] = (want[id] or 0) + n
			end
		end
	end
	if #claims == 0 and not read then
		return false
	end
	local counts
	local ok = store:Update("All", function(old)
		counts = Numbers.Count(old, want)
		return if next(want) then counts else nil -- nil = only read
	end)
	if not ok or counts == nil then
		return false
	end
	ReplicatedStorage:SetAttribute(HowMany.ATTRIBUTE, HttpService:JSONEncode(counts))
	for _, claim in claims do
		local took = false
		for id, n in claim.Missing do
			local first = counts[id] - want[id] + 1
			want[id] -= n
			if ProfileService.Get(claim.Player) == claim.Profile then
				took = Numbers.Give(claim.Profile, id, first, n) or took
			end
		end
		if took then
			ProfileService.MarkChanged(claim.Player)
			ProfileService.SaveSoon(claim.Player)
		end
	end
	return true
end

function NumberService.Init() end

function NumberService.Start()
	local store = ProfileService.OpenStore(STORE)
	if store == nil then
		return
	end
	task.spawn(function()
		local readAt = 0
		while true do
			local ran, did = pcall(round, store, os.clock() >= readAt)
			if not ran then
				warn("[NumberService] " .. tostring(did))
			end
			if did or not ran then
				readAt = os.clock() + REFRESH
			end
			task.wait(LOOK)
		end
	end)
end

return NumberService
