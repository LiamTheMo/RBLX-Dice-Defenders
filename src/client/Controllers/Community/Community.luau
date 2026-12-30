-- Free Rewards (the Rewards NPC; mockup Assets/UI/free rewards/mockup.png): the one-time gift on the left, the tasks and the big CLAIM on
-- the right. Community.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Every task opens Roblox's own prompt. The server (RedeemService ClaimCommunity) checks the group and pays once; a favorite can only be
-- seen on this client, so it is on the honour system.

local AvatarEditorService = game:GetService("AvatarEditorService")
local ContextActionService = game:GetService("ContextActionService")
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CommunityLogic = require(script.Parent.CommunityLogic)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shell = require(script.Parent.Parent.Bag.Shell)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local rgb = Color3.fromRGB
local ACTION = "CommunityClose"
local W, H, Z = 1068, 582, 23 -- the shell's content box; the whole view scales with it
local TOP = 44 -- the two panels start under the headline
local LEFT_W, RIGHT_X = 372, 386
local RIGHT_W, PANEL_H = W - RIGHT_X, H - TOP
local CELL, CELL_GAP = 140, 12
local ROW_Y, ROW_H, ROW_GAP = 82, 104, 12
local GREEN, SOFT = rgb(110, 232, 120), rgb(204, 198, 222)
local LOOK = { -- a row's fill, rim and check box, open and done
	[false] = { rgb(38, 35, 50), rgb(112, 104, 134), rgb(24, 22, 32) },
	[true] = { rgb(18, 54, 34), rgb(86, 220, 110), rgb(66, 190, 86) },
}
local REPLY = {
	NotInGroup = "Join the group first!",
	AlreadyRedeemed = "You already claimed these rewards!",
	NotLoaded = "Still loading, try again in a moment.",
}

-- Each returns true when the player did it. They yield on Roblox's prompt, so the caller wraps them in pcall.
local PROMPT = {
	Group = function()
		local status = GroupService:PromptJoinAsync(CommunityLogic.GROUP)
		return status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember
	end,
	Favorite = function()
		AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		-- "Failed" also comes back for a game that already is a favorite, so only a "no" counts as not done
		return AvatarEditorService.PromptSetFavoriteCompleted:Wait() ~= Enum.AvatarPromptResult.PermissionDenied
	end,
	Notify = function()
		ExperienceNotificationService:PromptOptIn()
		ExperienceNotificationService.OptInPromptClosed:Wait()
		return not ExperienceNotificationService:CanPromptOptInAsync()
	end,
}

local Community = {}
Community.__index = Community

