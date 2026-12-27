-- The unlock show, full screen: the new thing's picture hangs in the dark behind two chains and a padlock. The lock strains, light leaks out,
-- then it breaks to pieces, the chains whip away and the picture comes alive under UNLOCKED!. Several unlocks at once are a row (or two) of
-- smaller cards whose locks break one after another.
--   UnlockFx.Show(ids, { reduced, stop = () -> boolean, onGo = ((menu, tab) -> ())?, onDone = () -> () })     ids = Shared/UnlockDefs ids
--   onGo: a single unlock gets a GO button that leads to it (UnlockLooks Go)
--   UnlockFx.Cue = ((beat: "Chain" | "Lock" | "Strain" | "Crack" | "Break", n: number?) -> ())?     sound hook (UiSounds), n = which strain;
--     of several locks only the last one rings the theme (Break), the others Crack
-- Display only. The queue that plays it is PurchaseFlow's.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local LevelUpFx = require(script.Parent.LevelUpFx)
local Parts = require(script.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.QuestLog.QuestSprites)
local ShowKit = require(script.Parent.ShowKit)
local ShowSprites = require(script.Parent.ShowSprites)
local UiKit = require(script.Parent.UiKit)
local UnlockDefs = require(Shared:WaitForChild("UnlockDefs"))
local UnlockLooks = require(script.Parent.UnlockLooks)

local make = UiKit.make
local tween = ShowKit.tween
local Style, Dir = Enum.EasingStyle, Enum.EasingDirection
local CENTRE = Vector2.new(0.5, 0.5)
local C = Color3.fromRGB

local UnlockFx = { Cue = nil }

local DARK = C(74, 70, 96) -- what the picture is multiplied by while it is locked

