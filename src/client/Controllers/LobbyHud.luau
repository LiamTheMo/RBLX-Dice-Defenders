-- Lobby HUD (Assets/UI/new/lobby hud/mockup.png): Lv. pill + XP bar, gear, tile grid, coin / gem pills and the 5 deck slots,
-- laid out in design px (1672x941) under one UIScale (no Init/Start). Menu open: the coin / gem row and the slots move down and the slots shrink.
-- LobbyHud.build(parent, { open = (panel, tab?) -> (), toast = (text) -> () }) -> hud; hud:SetGold(n), hud:SetGems(n), hud:SetXp(level, into, need),
-- hud:SetDeck(ids), hud:SetBagMode(on, menu), hud:GetBagInsets().

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LevelUpFx = require(script.Parent.LevelUpFx)
local Scroller = require(script.Parent.Scroller)
local Sprites = require(script.Parent.Sprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local RankSprites = require(script.Parent.RankSprites)
local RatingLogic = require(script.Parent.RatingLogic)

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local WHITE = UiKit.WHITE
local STROKE = Color3.fromRGB(9, 14, 24) -- near-black outline on all HUD text
local DESIGN = Vector2.new(1672, 941)

-- Sampled from the mockup: dark translucent pills, navy XP track, purple fill.
local PILL = Color3.fromRGB(36, 35, 42)

-- Measured on the mockup (design px). Tiles: export px x 0.389 (80 x 84 on screen), never upscaled past native.
local TILE_K = 0.389
local NATIVE = { -- export size per HUD sprite (manifest.json)
	Shop = { 206, 215 },
	Roll = { 202, 215 },
	Bag = { 201, 214 },
	Play = { 201, 215 },
	Codes = { 201, 215 },
	Daily = { 203, 216 },
	Quests = { 203, 216 },
	Gear = { 166, 162 },
	Plus = { 187, 187 },
	Slot = { 244, 249 },
	SlotGlow = { 251, 255 },
}
local GRID = { { "Shop", "Roll" }, { "Bag", "Play" }, { "Codes", "Daily" } }
local GRID_X, GRID_PITCH, GRID_Y = 75, 95, 385 -- first tile centre x / y (y at 941 tall), pitch both ways
local QUESTS_POS = { 1595, 491.5 } -- centre x, y (y at 941 tall)
local GEAR_RIGHT, GEAR_Y = 64.5, 51 -- gear centre: from the right edge / the top
local HIT = 95 -- touch box of every tile (>= 44 real px down to the 0.5 phone floor)

-- Profile block (top left; profile/mockup.png, design px): avatar ring, Lv bar with the XP track, DR bar with the rank emblem.
local TRACK_X, TRACK_Y, TRACK_W, TRACK_H = 243, 44, 199, 24

-- Closed / menu open: coin row centre and slot centre as distance above the bottom edge, slot width, slot pitch.
-- Closed uses the menu-open look too, so the bottom row never shifts when a menu opens.
local OPEN = { row = 154.5, deck = 71, slot = 104, pitch = 112 }
local CLOSED = OPEN
-- The Shell window (1112x666) sits at y 86..752 at 941 tall: its region ends 103 design px above the bottom.
local WINDOW_BOTTOM_GAP, WINDOW_LEFT = 103, 274
local PROFILE_GAP = 6 -- real px between Roblox's top bar (menu / chat buttons) and the profile block under it

local LobbyHud = {}
LobbyHud.__index = LobbyHud

-- 2450 -> "2,450"; from 10,000,000 up 12.3M / 1.2B (decimal drops when 0, rounded down).
local function formatGold(value: number?): string
	local n = math.max(0, math.floor(value or 0))
	if n < 1e7 then
		return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local div, suffix = 1e6, "M"
	if n >= 1e9 then
		div, suffix = 1e9, "B"
	end
	local tenths = math.floor(n / div * 10) / 10
	return (if tenths >= 100 or tenths % 1 == 0 then ("%d"):format(tenths) else ("%.1f"):format(tenths)) .. suffix
end

local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	local stroke = props.StrokeColor or STROKE
	props.StrokeColor = nil
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = stroke, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function corner(inst, radius)
	make("UICorner", { CornerRadius = radius }, inst)
end

local function size(name: string, k: number): UDim2
	local n = NATIVE[name]
	return UDim2.fromOffset(n[1] * k, n[2] * k)
end

-- Tile / gear button: a transparent hit box with the whole art inside. Normal, hover (scale), pressed (scale + dim), disabled (grey).
local function artButton(parent, o)
	local btn = make("ImageButton", {
		Name = o.Name,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = o.Position,
		Size = UDim2.fromOffset(o.Hit, o.Hit),
		ZIndex = 2,
	}, parent)
	local art = make("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = Sprites.Hud[o.Name],
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size(o.Name, o.K),
		ZIndex = 3,
	}, btn)
	local scale = make("UIScale", {}, art)
	UiKit.wire(btn, function(state)
		UiKit.feel(art, scale, state, btn.Interactable)
	end)
	btn.Activated:Connect(o.OnClick)
	return btn
