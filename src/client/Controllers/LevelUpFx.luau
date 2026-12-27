-- The level-up show, full screen: the old level's emblem drops in, twelve lights run round it and are sucked in, then it bursts: the new
-- number, golden wings fold open and LEVEL UP! falls letter by letter. A title the level earns and what the next levels unlock stand below.
--   LevelUpFx.Show(from, to, { reduced, locked = Meta.Locked, stop = () -> boolean, onDone = () -> () })     from = the last level celebrated
--   LevelUpFx.Cue = ((beat: "Rise" | "Burst" | "Cell") -> ())?     sound hook (UiSounds)
-- Display only. The queue that plays it is PurchaseFlow's.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Parts = require(script.Parent.Bag.Parts)
local SharedSprites = require(script.Parent.SharedSprites)
local ShowKit = require(script.Parent.ShowKit)
local ShowSprites = require(script.Parent.ShowSprites)
local TitleDefs = require(Shared:WaitForChild("TitleDefs"))
local TitleFx = require(script.Parent.TitleFx)
local UiKit = require(script.Parent.UiKit)
local UnlockDefs = require(Shared:WaitForChild("UnlockDefs"))
local UnlockLooks = require(script.Parent.UnlockLooks)

local make = UiKit.make
local tween = ShowKit.tween
local Style, Dir = Enum.EasingStyle, Enum.EasingDirection
local CENTRE = Vector2.new(0.5, 0.5)

local LevelUpFx = { Cue = nil }

