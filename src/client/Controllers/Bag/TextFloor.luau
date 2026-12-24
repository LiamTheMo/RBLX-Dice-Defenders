-- Phone text floor: menus are one desktop layout under a small UIScale, so a 14 design px label lands at 5-7 real px.
-- TextFloor.size picks the largest TextSize in [base, min(ceil(floorReal / k), 2 x base)] that still fits its box (fits(size) -> bool),
-- so a label grows to the readable floor when there is room and otherwise keeps its design size (never truncates more than before).
-- TextFloor.apply(root, k0, floorReal) walks the TextLabels / TextButtons under root; k0 = real px per design px at root.

local TextService = game:GetService("TextService")

local TextFloor = {}

TextFloor.PHONE_PX = 10 -- real px a label tries to reach on a phone window
TextFloor.MIN_PX = 8 -- a wordy label still under this after growing is hidden (its icon / number carries the meaning)

function TextFloor.size(base: number, k: number, floorReal: number, fits: (number) -> boolean): number
	local hi = math.min(math.ceil(floorReal / math.max(k, 1e-3)), base * 2)
	if hi <= base then
		return base
	end
	if fits(hi) then
		return hi
	end
	local lo = base -- invariant: lo is the best known size (base always stands)
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if fits(mid) then
			lo = mid
		else
			hi = mid
		end
	end
	return lo
end

