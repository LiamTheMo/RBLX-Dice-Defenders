-- Rare trait cutscene (Mythic and Secret rerolls). Black screen, a dim silhouette of the trait pops up while a rarity-coloured
-- flash sweeps it from the top left to the bottom right, then the trait pops in as ~30 small copies burst out of the middle
-- and dissipate. Total 3.05 s. TraitCutscene.Play(parent, trait) yields until it is over; never errors.
--
-- Timeline (seconds from the start):
--   0.00-0.15  screen fades to black                       cue Blackout
--   0.15-0.55  pure black, nothing else                    (riser starts)
--   0.55-0.80  silhouette pops in (scale 0.5 -> 1)         cue Pop
--   0.80-1.50  rarity colour sweeps through it, diagonal   cue Sweep
--   1.50-1.80  trait pops in (scale 1.3 -> 1)
--   1.80       flash, 30 small icons scatter from the centre and fade over 0.8 s   cues Reveal, Scatter
--   1.50-2.70  name and rarity fade in, hold
--   2.70-3.05  everything fades out

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local UiKit = require(script.Parent.Parent.UiKit)
local RollMusicDuck = require(script.Parent.Parent.Roll.Cutscene.RollMusicDuck)

local make = UiKit.make
local C = Color3.fromRGB

local FADE_IN, BLACK_UNTIL, POP, SWEEP = 0.15, 0.55, 0.25, 0.7
local BURST, HOLD_UNTIL, FADE_OUT = 0.8, 2.7, 0.35
local SCATTER = 30
local REVEAL_POP = 0.3 -- seconds the trait icon takes to pop in
local Z = 500

