-- Plays a Guidebook step list on screen: a card with the instruction, a bobbing arrow on the thing to press.
-- Walkthrough.new(deps) -> :Start(id) :Stop() :IsRunning() :Destroy()
-- deps = { isOpen = (menu) -> boolean, openMenu = () -> string?, hudButton = (menu) -> GuiObject? }
-- Targets are found by the GuideTarget attribute or the instance Name, only while truly on screen. Pressing the target
-- advances (its own action still runs); a step with no target on screen offers NEXT. A match starting ends the walkthrough.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local Spotlight = require(script.Parent.Parent.Spotlight)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local WalkthroughLogic = require(script.Parent.WalkthroughLogic)

local GOLD = Color3.fromRGB(255, 214, 64)
local RESCAN = 0.25 -- seconds between searches of the PlayerGui for the target
local GIVE_UP = 1.5 -- seconds without the target before the screen lights up again and the card says what to do instead

local ARROW_GAP, ARROW_MAX, ARRIVED = 5, 18, 12 -- studs between ground arrows, how many are drawn (90 studs of trail), and how near counts as there

-- Where each walk-to spot is (the lobby's Roll station / the Trait NPC), or nil while it has not streamed in.
local function walkSpot(name: string): Vector3?
	if name == "Roll" then
		local lobby = workspace:FindFirstChild("Lobby_v3")
		local pois = lobby and lobby:FindFirstChild("Pois")
		local station = pois and pois:FindFirstChild("RollingStation")
		return if station and station:IsA("Model") then station:GetPivot().Position else nil
	end
	local npc = workspace:FindFirstChild("TraitNpc")
	local root = npc and npc:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local Walkthrough = {}
Walkthrough.__index = Walkthrough

-- On screen = drawn: itself, every GuiObject above it and its ScreenGui are visible, and it has size.
local function shown(obj: GuiObject): boolean
	if obj.AbsoluteSize.X <= 0 or obj.AbsoluteSize.Y <= 0 then
		return false
	end
	local p: Instance? = obj
	while p do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		elseif p:IsA("ScreenGui") then
			return p.Enabled
		end
		p = p.Parent
	end
	return false
end

local function find(name: string): GuiObject?
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then
		return nil
	end
	local best, bestRank
	for _, o in pg:GetDescendants() do
		if
			o:IsA("GuiObject")
			and (o.Name == name or o:GetAttribute("GuideTarget") == name or o:GetAttribute(name) == true)
			and o:GetAttribute("Enabled") ~= false -- a greyed-out button is nothing to point at
			and shown(o)
		then
			local rank = o:GetAttribute("GuideRank") -- several candidates: the highest rank wins
			if rank == nil then
				return o
			elseif bestRank == nil or rank > bestRank then
				best, bestRank = o, rank
			end
		end
	end
	return best
end

function Walkthrough.new(deps)
	local self = setmetatable({ _deps = deps }, Walkthrough)
	local gui = UiKit.make("ScreenGui", {
		Name = "Walkthrough",
		ResetOnSpawn = false,
		DisplayOrder = 9, -- above the Lobby (6) and its menus
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- the dim lives in its own gui spanning the whole screen (the card/ring gui above stops at the safe area, and the emulator clips to it)
	local dimGui = UiKit.make("ScreenGui", {
		Name = "WalkthroughDim",
		ResetOnSpawn = false,
		DisplayOrder = 8, -- under the card gui (9): at the same order the dim drew over the card and its Active bars ate taps on X and NEXT
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- four bars round the target: the whole screen goes dark except a hole over it (taps pass through the hole only)
	local sp = Spotlight.new({ DimParent = dimGui, ArrowParent = gui, Transparency = 0.3, DimZ = 1, Name = "Dim" })
	self._sp, self._dimGui = sp, dimGui
	local card = Chrome.panel(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.8),
		Size = UDim2.fromOffset(480, 116),
		Radius = 14,
		ZIndex = 4,
	})
	local head = Parts.text(card, {
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -60, 0, 20),
		TextSize = 15,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local text = Parts.text(card, {
		Position = UDim2.fromOffset(14, 28),
		Size = UDim2.new(1, -28, 0, 48),
		TextSize = 20,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local nextBtn = Parts.button(card, {
		Name = "WalkNext",
		Style = "Green",
		Label = "NEXT",
		TextSize = 20,
		Size = UDim2.fromOffset(96, 36),
	})
	nextBtn.AnchorPoint = Vector2.new(1, 1)
	nextBtn.Position = UDim2.new(1, -10, 1, -8)
	local skip = UiKit.make("TextButton", { -- a 44 px touch target round the menus' red X, on the card's corner
		Name = "WalkSkip",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(44, 44),
		ZIndex = 6,
	}, card)
	UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = SharedSprites.CloseX.Image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 7,
	}, skip)

	local ring = UiKit.make("Frame", { -- a gold outline round the target (it never takes taps)
		Name = "Ring",
		BackgroundTransparency = 1,
		Active = false,
		Visible = false,
		ZIndex = 3,
	}, gui)
	UiKit.make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
	UiKit.make("UIStroke", { Color = GOLD, Thickness = 4 }, ring)
	self._ring = ring
	self._gui, self._card, self._head, self._text = gui, card, head, text
	self._next = nextBtn
	self._steps, self._idx, self._id = nil, 1, nil
	self._target, self._targetConn, self._scanAt = nil, nil, 0

	local function advance(from, deckBefore)
		if from ~= nil and from ~= self._steps then
			return -- a press started another walkthrough meanwhile (its last tap): this one is not ours to move
		end
		if self._id == "G11" and self._idx == 2 then
			if deckBefore and #deckBefore >= 5 then
				self._swapDeck = table.concat(deckBefore, "\1")
				self._idx = 3
				self:_untarget()
				return
			end
			-- no waiting: go straight back to "select a die" (the Meta push below ends the guide once the fifth die is in)
			self._equipPressed, self._seen = true, nil
			self:_untarget()
			local meta = NetClient.LastMeta
			if meta and meta.Deck and #meta.Deck >= 5 then
				self:Stop()
			else
				self._idx = 1
			end
			return
		end
		self._idx += 1
		self._seen, self._lostAt = nil, nil
		self:_untarget()
	end
	self._advance = advance
	nextBtn.Activated:Connect(function()
		if self._stuck then
			self:Stop() -- "OK": this step cannot be done right now
		else
			advance()
		end
	end)
	skip.Activated:Connect(function()
		self:Stop()
	end)
	self._conns = {
		NetClient.Meta:Connect(function(meta)
			-- the step's goal is met, however the player got there (G11 has its own ending below)
			if self._steps and self._id ~= "G11" and type(meta.Quests) == "table" then
				for _, q in meta.Quests do
					if
						type(q) == "table"
						and q.Id == self._id
						and type(q.Progress) == "number"
						and q.Progress >= (q.Goal or 1)
					then
						self:Stop()
						break
					end
				end
			end
			if self._id == "G11" and self._equipPressed and meta.Deck and #meta.Deck >= 5 and not self._swapDeck then
				self:Stop() -- the fifth die is in
			end
			if
				self._id == "G11"
				and self._idx == 3
				and self._swapDeck
				and meta.Deck
				and table.concat(meta.Deck, "\1") ~= self._swapDeck
			then
				self:Stop()
			end
		end),
		NetClient.State:Connect(function(snap)
			if self._steps and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				self:Stop() -- a match started
			end
		end),
		RunService.RenderStepped:Connect(function()
			if self._steps then
				self:_frame()
			end
		end),
	}
	return self
end

function Walkthrough:_untarget()
	if self._targetConn then
		self._targetConn:Disconnect()
	end
	self._target, self._targetConn, self._scanAt = nil, nil, 0
end

function Walkthrough:Start(id: string)
	local steps = WalkthroughLogic.Steps(id)
	if not steps then
		return
	end
	self:_untarget()
	self._steps, self._idx, self._id = steps, 1, id
	self._rollScanAt, self._rollTargetName, self._rollText = nil, nil, nil
	self._tabletAt, self._tabletWant, self._seen, self._equipPressed = nil, nil, nil, nil
	self._lostAt, self._stuck = nil, false
	self._gui.Enabled, self._dimGui.Enabled = true, true
end

-- Red arrows lying on the ground from the player toward `name`'s spot, drifting along the way. Pass nil to hide them.
function Walkthrough:_walk(name: string?)
	self.Walking = name -- the lobby opens no other walk-up menu on the way (Lobby.watchZones)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local spot = if name and root and root:IsA("BasePart") then walkSpot(name) else nil
	local dir = if spot then Vector3.new(spot.X - root.Position.X, 0, spot.Z - root.Position.Z) else nil
	local dist = if dir then dir.Magnitude else 0
	local list = self._ground
	if not dir or dist < ARRIVED then
		if list then
			self._ground = nil
			list.Folder:Destroy()
		end
		return
	end
	if not list then
		local folder = Instance.new("Folder")
		folder.Name = "WalkthroughArrows"
		folder.Parent = workspace
		list = { Folder = folder }
		local pillar = Instance.new("Part") -- a gold light column over the spot, visible from afar
		pillar.Name, pillar.Size, pillar.Anchored, pillar.CanCollide, pillar.CanQuery, pillar.CanTouch, pillar.CastShadow =
			"Beacon", Vector3.new(5, 140, 5), true, false, false, false, false
		pillar.Material, pillar.Color, pillar.Transparency = Enum.Material.Neon, GOLD, 0.65
		pillar.Parent = folder
		list.Pillar = pillar
		for i = 1, ARROW_MAX do
			local part = Instance.new("Part")
			part.Size, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				Vector3.new(4, 0.1, 4), true, false, false, false, false
			part.Transparency = 1
			part.Parent = folder
			local face = Instance.new("SurfaceGui")
			-- AlwaysOnTop: the trail shows through the avatar (Studio screen captures do not draw it; players see it)
			face.Face, face.AlwaysOnTop, face.LightInfluence, face.SizingMode =
				Enum.NormalId.Top, true, 0, Enum.SurfaceGuiSizingMode.PixelsPerStud
			face.PixelsPerStud, face.Parent = 50, part
			local label = UiKit.make("ImageLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Image = SharedSprites.MenuArrowRight.Image,
				ScaleType = Enum.ScaleType.Fit,
				ImageColor3 = Color3.fromRGB(255, 40, 40),
				Rotation = 0, -- the art points right; on the Top face that lands along the route (-90 pointed 90 degrees left of it)
			}, face)
			list[i] = { Part = part, Label = label }
		end
		self._ground = list
	end
	local unit = dir.Unit
	list.Pillar.Position = spot + Vector3.new(0, 60, 0)
	local shift = (os.clock() * 4) % ARROW_GAP -- the arrows slide toward the spot and loop
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, list.Folder }
	for i = 1, ARROW_MAX do
		local along = (i - 1) * ARROW_GAP + shift
		local a = list[i]
		if along < dist - ARRIVED + 2 then
			local at = root.Position + unit * (along + 4)
			local hit = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
			local ground = if hit then hit.Position.Y + 0.15 else root.Position.Y - 2.8
			-- the Top face's up edge is the part's front (-Z): looking along `unit` points the arrow at the spot
			a.Part.CFrame = CFrame.lookAt(Vector3.new(at.X, ground, at.Z), Vector3.new(at.X, ground, at.Z) + unit)
			a.Label.ImageTransparency = 0.25 + 0.75 * along / (ARROW_MAX * ARROW_GAP) -- fade with distance ahead
			a.Part.Parent = list.Folder
		else
			a.Part.Parent = nil
		end
	end
end

function Walkthrough:Stop()
	self:_walk(nil)
	self:_untarget()
	self._steps, self._id, self._swapDeck = nil, nil, nil
	self._gui.Enabled, self._dimGui.Enabled = false, false
	self._ring.Visible = false
	self._sp:Hide()
end

function Walkthrough:IsRunning(): boolean
	return self._steps ~= nil
end

-- Desktop or phone sizes for the card (the screen is the EmulateSize when a capture sets one).
function Walkthrough:_layout(phone: boolean, withNext: boolean)
	local key = self._text.Text .. "\1" .. tostring(phone) .. "\1" .. tostring(withNext)
	if self._layoutKey == key then
		return
	end
	self._layoutKey = key
	local textSize = if phone then 15 else 18
	local maxWidth = if phone then 280 else 380
	local textWidth = TextService:GetTextSize(self._text.Text, textSize, self._text.Font, Vector2.new(10000, 10000)).X
	local width = math.clamp(math.ceil(textWidth) + 24, if phone then 150 else 165, maxWidth)
	local bounds = TextService:GetTextSize(self._text.Text, textSize, self._text.Font, Vector2.new(width - 24, 10000))
	local textY = if phone then 19 else 23
	local textHeight = math.ceil(bounds.Y) + 4
	local buttonHeight = if phone then 40 else 36
	local height = textY + textHeight + 8 + (if withNext then buttonHeight + 6 else 0)
	self._card.Size = UDim2.fromOffset(width, height)
	self._head.TextSize = if phone then 12 else 13
	self._head.Size = UDim2.new(1, -60, 0, if phone then 16 else 20)
	self._text.Position = UDim2.fromOffset(12, textY)
	self._text.Size = UDim2.new(1, -24, 0, textHeight)
	self._text.TextScaled = true -- a longer translation shrinks or wraps inside the box sized for the English line
	local max = self._text:FindFirstChildOfClass("UITextSizeConstraint")
		or UiKit.make("UITextSizeConstraint", { MinTextSize = 9 }, self._text)
	max.MaxTextSize = textSize
	self._next.Size = UDim2.fromOffset(96, buttonHeight)
end

function Walkthrough:_frame()
	local deps = self._deps
	local screen = UiKit.screenSize(self._gui)
	local view = WalkthroughLogic.View(self._steps, self._idx, deps.isOpen)
	if view.Kind == "Done" then
		self:Stop()
		return
	end
	local step = self._steps[self._idx]
	local open = deps.openMenu()
	if open and open ~= "Guide" and open ~= (step and (step.Open or step.Until)) then
		self:Stop() -- another menu opened: the tip must not sit over it (Guide is skipped: its tap starts the walkthrough as it closes)
		return
	end
	if step and step.Until and deps.isOpen(step.Until) then
		self._advance(self._steps)
		return
	end
	if
		step
		and step.Gone
		and view.Kind == "Step"
		and self._seen
		and (self._target == nil or not shown(self._target))
	then
		self._advance(self._steps)
		return
	end
	if self._id == "S1" and view.Kind == "Step" then
		local now = os.clock()
		if not self._rollScanAt or now - self._rollScanAt >= RESCAN then
			self._rollScanAt = now
			local bigButton, oneButton = find("Roll10"), find("Roll1")
			local targetName, instruction = WalkthroughLogic.RollTarget(
				bigButton ~= nil and bigButton:GetAttribute("GuideRollEnabled") == true,
				oneButton ~= nil and oneButton:GetAttribute("GuideRollEnabled") == true
			)
			if targetName ~= self._rollTargetName then
				self:_untarget()
			end
			self._rollTargetName, self._rollText = targetName, instruction
		end
		view.Target, view.Text = self._rollTargetName or "NoRoll", self._rollText -- "NoRoll" is never found: None is shown
	end
	if self._id == "G5" and view.Kind == "Step" and step.Target == "GuideTabletPick" then
		local now = os.clock()
		if not self._tabletAt or now - self._tabletAt >= 0.3 then -- find() walks the whole PlayerGui: keep it infrequent
			self._tabletAt = now
			local confirm = find("GuideConfirm")
			local want = if confirm and confirm:GetAttribute("GuideReady") == true
				then "GuideConfirm"
				else "GuideTabletPick"
			if want ~= self._tabletWant then
				self:_untarget()
				self._tabletWant = want
			end
		end
		if self._tabletWant == "GuideConfirm" then
			view.Target, view.Text = "GuideConfirm", "Press the green button."
		end
	end
	self._dimGui.Enabled = not (step and step.Bright and view.Kind == "Step")
	self:_walk(if step and step.Walk and (view.Kind == "Open" or not step.Target) then step.Walk else nil)
	self._head.Text = `GUIDE  {view.Index}/{view.Total}`
	self._text.Text = view.Text
	local target: GuiObject?
	if view.Kind == "Open" then
		target = if view.Hud then deps.hudButton(view.Hud) else nil
		if target and not shown(target) then
			target = nil
		end
		self:_untarget()
	else
		local now = os.clock()
		-- a ranked target (the best die to equip) is re-checked while it shows: cards are still being built in slices
		local ranked = self._target ~= nil and self._target:GetAttribute("GuideRank") ~= nil
		if
			view.Target
			and (
				self._target == nil
				or not shown(self._target)
				or ranked
				or self._target:GetAttribute("Enabled") == false -- greyed out since: the card says what to do instead
			)
			and now - self._scanAt >= RESCAN
		then
			self._scanAt = now
			self:_untarget()
			self._scanAt = now
			local found = find(view.Target)
			if found then
				self._target, self._seen = found, true
				if view.Fill and found:IsA("TextBox") and found.Text == "" then
					found.Text = view.Fill -- the step types its code in for the player
				end
				if found:IsA("GuiButton") then
					local steps = self._steps
					local tab = view.Target == "GuideQuestDone" and string.sub(found.Name, 1, 4) == "Tab_"
					self._targetConn = found.Activated:Connect(function()
						if step.Stay then
							return -- pressed again and again; the Meta push that meets the goal ends it
						end
						if tab then
							self:_untarget() -- the quest is on another tab: that tab was pressed, now point at the quest itself
							return
						end
						local meta = NetClient.LastMeta
						local deckBefore = if meta and meta.Deck then table.clone(meta.Deck) else nil
						task.defer(self._advance, steps, deckBefore)
					end)
				end
			end
		end
		target = self._target
	end
	local pressable = target ~= nil and target:IsA("GuiButton") and view.Kind == "Step"
	if view.Kind == "Step" and view.Target and not (target and shown(target)) then
		self._lostAt = self._lostAt or os.clock()
	else
		self._lostAt = nil
	end
	local lost = self._lostAt ~= nil and os.clock() - self._lostAt > GIVE_UP
	self._stuck = lost and view.None ~= nil
	if self._stuck then
		self._text.Text = view.None
	elseif target and target:GetAttribute("GuideNowClaim") then
		self._text.Text = "Press CLAIM! for your reward."
	end
	self._next.Label.Text = if self._stuck then "OK" else "NEXT"
	-- nothing to press: the player presses NEXT (never while the thing to press is still being looked for)
	self._next.Visible = view.Kind == "Step"
		and not pressable
		and (self._lostAt == nil or lost)
		and (self._stuck or not (step and (step.Until or step.Gone or (step.Pick and not lost))))
	self:_layout(screen.Y < 500, self._next.Visible)
	if target and shown(target) then
		local off = -self._gui.AbsolutePosition
		local p, s = target.AbsolutePosition + off, target.AbsoluteSize
		local cx = p.X + s.X / 2
		self._ring.Visible = true
		self._ring.Position = UDim2.fromOffset(p.X - 4, p.Y - 4)
		self._ring.Size = UDim2.fromOffset(s.X + 8, s.Y + 8)
		-- anything to press gets the arrow, and so does a small thing to look at; a big panel is only outlined
		local small = s.Y < screen.Y * 0.25 and s.X < screen.X * 0.25
		local dir, gap = nil, 2
		if cx < screen.X * 0.2 or cx > screen.X * 0.8 then -- a button on a side edge: point in from the side, not over its neighbours
			dir, gap = if cx < screen.X * 0.5 then "left" else "right", 6
		else
			dir = if p.Y > screen.Y * 0.3 or p.Y + s.Y > screen.Y - 60 then "down" else "up"
		end
		self._sp:Show(target, { Arrow = if small or pressable then dir else nil, Gap = gap, Pad = 6 })
	else
		self._ring.Visible = false
		-- a step that points at something keeps the screen dark while that thing is still being found (menu opening, scan gap)
		if (view.Kind == "Open" and view.Hud ~= nil) or (view.Kind == "Step" and view.Target ~= nil and not lost) then
			self._sp:Show({ Position = self._gui.AbsolutePosition, Size = Vector2.zero }, { Pad = 0 })
		else
			self._sp:Hide()
		end
	end
	-- the card keeps to the bottom edge, clear of a target sitting there
	local cardTop = screen.Y * 0.8 - self._card.AbsoluteSize.Y
	local lowTarget = step ~= nil and step.Bright == true and view.Kind == "Step" -- the card sits at the top: it would cover the menu being shown
	if target and not lowTarget then -- or the target overlaps the card's spot (both ways)
		local at = target.AbsolutePosition - self._gui.AbsolutePosition
		local cardL = (screen.X - self._card.AbsoluteSize.X) / 2
		lowTarget = at.Y + target.AbsoluteSize.Y > cardTop - 10
			and at.X < cardL + self._card.AbsoluteSize.X
			and at.X + target.AbsoluteSize.X > cardL
	end
	self._card.AnchorPoint = Vector2.new(0.5, if lowTarget then 0 else 1)
	self._card.Position = UDim2.fromOffset(screen.X / 2, screen.Y * (if lowTarget then 0.06 else 0.8))
end

function Walkthrough:Destroy()
	self:_walk(nil)
	self:_untarget()
	for _, c in self._conns do
		c:Disconnect()
	end
	self._gui:Destroy()
	self._dimGui:Destroy()
end

return Walkthrough