end

-- Coin / gem box: icon over a dark pill that starts at the icon's centre; the pill grows with the number.
local function counter(parent, order, name, icon, iconSize: Vector2)
	local box = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 44),
		LayoutOrder = order,
		ZIndex = 2,
	}, parent)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, -iconSize.X / 2),
	}, box)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = icon,
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(iconSize.X, iconSize.Y),
		LayoutOrder = 1,
		ZIndex = 4,
	}, box)
	local pill = make("Frame", {
		Name = "Pill",
		BackgroundColor3 = PILL,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		LayoutOrder = 2,
		ZIndex = 3,
	}, box)
	corner(pill, UDim.new(0.5, 0))
	make("UIPadding", { PaddingLeft = UDim.new(0, iconSize.X / 2 + 19), PaddingRight = UDim.new(0, 22) }, pill)
	return text({
		Name = "Value",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		TextSize = 31, -- FredokaOne renders ~0.7 of its nominal size: 31 gives the mockup width (~81 px for "12,480")
		ZIndex = 5,
	}, pill)
end

function LobbyHud.build(parent, cb)
	local self = setmetatable({}, LobbyHud)
	local open = cb.open

	local hud = make("Frame", { Name = "Hud", BackgroundTransparency = 1 }, parent)
	self.Hud = hud
	local uiScale = make("UIScale", {}, hud)
	self.UiScale = uiScale
	local function rescale()
		local screen = UiKit.screenSize(parent)
		if screen.X <= 0 or screen.Y <= 0 then
			return
		end
		local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
		-- Phone floor: tiles stay ~40 px, the regions still clear each other down to 568x276.
		if screen.Y < UiKit.PHONE_H then
			s = math.max(s, 0.5)
		end
		s = math.min(s, 1.5)
		-- Settings UI Scale: desktop only, phones are already at the touch-size floor (same rule as Shell).
		if screen.Y >= UiKit.PHONE_H then
			s *= SettingsLogic.get("uiScale") / 100
		end
		uiScale.Scale = s
		hud.Size = UDim2.fromScale(1 / s, 1 / s)
		if self.XpBar then
			-- The gui draws under Roblox's top bar: the profile block sits right below its buttons (the ring starts 20 design px down).
			local bar = GuiService:GetGuiInset().Y
			self.XpBar.Position = UDim2.fromOffset(0, math.max(0, (bar + PROFILE_GAP) / s - 20))
		end
		if self.BagOn then
			self:SetBagMode(true, self.BagMenu) -- re-apply the phone rule after a resize/rotation
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	parent:GetAttributeChangedSignal("EmulateSize"):Connect(rescale)
	-- Roblox reports the top bar inset (58 px) only once its core UI is up, after this runs: place the profile block again then.
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rescale) -- lives as long as the HUD (one per session)
	-- Registered before any menu Shell, so the insets they read are already rescaled.
	hud.Destroying:Connect(SettingsLogic.onChanged(function(id)
		if id == "uiScale" then
			rescale()
		end
	end))
	rescale()

	-- Left grid: six tiles at the mockup's pitch, centred on the same line as QUESTS.
	local grid = make("Frame", {
		Name = "LeftGrid",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, GRID_Y - DESIGN.Y / 2 + GRID_PITCH),
		Size = UDim2.fromOffset(2 * GRID_X + GRID_PITCH, 0),
	}, hud)
	self.LeftGrid = grid
	local buttons = {}
	for r, rowNames in GRID do
		for c, name in rowNames do
			buttons[name] = artButton(grid, {
				Name = name,
				K = TILE_K,
				Hit = HIT,
				Radius = 18,
				Position = UDim2.fromOffset(GRID_X + (c - 1) * GRID_PITCH, (r - 2) * GRID_PITCH),
				OnClick = function()
					open(name)
				end,
			})
		end
	end
	local quests = artButton(hud, {
		Name = "Quests",
		K = TILE_K,
		Hit = HIT,
		Radius = 18,
		Position = UDim2.new(1, QUESTS_POS[1] - DESIGN.X, 0.5, QUESTS_POS[2] - DESIGN.Y / 2),
		OnClick = function()
			open("Quests")
		end,
	})
	local gear = artButton(hud, {
		Name = "Gear",
		K = 52 / NATIVE.Gear[1], -- 52 x 51 on screen
		Hit = 88,
		Radius = 12,
		Position = UDim2.new(1, -GEAR_RIGHT, 0, GEAR_Y),
		OnClick = function()
			open("Settings")
		end,
	})
	buttons.Quests, buttons.Settings = quests, gear
	self.Buttons, self.Gear, self.Quests = buttons, gear, quests
	-- Red count of finished quests on the Quests tile's top left corner (hidden at 0); a child of the hit box, so hover scale skips it.
	local badge = make("Frame", {
		Name = "Badge",
		BackgroundColor3 = Color3.fromRGB(226, 36, 36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(30, 30),
		Visible = false,
		ZIndex = 6,
	}, quests)
	corner(badge, UDim.new(0.5, 0))
	make("UIStroke", { Color = Color3.fromRGB(140, 14, 14), Thickness = 2 }, badge)
	self.QuestBadge = badge
	self.QuestBadgeLabel = text({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 20, ZIndex = 7 }, badge)

	-- Profile block (top left), laid out from profile/mockup.png in design px: the ring overlaps the left end of two angled bars
	-- (Lv + XP on top, DR below). The bars are 9-sliced so their angled end keeps its shape; the XP pill is drawn natively
	-- (dark pill, silver rim, purple fill) like the other HUD fields. One hit box opens Profile.
	local xp = make("Frame", {
		Name = "XpBar",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(500, 150),
	}, hud)
	self.XpBar = xp
	rescale() -- places the profile block now that it exists
	local profileHit = make("TextButton", {
		Name = "ProfileHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(27, 20),
		Size = UDim2.fromOffset(460, 126),
		ZIndex = 1,
	}, xp)
	profileHit.Activated:Connect(function()
		open("Profile")
	end)
	-- Uploaded sprites (Sprites.Profile). Each bar keeps its sprite's proportions (no stretching): sized by height, pinned to the
	-- right tip, and a clip frame hides what lies left of `left`; both bars run under the avatar.
	local P = Sprites.Profile
	local function bar(name, image, srcW, srcH, left, tipX, y, h, wide)
		local w = wide or math.floor(srcW / srcH * h + 0.5)
		local clip = make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(left, y),
			Size = UDim2.fromOffset(tipX - left, h),
			ZIndex = 2,
		}, xp)
		make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = image,
			Position = UDim2.fromOffset(tipX - left - w, 0),
			Size = UDim2.fromOffset(w, h),
			ZIndex = 2,
		}, clip)
	end
	bar("LvBar", P.BarLv, 1124, 117, 100, 486, 30, 53)
	bar("DrBar", P.BarDR, 504, 107, 104, 372, 85, 52, 268) -- starts inside the ring (its lower-left corner used to poke out); 268 wide is 9% over native
	local avatar = make("Frame", {
		Name = "Avatar",
		BackgroundColor3 = Color3.fromRGB(58, 140, 220),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(37, 31),
		Size = UDim2.fromOffset(101, 101),
		ZIndex = 3,
	}, xp)
	corner(avatar, UDim.new(0.5, 0))
	local head = make("ImageLabel", {
		Name = "Head",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, avatar)
	corner(head, UDim.new(0.5, 0)) -- the image itself is rounded: a frame's ClipsDescendants only clips to its rectangle
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(
				Players.LocalPlayer.UserId,
				Enum.ThumbnailType.AvatarBust,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok and head.Parent then
			head.Image = content
		end
	end)
	make("ImageLabel", {
		Name = "Ring",
		BackgroundTransparency = 1,
		Image = P.Ring,
		Position = UDim2.fromOffset(27, 20),
		Size = UDim2.fromOffset(121, 124),
		ZIndex = 4,
	}, xp)
	self.LvlLabel = text({
		Name = "LvlLabel",
		Text = "Lv. \u{2014}",
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(165, 30),
		Size = UDim2.fromOffset(78, 50),
		ZIndex = 5,
	}, xp)
	local outline = make("Frame", { -- thin dark line outside the rim, as on the Roll rows
		Name = "XpOutline",
		BackgroundColor3 = Color3.fromRGB(22, 21, 28),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(TRACK_X - 2, TRACK_Y - 2),
		Size = UDim2.fromOffset(TRACK_W + 4, TRACK_H + 4),
		ZIndex = 2,
	}, xp)
	corner(outline, UDim.new(0.5, 0))
	local track = make("Frame", {
		Name = "XpTrack",
		BackgroundColor3 = Color3.fromRGB(22, 22, 30),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(TRACK_X, TRACK_Y),
		Size = UDim2.fromOffset(TRACK_W, TRACK_H),
		ZIndex = 3,
	}, xp)
	corner(track, UDim.new(0.5, 0))
	make("UIStroke", { Color = Color3.fromRGB(205, 150, 255), Thickness = 2.6 }, track) -- the Roll menu's Epic row: bright lilac rim round a deep violet body
	self.XpFill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient below carries the colour
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(TRACK_H, TRACK_H),
		Visible = false,
		ZIndex = 4,
	}, track)
	corner(self.XpFill, UDim.new(0.5, 0))
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(125, 6, 240), Color3.fromRGB(93, 2, 212)), -- Roll's Epic row top / bottom
		Rotation = 90,
	}, self.XpFill)
	self.XpLabel = text({
		Name = "XpLabel",
		Text = "\u{2014} / \u{2014} XP",
		TextSize = 17,
		StrokeColor = Color3.fromRGB(40, 12, 70),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 6,
	}, track)
	self.RankIcon = make("ImageLabel", {
		Name = "RankIcon",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(160, 88),
		Size = UDim2.fromOffset(44, 46),
		ZIndex = 4,
	}, xp)
	self.DrLabel = text({
		Name = "DrLabel",
		Text = "0 DR",
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(214, 86),
		Size = UDim2.fromOffset(150, 49),
		ZIndex = 5,
	}, xp)
	self.XpFraction = 0 -- until the first Meta (SetXp): 0 fill (hidden)
	self:SetRating(nil)

	-- Coin / gem row (bottom centre): one hit box opens Profile.
	local currencies = make("TextButton", {
		Name = "Currencies",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 88),
		ZIndex = 1,
	}, hud)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 51),
	}, currencies)
	currencies.Activated:Connect(function()
		open("Profile")
	end)
	self.Currencies = currencies
	self.GoldLabel = counter(currencies, 1, "Gold", Sprites.Coin, Vector2.new(57, 59))
	self.GemLabel = counter(currencies, 2, "Gems", Sprites.Gem, Vector2.new(63, 61))
	self.GemLabel.Text = "\u{2014}" -- until the first Meta (SetGems)
	self.GoldLabel.Text = formatGold(0)
	-- The numbers scroll to the server value (RewardFx drives the climb while icons fly in; spending drops fast).
	self.Scrollers = { Coin = Scroller.new(), Gem = Scroller.new(), Xp = Scroller.new(0.002) }
	self._lastShown = {}
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for kind, label in { Coin = self.GoldLabel, Gem = self.GemLabel } do
			local value = self.Scrollers[kind]:Step(dt, now)
			if value then
				local n = math.floor(value + 0.5)
				if n ~= self._lastShown[kind] then
					self._lastShown[kind] = n
					label.Text = formatGold(n)
				end
			end
		end
		local p = self.Scrollers.Xp:Step(dt, now)
		if p and p ~= self._lastP then
			self:_paintXp(p)
		end
	end)

	-- Deck slots: a zero-size anchor centred above the bottom edge; each slot is placed from its centre.
	local deck = make("Frame", {
		Name = "DeckBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
	}, hud)
	self.DeckBar = deck
	self.Slots, self.SlotParts = {}, {}
	self._dragEnd, self._pick, self._ghost, self._onSwap = -math.huge, nil, nil, nil
	for i = 1, 5 do
		local slot = make("ImageButton", {
			Name = "Slot" .. i,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		}, deck)
		local body = make("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
		}, slot)
		local bodyScale = make("UIScale", {}, body)
		local frame = make("ImageLabel", {
			Name = "Frame",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.SlotGrey, -- loading until the first Meta (SetDeck)
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 4,
		}, body)
		local plus = make("ImageLabel", {
			Name = "Plus",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.Plus,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.375, 0.375),
			Visible = false,
			ZIndex = 5,
		}, body)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.74, 0.74),
			Visible = false,
			ZIndex = 5,
		}, body)
		slot:SetAttribute("Empty", true)
		slot:SetAttribute("Loading", true)
		local refresh = UiKit.wire(slot, function(state)
			local loading = slot:GetAttribute("Loading")
			frame.Image = if loading then Sprites.Hud.SlotGrey else Sprites.Hud.Slot
			UiKit.feel(frame, bodyScale, state, true)
			if loading then -- the grey frame is the loading look: no tint, no hover
				frame.ImageColor3, bodyScale.Scale = WHITE, 1
			end
			plus.Visible = not loading and slot:GetAttribute("Empty") == true
		end)
		slot:GetAttributeChangedSignal("Empty"):Connect(refresh)
		slot:GetAttributeChangedSignal("Loading"):Connect(refresh)
		-- Replace-a-slot mode (the Bag asks for it): a gold ring on every slot.
		local ring = make("Frame", {
			Name = "PickRing",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 6,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
		make("UIStroke", { Color = Color3.fromRGB(252, 205, 10), Thickness = 4 }, ring)
		slot.Activated:Connect(function()
			if os.clock() - self._dragEnd < 0.3 then -- the release that dropped a dragged die is not a click
				return
			end
			if self._pick then
				self._pick(i)
			else
				open("Bag", 1)
			end
		end)
		-- Hold (or drag) a filled slot to pick its die up as a ghost; drop it on another slot to swap them.
		slot.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			if slot:GetAttribute("Empty") or slot:GetAttribute("Loading") or self._ghost then
				return
			end
			self:_armDrag(i, input)
		end)
		self.Slots[i], self.SlotParts[i] = icon, slot
	end
	self:_layoutBottom(CLOSED)
	return self
end

local HOLD_TIME, DRAG_PX = 0.25, 10 -- hold this long, or move this far, with the button down to lift a die

-- A press on filled slot `from`: after HOLD_TIME or DRAG_PX of travel the die lifts as a ghost that follows the pointer.
function LobbyHud:_armDrag(from: number, input: InputObject)
	local startPos = input.Position
	local armed = true
	local conns = {}
	local function stop()
		armed = false
		for _, c in conns do
			c:Disconnect()
		end
	end
	local function lift()
		if not armed then
			return
		end
		stop()
		self:_lift(from, startPos)
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if
				(t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch)
				and (changed.Position - startPos).Magnitude >= DRAG_PX
			then
				lift()
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				stop()
			end
		end)
	)
	task.delay(HOLD_TIME, lift)
