-- The reward show of a code or an admin gift: every reward alone on the screen, one after another (PurchaseFlow decides who gets it).
--   RewardReveal.Show(cards, { reduced = bool, stop = () -> boolean, tag = string?, onDone = () -> () })   cards = RewardRevealLogic.Cards
--   RewardReveal.IsActive() -> boolean
-- A card SLAMS in: the icon drops, squashes and shakes the screen on impact (rings, streaks, stars), the words stamp in after it and the
-- number ticks up. A Legendary or better charges up first (a press lands it at once), its rarity stamps in as a second hit, and
-- confetti falls. docs/REWARD_SOUNDS_TODO.md times its sounds to these beats: change both together.
-- A press (or A) goes to the next card at once, and a card nobody presses moves on by itself. `stop` is polled: true
-- ends the show at once (a match started). onDone runs exactly once. Display only: the server has already paid. PurchaseFlow queues
-- the shows, so only one runs at a time.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local FxCore = require(script.Parent.Effects.FxCore)
local Parts = require(script.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.QuestLog.QuestSprites)
local RewardCell = require(script.Parent.RewardCell)
local RewardRevealLogic = require(script.Parent.RewardRevealLogic)
local UiKit = require(script.Parent.UiKit)
local UiSounds = require(script.Parent.UiSounds)

local make = UiKit.make
local ACTION = "RewardReveal"
local CENTRE = Vector2.new(0.5, 0.5)
local WHITE = Color3.fromRGB(250, 248, 245)
local CHARGE = { Legendary = 0.35, Mythic = 0.45, Exclusive = 0.5, Secret = 0.6 } -- seconds the light gathers before the slam
local DROP = 0.09 -- the icon falls this long; the impact is at its end
local COUNT_UP = 0.32 -- seconds the number takes to climb, from the impact
local STAMP = 0.24 -- a grand card's rarity lands this long after the impact
local GRAND_HOLD = 0.8 -- a grand card stays this much longer

local GOLD = Color3.fromRGB(255, 200, 60)

local RewardReveal = {}
local active = false

function RewardReveal.IsActive(): boolean
	return active
end

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal)
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style, dir), goal)
	t:Play()
	return t
end

-- Art (sprite record or id, tint) and colour of a card.
local function look(card): (any, Color3?, Color3)
	local chip =
		{ Kind = if card.Kind == "Crystal" then "TraitCrystal" else card.Kind, Id = card.Id, Rarity = card.Rarity }
	local art, tint = RewardCell.Art(chip)
	local _, colour = RewardCell.Look(chip)
	return art, tint, colour
end