function Community.new(parent, deps)
	local self = setmetatable({}, Community)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Community",
		free = true,
		banner = { text = "FREE REWARDS" },
	})
	local slot = shell.Slots.Content
	local conns = {}
	local root = make("Frame", {
		Name = "Community",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local function fit()
		scale.Scale = math.max(0.01, math.min(slot.Size.X.Offset / W, slot.Size.Y.Offset / H))
	end
	fit()
	table.insert(conns, slot:GetPropertyChangedSignal("Size"):Connect(fit))

	-- Text whose middle is at y, in a box w wide from x.
	local function text(at, name: string, value: string, size: number, x: number, y: number, w: number, props)
		props = props or {}
		props.Name, props.Text, props.TextSize = name, value, Parts.fitSize(value, w, size, 12)
		props.Position, props.Size = UDim2.fromOffset(x, y - size * 0.65), UDim2.fromOffset(w, size * 1.3)
		props.ZIndex = Z + 6
		return Parts.text(at, props, if size > 24 then 3 else 2)
	end
	local LEFT = Enum.TextXAlignment.Left

	text(root, "Headline", "Do the tasks, claim the rewards!", 30, 0, 12, W)
	local gift = Chrome.panel(root, {
		Name = "Rewards",
		Position = UDim2.fromOffset(0, TOP),
		Size = UDim2.fromOffset(LEFT_W, PANEL_H),
		ZIndex = Z,
	})
	text(gift, "Title", "Rewards", 32, 0, 28, LEFT_W)
	local x0 = (LEFT_W - 2 * CELL - CELL_GAP) / 2
	for i, chip in CommunityLogic.REWARDS do
		local col, row = (i - 1) % 2, (i - 1) // 2
		RewardCell.Build(gift, chip, x0 + col * (CELL + CELL_GAP), 54 + row * (CELL + CELL_GAP), CELL, Z + 1, i, true)
	end
	text(gift, "Once", "One time only", 20, 0, PANEL_H - 16, LEFT_W, { TextColor3 = SOFT })

	local tasks = Chrome.panel(root, {
		Name = "Tasks",
		Position = UDim2.fromOffset(RIGHT_X, TOP),
		Size = UDim2.fromOffset(RIGHT_W, PANEL_H),
		ZIndex = Z,
	})
	text(tasks, "Title", "Tasks", 32, 20, 28, 200, { TextXAlignment = LEFT })
	local count = text(tasks, "Count", "", 26, RIGHT_W - 240, 28, 220, { TextXAlignment = Enum.TextXAlignment.Right })
	local _, fill = Chrome.track(tasks, {
		Name = "Bar",
		Position = UDim2.fromOffset(20, 52),
		Size = UDim2.fromOffset(RIGHT_W - 40, 18),
		ZIndex = Z + 1,
	}, GREEN)

	local done: { [string]: boolean } = {}
	local offer: { [string]: boolean? } = { Group = true, Favorite = true } -- what this player can still be asked
	local rows = {}
	local busy = false -- one prompt or claim at a time
	local refresh
	for i, def in CommunityLogic.TASKS do
		local card = Chrome.panel(tasks, {
			Name = def.Id,
			BackgroundColor3 = Color3.new(1, 1, 1),
			NoGradient = true,
			Position = UDim2.fromOffset(16, ROW_Y + (i - 1) * (ROW_H + ROW_GAP)),
			Size = UDim2.fromOffset(RIGHT_W - 32, ROW_H),
			ZIndex = Z + 1,
		})
		local check = Chrome.panel(card, {
			Name = "Check",
			BackgroundColor3 = Color3.new(1, 1, 1),
			NoGradient = true,
			Radius = 10,
			Position = UDim2.fromOffset(16, (ROW_H - 48) / 2),
			Size = UDim2.fromOffset(48, 48),
			ZIndex = Z + 2,
		})
		local tick = make("ImageLabel", {
			Name = "Tick",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(34, 34),
			ZIndex = Z + 3,
		}, check)
		Parts.image(tick, Parts.CheckKey)
		text(card, "Title", def.Title, 28, 82, 27, 380, { TextXAlignment = LEFT })
		local note = text(card, "Note", def.Need, 20, 82, 55, 400, { TextXAlignment = LEFT })
		local button = Parts.button(card, {
			Name = "Do",
			Style = "Yellow",
			Label = def.Button,
			TextSize = 26,
			Size = UDim2.fromOffset(150, 50),
		})
		button.Position = UDim2.fromOffset(RIGHT_W - 32 - 150 - 14, (ROW_H - 50) / 2)
		button.ZIndex, button.Label.ZIndex = Z + 3, Z + 4
		table.insert(
			conns,
			button.Activated:Connect(function()
				if busy or done[def.Id] or not offer[def.Id] then
					return
				end
				busy = true
				local ok, did = pcall(PROMPT[def.Id])
				busy = false
				if ok and did then
					done[def.Id] = true
				elseif not ok then
					warn("[Community] " .. def.Id .. " prompt failed: " .. tostring(did))
					toast("That did not work, try again.")
				end
				refresh()
			end)
		)
		rows[i] = { Def = def, Card = card, Check = check, Tick = tick, Note = note, Button = button }
	end

	local claimY = ROW_Y + #rows * (ROW_H + ROW_GAP) + 4
	local claim = Parts.button(tasks, {
		Name = "Claim",
		Style = "Green",
		Label = "CLAIM REWARDS",
		TextSize = 44,
		Size = UDim2.fromOffset(RIGHT_W - 32, PANEL_H - claimY - 14),
	})
	claim.Position = UDim2.fromOffset(16, claimY)
	claim.ZIndex, claim.Label.ZIndex = Z + 2, Z + 3

	local function claimed(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.CommunityClaimed == true
	end
	function refresh()
		local taken = claimed()
		for _, row in rows do
			local def = row.Def
			local on = done[def.Id] == true or (taken and def.Required == true)
			local look = LOOK[on]
			row.Card.BackgroundColor3, row.Card.UIStroke.Color, row.Check.BackgroundColor3 = look[1], look[2], look[3]
			row.Check.UIStroke.Color = look[2]
			row.Tick.Visible = on
			row.Button.Visible = not on and offer[def.Id] ~= nil
			row.Note.Text = if on then def.Done elseif offer[def.Id] == nil then def.Off else def.Need
			row.Note.TextColor3 = if on then GREEN else SOFT
		end
		local n, total = CommunityLogic.progress(done)
		if taken then
			n = total
		end
		count.Text = n .. " / " .. total .. " done"
		fill.Size = UDim2.fromScale(n / total, 1)
		Parts.setButton(claim, {
			Style = if taken then "Grey" else "Green",
			Label = if taken then "CLAIMED" else "CLAIM REWARDS",
			Enabled = n == total and not taken,
		})
	end

	-- What is already done, and whether this player can get the optional prompt. Every call may fail (offline, Studio): the row then
	-- keeps its button (required) or says it is not available (optional).
	local function look()
		local _, member = pcall(Players.LocalPlayer.IsInGroupAsync, Players.LocalPlayer, CommunityLogic.GROUP)
		done.Group = done.Group or member == true
		refresh()
		local okNotify, can = pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
		offer.Notify = if okNotify and can then true else nil
		refresh()
	end

	table.insert(
		conns,
		claim.Activated:Connect(function()
			local n, total = CommunityLogic.progress(done)
			if busy or claimed() or n < total then
				return
			end
			busy = true
			local ok, code = NetClient.Request("ClaimCommunity")
			busy = false
			if ok then
				toast("Rewards claimed!")
			elseif code ~= "Throttled" then
				toast(REPLY[code] or "Something went wrong, try again.")
			end
			refresh()
		end)
	)
	table.insert(conns, NetClient.Meta:Connect(refresh))
	shell:AutoClose(conns)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		refresh()
		task.spawn(look)
		shell:Open()
		hud:SetBagMode(true, "Community")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end
function Community:Open()
	self._open()
end

function Community:Close()
	self.Shell:Close()
end

function Community:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Community:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Community:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return Community
