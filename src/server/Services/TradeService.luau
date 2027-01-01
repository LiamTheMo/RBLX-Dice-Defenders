-- Trading between two players of this server (Shared/TradeRules, Rules/Trade, Infrastructure/TradeDeal). Remotes: TradeAction (seq, action, arg)
-- in, Trade out: { Kind = "Ask", FromUserId, FromName, Seconds } | { Kind = "Table", UserId, Name, ...Trade.View } | { Kind = "End", Code, Got }.
-- Both need FeatureLocks.Trading, level TradeRules.MinLevel, Roblox's permission to trade paid items (PlayerPolicy) and no match running.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Admin = require(script.Parent.Parent.Rules.Admin)
local FeatureLocks = require(ReplicatedStorage.Shared.FeatureLocks)
local MatchService = require(script.Parent.MatchService)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local PartyService = require(script.Parent.PartyService)
local PlayerPolicy = require(script.Parent.PlayerPolicy)
local ProfileService = require(script.Parent.ProfileService)
local Trade = require(script.Parent.Parent.Rules.Trade)
local TradeDeal = require(script.Parent.Parent.Infrastructure.TradeDeal)
local TradeRules = require(ReplicatedStorage.Shared.TradeRules)
local Unlocks = require(script.Parent.Parent.Rules.Unlocks)

local TradeService = {}

local ASK_GAP = 3 -- seconds between two requests of one player
local RETRY = 10 -- seconds until an unanswered ledger is asked again
local LEDGER = if RunService:IsStudio() then "DD_Trades_v1_Studio" else "DD_Trades_v1"

local env -- TradeDeal's, nil until Start (and for ever when the DataStore could not be opened: no trading)
local sessions: { [number]: any } = {} -- user id -> the session they sit in
local asks: { [number]: { From: number, Until: number } } = {} -- by the asked player's user id
local askedAt: { [number]: number } = {}

-- Why this player cannot trade right now, nil when they can.
local function refusal(player: Player): string?
	local profile = ProfileService.Get(player)
	if env == nil then
		return "TradeUnavailable"
	elseif not FeatureLocks.CanAccess("Trading", Admin.IsAllowed(player.UserId)) then
		return "Locked"
	elseif profile == nil then
		return "NotLoaded"
	elseif not Unlocks.Open(profile, "UTrading") then
		return "TradeLevel"
	elseif not PlayerPolicy.TradeAllowed(player) then
		return "TradePolicy"
	elseif MatchService.InMatch(player) then
		return "WrongPhase"
	end
	return nil
end

local function push(session)
	for _, userId in session.Players do
		local player, other = Players:GetPlayerByUserId(userId), Trade.Other(session, userId)
		local partner = Players:GetPlayerByUserId(other)
		if player then
			local view: any = Trade.View(session, userId, os.clock())
			view.Kind, view.UserId, view.Name = "Table", other, if partner then partner.DisplayName else "?"
			Net.Fire("Trade", player, view)
		end
	end
end

-- Takes both off the table and tells them why; `done` = the cards changed hands.
local function finish(session, code: string, done: boolean?)
	for _, userId in session.Players do
		if sessions[userId] == session then
			sessions[userId] = nil
		end
		local player = Players:GetPlayerByUserId(userId)
		if player then
			local got = if done then session.Cards[Trade.Other(session, userId)] else {}
			Net.Fire("Trade", player, { Kind = "End", Code = code, Got = got })
		end
	end
end

-- Keeps asking the ledger until this player's pending trade is settled (or they leave: the next join goes on).
local function resolve(player: Player)
	while player.Parent and not TradeDeal.Resolve(env, player.UserId) do
		task.wait(RETRY)
	end
end

local function pay(session)
	session.Closing = true
	push(session)
	local id = HttpService:GenerateGUID(false)
	local ran, answer, code = pcall(TradeDeal.Run, env, session, id)
	if not ran then
		warn("[TradeService] Trade " .. id .. " crashed: " .. tostring(answer))
		answer = nil
	end
	print(("[Trade] %s %d <-> %d: %s"):format(id, session.Players[1], session.Players[2], tostring(answer or code)))
	if answer == "Done" then
		finish(session, "Done", true)
	elseif answer == false then
		finish(session, code or "Failed")
	else
		finish(session, if answer then "Failed" else "Pending")
	end
	for _, userId in session.Players do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			task.spawn(resolve, player) -- nothing to do after a clean end
			ProfileService.SaveSoon(player)
		end
	end
end