end

function LobbyHud:_lift(from: number, startPos: Vector3)
	local slot, icon = self.SlotParts[from], self.Slots[from]
	if not icon.Visible then
		return
	end
	local root = self.Hud.Parent
	local box = slot.AbsoluteSize
	local origin = slot.AbsolutePosition + box / 2
	local ghost = make("ImageLabel", {
		Name = "DragGhost",
		BackgroundTransparency = 1,
		Image = icon.Image,
		ImageColor3 = icon.ImageColor3,
		ImageTransparency = 0.15,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(box.X * 0.8, box.Y * 0.8),
		ZIndex = 200,
		Active = false,
	}, root)
	icon.ImageTransparency = 0.65 -- the slot the die left shows it faded
	self._ghost = ghost
	local center = origin
	local function place(pos: Vector3)
		center = origin + Vector2.new(pos.X - startPos.X, pos.Y - startPos.Y)
		ghost.Position = UDim2.fromOffset(center.X - root.AbsolutePosition.X, center.Y - root.AbsolutePosition.Y)
	end
	place(startPos)
	local conns = {}
	local function finish(drop: boolean)
		for _, c in conns do
			c:Disconnect()
		end
		ghost:Destroy()
		self._ghost = nil
		icon.ImageTransparency = 0
		self._dragEnd = os.clock()
		if not drop then
			return
		end
		for j, other in self.SlotParts do
			local p, s = other.AbsolutePosition, other.AbsoluteSize
			if
				j ~= from
				and center.X >= p.X
				and center.X <= p.X + s.X
				and center.Y >= p.Y
				and center.Y <= p.Y + s.Y
			then
				if self._onSwap then
					self._onSwap(from, j)
				end
				return
			end
		end
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
				place(changed.Position)
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				finish(true)
			end
		end)
	)
