-- Schedules Roblox's own notifications (Open Cloud) for players who opted in. Off until Config/Notifications has a string id and
-- the experience has the key secret. Roblox drops it for a player who did not opt in and sends one per player per day at most.
-- DayReady(player): call after a Daily claim. The one scheduled by the claim before is cancelled: that day was just collected.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config.Notifications)
local Daily = require(script.Parent.Parent.Config.Daily)
local ProfileService = require(script.Parent.ProfileService)

local NotificationService = {}

local API = "https://apis.roblox.com/cloud/v2/"

-- The decoded reply, or nil. Never errors.
local function post(path: string, key: any, body: any?): any?
	local ok, reply = pcall(HttpService.RequestAsync, HttpService, {
		Url = API .. path,
		Method = "POST",
		Headers = { ["x-api-key"] = key, ["Content-Type"] = "application/json" },
		Body = if body then HttpService:JSONEncode(body) else nil,
	})
	if not ok or not reply.Success then
		warn("[NotificationService] " .. (if ok then `HTTP {reply.StatusCode}` else tostring(reply)))
		return nil
	end
	local decoded, data = pcall(HttpService.JSONDecode, HttpService, reply.Body)
	return if decoded then data else nil
end

function NotificationService.DayReady(player: Player)
	local profile = ProfileService.Get(player)
	if Config.DayReady == "" or RunService:IsStudio() or profile == nil then
		return
	end
	local day, old = profile.Login.Streak % #Daily.Days + 1, profile.NotifyId
	profile.NotifyId = ""
	task.spawn(function()
		local ok, key = pcall(HttpService.GetSecret, HttpService, Config.KEY_SECRET)
		if not ok then
			return -- the secret is not set up yet
		end
		if old ~= "" then
			post(`notifications/{old}:cancel`, key)
		end
		local sent = post(`users/{player.UserId}/notifications`, key, {
			source = { universe = `universes/{game.GameId}` },
			payload = {
				messageId = Config.DayReady,
				type = "MOMENT",
				scheduleTime = DateTime.fromUnixTimestamp(os.time() + Config.DayReadyAfter):ToIsoDate(),
				parameters = { day = { stringValue = tostring(day) } },
				analyticsData = { category = "DayReady" },
			},
		})
		profile = ProfileService.Get(player) -- the requests yield: they may have left
		if profile and sent and type(sent.id) == "string" then
			profile.NotifyId = sent.id
			ProfileService.MarkChanged(player)
		end
	end)
end

return NotificationService
