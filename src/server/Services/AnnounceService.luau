-- Global "<player> rolled a SECRET X DICE!" chat line. Announce.Secret(dieId, displayName?) (nil: "Someone") is called by MatchService only after a paid roll
-- succeeded. It publishes {Id, Name} on MessagingService; EVERY server (the publisher too) receives it through its
-- subscription, validates it, de-duplicates it and fires the Announce event to its players. The publisher therefore does
-- not deliver locally, except when the message cannot make the round trip (Studio, no subscription yet, publish failed).
-- Nothing here yields the caller or throws.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Dice = require(script.Parent.Parent.Config.Dice)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Rules = require(script.Parent.Parent.Rules.SecretAnnounce)

local AnnounceService = {}

local seen = Rules.Dedupe(os.clock, Rules.DedupeSeconds)
local cap = Rules.Cap(os.clock, Rules.MaxPerMinute)
local subscribed = false

local function deliver(payload: any)
	local id, name = Rules.Valid(payload, Dice.Types)
	if id == nil or not seen(`{id}|{name}`) then
		return
	end
	for _, player in Players:GetPlayers() do
		pcall(Net.Fire, "Announce", player, { Id = id, Name = name })
	end
end

function AnnounceService.Secret(dieId: string, displayName: string?)
	if Rules.Valid({ Id = dieId }, Dice.Types) == nil or not cap() then
		return
	end
	task.spawn(function()
		local payload = { Id = dieId, Name = displayName }
		local published = false
		if subscribed then
			published = pcall(function()
				game:GetService("MessagingService"):PublishAsync(Rules.Topic, payload)
			end)
		end
		if not published then
			deliver(payload)
		end
	end)
end

function AnnounceService.Start()
	if RunService:IsStudio() then
		return -- local-only delivery
	end
	task.spawn(function()
		local delay = 2
		while true do
			local ok = pcall(function()
				game:GetService("MessagingService"):SubscribeAsync(Rules.Topic, function(message)
					deliver(message.Data)
				end)
			end)
			if ok then
				subscribed = true
				return
			end
			task.wait(delay)
			delay = math.min(delay * 2, 60)
		end
	end)
end

return AnnounceService
