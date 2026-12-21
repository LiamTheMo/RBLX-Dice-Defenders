-- Animated title text (Shared/TitleDefs `fx`): a bright band sweeping diagonally (top left to bottom right) across the text,
-- the same Offset sweep and 5 s loop as the Shell ribbon and QtyPopup shine.
-- TitleFx.apply(label, id): idempotent, safe to call every refresh; titles with no fx get their plain colour back.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local TitleFx = {}

local NAME = "TitleFx"
local live: { [UIGradient]: Tween } = setmetatable({}, { __mode = "k" }) :: any

function TitleFx.apply(label: TextLabel, id: any)
	local def = TitleDefs.ById[TitleDefs.clean(id)]
	local old = label:FindFirstChild(NAME) :: UIGradient?
	if not def or not def.fx then
		if old then
			if live[old] then
				live[old]:Cancel()
			end
			old:Destroy()
		end
		if def then
			label.TextColor3 = def.color
		end
		return
	end
	label.TextColor3 = Color3.new(1, 1, 1) -- the gradient multiplies the text colour
	if old and old:GetAttribute("Id") == def.id then
		return
	end
	if old then
		if live[old] then
			live[old]:Cancel()
		end
		old:Destroy()
	end
	local base, bright = def.fx[1], def.fx[2]
	local grad = Instance.new("UIGradient")
	grad.Name = NAME
	grad:SetAttribute("Id", def.id)
	grad.Color = ColorSequence.new({ -- a narrow bright band on the base colour
		ColorSequenceKeypoint.new(0, base),
		ColorSequenceKeypoint.new(0.35, base),
		ColorSequenceKeypoint.new(0.5, bright),
		ColorSequenceKeypoint.new(0.65, base),
		ColorSequenceKeypoint.new(1, base),
	})
	grad.Rotation = 45 -- the band travels from the top left to the bottom right
	grad.Offset = Vector2.new(-1, 0)
	grad.Parent = label
	local tween = TweenService:Create(
		grad,
		TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Offset = Vector2.new(1, 0) }
	) -- 5 s loop like the Shell / QtyPopup shine
	live[grad] = tween
	grad.Destroying:Once(function() -- a rebuilt name tag destroys its gradient: stop the endless tween with it
		tween:Cancel()
	end)
	tween:Play()
end

return TitleFx