-- One locked card at (x, y), w x h (shares of the screen height). Returns { strain(), open(), glow }.
local function card(kit, def, x: number, y: number, w: number, h: number, big: boolean)
	local look, H = UnlockLooks.List[def.Id], kit.H
	local colour = look.Colour
	local glow = kit.light(x, y, math.max(w, h) * 1.9, colour, 1)
	local body = kit.box("Card" .. def.Id, x, y, w, h, 4)
	local face = make("ImageLabel", {
		Name = "Face",
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		Image = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
	}, body)
	local round = UDim.new(0, kit.px(0.022))
	make("UICorner", { CornerRadius = round }, face)
	local rim = make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = C(20, 16, 34),
		Thickness = math.max(3, H * 0.007),
	}, face)
	local lit = {} -- { image, its own colour }
	if look.Banner then
		UnlockLooks.Banner(face, look.Banner, w / h)
		face.BackgroundTransparency = 1
		table.insert(lit, { face, ShowKit.WHITE })
	else
		make("UIGradient", {
			Rotation = 65,
			Color = ColorSequence.new(ShowKit.WHITE, C(70, 60, 110)),
		}, face)
		face.ClipsDescendants = true
		local deco = make("ImageLabel", { -- not turning: a rotated image would leave the card
			Name = "Rays",
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Image = QuestSprites.RaysBurst.Image,
			ImageTransparency = 0.55,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(H * w * 1.5, H * w * 1.5),
			ZIndex = 4,
		}, face)
		table.insert(lit, { deco, colour:Lerp(ShowKit.WHITE, 0.6) })
		local function icon(at: UDim2, size: number, alpha: number, z: number, parent: Instance)
			local i = kit.image("Icon", "", 0, 0, size, z, parent)
			i.Position, i.ImageTransparency = at, alpha
			Parts.image(i, look.Icon)
			i.ScaleType = Enum.ScaleType.Fit
			table.insert(lit, { i, ShowKit.WHITE })
		end
		if big then -- two faint large ones fill the wide card, the real one stands out over its edge
			icon(UDim2.fromScale(0.13, 0.62), h * 1.15, 0.78, 4, face)
			icon(UDim2.fromScale(0.87, 0.38), h * 1.15, 0.78, 4, face)
		end
		icon(UDim2.fromScale(0.5, if big then 0.5 else 0.43), math.min(w, h) * (if big then 1.04 else 0.7), 0, 5, body)
		face.BackgroundColor3 = colour:Lerp(DARK, 0.75)
	end
	for _, l in lit do
		l[1].ImageColor3 = DARK
	end
	local name
	if not big then -- a small card carries its own name, told when its lock breaks
		local px = math.min(kit.px(0.05), Parts.fitSize(def.Name, H * w * 0.9, kit.px(0.05), 10))
		name = Parts.text(body, {
			Name = "Name",
			Visible = false,
			Text = def.Name,
			TextSize = px,
			TextTruncate = Enum.TextTruncate.None,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.97),
			Size = UDim2.new(1, 0, 0, px * 1.3),
			ZIndex = 7,
		}, 2.5)
	end

	-- Two chains, corner to corner, each in two halves so it can part in the middle
	local reach = math.sqrt(w * w + h * h) / 2 + 0.02
	local thick = math.min(h * 0.17, 0.065)
	local halves = {}
	for c = 1, 2 do
		local turn = math.atan2(h, w) * (if c == 1 then 1 else -1)
		for _, side in { -1, 1 } do
			local mx, my = side * math.cos(turn) * reach / 2, side * math.sin(turn) * reach / 2
			local half = make("ImageLabel", {
				Name = "Chain",
				AnchorPoint = CENTRE,
				BackgroundTransparency = 1,
				Image = ShowSprites.Chain,
				ImageTransparency = 1,
				Position = kit.pos(x + mx, y + my),
				Rotation = math.deg(turn),
				ScaleType = Enum.ScaleType.Tile,
				TileSize = UDim2.fromOffset(H * thick * 2, H * thick),
				Size = UDim2.fromOffset(H * reach, H * thick),
				ZIndex = 7 + c,
			}, kit.Stage)
			table.insert(halves, { I = half, X = x + mx, Y = y + my, C = c, DX = mx / reach, DY = my / reach })
		end
	end
	local size = math.min(h * 0.86, w * 0.6, 0.36)
	local lock = kit.box("Lock", x, y, size, size, 11)
	lock.Visible = false
	local leak = make("ImageLabel", { -- the light behind the lock, stronger at every strain
		Name = "Leak",
		AnchorPoint = CENTRE,
		BackgroundTransparency = 1,
		Image = QuestSprites.RaysBurst.Image,
		ImageColor3 = colour:Lerp(ShowKit.WHITE, 0.4),
		ImageTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromScale(1.9, 1.9),
		ZIndex = 10,
	}, lock)
	local shackle
	for _, name in { "LockShackle", "LockBody" } do
		local l = make("ImageLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Image = ShowSprites[name],
			Size = UDim2.fromScale(1, 1),
			ZIndex = if name == "LockBody" then 13 else 12,
		}, lock)
		shackle = shackle or l
	end

	local self = { Lock = lock, Strain = 0, StrainAt = -1, Leak = leak }
	function self.chain(c: number)
		for _, half in halves do
			if half.C == c then
				half.I.ImageTransparency = 0
				kit.stamp(half.I, 1.7, 0.16, Style.Quad)
			end
		end
	end
	function self.land()
		lock.Visible = true
		kit.stamp(lock, 2.4, 0.2)
	end
	function self.strain(now: number)
		self.Strain += 1
		self.StrainAt = now
		leak.ImageTransparency = math.max(0.15, 0.8 - 0.22 * self.Strain)
	end
	function self.open()
		self.Opened = true
		local force = if big then 1 else 0.6
		if kit.Reduced then
			for _, half in halves do
				half.I:Destroy()
			end
			lock:Destroy()
		else
			for _, half in halves do
				kit.fling(
					half.I,
					half.X,
					half.Y,
					half.DX * 3.4 * force,
					(half.DY * 3 - 0.35) * force,
					(if half.DX * half.DY > 0 then 1 else -1) * math.random(90, 200),
					0.9
				)
				tween(half.I, 0.5, Style.Quad, Dir.In, { ImageTransparency = 1 })
			end
			-- the lock: its shackle springs up, its body is six pieces
			local r = ShowSprites.LOCK_BOX
			local k = size / 512
			for i = 1, 6 do
				local col, row = (i - 1) % 3, (i - 1) // 3
				local shard = make("ImageLabel", {
					Name = "Shard",
					AnchorPoint = CENTRE,
					BackgroundTransparency = 1,
					Image = ShowSprites.LockShards,
					ImageRectOffset = Vector2.new(col * r.Width, row * r.Height),
					ImageRectSize = Vector2.new(r.Width, r.Height),
					Size = UDim2.fromOffset(H * r.Width * k, H * r.Height * k),
					ZIndex = 13,
				}, kit.Stage)
				local cx = x + ((r.Min.X + r.Max.X) / 2 - 256) * k
				local cy = y + ((r.Min.Y + r.Max.Y) / 2 - 256) * k
				kit.fling(
					shard,
					cx,
					cy,
					(col - 1 + (math.random() - 0.5) * 0.6) * 0.95 * force,
					(row * 0.5 - 0.85 - math.random() * 0.4) * force,
					math.random(-260, 260),
					1.5
				)
			end
			shackle.Parent, shackle.AnchorPoint = kit.Stage, CENTRE
			shackle.Size = UDim2.fromOffset(H * size, H * size)
			kit.fling(shackle, x, y, (math.random() - 0.5) * 0.4, -1.5 * force, math.random(200, 380), 1.5)
			lock:Destroy()
			kit.flash(colour:Lerp(ShowKit.WHITE, 0.45), if big then 0.6 else 0.8, 0.3)
			kit.kick(if big then 0.032 else 0.014)
			kit.ring(x, y, w * 1.7, 0.5, 0.026 * force, colour)
			kit.streaks(x, y, if big then 26 else 12, w * 0.12, w * 0.85, 0.4, colour)
			kit.sparks(x, y, if big then 16 else 7, w * 0.8, colour)
			if big then
				kit.confetti(x, y, 38, colour)
			end
		end
		if name then
			name.Visible = true
			kit.stamp(name, 1.8, 0.2)
		end
		-- the picture comes alive
		for _, l in lit do
			if kit.Reduced then
				l[1].ImageColor3 = l[2]
			else
				l[1].ImageColor3 = C(255, 255, 255)
				tween(l[1], 0.35, Style.Quad, Dir.Out, { ImageColor3 = l[2] })
			end
		end
		if not look.Banner then
			face.BackgroundColor3 = colour
		end
		rim.Color = ShowKit.GOLD
		glow.ImageTransparency = 0.45
		kit.stamp(body, 1.16, 0.4)
	end
	return self
