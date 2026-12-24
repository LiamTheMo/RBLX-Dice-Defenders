-- Settings menu view, in the shared menu look: a framed two-column list of cards (icon tile, name, description, and a switch, a slider
-- or option buttons) over a footer with the reset button. Visual only: no input handling, no store writes.
-- Design px under the shell's UIScale; phones (UiKit.PHONE_H) get taller cards with bigger controls and no descriptions.
-- View.new(slot) -> :SetTab(tabId) :SetValue(id, value) :OnBuilt(cb(rows)) :Destroy()
-- view.Rows[id] = { Hit?, Fraction?, Options? } for the active tab (same table, refilled on every build) and view.ResetButton are the
-- controller's handles. Instances are rebuilt on tab, slot size and scale changes (one deferred build), so connect input inside an
-- OnBuilt callback.
-- GUI paths: SettingsRoot.Panel.List.Row_<id>.{Tile.Icon,Name,Desc,Switch|Track,Knob,Value|Option_<value>,Hit}, SettingsRoot.Reset.

local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Kit = require(script.Parent.Parent.QuestLog.Kit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RarityCell = require(script.Parent.Parent.RarityCell)
local SettingsLogic = require(script.Parent.SettingsLogic)
local SettingsSprites = require(script.Parent.SettingsSprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make, round = UiKit.make, UiKit.round

local WHITE = Color3.new(1, 1, 1)
local AMBER = Color3.fromRGB(255, 190, 20) -- the menus' progress bar colour
-- Icon tile colour per tab: the lobby HUD's tile colours.
local TONE = {
	AUDIO = Color3.fromRGB(235, 180, 60),
	GAMEPLAY = Color3.fromRGB(225, 85, 95),
	GRAPHICS = Color3.fromRGB(155, 100, 235),
	SOCIAL = Color3.fromRGB(70, 155, 230),
}
-- Switch gradient: the menus' green and grey buttons.
local SWITCH = {
	[true] = ColorSequence.new(Color3.fromRGB(122, 232, 80), Color3.fromRGB(52, 158, 40)),
	[false] = ColorSequence.new(Color3.fromRGB(92, 92, 102), Color3.fromRGB(54, 54, 62)),
}
local FULL = {
	cardH = 108,
	gap = 8,
	pad = 10,
	tile = 84,
	icon = 56,
	name = 25,
	nameCy = 24,
	desc = 17,
	switchW = 92,
	switchH = 42,
	switchText = 20,
	optionH = 32,
	optionText = 19,
	trackH = 18,
	knob = 30,
	controlCy = 82, -- slider and option row centre
	footer = 60,
	resetW = 220,
	resetH = 46,
}
local PHONE = {
	cardH = 150,
	gap = 10,
	pad = 10,
	tile = 112,
	icon = 76,
	name = 34,
	nameCy = 34,
	switchW = 124,
	switchH = 58,
	switchText = 28,
	optionH = 76,
	optionText = 28,
	trackH = 26,
	knob = 48,
	controlCy = 102,
	footer = 108,
	resetW = 300,
	resetH = 98,
}

local View = {}
View.__index = View

local function text(parent, name: string, str: string, o)
	return Parts.text(parent, {
		Name = name,
		Text = str,
		TextSize = o.size,
		TextColor3 = o.color or WHITE,
		AnchorPoint = Vector2.new(o.ax or 0, 0.5),
		Position = UDim2.fromOffset(round(o.x), round(o.y)),
		Size = UDim2.fromOffset(round(o.w), round(o.h or o.size * 1.25)),
		TextXAlignment = o.align or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
		TextWrapped = o.h ~= nil,
	}, o.stroke or 2)
end

local focusRim
local function hitBox(parent, x: number, y: number, w: number, h: number)
	if not focusRim then
		focusRim = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		make("UIStroke", { Color = Kit.Gold, Thickness = 3 }, focusRim)
	end
	return make("TextButton", {
		Name = "Hit",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		SelectionImageObject = focusRim,
		Position = UDim2.fromOffset(round(x), round(y)),
		Size = UDim2.fromOffset(round(w), round(h)),
		ZIndex = parent.ZIndex + 9,
	}, parent)
end

local function circle(parent, name: string, size: number, rim: Color3)
	local f = make("Frame", {
		Name = name,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = parent.ZIndex + 5,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	Chrome.stroke(f, rim, 3)
	return f
end

-- Controls: each returns its handles and its update(value, instant).

local function drawSwitch(M, card, def, right: number)
	local w, h = M.switchW, M.switchH
	local body = make("Frame", {
		Name = "Switch",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(right - w, round((M.cardH - h) / 2)),
		Size = UDim2.fromOffset(w, h),
		ZIndex = card.ZIndex + 1,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, body)
	local fill = make("UIGradient", { Rotation = 90 }, body)
	Chrome.stroke(body, Color3.fromRGB(8, 8, 11), 2)
	local label = text(body, "Label", "", {
		size = M.switchText,
		ax = 0.5,
		x = 0,
		y = h / 2,
		w = w - h,
		align = Enum.TextXAlignment.Center,
	})
	local knob = circle(body, "Knob", h - 10, Color3.fromRGB(8, 8, 11))
	return { Hit = card }, function(value, instant)
		fill.Color = SWITCH[value]
		label.Text = SettingsLogic.format(def.id, value)
		label.Position = UDim2.fromOffset(round(if value then (w - h) / 2 + 5 else (w + h) / 2 - 5), round(h / 2))
		local at = UDim2.fromOffset(if value then w - h / 2 else h / 2, h / 2)
		if instant or SettingsLogic.get("reducedMotion") then
			knob.Position = at
		else
			TweenService:Create(knob, TweenInfo.new(0.12), { Position = at }):Play()
		end
	end
end

local function drawSlider(M, card, def, left: number, right: number)
	local w, r = right - left, M.knob / 2
	local track, fill = Chrome.track(card, {
		Name = "Track",
		Position = UDim2.fromOffset(left, M.controlCy - M.trackH / 2),
		Size = UDim2.fromOffset(w, M.trackH),
		ZIndex = card.ZIndex + 1,
	}, AMBER)
	track.UIStroke.Thickness = 2
	local knob = circle(card, "Knob", M.knob, AMBER)
	local value = text(card, "Value", "", {
		size = M.name,
		ax = 1,
		x = right,
		y = M.nameCy,
		w = 90,
		color = Kit.Gold,
		align = Enum.TextXAlignment.Right,
	})
	local top = M.nameCy + M.name / 2 -- the whole lower part of the card drags
	local hit = hitBox(card, left - 6, top, w + 12, M.cardH - top)
	local scale = make("UIScale", {}, knob)
	UiKit.wire(hit, function(state)
		scale.Scale = if state == "Normal" then 1 else 1.12
	end)
	-- Fraction(screenX) -> 0..1 along the knob's travel, from the track's live real-px rect.
	local function fraction(screenX: number): number
		local inset = r * track.AbsoluteSize.X / w
		local travel = track.AbsoluteSize.X - 2 * inset
		return if travel > 0 then math.clamp((screenX - track.AbsolutePosition.X - inset) / travel, 0, 1) else 0
	end
	return { Hit = hit, Fraction = fraction }, function(v)
		local at = r + math.clamp((v - def.min) / (def.max - def.min), 0, 1) * (w - 2 * r)
		knob.Position = UDim2.fromOffset(left + at, M.controlCy)
		fill.Size = UDim2.fromScale(at / w, 1)
		value.Text = SettingsLogic.format(def.id, v)
	end
end

local function drawOptions(M, card, def, left: number, right: number)
	local n, gap = #def.options, 6
	local w = math.floor((right - left - (n - 1) * gap) / n)
	local buttons = {}
	for i, option in def.options do
		local btn = Parts.button(card, {
			Name = "Option_" .. option,
			Label = option,
			Style = "TabOff",
			TextSize = M.optionText,
			Size = UDim2.fromOffset(w, M.optionH),
		})
		btn.Position = UDim2.fromOffset(left + (i - 1) * (w + gap), M.controlCy - M.optionH / 2)
		buttons[option] = btn
	end
	return { Options = buttons }, function(value)
		for option, btn in buttons do
			Parts.setButton(btn, { Style = if option == value then "TabOn" else "TabOff" })
		end
	end
end

local function drawCard(M, list, def, x: number, y: number, w: number)
	local z = list.ZIndex + 1
	local props = {
		Name = "Row_" .. def.id,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, M.cardH),
		ZIndex = z,
	}
	local card
	if def.kind == "toggle" then -- the whole card presses
		card = Kit.card(list, props, { Radius = 12 })
	else
		props.BackgroundColor3, props.NoGradient, props.Radius, props.Rim = Kit.RowFill, true, 12, 2
		card = Chrome.panel(list, props)
	end
	local inset = (M.cardH - M.tile) / 2
	local tile = make("Frame", {
		Name = "Tile",
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.fromOffset(M.tile, M.tile),
		ZIndex = z + 1,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, tile)
	RarityCell.apply(tile, TONE[def.tab], 14)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = SettingsSprites[def.id],
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(M.icon, M.icon),
		ZIndex = z + 2,
	}, tile)

	local left, right = inset + M.tile + 14, w - 16
	local handles, update
	local textRight = right
	if def.kind == "toggle" then
		textRight = right - M.switchW - 12
		handles, update = drawSwitch(M, card, def, right)
	elseif def.kind == "slider" then
		textRight = right - 80
		handles, update = drawSlider(M, card, def, left, right)
	else
		handles, update = drawOptions(M, card, def, left, right)
	end
	local alone = M.desc == nil and def.kind == "toggle" -- phones: only the name, beside the switch
	local nameW = textRight - left
	local size = Parts.fitSize(def.name, nameW, M.name, 15)
	text(card, "Name", def.name, {
		size = size,
		x = left,
		y = if alone then M.cardH / 2 else M.nameCy,
		w = nameW,
		h = if alone then M.cardH else nil, -- a name too long for one line wraps
	})
	if M.desc then
		local wrap = def.kind == "toggle"
		local descW = if wrap then nameW else right - left
		text(card, "Desc", def.desc, {
			size = if wrap then M.desc else Parts.fitSize(def.desc, descW, M.desc, 13),
			x = left,
			y = if wrap then 68 else 49,
			w = descW,
			h = if wrap then 44 else M.desc * 1.25,
			color = Kit.Soft,
			stroke = 1,
		}).TextYAlignment = if wrap
			then Enum.TextYAlignment.Top
			else Enum.TextYAlignment.Center
	end
	update(SettingsLogic.get(def.id), true)
	if SettingsLogic.locked(def.id) then -- Performance Mode decides this one
		local shade = make("Frame", {
			Name = "Locked",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z + 8,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 12) }, shade)
	end
	return handles, update
end

function View:_build()
	local M, W, H = self._metrics, self._w, self._h
	local root = self._root
	local keepY = if self._resetScroll then 0 else self._list and self._list.CanvasPosition.Y or 0
	self._resetScroll = false
	root:ClearAllChildren()
	table.clear(self.Rows)
	table.clear(self._update)

	local panel = Chrome.panel(root, { Name = "Panel", Size = UDim2.fromOffset(W, H - M.footer), ZIndex = root.ZIndex })
	local inset = 3 -- the list clips inside the rim
	local listH = H - M.footer - 2 * inset
	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Position = UDim2.fromOffset(0, inset),
		Size = UDim2.fromOffset(W, listH),
		ZIndex = panel.ZIndex + 1,
	}, panel)
	self._list = list

	local defs = {}
	for _, def in SettingsLogic.DEFS do
		if def.tab == self._tab then
			table.insert(defs, def)
		end
	end
	local lines = math.ceil(#defs / 2)
	local canvasH = 2 * (M.pad - inset) + lines * M.cardH + (lines - 1) * M.gap
	local bar = if canvasH > listH then 14 else 0 -- the scroll bar gets its own strip
	local cardW = math.floor((W - 2 * M.pad - M.gap - bar) / 2)
	for i, def in defs do
		local x = M.pad + (i - 1) % 2 * (cardW + M.gap)
		local y = M.pad - inset + (i - 1) // 2 * (M.cardH + M.gap)
		self.Rows[def.id], self._update[def.id] = drawCard(M, list, def, x, y, cardW)
	end
	list.CanvasSize = UDim2.fromOffset(0, canvasH)
	list.CanvasPosition = Vector2.new(0, keepY)
	Chrome.scrollBar(list)

	local footCy = H - (M.footer - M.gap) / 2
	text(root, "Saved", "Changes save by themselves.", {
		size = M.desc or 28,
		x = 6,
		y = footCy,
		w = W - M.resetW - 20,
		color = Kit.Soft,
		stroke = 1,
	})
	local reset = Parts.button(root, {
		Name = "Reset",
		Label = "RESET TAB",
		Style = "Red",
		TextSize = M.name,
		Size = UDim2.fromOffset(M.resetW, M.resetH),
	})
	reset.Position = UDim2.fromOffset(W - M.resetW, footCy - M.resetH / 2)
	self.ResetButton = reset
	Chrome.restroke(root, self._k)
	for _, cb in self._onBuilt do
		cb(self.Rows)
	end
end

function View.new(slot)
	local self = setmetatable({}, View)
	self._conns, self._update, self._onBuilt = {}, {}, {}
	self._tab, self._resetScroll = SettingsLogic.TABS[1], true
	self.Rows = {}
	local root = make("Frame", {
		Name = "SettingsRoot",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = slot.ZIndex + 1,
	}, slot)
	self._root = root
	local pending = false
	local scaleSeen = {}
	local function rebuild()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			local w, h = slot.Size.X.Offset, slot.Size.Y.Offset
			if not root.Parent or w <= 0 or h <= 0 then
				return
			end
			local k = 1
			local a = slot
			while a and a.Name ~= "Root" do -- real px per design px: every UIScale above the slot except the open animation's Pop
				for _, ch in a:GetChildren() do
					if ch:IsA("UIScale") and ch.Name ~= "Pop" then
						k *= ch.Scale
						if not scaleSeen[ch] then -- a phone / desktop switch may change only the scale
							scaleSeen[ch] = true
							table.insert(self._conns, ch:GetPropertyChangedSignal("Scale"):Connect(rebuild))
						end
					end
				end
				a = a.Parent
			end
			self._w, self._h, self._k = w, h, k
			self._metrics = if a ~= nil and UiKit.screenSize(a).Y < UiKit.PHONE_H then PHONE else FULL
			self:_build()
		end)
	end
	self._rebuild = rebuild
	table.insert(self._conns, slot:GetPropertyChangedSignal("Size"):Connect(rebuild))
	rebuild()
	return self
end

-- Shows the cards of one tab (a SettingsLogic.TABS id) and returns the list to the top.
function View:SetTab(tabId: string)
	self._tab, self._resetScroll = tabId, true
	self._rebuild()
end

function View:Rebuild()
	self._rebuild()
end

-- Updates one control of the active tab in place; other tabs read the store on build.
function View:SetValue(id: string, value: any)
	local update = self._update[id]
	if update then
		update(value)
	end
end

-- cb(rows) runs after every build, with view.Rows filled: the place to connect input (the instances are replaced on each build).
function View:OnBuilt(cb)
	table.insert(self._onBuilt, cb)
	if next(self.Rows) then
		cb(self.Rows)
	end
end

function View:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	table.clear(self._onBuilt)
	self._root:Destroy()
end

return View