-- The die in the emblem takes the colour of the level's band.
local BANDS = {
	{ 50, Color3.fromRGB(255, 60, 70) },
	{ 40, Color3.fromRGB(255, 90, 200) },
	{ 30, Color3.fromRGB(255, 160, 40) },
	{ 20, Color3.fromRGB(180, 90, 255) },
	{ 10, Color3.fromRGB(60, 150, 255) },
	{ 1, Color3.fromRGB(80, 215, 110) },
}
local function colourOf(level: number): Color3
	for _, band in BANDS do
		if level >= band[1] then
			return band[2]
		end
	end
	return BANDS[#BANDS][2]
end

local function titleSize(kit, id: string): (number, number, number) -- text px, width of the head and of the title
	local size = kit.px(0.048, 14)
	return size, Parts.measure("NEW TITLE", size), Parts.measure(TitleDefs.ById[id].text, size)
end
function LevelUpFx.TitleWidth(kit, id: string): number -- a share of the screen height
	local size, wide, own = titleSize(kit, id)
	return (wide + size * 0.6 + own) / kit.H
end

-- "NEW TITLE" and the title itself, drawn with its own effect.
function LevelUpFx.Title(kit, id: string, y: number, z: number, x: number?)
	local def = TitleDefs.ById[id]
	local size, wide, own = titleSize(kit, id)
	local gap = size * 0.6
	local row = kit.box("Title", x or 0, y, LevelUpFx.TitleWidth(kit, id), size * 1.3 / kit.H, z)
	for i, text in { "NEW TITLE", def.text } do
		local label = Parts.text(row, {
			Name = if i == 1 then "Head" else "Name",
			Text = text,
			TextSize = size,
			TextTruncate = Enum.TextTruncate.None,
			Position = UDim2.fromOffset(if i == 1 then 0 else wide + gap, 0),
			Size = UDim2.new(0, (if i == 1 then wide else own) + 2, 1, 0),
			ZIndex = z + 2,
		}, 2.5)
		if i == 2 then
			TitleFx.apply(label, id)
		end
	end
	kit.stamp(row, 2, 0.2)
end

-- What the next levels bring: the locked thing's picture, its name and how many levels are left.
local CARD_W, CARD_H = 0.66, 0.16 -- shares of the screen height
local function nextCard(kit, level: number, goal, y: number)
	local H = kit.H
	local card = kit.box("Next", 0, y, CARD_W, CARD_H, 10)
	card.BackgroundTransparency, card.BackgroundColor3 = 0.12, Color3.fromRGB(26, 22, 44)
	make("UICorner", { CornerRadius = UDim.new(0, kit.px(0.022)) }, card)
	make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.fromRGB(96, 84, 140),
		Thickness = math.max(2, H * 0.005),
	}, card)
	local side, pad = CARD_H - 0.03, 0.015
	local art = make("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(H * pad, H * pad),
		Size = UDim2.fromOffset(H * side, H * side),
		ZIndex = 11,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, kit.px(0.016)) }, art)
	if goal.Unlock then
		UnlockLooks.Square(art, goal.Unlock)
		art.ImageColor3 = Color3.fromRGB(150, 146, 170)
		local lock = kit.image("Lock", "", 0, 0, side * 0.46, 12, art)
		lock.Position = UDim2.fromScale(0.5, 0.52)
		Parts.image(lock, SharedSprites.Padlock)
	else -- a title: the emblem of its level
		for _, layer in { "MedalFace", "MedalRim" } do
			local l = kit.image(layer, ShowSprites[layer], 0, 0, side, 11, art)
			l.Position = UDim2.fromScale(0.5, 0.5)
			if layer == "MedalFace" then
				l.ImageColor3 = colourOf(goal.Level)
			end
		end
	end
	local x, wide = H * (pad + side + 0.025), H * (CARD_W - pad - side - 0.045)
	local function line(name: string, text: string, size: number, at: number, colour: Color3?)
		return Parts.text(card, {
			Name = name,
			Text = text,
			TextSize = Parts.fitSize(text, wide, size, 9),
			TextColor3 = colour,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.None,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(x, H * at),
			Size = UDim2.fromOffset(wide, size * 1.3),
			ZIndex = 12,
		}, 2.5)
	end
	local def = goal.Unlock and UnlockDefs.ById[goal.Unlock]
	line(
		"Head",
		if def then `UNLOCKS AT LEVEL {goal.Level}` else `NEW TITLE AT LEVEL {goal.Level}`,
		kit.px(0.032, 11),
		0.034,
		Color3.fromRGB(255, 214, 90)
	)
	local name =
		line("Name", if def then def.Name else TitleDefs.ById[goal.Title].text, kit.px(0.056, 17), 0.08, ShowKit.WHITE)
	if not def then
		TitleFx.apply(name, goal.Title)
	end
	local bar = make("Frame", {
		Name = "Bar",
		BackgroundColor3 = Color3.fromRGB(12, 10, 22),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, H * 0.12),
		Size = UDim2.fromOffset(wide, H * 0.018),
		ZIndex = 11,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
	local fill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = ShowKit.GOLD,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(if kit.Reduced then level / goal.Level else (level - 1) / goal.Level, 1),
		ZIndex = 12,
	}, bar)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
	if not kit.Reduced then
		tween(fill, 0.6, Style.Quad, Dir.Out, { Size = UDim2.fromScale(level / goal.Level, 1) })
	end
	kit.stamp(card, 1.5, 0.22)
end

local MEDAL_Y, MEDAL = -0.115, 0.4 -- shares of the screen height
local BURST = 0.95 -- seconds

