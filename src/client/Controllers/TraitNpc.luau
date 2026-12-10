-- The Trait Master's proximity prompt, drawn in the menus' look (a vivid key cap with a halo, no text) instead of Roblox's default,
-- and its trigger opening the Trait Reroll menu. The server makes the NPC and the prompt (Services/TraitNpcService, name "TraitPrompt").

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Lobby = require(script.Parent.Lobby)
local BagSprites = require(script.Parent.Bag.BagSprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local PROMPT = "TraitPrompt"
local ORANGE = Color3.fromRGB(255, 160, 0)

local TraitNpc = {}

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return "X"
	end
	return UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local label = make("TextLabel", props, parent)
	make(
		"UIStroke",
		{ Color = Color3.fromRGB(9, 14, 24), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round },
		label
	)
	return label
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	local gui = make("BillboardGui", {
		Name = "TraitPromptGui",
		Size = UDim2.fromOffset(120, 120),
		StudsOffset = Vector3.new(0, 1.5, 0),
		AlwaysOnTop = true,
		Adornee = prompt.Parent,
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local halo = make("ImageLabel", { -- soft orange glow round the key, pulsing
		Name = "Halo",
		BackgroundTransparency = 1,
		Image = BagSprites.MenuGlow.Image,
		ImageColor3 = ORANGE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(120, 120),
		ZIndex = 1,
	}, gui)
	local card = make("Frame", { -- the key cap alone: violet-to-pink face, gold rim, gloss
		Name = "Card",
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(72, 72),
		ZIndex = 2,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
	make("UIStroke", { Color = Color3.fromRGB(255, 205, 70), Thickness = 4 }, card)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(190, 110, 255), Color3.fromRGB(255, 70, 150)),
		Rotation = 90,
	}, card)
	local sheen = make("Frame", {
		Name = "Sheen",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.82,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0.45, 0),
		ZIndex = 3,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, sheen)
	text(card, {
		Name = "KeyText",
		Text = keyText(prompt, inputType),
		TextSize = 44,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
	})
	local info = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(card, info, { Size = UDim2.fromOffset(80, 80) }):Play()
	TweenService:Create(halo, info, { ImageTransparency = 0.5 }):Play()
	-- Touch / click: the card itself is the button (Roblox's prompt has no input of its own once custom).
	local hit =
		make("TextButton", { Name = "Hit", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1) }, card)
	hit.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			prompt:InputHoldBegin()
		end
	end)
	hit.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			prompt:InputHoldEnd()
		end
	end)
	return function()
		gui:Destroy()
	end
end

function TraitNpc.Start()
	local hide: { [ProximityPrompt]: () -> () } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Name == PROMPT and hide[prompt] == nil then
			hide[prompt] = show(prompt, inputType)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		local destroy = hide[prompt]
		if destroy then
			hide[prompt] = nil
			destroy()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == PROMPT then
			Lobby.OpenTrait()
		end
	end)
end

return TraitNpc