-- Sound cues (Assets/SFX/trait/*.ogg, uploaded to the group). 0 = silent.
local CUES = {
	Blackout = 124754266044864,
	Riser = 73951685763502,
	Pop = 126497960519235,
	Sweep = 113414971928875,
	Reveal = 124501558289515,
	Scatter = 122085405882350,
}

local TraitCutscene = {}
TraitCutscene.Rarities = { Mythic = true, Secret = true }
TraitCutscene.Duration = HOLD_UNTIL + FADE_OUT

function TraitCutscene.Applies(trait): boolean
	return trait ~= nil and TraitCutscene.Rarities[trait.Rarity] == true
end

local function cue(name: string)
	local id = CUES[name]
	if id and id ~= 0 then
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. id
		sound.Parent = SoundService
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		sound:Play()
	end
end

local function tween(object, seconds: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?, delay: number?)
	local t = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, delay or 0),
		goal
	)
	t:Play()
	return t
end

local function run(parent, trait)
	local colors = TraitVisual.Colors[trait.Rarity] or TraitVisual.Colors.Mythic
	local bright = colors[2]:Lerp(Color3.new(1, 1, 1), 0.25)
	local reduced = SettingsLogic.get("reducedMotion") == true
	local size = parent.AbsoluteSize
	local px = math.floor((if size.Y > 0 then math.min(size.X, size.Y) else 600) * 0.34)

	local screen = make("Frame", {
		Name = "TraitCutscene",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
		Active = true, -- sinks taps while it plays
	}, parent)
	local stage = make("CanvasGroup", {
		Name = "Stage",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 1,
	}, screen)
	local function icon(z: number, w: number)
		local label = TraitVisual.Create(stage, UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(w, w), z)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		TraitVisual.Set(label, trait.Id)
		return label
	end

	-- 0.00: to black
	cue("Blackout")
	tween(screen, FADE_IN, { BackgroundTransparency = 0 }, Enum.EasingStyle.Linear)
	task.wait(FADE_IN)
	cue("Riser") -- builds through the black hold
	task.wait(BLACK_UNTIL - FADE_IN)

	-- 0.55: the silhouette. The art is a white glyph, so a flat dark gradient makes it a silhouette and the sweep lights it.
	local silhouette = icon(Z + 3, px)
	silhouette.Size = UDim2.fromOffset(px * 0.5, px * 0.5)
	local gradient = silhouette:FindFirstChild("Gradient")
	if gradient then
		gradient:Destroy()
	end
	local dark = C(46, 46, 54)
	gradient = make("UIGradient", {
		Rotation = 45, -- the gradient runs top left -> bottom right
		Offset = Vector2.new(-1, 0),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, dark),
			ColorSequenceKeypoint.new(0.35, dark),
			ColorSequenceKeypoint.new(0.5, bright),
			ColorSequenceKeypoint.new(0.65, dark),
			ColorSequenceKeypoint.new(1, dark),
		}),
	}, silhouette)
	cue("Pop")
	tween(silhouette, POP, { Size = UDim2.fromOffset(px, px) }, Enum.EasingStyle.Back)
	task.wait(POP)

	-- 0.80: the colour sweeps through
	cue("Sweep")
	if reduced then
		gradient.Offset = Vector2.new(0, 0)
	else
		tween(gradient, SWEEP, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear)
	end
	task.wait(SWEEP)

	-- 1.50: the trait pops in; at 1.80 the small copies scatter behind it
	silhouette:Destroy()
	local hero = icon(Z + 4, px)
	hero.Size = UDim2.fromOffset(px * 1.3, px * 1.3)
	tween(hero, REVEAL_POP, { Size = UDim2.fromOffset(px, px) }, Enum.EasingStyle.Back)
	task.wait(REVEAL_POP)
	-- 1.80: the icon is fully in; the flash, the burst and both sounds (they peak in their first 60 ms) land together
	cue("Reveal")
	if not reduced then
		cue("Scatter")
	end
	local flash = make("Frame", {
		BackgroundColor3 = bright,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 6,
	}, stage)
	tween(flash, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Linear)
	if not reduced then
		local rng = Random.new()
		local small = math.floor(px * 0.16)
		for _ = 1, SCATTER do
			local bit = icon(Z + 2, small)
			local g = bit:FindFirstChild("Gradient") -- 30 animated gradients are not worth it: a still one in the rarity colours
			if g then
				g:Destroy()
			end
			make("UIGradient", { Rotation = 45, Color = ColorSequence.new(colors[1], colors[2]) }, bit)
			local angle, reach = rng:NextNumber(0, math.pi * 2), rng:NextNumber(px * 0.9, px * 2.4)
			local seconds = BURST * rng:NextNumber(0.75, 1)
			bit.Rotation = rng:NextNumber(-30, 30)
			tween(bit, seconds, {
				Position = UDim2.new(0.5, math.cos(angle) * reach, 0.45, math.sin(angle) * reach),
				Rotation = bit.Rotation + rng:NextNumber(-180, 180),
			})
			tween(bit, seconds * 0.6, { ImageTransparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, seconds * 0.4)
		end
	end
	local rarityText = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.45, px * 0.58),
		Size = UDim2.fromOffset(px * 2, px * 0.14),
		Font = Enum.Font.FredokaOne,
		Text = string.upper(trait.Rarity),
		TextColor3 = bright,
		TextScaled = true,
		TextTransparency = 1,
		ZIndex = Z + 5,
	}, stage)
	local nameText = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.45, px * 0.58 + px * 0.15),
		Size = UDim2.fromOffset(px * 2, px * 0.22),
		Font = Enum.Font.FredokaOne,
		Text = string.upper(trait.Name),
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextTransparency = 1,
		ZIndex = Z + 5,
	}, stage)
	for _, text in { rarityText, nameText } do
		make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0) }, text)
		tween(text, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.15)
	end
	task.wait(HOLD_UNTIL - (BLACK_UNTIL + POP + SWEEP + REVEAL_POP))

	-- 2.70: out
	tween(stage, FADE_OUT, { GroupTransparency = 1 }, Enum.EasingStyle.Linear)
	tween(screen, FADE_OUT, { BackgroundTransparency = 1 }, Enum.EasingStyle.Linear)
	task.wait(FADE_OUT)
	return screen
end

function TraitCutscene.Play(parent: GuiObject, trait)
	if not TraitCutscene.Applies(trait) then
		return
	end
	local screen
	RollMusicDuck.Duck() -- BGM quiet for the show, like the dice roll cutscene
	local ok, result = pcall(function()
		screen = run(parent, trait)
	end)
	RollMusicDuck.Restore() -- also after an error
	if not ok then
		warn("[TraitCutscene] " .. tostring(result))
	end
	for _, child in parent:GetChildren() do
		if child.Name == "TraitCutscene" then
			child:Destroy() -- also after an error: nothing may keep the screen black
		end
	end
end

return TraitCutscene
