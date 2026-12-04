-- Co-op invite card: slides in from the top of the screen (centred, clear of Roblox's top-left buttons) with ACCEPT / DECLINE and
-- a countdown bar. Real px (it lives on the Lobby ScreenGui, above the menus, under the plain toast).
-- InviteToast.new(gui, { toast = (string) -> (), openCoop = () -> () }) -> :Destroy()
-- Listens to NetClient.Invite. One card at a time, the rest queue (CoopLogic.queue). Ignored while a match plays or the Roll
-- tutorial stage blocks play. A timeout counts as a decline WITHOUT sending anything (the server expires the invite itself).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CoopLogic = require(script.Parent.CoopLogic)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local Z = 390 -- above the Results window (300+), below the plain toast (400)
local CARD_H = 132
local BTN_H = 48 -- real px, >= 44
local TOP = 8

local InviteToast = {}
InviteToast.__index = InviteToast

function InviteToast.new(gui, deps)
	local self = setmetatable({}, InviteToast)
	local queue = CoopLogic.queue()
	local conns = {}
	local alive = true
	local current -- { Invite, Card, Fill, Start, Token }
	local token = 0

	local function tween(card, y: number, style, dir, seconds: number, done)
		local goal = { Position = UDim2.new(0.5, 0, 0, y) }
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
		tween(cur.Card, -CARD_H - 20, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.2, function()
			cur.Card:Destroy()
			if alive then
				showNext()
			end
		end)
	end

	local function answer(action: string, invite)
		task.spawn(function()
			local ok = NetClient.Request("PartyAction", action, invite.FromUserId) -- a rejection toasts from Lobby
			if ok and action == "Accept" and alive then
				deps.toast(`Joined {invite.FromName}'s party`)
				deps.openCoop()
			end
		end)
	end

	function showNext()
		if current or not alive then
			return
		end
		local snap = NetClient.Last
		local tut = NetClient.LastMeta and NetClient.LastMeta.Tutorial
		if CoopLogic.inviteBlocked(snap, tut and tut.Stage) then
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
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -CARD_H - 20),
			Size = UDim2.fromOffset(math.max(260, math.min(440, gui.AbsoluteSize.X - 280)), CARD_H),
			ZIndex = Z,
			Radius = 18,
		})
		card.Active = true -- sinks taps so they never reach the menus behind
		local title = Parts.text(card, {
			Name = "Title",
			Text = `{invite.FromName} invited you to Co-op`,
			TextSize = 24,
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(1, -28, 0, 34),
			ZIndex = Z + 2,
		}, 2)
		title.TextSize = Parts.fitSize(title.Text, card.Size.X.Offset - 40, 24, 14)
		local w = (card.Size.X.Offset - 14 * 2 - 10) / 2
		local function btn(label: string, style: string, x: number, action: string)
			local b = Parts.button(
				card,
				{ Name = label, Style = style, Label = label, TextSize = 26, Size = UDim2.fromOffset(w, BTN_H) }
			)
			b.Position = UDim2.fromOffset(x, 50)
			b.ZIndex = Z + 2
			b.Label.ZIndex = Z + 3
			b.Activated:Connect(function()
				if current and current.Card == card then
					answer(action, invite)
					dismiss()
				end
			end)
		end
		btn("ACCEPT", "Green", 14, "Accept")
		btn("DECLINE", "Grey", 14 + w + 10, "Decline")
		local _, fill = Chrome.track(card, {
			Name = "Countdown",
			Position = UDim2.new(0, 14, 1, -22),
			Size = UDim2.new(1, -28, 0, 8),
			ZIndex = Z + 2,
		})
		local cur = { Invite = invite, Card = card, Fill = fill, Start = os.clock(), Token = token }
		current = cur
		cur.Beat = RunService.Heartbeat:Connect(function()
			local left = CoopLogic.fractionLeft(cur.Start, invite.Seconds, os.clock())
			fill.Size = UDim2.fromScale(left, 1)
			if left <= 0 and current == cur then
				dismiss() -- timeout = decline, nothing sent
			end
		end)
		tween(card, TOP, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.3)
	end

	table.insert(
		conns,
		NetClient.Invite:Connect(function(payload)
			local invite = CoopLogic.cleanInvite(payload)
			local tut = NetClient.LastMeta and NetClient.LastMeta.Tutorial
			if not invite or CoopLogic.inviteBlocked(NetClient.Last, tut and tut.Stage) then
				return
			end
			queue:push(invite)
			showNext()
		end)
	)
	-- A match starting drops the card and the queue.
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if CoopLogic.inviteBlocked(snap, nil) then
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
