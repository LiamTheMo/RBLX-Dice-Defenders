-- Tap-to-cast button of one deck slot (Rules/Moveset tap moves): a round gold-star button with a radial ring. Display only: Hud feeds it
-- HudLogic.castInfo each frame and the server decides every cast. Sizes are design px (the Hud's root UIScale scales them).
--   ring fills while cooling down (grey-gold) or charging (cyan), is full and glowing when ready, and the star is dim while locked.
-- Radial ring: two half-circle clips, each a circle outline whose UIGradient step is rotated (right half 0..180, left half 180..360).
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local CastButton = {}

CastButton.SIZE = 56 -- design px: over the 44 px touch minimum at the Hud's phone scale floor
local THICK = 5
local INK = Color3.fromRGB(14, 16, 30)
local COLOR = {
	locked = Color3.fromRGB(120, 120, 130),
	cooling = Color3.fromRGB(226, 172, 78),
	charging = Color3.fromRGB(80, 240, 244),
	ready = Color3.fromRGB(255, 226, 150),
}
local STEP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.501, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local function half(holder: Instance, right: boolean)
	local clip = make("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromScale(0.5, 1),
		Position = UDim2.fromScale(if right then 0.5 else 0, 0),
		ZIndex = 10, -- above the button (9) in guis with global ZIndex too
	}, holder)
	local circle = make("Frame", {
		BackgroundTransparency = 1,
		-- inset by the stroke, which is drawn outside the circle: at full size the clip left only its corners
		Size = UDim2.new(2, -2 * THICK, 1, -2 * THICK),
		Position = UDim2.new(if right then -1 else 0, THICK, 0, THICK),
		ZIndex = 10, -- above the button (9) in guis with global ZIndex too
	}, clip)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, circle)
	local stroke = make("UIStroke", { Thickness = THICK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, circle)
	return make("UIGradient", { Transparency = STEP }, stroke), stroke
end

-- Creates the button inside `parent` (the caller positions `.Hit`); `onTap` runs on a tap while ready. Returns
-- { Hit, Update(info), Destroy() } where info = HudLogic.castInfo(...).
function CastButton.Create(parent: Instance, onTap: () -> ())
	local hit = make("TextButton", {
		Name = "Cast",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CastButton.SIZE, CastButton.SIZE),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 9,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hit)
	local star = make("TextLabel", {
		Name = "Star",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.FredokaOne,
		Text = "\u{2605}",
		TextSize = 30,
		TextColor3 = COLOR.ready,
		ZIndex = 10,
	}, hit)
	local ring =
		make("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, hit)
	local rightGrad, rightStroke = half(ring, true)
	local leftGrad, leftStroke = half(ring, false)
	local connection = hit.Activated:Connect(function()
		if hit:GetAttribute("CanTap") == true then
			onTap()
		end
	end)

	local button = { Hit = hit }
	local last: string? = nil
	function button.Update(info)
		hit.Visible = info.State ~= "none"
		if not hit.Visible then
			return
		end
		local fill = info.Fill
		rightGrad.Rotation = math.clamp(fill * 360, 0, 180)
		leftGrad.Rotation = math.clamp(fill * 360, 180, 360)
		hit:SetAttribute("CanTap", info.CanTap)
		if info.State ~= last then -- colours change only when the state does
			last = info.State
			local color = COLOR[info.State]
			rightStroke.Color, leftStroke.Color = color, color
			star.TextColor3 = if info.State == "ready" then COLOR.ready else color
			star.TextTransparency = if info.State == "locked" then 0.5 else 0
			ring.Visible = info.State ~= "locked"
			hit.BackgroundTransparency = if info.State == "ready" then 0 else 0.2
		end
	end
	function button.Destroy()
		connection:Disconnect()
		hit:Destroy()
	end
	return button
end

return CastButton