-- Real px per design px at a label: the UIScales above it up to root (the open animation's "Pop" is transient).
local function scaleAt(label: GuiObject, root: Instance): number
	local k = 1
	local a = label.Parent
	while a and a ~= root do
		local s = a:FindFirstChildOfClass("UIScale")
		if s and s.Name ~= "Pop" then
			k *= s.Scale
		end
		a = a.Parent
	end
	return k
end

-- Visible words with rich-text tags removed.
local function plain(text: string): string
	return (string.gsub(text, "<[^>]*>", ""))
end

-- Text size in design px. FontFace labels report Font = Unknown, which GetTextSize rejects: measure those in the house font.
local function textSize(label, size: number, wrapW: number?): Vector2
	local font = if label.Font == Enum.Font.Unknown then Enum.Font.FredokaOne else label.Font
	local ok, v =
		pcall(TextService.GetTextSize, TextService, plain(label.Text), size, font, Vector2.new(wrapW or 1e5, 1e5))
	return if ok then v else Vector2.new(1e5, 1e5) -- unmeasurable: treated as not fitting
end

-- A size fits when the text stays inside its box, or (single line) spills at most 50% past it while staying inside the parent.
local function fitsBox(label, k: number)
	local par = label.Parent
	local a = if label.TextXAlignment == Enum.TextXAlignment.Left
		then 0
		elseif label.TextXAlignment == Enum.TextXAlignment.Right then 1
		else 0.5
	return function(size: number): boolean
		local box = label.AbsoluteSize / k
		if box.X < 1 then
			return false
		end
		local b = textSize(label, size, if label.TextWrapped then box.X else nil)
		if b.X <= box.X then
			return not label.TextWrapped or b.Y <= box.Y
		end
		if label.TextWrapped or b.X > box.X * 1.5 or not (par and par:IsA("GuiObject")) then
			return false
		end
		local left = (label.AbsolutePosition.X - par.AbsolutePosition.X) / k + (box.X - b.X) * a
		return left >= 0 and left + b.X <= par.AbsoluteSize.X / k
	end
end

-- Decide what a phone does with a label that could not reach MIN_PX or is cut off even at its design size.
-- Only plain words go: numbers and prices stay, "Lv 3" / "Lvl 3" stay, and anything on a button keeps its text.
function TextFloor.hides(text: string, realPx: number, cutOff: boolean, onButton: boolean): boolean
	text = plain(text) -- rich-text tags ("<font ...>") are not words
	if onButton or not string.find(text, "%a%a") or string.find(text, "^%s*Lvl?%.?%s*%d") then
		return false
	end
	return realPx < TextFloor.MIN_PX or cutOff
end

local function onButton(l: Instance): boolean
	local a = l
	while a and a:IsA("GuiObject") do
		if a:IsA("GuiButton") then
			return true
		end
		a = a.Parent
	end
	return false
end

-- One label: grow toward the floor, drop "...", hide plain words that stay unreadable (never one with the FloorKeep attribute).
-- Returns true when it hid the label.
local function visit(root: GuiObject, l, k0: number, floorReal: number): boolean
	local applied, base = l:GetAttribute("FloorApplied"), l:GetAttribute("FloorBase")
	if not base or l.TextSize ~= applied then
		base = l.TextSize -- first visit, or the owner set a new size since
		l:SetAttribute("FloorBase", base)
	end
	local k = k0 * scaleAt(l, root)
	local s = if floorReal > 0 then TextFloor.size(base, k, floorReal, fitsBox(l, k)) else base
	if s ~= l.TextSize then
		l.TextSize = s
	end
	l:SetAttribute("FloorApplied", s)
	-- a label that spills past its box must not end in "..."
	local oldTrunc = l:GetAttribute("FloorTrunc")
	if s > base and l.TextTruncate ~= Enum.TextTruncate.None then
		l:SetAttribute("FloorTrunc", l.TextTruncate.Value)
		l.TextTruncate = Enum.TextTruncate.None
	elseif s == base and oldTrunc then
		l.TextTruncate = Enum.TextTruncate:FromValue(oldTrunc) or l.TextTruncate
		l:SetAttribute("FloorTrunc", nil)
	end
	if floorReal > 0 and l.Visible and not l:GetAttribute("FloorKeep") and not onButton(l) then
		local box = l.AbsoluteSize.X / k
		local cutOff = not l.TextWrapped
			and l:GetAttribute("FloorTrunc") == nil
			and l.TextTruncate ~= Enum.TextTruncate.None
			and box >= 1
			and textSize(l, s).X > box
		if TextFloor.hides(l.Text, s * k, cutOff, false) then
			l.Visible = false
			l:SetAttribute("FloorHidden", true)
			return true
		end
	end
	return false
end

-- A pill / chip whose only visible content was a hidden word goes with it (no empty capsules).
local function hidePill(label)
	local p = label.Parent
	local plate = if label.Name == "Title" and p then p:FindFirstChild("Plate") else nil
	if plate and plate:IsA("GuiObject") and plate.Visible then -- a heading plate (Roll) goes with its hidden title: no empty ornament bar
		plate.Visible = false
		plate:SetAttribute("FloorHidden", true)
	end
	if not (p and p:IsA("GuiObject")) or p:IsA("GuiButton") or not p.Visible or p.Name == "Window" then
		return
	end
	for _, c in p:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			return -- an icon / number / other label still lives here
		end
	end
	p.Visible = false
	p:SetAttribute("FloorHidden", true)
end

-- A reward cell too small for its name is also too narrow for "1-2" and "80%" side by side: the chance takes the name's corner.
local function placeChance(label)
	local name = label.Parent and label.Parent:FindFirstChild("RewardName")
	local low = name ~= nil and not name.Visible
	if low ~= (label.AnchorPoint.Y == 1) then
		local p = label.Position
		label.AnchorPoint = Vector2.new(label.AnchorPoint.X, 1 - label.AnchorPoint.Y)
		label.Position = UDim2.new(p.X.Scale, p.X.Offset, 1 - p.Y.Scale, -p.Y.Offset)
	end
end

function TextFloor.apply(root: GuiObject, k0: number, floorReal: number)
	local all = root:GetDescendants()
	for _, d in all do -- hidden by an earlier pass: re-judge everything from scratch
		if d:IsA("GuiObject") and d:GetAttribute("FloorHidden") then
			d.Visible = true
			d:SetAttribute("FloorHidden", nil)
		end
	end
	local hidden = {}
	for _, l in all do
		if (l:IsA("TextLabel") or l:IsA("TextButton")) and not l.TextScaled and l.Text ~= "" then
			local ok, did = pcall(visit, root, l, k0, floorReal) -- one bad label never aborts the pass
			if ok and did then
				table.insert(hidden, l)
			end
		end
	end
	for _, l in hidden do
		hidePill(l)
	end
	for _, l in all do
		if l.Name == "Chance" and l:IsA("TextLabel") then
			placeChance(l)
		end
	end
end

return TextFloor
