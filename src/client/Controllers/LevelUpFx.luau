-- Level-up celebration: a LEVEL UP banner pops in the middle of the screen with the new level, rings and XP stars burst out
-- of it, then it fades. Purely cosmetic (the level is the server's). Called again while it is up it just updates the number
-- and pops again, so a multi-level gain reads as one banner counting up.
--   LevelUpFx.Play(level: number, anchor: GuiObject?)   anchor = the HUD level label, which gets a bump too
--   LevelUpFx.Cue = ((name: string) -> ())?             sound hook, called with "LevelUp"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ResultsSprites = require(script.Parent.Results.ResultsSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)

local LevelUpFx = { Cue = nil }

local FONT = Enum.Font.FredokaOne
local GOLD = Color3.fromRGB(255, 214, 92)
local VIOLET = Color3.fromRGB(190, 120, 255)
local STROKE = Color3.fromRGB(40, 12, 70)
local HOLD = 1.7
local SPARKS = 16

local current -- { gui, number, pop, gen }

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal)
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style, dir), goal)
	t:Play()
	return t
end

local function popScale(scale: UIScale, big: number)
	scale.Scale = 0.6
	tween(scale, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = big }).Completed:Once(function()
		tween(scale, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 1 })
	end)
end

local function burst(layer: Frame, reduced: boolean)
	local rng = Random.new()
	if not reduced then
		for i = 1, 2 do -- two rings spreading out of the banner
			local ring = UiKit.make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(60, 60),
				ZIndex = 1,
			}, layer)
			UiKit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
			local stroke = UiKit.make("UIStroke", { Color = if i == 1 then GOLD else VIOLET, Thickness = 6 }, ring)
			task.delay((i - 1) * 0.12, function()
				tween(ring, 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(520, 520) })
				tween(stroke, 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1, Thickness = 1 }).Completed:Once(
					function()
						ring:Destroy()
					end
				)
			end)
		end
	end
	for _ = 1, if reduced then 6 else SPARKS do
		local star = UiKit.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = ResultsSprites.XpStar.Image,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 0),
			ZIndex = 4,
		}, layer)
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(150, 330)
		local size = rng:NextNumber(22, 40)
		tween(star, 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.new(0.5, math.cos(angle) * dist, 0.5, math.sin(angle) * dist * 0.7),
			Rotation = rng:NextNumber(-180, 180),
		})
		task.delay(0.55, function()
			tween(star, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { ImageTransparency = 1 }).Completed:Once(
				function()
					star:Destroy()
				end
			)
		end)
	end
end

local function bumpAnchor(anchor: GuiObject?)
	if not anchor or not anchor.Parent then
		return
	end
	local scale = anchor:FindFirstChild("LevelPop") or UiKit.make("UIScale", { Name = "LevelPop" }, anchor)
	scale.Scale = 1
	tween(scale, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 1.45 }).Completed:Once(function()
		tween(scale, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	end)
end

local function build()
	local gui = UiKit.make("ScreenGui", {
		Name = "LevelUpFx",
		ResetOnSpawn = false,
		DisplayOrder = 12,
		IgnoreGuiInset = true,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local layer = UiKit.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(0, 0),
	}, gui)
	local banner = UiKit.make("CanvasGroup", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(340, 120),
		BackgroundColor3 = Color3.fromRGB(28, 20, 48),
		BackgroundTransparency = 0.15,
		ZIndex = 2,
	}, layer)
	UiKit.make("UICorner", { CornerRadius = UDim.new(0, 26) }, banner)
	UiKit.make("UIStroke", { Color = GOLD, Thickness = 4 }, banner)
	local pop = UiKit.make("UIScale", { Scale = 0.6 }, banner)
	local title = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "LEVEL UP!",
		TextSize = 44,
		TextColor3 = GOLD,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 56),
		ZIndex = 3,
	}, banner)
	UiKit.make("UIStroke", { Color = STROKE, Thickness = 3 }, title)
	local number = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "",
		TextSize = 34,
		TextColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.new(1, 0, 0, 44),
		ZIndex = 3,
	}, banner)
	UiKit.make("UIStroke", { Color = STROKE, Thickness = 3 }, number)
	return { gui = gui, layer = layer, banner = banner, number = number, pop = pop, gen = 0 }
end

function LevelUpFx.Play(level: number, anchor: GuiObject?)
	local reduced = SettingsLogic.get("reducedMotion") == true
	if current == nil or current.gui.Parent == nil then
		current = build()
	end
	local fx = current
	fx.gen += 1
	local mine = fx.gen
	fx.number.Text = "You reached Lv. " .. tostring(level)
	fx.banner.GroupTransparency, fx.banner.Position = 0, UDim2.fromScale(0.5, 0.5)
	popScale(fx.pop, if reduced then 1 else 1.15)
	burst(fx.layer, reduced)
	bumpAnchor(anchor)
	if LevelUpFx.Cue then
		LevelUpFx.Cue("LevelUp")
	end
	task.delay(HOLD, function()
		if fx.gen ~= mine or fx.gui.Parent == nil then
			return -- another level-up took over the banner
		end
		tween(fx.banner, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			GroupTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.35),
		}).Completed:Once(function()
			if fx.gen == mine then
				fx.gui:Destroy()
				if current == fx then
					current = nil
				end
			end
		end)
	end)
end

return LevelUpFx