local function ask(player: Player, targetId: number): (boolean, string?)
	local target = Players:GetPlayerByUserId(targetId)
	if target == nil or target == player then
		return false, "NotInServer"
	end
	local now = os.clock()
	if now - (askedAt[player.UserId] or -math.huge) < ASK_GAP then
		return false, "TradeCooldown"
	end
	askedAt[player.UserId] = now
	local theirs = refusal(target)
	if theirs then
		return false, if theirs == "TradeLevel" then "TheirLevel" else "TheyCannot"
	elseif sessions[targetId] or (asks[targetId] and asks[targetId].Until > now) then
		return false, "TheyAreBusy"
	elseif not PartyService.TakesInvites(target, player) then -- may yield (a friend check)
		return false, "InvitesOff"
	elseif target.Parent == nil or player.Parent == nil then
		return false, "NotInServer"
	end
	asks[targetId] = { From = player.UserId, Until = os.clock() + TradeRules.AskSeconds }
	Net.Fire("Trade", target, {
		Kind = "Ask",
		FromUserId = player.UserId,
		FromName = player.DisplayName,
		Seconds = TradeRules.AskSeconds,
	})
	return true
end

-- Takes the open request `fromId` -> player; nil when there is none (any more).
local function takeAsk(player: Player, fromId: number): Player?
	local open = asks[player.UserId]
	if open == nil or open.From ~= fromId then
		return nil
	end
	asks[player.UserId] = nil
	return if os.clock() <= open.Until then Players:GetPlayerByUserId(fromId) else nil
end

local function accept(player: Player, fromId: number): (boolean, string?)
	local from = takeAsk(player, fromId)
	if from == nil then
		return false, "InviteExpired"
	elseif sessions[fromId] or refusal(from) then
		return false, "TheyAreBusy"
	end
	local session = Trade.New(fromId, player.UserId)
	sessions[fromId], sessions[player.UserId] = session, session
	push(session)
	return true
end

local function handle(player: Player, action: string, arg: any): (boolean, string?)
	if action == "Decline" then
		local from = takeAsk(player, arg)
		if from then
			Net.Fire("Notice", from, { Text = `{player.DisplayName} declined your trade` })
		end
		return true
	end
	local session = sessions[player.UserId]
	if action == "Ask" or action == "Accept" then
		local mine = refusal(player)
		if mine or session then
			return false, mine or "TradePending"
		end
		return (if action == "Ask" then ask else accept)(player, arg)
	elseif session == nil or session.Closing then
		return false, if session then "TradePending" else "TradeOver"
	end
	local userId, ok, code = player.UserId, true, nil
	if action == "Cancel" then
		finish(session, "Cancelled")
		return true
	elseif action == "Add" then
		ok, code = Trade.Add(session, userId, arg, ProfileService.Get(player))
	elseif action == "Take" then
		ok, code = Trade.Take(session, userId, arg)
	elseif action == "Ready" then
		ok, code = Trade.Ready(session, userId, arg, os.clock())
	else
		Trade.Wait(session, userId)
	end
	if ok then
		push(session)
	end
	return ok, code
end

function TradeService.Init()
	Net.Handle("TradeAction", handle)
end

function TradeService.Start()
	local ledger = ProfileService.OpenStore(LEDGER)
	if ledger == nil then
		return
	end
	env = {
		ledger = ledger,
		profile = function(userId: number)
			local player = Players:GetPlayerByUserId(userId)
			return if player then ProfileService.Get(player) else nil
		end,
		save = function(userId: number): boolean
			local player = Players:GetPlayerByUserId(userId)
			return player ~= nil and (ProfileService.SaveNow(player)) == true
		end,
		changed = function(userId: number)
			local player = Players:GetPlayerByUserId(userId)
			if player then
				ProfileService.MarkChanged(player)
			end
		end,
	}
	-- A trade that a crash or a leave cut in half: the profile carries it to here.
	ProfileService.Loaded:Connect(function(player: Player)
		task.spawn(resolve, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(resolve, player)
	end
	ProfileService.Left:Connect(function(player: Player)
		asks[player.UserId], askedAt[player.UserId] = nil, nil
		local session = sessions[player.UserId]
		if session and not session.Closing then
			finish(session, "TheyLeft")
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local seen = {}
			for userId, session in table.clone(sessions) do
				if seen[session] or session.Closing then
					continue
				end
				seen[session] = true
				local a, b =
					Players:GetPlayerByUserId(session.Players[1]), Players:GetPlayerByUserId(session.Players[2])
				if a == nil or b == nil or refusal(a) or refusal(b) then
					finish(session, "Cancelled") -- a match started, or the profile is gone
				elseif session.At and os.clock() >= session.At then
					task.spawn(pay, session)
				end
			end
		end
	end)
end

return TradeService