end

function UnlockFx.Show(ids: { string }, opts)
	local defs = {}
	for _, id in ids do
		if UnlockDefs.ById[id] and UnlockLooks.List[id] then
			table.insert(defs, UnlockDefs.ById[id])
		end
	end
	local n = #defs
	if n == 0 then
		opts.onDone()
		return
	end
	local go = nil -- set by the GO button
	local kit = ShowKit.open({
		name = "UnlockFx",
		reduced = opts.reduced,
		stop = opts.stop,
		auto = 5,
		onDone = function()
			opts.onDone()
			if go and opts.onGo then
				opts.onGo(go[1], go[2])
			end
		end,
	})
	local reduced, wide = kit.Reduced, kit.W / kit.H
	local cue = UnlockFx.Cue or function() end
	local big = n == 1
	local colour = UnlockLooks.List[defs[1].Id].Colour

	-- Where the cards hang
	local cards = {}
	local under = {} -- a few cards: { x, w } of the words below each
	if big then
		local w = math.min(0.96, wide * 0.86)
		cards[1] = card(kit, defs[1], 0, -0.09, w, w / 2.4, true)
	else
		local rows = if n > 4 then 2 else 1
		local cols = math.ceil(n / rows)
		local gap = 0.035
		local h = if rows == 1 then 0.44 else 0.26
		local w = math.min(0.4, (wide * 0.92 + gap) / cols - gap)
		for i, def in defs do
			local row = (i - 1) // cols
			local inRow = math.min(cols, n - row * cols)
			local x = ((i - 1) % cols - (inRow - 1) / 2) * (w + gap)
			local y = -0.06 + (row - (rows - 1) / 2) * (h + gap)
			cards[i] = card(kit, def, x, y, w, h, false)
			if n <= 4 then
				under[i] = { x, w }
			end
		end
	end

	local t = 0
	if not reduced then
		for i, c in cards do
			local late = (i - 1) * 0.03
			kit.at(0.12 + late, function()
				c.chain(1)
				if i == 1 then
					cue("Chain")
				end
			end)
			kit.at(0.24 + late, function()
				c.chain(2)
			end)
			kit.at(0.4 + late, function()
				c.land()
				if i == 1 then
					cue("Lock")
					kit.kick(0.01)
				end
			end)
		end
		local strains = if big then { 0.85, 1.12, 1.34 } else { 0.85, 1.05 }
		for i, at in strains do
			kit.at(at, function()
				cue("Strain", i)
				for _, c in cards do
					c.strain(at)
				end
			end)
		end
		t = strains[#strains] + 0.26
		kit.each(function(now)
			for _, c in cards do
				if not c.Opened and c.Lock.Visible then
					local age = now - c.StrainAt
					local k = math.exp(-age * 7) * (4 + 4 * c.Strain)
					c.Lock.Rotation = if c.StrainAt > 0 then math.sin(age * 62) * k else 0
					c.Leak.Rotation = now * 40
				end
			end
		end)
	end
	local step = if reduced then 0 elseif n > 5 then 0.13 else 0.24
	for i, c in cards do
		kit.at(t + (i - 1) * step, function()
			cue(if i < n then "Crack" else "Break")
			c.open()
		end)
	end
	t += (n - 1) * step

	-- The words
	kit.at(t + (if reduced then 0 else 0.1), function()
		local label = kit.words("Header", "UNLOCKED!", 0, -0.4, 0.12, 14)
		make("UIGradient", { Rotation = 90, Color = ShowKit.TITLE }, label)
		kit.stamp(label, 2.6, 0.24)
	end)
	local rays
	kit.at(t, function()
		rays = kit.light(0, -0.09, 2.1, colour:Lerp(ShowKit.GOLD, 0.3), 0.6, 1, true)
	end)
	kit.each(function(now)
		if rays and not reduced then
			rays.Rotation = now * 14
		end
	end)
	if big then
		kit.at(t + (if reduced then 0 else 0.26), function()
			kit.stamp(kit.words("Name", defs[1].Name, 0, 0.17, 0.085, 14), 2, 0.2)
			local desc = kit.words("Desc", defs[1].Desc, 0, 0.24, 0.036, 14, C(224, 220, 232))
			desc.TextSize = Parts.fitSize(defs[1].Desc, kit.W * 0.94, desc.TextSize, 10)
		end)
	end
	kit.at(t + (if reduced then 0 else 0.26), function()
		for i, at in under do
			local desc = kit.words("Desc", defs[i].Desc, at[1], 0.235, 0.03, 14, C(224, 220, 232))
			desc.TextWrapped, desc.TextYAlignment = true, Enum.TextYAlignment.Top
			desc.Size = UDim2.fromOffset(kit.H * at[2], kit.H * 0.125)
		end
	end)
	local title = nil
	for _, def in defs do
		title = def.Title or title
	end
	t += if reduced then 0 else 0.45
	if title then
		kit.at(t, function()
			LevelUpFx.Title(kit, title, if big then 0.325 else 0.34, 14)
			if LevelUpFx.Cue then
				LevelUpFx.Cue("Cell")
			end
		end)
		t += 0.12
	end
	local target = big and opts.onGo and UnlockLooks.List[defs[1].Id].Go
	kit.at(t, function()
		if target then
			local px = kit.px(0.045, 14)
			local w = math.max(kit.px(0.26), 110)
			local button = make("TextButton", {
				Name = "Go",
				AnchorPoint = CENTRE,
				AutoButtonColor = true,
				BackgroundColor3 = ShowKit.WHITE,
				BorderSizePixel = 0,
				Position = kit.pos(0, 0.435),
				Size = UDim2.fromOffset(w, math.max(kit.px(0.072), 36)),
				Text = "",
				ZIndex = 15,
			}, kit.Stage)
			make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, button)
			make("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = C(12, 40, 16),
				Thickness = math.max(2, kit.H * 0.005),
			}, button)
			make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(C(150, 255, 110), C(38, 176, 60)),
			}, button)
			Parts.text(button, {
				Text = "GO",
				TextSize = px,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 16,
			}, 3)
			button.Activated:Connect(function()
				go = target
				kit.finish()
			end)
			kit.stamp(button, 1.5, 0.2)
			kit.words("Hint", "Press to continue", 0.42, 0.435, 0.028, 14, C(190, 186, 196)).Size =
				UDim2.fromOffset(kit.H * 0.4, kit.px(0.04))
		else
			kit.words("Hint", "Press to continue", 0, 0.455, 0.03, 14, C(190, 186, 196))
		end
	end)
	kit.landed(t)
end

return UnlockFx