function LevelUpFx.Show(from: number, to: number, opts)
	local kit = ShowKit.open({
		name = "LevelUpFx",
		reduced = opts.reduced,
		stop = opts.stop,
		auto = 4.5,
		onDone = opts.onDone,
	})
	local reduced = kit.Reduced
	local cue = LevelUpFx.Cue or function() end
	local old, new = colourOf(from), colourOf(to)
	local H = kit.H

	-- The emblem: wings behind, then the die, its gold rim and the number. All children of one box, so it moves as one.
	local medal = kit.box("Medal", 0, MEDAL_Y, MEDAL, MEDAL, 6)
	local medalScale = make("UIScale", { Name = "Stamp" }, medal)
	local wings = {}
	for i = 1, 5 do
		for _, side in { -1, 1 } do
			local long = MEDAL * (1.35 - 0.14 * i)
			local hinge =
				make("Frame", { -- as tall as twice the feather: turning it swings the feather round the emblem's middle
					Name = "Wing",
					AnchorPoint = CENTRE,
					BackgroundTransparency = 1,
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(H * long, H * long * 2.1),
					Visible = false,
					ZIndex = 5,
				}, medal)
			make("ImageLabel", {
				Name = "Blade",
				BackgroundTransparency = 1,
				Image = ShowSprites.Blade,
				Size = UDim2.new(1, 0, 0, H * long),
				ZIndex = 5 - i // 3,
			}, hinge)
			table.insert(wings, { I = hinge, Side = side, To = side * (63 + 17 * (i - 1)), At = (i - 1) * 0.045 })
		end
	end
	local face, number
	for _, layer in { "MedalFace", "MedalRim" } do
		local l = make("ImageLabel", {
			Name = layer,
			BackgroundTransparency = 1,
			Image = ShowSprites[layer],
			Size = UDim2.fromScale(1, 1),
			ZIndex = if layer == "MedalFace" then 6 else 8,
		}, medal)
		face = face or l
	end
	face.ImageColor3 = old
	number = Parts.text(medal, {
		Name = "Number",
		Text = tostring(from),
		TextSize = kit.px(0.17, 40),
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = CENTRE,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.6),
		ZIndex = 9,
	}, math.max(3, H * 0.009))

	-- Twelve lights round it
	local dots = {}
	for i = 1, 12 do
		local a = (i - 1) / 12 * 2 * math.pi - math.pi / 2
		local d = kit.box("Light", math.cos(a) * 0.25, MEDAL_Y + math.sin(a) * 0.25, 0.022, 0.022, 7)
		d.BackgroundTransparency, d.BackgroundColor3 = 0, Color3.fromRGB(58, 50, 84)
		d.Visible = not reduced
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, d)
		dots[i] = d
	end

	local burst = false
	local rays, sheen
	if not reduced then
		medalScale.Scale = 0
		tween(medalScale, 0.26, Style.Back, Dir.Out, { Scale = 0.86 })
		kit.at(0.2, function()
			cue("Rise")
		end)
		for i, d in dots do
			kit.at(0.22 + i * 0.045, function()
				d.BackgroundColor3 = new:Lerp(ShowKit.WHITE, 0.35)
				local s = make("UIScale", { Scale = 2.4 }, d)
				tween(s, 0.16, Style.Quad, Dir.Out, { Scale = 1 })
			end)
		end
		kit.at(BURST - 0.13, function() -- the breath before it
			for _, d in dots do
				tween(d, 0.12, Style.Quad, Dir.In, { Position = kit.pos(0, MEDAL_Y), Size = UDim2.fromOffset(2, 2) })
			end
			kit.streaks(0, MEDAL_Y, 16, 0.05, 0.4, 0.12, new, true)
			tween(medalScale, 0.12, Style.Quad, Dir.In, { Scale = 0.68 })
		end)
	end

	kit.at(if reduced then 0 else BURST, function()
		burst = true
		for _, d in dots do
			d:Destroy()
		end
		cue("Burst")
		face.ImageColor3 = new
		number.Text = tostring(if reduced then to else math.min(to, from + 1))
		medalScale.Scale = 1
		kit.light(0, MEDAL_Y, 1.25, new, 0.3)
		rays = kit.light(0, MEDAL_Y, 1.5, new:Lerp(ShowKit.GOLD, 0.35), 0.35, 2, true)
		sheen = kit.light(0, MEDAL_Y, 0.95, ShowKit.WHITE, 0.55, 2, true)
		if reduced then
			for _, w in wings do
				w.I.Visible, w.I.Rotation = true, w.To
			end
			return
		end
		medalScale.Scale = 1.55
		tween(medalScale, 0.4, Style.Back, Dir.Out, { Scale = 1 })
		for _, l in { rays, sheen } do
			local full = l.Size
			l.Size = UDim2.fromOffset(full.X.Offset * 0.3, full.Y.Offset * 0.3)
			tween(l, 0.4, Style.Back, Dir.Out, { Size = full })
		end
		for _, w in wings do
			w.I.Visible, w.I.Rotation = true, w.Side * 170 -- folded behind, pointing down
			task.delay(w.At, function()
				tween(w.I, 0.42, Style.Back, Dir.Out, { Rotation = w.To })
			end)
		end
		kit.flash(new:Lerp(ShowKit.WHITE, 0.4), 0.35, 0.3)
		kit.kick(0.03)
		kit.ring(0, MEDAL_Y, 1.1, 0.5, 0.03, new)
		kit.ring(0, MEDAL_Y, 1.9, 0.75, 0.018, ShowKit.GOLD)
		kit.streaks(0, MEDAL_Y, 26, 0.16, 0.62, 0.4, new)
		kit.sparks(0, MEDAL_Y, 18, 0.62, new)
		kit.confetti(0, MEDAL_Y, 36, new)
	end)

	-- Several levels at once: the number races up
	local steps = if reduced then 0 else math.min(to - from - 1, 24)
	for i = 1, steps do
		kit.at(BURST + 0.12 + i / steps * 0.6, function()
			number.Text = tostring(from + 1 + math.floor((to - from - 1) * i / steps + 0.5))
			kit.stamp(number, 1.25, 0.12)
		end)
	end

	-- LEVEL UP! falls letter by letter
	local text, size = "LEVEL UP!", kit.px(0.135, 38)
	local total = 0
	for c in string.gmatch(text, ".") do
		total += if c == " " then size * 0.35 else Parts.measure(c, size)
	end
	local x, t = -total / 2, if reduced then 0 else BURST + 0.1
	for c in string.gmatch(text, ".") do
		local w = if c == " " then size * 0.35 else Parts.measure(c, size)
		if c ~= " " then
			local at = x + w / 2
			kit.at(t, function()
				local l = Parts.text(kit.Stage, {
					Name = "Letter",
					Text = c,
					TextSize = size,
					TextTruncate = Enum.TextTruncate.None,
					AnchorPoint = CENTRE,
					Position = UDim2.new(0.5, at, 0.5, -H * 0.4),
					Size = UDim2.fromOffset(w * 1.6, size * 1.2),
					ZIndex = 12,
				}, math.max(3, H * 0.009))
				make("UIGradient", { Rotation = 90, Color = ShowKit.TITLE }, l)
				if not reduced then
					l.Rotation = math.random(-24, 24)
					kit.stamp(l, 2.6, 0.24)
					tween(l, 0.24, Style.Back, Dir.Out, { Rotation = 0 })
				end
			end)
			t += if reduced then 0 else 0.04
		end
		x += w
	end

	t = if reduced then 0 else BURST + math.max(0.6, steps * 0.035)
	local title = nil
	for _, def in TitleDefs.List do
		if def.stat == "Level" and def.goal > from and def.goal <= to then
			title = def.id -- the best one if several
		end
	end
	if title then
		kit.at(t, function()
			LevelUpFx.Title(kit, title, 0.165, 10)
			cue("Cell")
		end)
		t += 0.15
	end
	local goal = UnlockDefs.Next(to, opts.locked)
	if goal then
		kit.at(t, function()
			nextCard(kit, to, goal, if title then 0.305 else 0.27)
			cue("Cell")
		end)
		t += 0.15
	end
	kit.at(t + 0.1, function()
		kit.words("Hint", "Press to continue", 0, 0.455, 0.03, 12, Color3.fromRGB(190, 186, 196))
	end)
	kit.landed(t + 0.1)

	kit.each(function(now)
		if reduced then
			return
		end
		if not burst then -- it trembles harder and harder
			local k = math.clamp((now - 0.3) / (BURST - 0.3), 0, 1) ^ 2
			medal.Rotation = math.sin(now * 70) * 6 * k
			return
		end
		local age = now - BURST
		medal.Rotation = 0
		medal.Position = kit.pos(0, MEDAL_Y + math.sin(age * 1.9) * 0.006)
		local spin = 90 * (1 - math.exp(-5 * age))
		rays.Rotation, sheen.Rotation = age * 18 + spin, -age * 28 - spin
		if age > 0.75 then -- the wings breathe
			for _, w in wings do
				w.I.Rotation = w.To + w.Side * math.sin((age - 0.75) * 2.2 - w.At * 9) * 3
			end
		end
	end)
end

return LevelUpFx
