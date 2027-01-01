-- Co-op invite and trade request card: a small card that slides in from the right edge, low on the right side: the player's picture,
-- name, level and title, ACCEPT / DECLINE and a countdown bar. Real px (it lives on the Lobby ScreenGui, above the menus, under the
-- plain toast).
-- InviteToast.new(gui, { toast = (string) -> () }) -> :Destroy()
-- Listens to NetClient.Invite. One card at a time, the rest queue (CoopLogic.queue). Ignored while a
-- match is on. A timeout counts as a decline WITHOUT sending anything (the server expires the invite itself).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CoopLogic = require(script.Parent.CoopLogic)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local TitleFx = require(script.Parent.Parent.TitleFx)
local TradeLogic = require(script.Parent.Parent.Trade.TradeLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local NameTagLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NameTagLogic"))

local Z = 390 -- above the Results window (300+), below the plain toast (400)
local CARD_W, CARD_H = 310, 150 -- real px
local BTN_H = 44
local PAD = 12
local FACE = 58
local EDGE, BOTTOM = 14, 84 -- from the right and the bottom edge of the screen
local TRADE, COOP = Color3.fromRGB(255, 205, 70), Color3.fromRGB(120, 200, 255)

local InviteToast = {}
InviteToast.__index = InviteToast

function InviteToast.new(gui, deps)
	local self = setmetatable({}, InviteToast)
	local queue = CoopLogic.queue()
	local conns = {}
	local alive = true
	local current -- { Invite, Card, Fill, Start, Token }
	local token = 0

	local function tween(card, x: number, style, dir, seconds: number, done)
		local goal = { Position = UDim2.new(1, x, 1, -BOTTOM) }
		if SettingsLogic.get("reducedMotion") then
			card.Position = goal.Position
			if done then
				done()
			end
			return
		end
		local t = TweenService:Create(card, TweenInfo.new(seconds, style, dir), goal)
		if done then
			t.Completed:Once(done)
		end
		t:Play()
	end

	local showNext
	-- Closes the current card (tween out), then shows the next queued one.
	local function dismiss()
		local cur = current
		if not cur then
			return
		end
		current = nil
		if cur.Beat then
			cur.Beat:Disconnect()
		end
		tween(cur.Card, CARD_W + 20, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.2, function()
			cur.Card:Destroy()
			if alive then
				showNext()
			end
		end)
	end

	local function answer(action: string, invite)
		task.spawn(function()
			if invite.Trade then -- accepted: the server sends the table and the Trade menu opens itself
				local ok, code = NetClient.Request("TradeAction", action, invite.FromUserId)
				local text = if ok then nil else TradeLogic.Text(code)
				if text then
					deps.toast(text)
				end
				return
			end
			NetClient.Request("PartyAction", action, invite.FromUserId) -- a rejection toasts from Lobby; Play opens on the new team by itself
		end)
	end

	function showNext()
		if current or not alive then
			return
		end
		local snap = NetClient.Last
		if CoopLogic.inviteBlocked(snap) then
			queue:clear()
			return
		end
		local invite = queue:pop()
		if not invite then
			return
		end
		token += 1
		local card = Chrome.panel(gui, {
			Name = "CoopInvite",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, CARD_W + 20, 1, -BOTTOM),
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			ZIndex = Z,
			Radius = 18,
		})
		card.Active = true -- sinks taps so they never reach the menus behind
		local face = UiKit.make("ImageLabel", {
			Name = "Face",
			BackgroundColor3 = Color3.fromRGB(20, 20, 30),
			BorderSizePixel = 0,
			Image = if invite.FromUserId > 0
				then `rbxthumb://type=AvatarHeadShot&id={invite.FromUserId}&w=150&h=150`
				else "",
			Position = UDim2.fromOffset(PAD, PAD),
			Size = UDim2.fromOffset(FACE, FACE),
			ZIndex = Z + 2,
		}, card)
		UiKit.make("UICorner", { CornerRadius = UDim.new(0, 12) }, face)
		local textX = PAD + FACE + 10
		local function line(name: string, str: string, size: number, x: number, y: number, right: number, props)
			props = props or {}
			props.Name, props.Text, props.TextSize = name, str, size
			props.TextXAlignment, props.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
			props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.new(1, -x - right, 0, math.ceil(size * 1.25))
			props.ZIndex = Z + 2
			return Parts.text(card, props, 2)
		end
		line("Kind", if invite.Trade then "TRADE REQUEST" else "CO-OP INVITE", 15, textX, 9, PAD, {
			TextColor3 = if invite.Trade then TRADE else COOP,
		})
		line("PlayerName", invite.FromName, 22, textX, 27, PAD, { AutoLocalize = false })
		local from = Players:GetPlayerByUserId(invite.FromUserId)
		if from then
			local level = from:GetAttribute(NameTagLogic.LEVEL_ATTRIBUTE) or 1
			line("Level", "Lv " .. level, 15, textX, 54, PAD, { TextColor3 = TRADE })
			local id = from:GetAttribute(NameTagLogic.TITLE_ATTRIBUTE)
			TitleFx.apply(line("PlayerTitle", NameTagLogic.titleText(id), 15, textX + 52, 54, PAD), id, true)
		end
		local w = (CARD_W - PAD * 2 - 8) / 2
		local function btn(label: string, style: string, x: number, action: string)
			local b = Parts.button(
				card,
				{ Name = label, Style = style, Label = label, TextSize = 21, Size = UDim2.fromOffset(w, BTN_H) }
			)
			b.Position = UDim2.fromOffset(x, PAD + FACE + 8)
			b.ZIndex = Z + 2
			b.Label.ZIndex = Z + 3
			b.Activated:Connect(function()
				if current and current.Card == card then
					answer(action, invite)
					dismiss()
				end
			end)
		end
		btn("ACCEPT", "Green", PAD, "Accept")
		btn("DECLINE", "Red", PAD + w + 8, "Decline")
		local _, fill = Chrome.track(card, {
			Name = "Countdown",
			Position = UDim2.new(0, PAD, 1, -15),
			Size = UDim2.new(1, -PAD * 2, 0, 6),
			ZIndex = Z + 2,
		})
		local cur = { Invite = invite, Card = card, Fill = fill, Start = os.clock(), Token = token }
		current = cur
		cur.Beat = RunService.Heartbeat:Connect(function()
			local left = CoopLogic.fractionLeft(cur.Start, invite.Seconds, os.clock())
			fill.Size = UDim2.fromScale(left, 1)
			if (left <= 0 or (not invite.Trade and CoopLogic.teamFull(NetClient.Last))) and current == cur then
				dismiss() -- timeout, or in a team by now: nothing sent
			end
		end)
		tween(card, -EDGE, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.35)
	end

	local function arrived(payload, trade: boolean?)
		local invite: any = CoopLogic.cleanInvite(payload)
		if
			not invite
			or CoopLogic.inviteBlocked(NetClient.Last)
			or (not trade and CoopLogic.teamFull(NetClient.Last))
		then
			return
		end
		invite.Trade = trade
		queue:push(invite)
		showNext()
	end
	table.insert(conns, NetClient.Invite:Connect(arrived))
	table.insert(
		conns,
		NetClient.Trade:Connect(function(payload)
			if payload.Kind == "Ask" then
				arrived(payload, true)
			end
		end)
	)
	-- A match starting drops the card and the queue.
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if CoopLogic.inviteBlocked(snap) then
				queue:clear()
				dismiss()
			end
		end)
	)

	self._destroy = function()
		alive = false
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		if current then
			current.Beat:Disconnect()
			current.Card:Destroy()
			current = nil
		end
	end
	return self
end

function InviteToast:Destroy()
	self._destroy()
end

return InviteToast