function RewardReveal.Show(cards: { any }, opts)
	active = true
	local reduced = opts.reduced == true
	local gui = make("ScreenGui", {
		Name = "RewardReveal",
		ResetOnSpawn = false,
		DisplayOrder = 70, -- over the menus and the admin panel (60), under the banners (80)
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local back = make("TextButton", {
		Name = "Backdrop",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, gui)
	back:SetAttribute("CustomClickSound", true) -- advancing is voiced by the next card
	tween(back, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 0.15 })
	local H = workspace.CurrentCamera.ViewportSize.Y
	local art = math.clamp(H * 0.36, 130, 380) -- the icon's side in px
	local function px(share: number, least: number): number
		return math.max(least, math.floor(H * share))
	end

	local function words(name: string, size: number, y: number, z: number, parent: Instance, colour: Color3?)
		return Parts.text(parent, {
			Name = name,
			Text = "",
			TextSize = size,
			TextColor3 = colour or WHITE,
			TextTruncate = Enum.TextTruncate.None,
			AnchorPoint = CENTRE,
			Position = UDim2.new(0.5, 0, 0.5, y),
			Size = UDim2.new(1, -24, 0, math.ceil(size * 1.15)),
			ZIndex = z,
		}, 3)
	end
	local hint = words("Hint", px(0.032, 14), H * 0.43, 20, back, Color3.fromRGB(190, 186, 196))
	hint.Text = "Press to continue"

	if opts.tag then -- where it came from ("ADMIN GIFT"): a gold title above every card, with a tapered line on each side
		local size = px(0.075, 26)
		local reach = size * 3.2
		local wide = Parts.measure(opts.tag, size)
		local head = make("Frame", {
			Name = "Tag",
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0.5, -H * 0.41),
			Size = UDim2.fromOffset(wide, size),
			ZIndex = 20,
		}, back)
		make("ImageLabel", {
			Name = "Glow",
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Image = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow,
			ImageColor3 = Color3.fromRGB(255, 170, 40),
			ImageTransparency = 0.55,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(wide * 1.9, size * 3.4),
			ZIndex = 19,
		}, head)
		for _, side in { -1, 1 } do
			local x = side * (wide / 2 + size * 0.45)
			local line = make("Frame", {
				Name = "Line",
				AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5),
				BackgroundColor3 = GOLD,
				BorderSizePixel = 0,
				Position = UDim2.new(0.5, x, 0.5, 0),
				Size = UDim2.fromOffset(reach, math.max(2, size * 0.09)),
				ZIndex = 20,
			}, head)
			make("UIGradient", {
				Rotation = if side < 0 then 180 else 0,
				Transparency = NumberSequence.new(0, 1),
			}, line)
			local gem = make("Frame", {
				Name = "Gem",
				AnchorPoint = CENTRE,
				BackgroundColor3 = GOLD:Lerp(WHITE, 0.4),
				BorderSizePixel = 0,
				Position = UDim2.new(0.5, x, 0.5, 0),
				Rotation = 45,
				Size = UDim2.fromOffset(size * 0.24, size * 0.24),
				ZIndex = 21,
			}, head)
			make("UIStroke", { Color = Color3.fromRGB(9, 14, 24), Thickness = 2 }, gem)
		end
		local label = words("Label", size, 0, 22, head)
		label.Text = opts.tag
		label.Size = UDim2.fromOffset(wide + size, math.ceil(size * 1.15))
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(255, 250, 205), Color3.fromRGB(255, 176, 32)),
		}, label)
		if not reduced then
			local scale = make("UIScale", { Scale = 1.8 }, head)
			tween(scale, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		end
	end

	local conns, at, done = {}, 0, false
	local stage, card, colour, charge, grand = nil, nil, WHITE, 0, false
	local rays, sheen, icon, amountLabel = nil, nil, nil, nil -- set at the slam
	local born, struck = 0, nil -- when the card came up / hit (nil: still charging or falling)
	local landing = false
	local shake, shookAt, ticks = 0, 0, 0
	local confetti = {}
	local hold = RewardRevealLogic.Hold(#cards)
	local iconY = -H * 0.08

	local function finish()
		if done then
			return
		end
		done, active = true, false
		for _, conn in conns do
			conn:Disconnect()
		end
		ContextActionService:UnbindAction(ACTION)
		back.Interactable = false
		if stage then
			UiSounds.StopReveal(stage)
			stage:Destroy()
		end
		for _, child in back:GetChildren() do
			child:Destroy()
		end
		tween(back, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 1 }).Completed:Once(
			function()
				gui:Destroy()
			end
		)
		opts.onDone()
	end

	local function light(name: string, image: string, size: number, alpha: number)
		return make("ImageLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Image = image,
			ImageColor3 = colour,
			ImageTransparency = alpha,
			AnchorPoint = CENTRE,
			Position = UDim2.new(0.5, 0, 0.5, iconY),
			Size = UDim2.fromOffset(size, size),
			ZIndex = 2,
		}, stage)
	end
	local function kick(px_: number)
		shake, shookAt = px_, os.clock()
	end
	-- A light streak on the ray at `angle`, going from one distance (and length) to another.
	local function streak(
		angle: number,
		from: number,
		to: number,
		long: number,
		seconds: number,
		dir: Enum.EasingDirection
	)
		local x, y = math.cos(angle), math.sin(angle)
		local thick = math.max(2, art * 0.018)
		local line = make("Frame", {
			Name = "Streak",
			AnchorPoint = CENTRE,
			BackgroundColor3 = colour:Lerp(WHITE, 0.6),
			BorderSizePixel = 0,
			Position = UDim2.new(0.5, x * from, 0.5, y * from + iconY),
			Rotation = math.deg(angle),
			Size = UDim2.fromOffset(long, thick),
			ZIndex = 4,
		}, stage)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, line)
		tween(line, seconds, Enum.EasingStyle.Quart, dir, {
			Position = UDim2.new(0.5, x * to, 0.5, y * to + iconY),
			Size = UDim2.fromOffset(0, thick),
		})
	end
	local function ring(reach: number, seconds: number, thick: number)
		local f = make("Frame", {
			Name = "Ring",
			AnchorPoint = CENTRE,
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0.5, iconY),
			Size = UDim2.fromOffset(art * 0.5, art * 0.5),
			ZIndex = 3,
		}, stage)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		local line = make("UIStroke", { Color = colour:Lerp(WHITE, 0.45), Thickness = thick }, f)
		tween(f, seconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(reach, reach) })
		tween(line, seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Thickness = 0, Transparency = 1 })
	end
	-- Words slap onto the screen: big, then down to size.
	local function stamp(label: Instance, from: number, seconds: number)
		local scale = label:FindFirstChild("Stamp") or make("UIScale", { Name = "Stamp" }, label)
		scale.Scale = from
		tween(scale, seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	end

	local function impact()
		struck = os.clock()
		UiSounds.Reveal(stage, "Slam", card)
		local below = art / 2 + iconY
		local y = below + H * 0.06
		if card.Text ~= "" then
			amountLabel = words("Amount", px(0.1, 34), y, 8, stage)
			amountLabel.Text = if reduced then card.Text else RewardRevealLogic.Text(card, 1) -- the count-up starts here
			y += H * 0.085
		end
		local name = words("RewardName", px(0.055, 22), y, 8, stage, colour:Lerp(WHITE, 0.35))
		name.Text = card.Name
		if card.Rarity then
			local label = words(
				"Rarity",
				px(if grand then 0.045 else 0.034, 15),
				y + H * 0.052,
				8,
				stage,
				colour:Lerp(WHITE, 0.15)
			)
			label.Text = card.Label or string.upper(card.Rarity)
			if grand and not reduced then
				local mine = stage
				label.Visible = false
				task.delay(STAMP, function()
					if stage == mine and not done then
						label.Visible = true
						stamp(label, 3, 0.16)
						kick(H * 0.012)
						UiSounds.Reveal(stage, "Stamp", card)
					end
				end)
			end
		end
		local glow = light("Glow", FxCore.EMITTER_TEXTURES.FxTex_SoftGlow, art * 2.6, 0.35)
		rays = light("Rays", QuestSprites.RaysBurst.Image, art * (if grand then 3.4 else 2.4), 0.35)
		sheen = light("Sheen", QuestSprites.RaysBurst.Image, art * 1.8, 0.6)
		if reduced then
			amountLabel = nil -- the final amount is already visible, no count-up
			return
		end
		for _, l in { glow, rays, sheen } do -- the light bursts open behind the icon
			local full = l.Size
			l.Size = UDim2.fromOffset(full.X.Offset * 0.3, full.Y.Offset * 0.3)
			tween(l, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = full })
		end
		icon.Size = UDim2.fromOffset(art * 1.28, art * 0.74) -- squashed flat by the landing
		tween(icon, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(art, art) })
		local flash = make("Frame", { -- tinted, never white: this can come many times in a row
			Name = "Flash",
			BackgroundColor3 = colour,
			BackgroundTransparency = if grand then 0.5 else 0.78,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		}, back)
		tween(flash, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 1 }).Completed:Once(
			function()
				flash:Destroy()
			end
		)
		kick(H * (if grand then 0.03 else 0.012))
		ring(art * (if grand then 3.2 else 2), 0.4, art * 0.07)
		if grand then
			ring(art * 4.6, 0.6, art * 0.04)
		end
		local lines = if grand then 26 else 14
		for i = 1, lines do
			local angle = (i + math.random() * 0.7) / lines * 2 * math.pi
			local reach = art * (if grand then 1.5 else 1) * (0.85 + math.random() * 0.5)
			streak(
				angle,
				art * 0.35,
				reach,
				art * (0.25 + math.random() * 0.3),
				0.3 + math.random() * 0.12,
				Enum.EasingDirection.Out
			)
		end
		for _ = 1, if grand then 16 else 8 do
			local angle = math.random() * 2 * math.pi
			local reach = art * (0.7 + math.random() * (if grand then 1 else 0.5))
			local star = light("Spark", FxCore.EMITTER_TEXTURES.FxTex_Star4, art * (0.12 + math.random() * 0.14), 0)
			star.ImageColor3 = colour:Lerp(WHITE, 0.5)
			star.ZIndex = 5
			tween(star, 0.45 + math.random() * 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
				Position = UDim2.new(0.5, math.cos(angle) * reach, 0.5, math.sin(angle) * reach + iconY),
				Rotation = 160,
				ImageTransparency = 1,
			})
		end
		if grand then
			for i = 1, 34 do
				local w = H * (0.008 + math.random() * 0.008)
				local bit = make("Frame", {
					Name = "Confetti",
					AnchorPoint = CENTRE,
					BackgroundColor3 = colour:Lerp(
						if i % 3 == 0 then Color3.fromRGB(252, 213, 26) else WHITE,
						math.random() * 0.7
					),
					BorderSizePixel = 0,
					Size = UDim2.fromOffset(w, w * 1.8),
					ZIndex = 5,
				}, stage)
				local angle = -math.pi * (0.15 + math.random() * 0.7)
				local speed = H * (0.8 + math.random() * 0.9)
				table.insert(confetti, {
					f = bit,
					vx = math.cos(angle) * speed * 1.2,
					vy = math.sin(angle) * speed,
					spin = math.random(-500, 500),
				})
			end
		end
		if amountLabel then
			stamp(amountLabel, 2, 0.18)
		end
		stamp(name, 1.7, 0.2)
	end

	-- The icon appears and falls onto the screen; impact() at the end of the fall.
	local function land(skipCharge: boolean?)
		landing = true
		for _, child in stage:GetChildren() do -- what is left of the charge
			child:Destroy()
		end
		local picture, tint = look(card)
		icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			AnchorPoint = CENTRE,
			Position = UDim2.new(0.5, 0, 0.5, iconY),
			Size = UDim2.fromOffset(art, art),
			ZIndex = 6,
		}, stage)
		Parts.image(icon, picture)
		icon.ScaleType = Enum.ScaleType.Fit
		if tint then
			icon.ImageColor3 = tint
		end
		if reduced or skipCharge then
			impact()
			return
		end
		UiSounds.Reveal(stage, "Whoosh", card)
		local from = if grand then 3.2 else 2.2
		icon.Size = UDim2.fromOffset(art * from, art * from)
		icon.ImageTransparency = 0.6
		tween(icon, DROP, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			Size = UDim2.fromOffset(art, art),
			ImageTransparency = 0,
		})
		local mine = stage
		task.delay(DROP, function()
			if stage == mine and not done then
				impact()
			end
		end)
	end

	local function nextCard()
		if done or (landing and struck == nil) then
			return -- a second tap during the 90 ms drop must not erase the impact
		end
		if stage and not landing then -- a press while the light gathers: land it now
			land(true)
			return
		end
		if stage then -- the last card is flung up and out while the next one comes down
			local old = stage
			UiSounds.StopReveal(old)
			make("UIScale", { Name = "Scale" }, old)
			tween(old.Scale, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = 0.4 })
			tween(old, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromScale(0.5, -0.4) }).Completed:Once(
				function()
					old:Destroy()
				end
			)
		end
		at += 1
		card = cards[at]
		amountLabel, rays, struck, landing, ticks, shake = nil, nil, nil, false, 0, 0
		table.clear(confetti)
		if card == nil then
			stage = nil
			finish()
			return
		end
		born = os.clock()
		_, _, colour = look(card)
		charge = if reduced then 0 else CHARGE[card.Rarity] or 0
		grand = CHARGE[card.Rarity] ~= nil
		stage = make("Frame", {
			Name = "Card",
			BackgroundTransparency = 1,
			AnchorPoint = CENTRE,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
		}, back)
		if charge == 0 then
			land()
			return
		end
		UiSounds.Reveal(stage, "Charge", card)
		local orb = light("Orb", FxCore.EMITTER_TEXTURES.FxTex_SoftGlow, art * 0.2, 0)
		orb.ImageColor3 = colour:Lerp(WHITE, 0.4)
		tween(
			orb,
			charge,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			{ Size = UDim2.fromOffset(art * 1.7, art * 1.7) }
		)
		for i = 1, 28 do
			local angle = math.random() * 2 * math.pi
			streak(
				angle,
				art * (1.3 + math.random() * 0.9),
				art * 0.1,
				art * (0.3 + math.random() * 0.35),
				charge * (0.45 + i / 28 * 0.55),
				Enum.EasingDirection.In
			)
		end
	end

	table.insert(conns, back.Activated:Connect(nextCard))
	ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			nextCard()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.ButtonA)
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if opts.stop() then
				finish()
				return
			end
			local now = os.clock()
			if not landing then
				if now - born >= charge then
					land()
				end
				return
			end
			if struck == nil then
				return
			end
			local age = now - struck
			if amountLabel then
				local share = math.min(1, age / COUNT_UP)
				amountLabel.Text = RewardRevealLogic.Text(card, math.max(1, card.Amount * share))
				if share == 1 then
					if ticks > 0 then
						stamp(amountLabel, 1.35, 0.2)
					end
					UiSounds.Reveal(stage, "Total", card)
					amountLabel.Text, amountLabel = card.Text, nil
				elseif card.Amount >= 10 and age >= (ticks + 1) * 0.055 then
					ticks = math.floor(age / 0.055) -- skip missed ticks after a slow frame
					UiSounds.Reveal(stage, "Tick", card, ticks)
				end
			end
			if not reduced then
				local spin = 100 * (1 - math.exp(-5 * age)) -- whips round at the impact, then drifts
				rays.Rotation, sheen.Rotation = age * 24 + spin, -age * 36 - spin
				icon.Rotation = math.sin(age * 2.4) * 4
				local left = shake * math.exp(-(now - shookAt) * 13)
				stage.Position = UDim2.new(
					0.5,
					if left > 0.5 then math.sin(now * 95) * left else 0,
					0.5,
					if left > 0.5 then math.cos(now * 80) * left else 0
				)
				for _, bit in confetti do
					local drag = math.exp(-1.6 * age)
					local travelled = (1 - drag) / 1.6
					bit.f.Position =
						UDim2.new(0.5, bit.vx * travelled, 0.5, bit.vy * travelled + H * 0.3 * age * age + iconY)
					bit.f.Rotation = bit.spin * age
				end
			end
			if age >= hold + (if grand then GRAND_HOLD else 0) then
				nextCard()
			end
		end)
	)
	nextCard()
end

return RewardReveal