end

-- cb(from, to) when a die is dropped from one filled slot onto another.
function LobbyHud:OnSwap(cb)
	self._onSwap = cb
end

-- cb(slotIndex) takes over slot clicks (the Bag's replace-a-slot flow) and rings the slots; nil restores "click opens the Bag".
function LobbyHud:SetPickMode(cb)
	self._pick = cb
	for _, slot in self.SlotParts do
		local ring = slot:FindFirstChild("PickRing", true)
		if ring then
			ring.Visible = cb ~= nil
		end
	end
end

-- Coin row, deck anchor and the 5 slots for the closed (CLOSED) or menu-open (OPEN) look.
function LobbyHud:_layoutBottom(m)
	self.Currencies.Position = UDim2.new(0.5, 0, 1, -m.row)
	self.DeckBar.Position = UDim2.new(0.5, 0, 1, -m.deck)
	for i, slot in self.SlotParts do
		slot.Size = UDim2.fromOffset(m.slot, m.slot * NATIVE.Slot[2] / NATIVE.Slot[1])
		slot.Position = UDim2.fromOffset((i - 3) * m.pitch, 0)
	end
end

-- Purple fill = the fraction of the track (0 = hidden; at least a round cap wide).
function LobbyHud:_layoutXp()
	local f = self.XpFraction
	self.XpFill.Size = UDim2.fromOffset(math.max(TRACK_H, math.floor(f * TRACK_W + 0.5)), TRACK_H)
	self.XpFill.Visible = f > 0
end

-- A menu open: the coin row and the slots move down and the slots shrink (mockups). Phones: the menu takes that strip, so the coin row and slots hide
-- (the six left buttons stay: menus start to their right); they return on close. menu = the HUD button of the open menu.
function LobbyHud:SetBagMode(on: boolean, menu: string?)
	self.BagOn, self.BagMenu = on, menu
	local phone = UiKit.screenSize(self.Hud.Parent).Y < UiKit.PHONE_H
	self:_layoutBottom(if on then OPEN else CLOSED)
	self.Currencies.Visible = not (on and phone)
	self.DeckBar.Visible = not (on and phone)
end

-- Real px (Root space) the menu window must stay clear of: icon columns on the left (the window overlaps column 2's edge as
-- in the mockup), and the bottom (window region ends WINDOW_BOTTOM_GAP design px above the bottom: the mockup's window y 86..752).
function LobbyHud:GetBagInsets()
	local screen, s = UiKit.screenSize(self.Hud.Parent), self.UiScale.Scale
	local left = 144 * s - 2
	if screen.Y < UiKit.PHONE_H then -- phones: menus start to the right of the six menu buttons, never over them
		local gui = self.Hud:FindFirstAncestorOfClass("ScreenGui")
		local right = 0
		for _, name in { "Shop", "Roll", "Play", "Bag", "Codes", "Daily" } do
			local b = self.Buttons[name]
			if typeof(b) == "Instance" and b:IsA("GuiObject") and b.Visible then
				right = math.max(right, b.AbsolutePosition.X + b.AbsoluteSize.X - (if gui then gui.AbsolutePosition.X else 0))
			end
		end
		if right > 0 then
			left = right + 6
		end
	end
	return {
		leftReal = if screen.Y < UiKit.PHONE_H then left else WINDOW_LEFT * s,
		bottomTopReal = if screen.Y < UiKit.PHONE_H then screen.Y else screen.Y - WINDOW_BOTTOM_GAP * s,
	}
end

function LobbyHud:SetGold(gold: number?)
	if gold == nil then
		self.GoldLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Coin:Set(gold, os.clock())
end

-- The red number on the Quests tile: `n` finished quests (0 hides it, 100+ shows 99+).
function LobbyHud:SetQuestBadge(n: number)
	self.QuestBadge.Visible = n > 0
	if n > 0 then
		self.QuestBadgeLabel.Text = if n > 99 then "99+" else tostring(n)
		self.QuestBadge.Size = UDim2.fromOffset(if n > 9 then 40 else 30, 30)
	end
end

function LobbyHud:SetGems(gems: number?)
	if gems == nil then
		self.GemLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Gem:Set(gems, os.clock())
end

-- RewardFx hooks: `count` icons of that kind (Coin / Gem / Xp) are flying in; each landing hands out a share of the rise.
-- Held while the results screen is up: the numbers wait there and climb when the reward icons fly in (or the lobby shows).
function LobbyHud:SetHold(on: boolean)
	for _, s in self.Scrollers do
		s:Hold(on, os.clock())
	end
end

function LobbyHud:Expect(kind: string, count: number)
	local s = self.Scrollers[kind]
	if s then
		s:Expect(count, os.clock())
	end
end

function LobbyHud:Arrive(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Arrive()
	end
end

function LobbyHud:Finish(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Finish()
	end
end

-- Meta Level / XpInto / XpNeed; XpNeed = 0 at max level: full bar, "MAX".
function LobbyHud:SetXp(level: number?, into: number?, need: number?)
	into, need = into or 0, need or 0
	level = level or 1
	self.XpNeed, self.XpMaxed, self.XpMetaLevel = need, need <= 0, level
	self.XpNeeds = self.XpNeeds or {}
	self.XpNeeds[level] = need -- the bar text uses the need of the level it is showing, not the newest one
	local frac = if need > 0 then math.clamp(into / need, 0, 1) else 0.999999
	self.Scrollers.Xp:Set(level - 1 + frac, os.clock())
	local shown = self.Scrollers.Xp.shown
	if shown then
		self:_paintXp(shown)
	end
end

-- The bar scrolls through one continuous progress number, (level - 1) + fraction, so a gain that crosses a level fills the
-- bar, passes the level (the level-up animation) and carries on, with no need to know the earlier levels' XP needs.
function LobbyHud:_paintXp(p: number)
	self._lastP = p
	local level = math.floor(p + 1e-9) + 1
	local frac = p - (level - 1)
	local maxed = self.XpMaxed and level >= self.XpMetaLevel
	if maxed then
		level, frac = self.XpMetaLevel, 1
	end
	local need = (self.XpNeeds and self.XpNeeds[level]) or self.XpNeed or 0
	self.XpLabel.Text = if maxed
		then "MAX"
		else ("%s / %s XP"):format(formatGold(math.floor(frac * need + 0.5)), formatGold(need))
	self.LvlLabel.Text = "Lv. " .. tostring(level)
	self.XpFraction = math.clamp(frac, 0, 1)
	self:_layoutXp()
	if self._lastLevel and level > self._lastLevel then
		LevelUpFx.Play(level)
	end
	self._lastLevel = level
end

-- Meta.Rating (raw snapshot, or nil): the DR and the rank tier emblem ("Bronze" + Tier 1..3, RankSprites).
function LobbyHud:SetRating(rating)
	local v = RatingLogic.rating(rating)
	local emblem = RankSprites[(if v then v.Rank else "Bronze") .. (if v then v.Tier else 1)]
	self.RankIcon.Image = emblem.Image
	self.DrLabel.Text = `{formatGold(if v then v.DR else 0)} DR`
end

-- ids: array of up to 5 die ids. Dice with art use it; others show Icon.Roll tinted by their Display colour; no id = the "+" slot.
function LobbyHud:SetDeck(ids)
	for i, icon in self.Slots do
		local id = ids and ids[i]
		local slot = self.SlotParts[i]
		slot:SetAttribute("Loading", nil)
		slot:SetAttribute("Empty", not id)
		if not id then
			icon.Visible = false
		else
			local art = Sprites.DieArt[id]
			local mapped = art and Sprites.Dice[art]
			if mapped == "" then
				mapped = nil -- not uploaded yet
			end
			local info = Display.Dice[id]
			icon.Visible = true
			icon.Image = mapped or Sprites.Icon.Roll
			icon.ImageColor3 = mapped and WHITE or (info and info.Color or WHITE)
			local k = 0.74 * ((mapped and Sprites.DiceScale[art]) or 1)
			icon.Size = UDim2.fromScale(k, k)
		end
	end
end

return LobbyHud
