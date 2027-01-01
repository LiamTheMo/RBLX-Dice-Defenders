-- Tap-to-cast button of one deck slot (Rules/Moveset tap moves), in the SUMMON button's look. Display only: Hud feeds it
-- HudLogic.castInfo each frame and the server decides every cast. Sizes are design px (the Hud's root UIScale scales them).
--   ready: an orange disc with a star that pops in and sends out a soft pulse; cooling: a dark disc with the seconds left and a gold
--   ring filling up; charging: a dimmed star and a cyan ring. Hidden while the die has no ability to use.
-- Radial ring: two half-circle clips, each a circle outline whose UIGradient step is rotated (right half 0..180, left half 180..360).
local TweenService = game:GetService("TweenService")

local RollSprites = require(script.Parent.Roll.RollSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local CastButton = {}

CastButton.SIZE = 56 -- design px: over the 44 px touch minimum at the Hud's phone scale floor
local THICK = 5
local PULSE_SECONDS = 1.4
local RIM = Color3.fromRGB(255, 226, 150)
local LOOK = { -- disc gradient, ring colour, star tint
	ready = {
		ColorSequence.new(Color3.fromRGB(255, 200, 96), Color3.fromRGB(240, 150, 36)),
		RIM,
		Color3.new(1, 1, 1),
	},
	cooling = {
		ColorSequence.new(Color3.fromRGB(48, 44, 58), Color3.fromRGB(24, 22, 32)),
		Color3.fromRGB(255, 178, 60),
		Color3.fromRGB(120, 116, 130),
	},
	charging = {
		ColorSequence.new(Color3.fromRGB(48, 44, 58), Color3.fromRGB(24, 22, 32)),
		Color3.fromRGB(80, 240, 244),
		Color3.fromRGB(150, 146, 160),
	},
}
local STEP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.501, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local function half(holder: Instance, right: boolean, thick: number)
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
		Size = UDim2.new(2, -2 * thick, 1, -2 * thick),
		Position = UDim2.new(if right then -1 else 0, thick, 0, thick),
		ZIndex = 10, -- above the button (9) in guis with global ZIndex too
	}, clip)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, circle)
	local stroke = make("UIStroke", { Thickness = thick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, circle)
	return make("UIGradient", { Transparency = STEP }, stroke), stroke
end

-- A bare radial ring filling `holder`: the returned function draws `fill` (0..1) of it in `color`.
function CastButton.Ring(holder: Instance, thick: number): (number, Color3) -> ()
	local rightGrad, rightStroke = half(holder, true, thick)
	local leftGrad, leftStroke = half(holder, false, thick)
	return function(fill, color)
		rightGrad.Rotation = math.clamp(fill * 360, 0, 180)
		leftGrad.Rotation = math.clamp(fill * 360, 180, 360)
		rightStroke.Color, leftStroke.Color = color, color
	end
end

-- Creates the button inside `parent` (the caller positions `.Hit`); `onTap` runs on a tap while ready. Returns
-- { Hit, Update(info), Destroy() } where info = HudLogic.castInfo(...).
function CastButton.Create(parent: Instance, onTap: () -> ())
	local hit = make("TextButton", {
		Name = "Cast",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CastButton.SIZE, CastButton.SIZE),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 9,
	}, parent)
	local function circle(name: string, holder: Instance, z: number): Frame
		local frame = make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = z,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
		return frame
	end
	local pulse = circle("Pulse", hit, 8)
	pulse.BackgroundTransparency = 1
	local pulseStroke = make("UIStroke", { Color = RIM, Thickness = 4 }, pulse)
	local disc = circle("Disc", hit, 9)
	local scale = make("UIScale", {}, disc)
	local fill = make("UIGradient", { Rotation = 90 }, disc)
	make("UIStroke", { Color = Color3.fromRGB(14, 12, 20), Thickness = 3 }, disc) -- dark edge: reads on any die behind it
	local star = make("ImageLabel", {
		Name = "Star",
		BackgroundTransparency = 1,
		Image = RollSprites.StarCommon.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(0.66, 0.66),
		ZIndex = 10,
	}, disc)
	local seconds = make("TextLabel", {
		Name = "Seconds",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextSize = 24,
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 11,
	}, disc)
	make("UIStroke", { Color = Color3.fromRGB(14, 12, 20), Thickness = 2 }, seconds)
	local ring =
		make("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, disc)
	local rightGrad, rightStroke = half(ring, true, THICK)
	local leftGrad, leftStroke = half(ring, false, THICK)
	local connection = hit.Activated:Connect(function()
		if hit:GetAttribute("CanTap") == true then
			onTap()
		end
	end)
	UiKit.wire(hit, function(mode)
		local ready = hit:GetAttribute("CanTap") == true
		scale.Scale = if not ready then 1 elseif mode == "Pressed" then 0.9 elseif mode == "Hover" then 1.07 else 1
	end)

	local button = { Hit = hit }
	local last: string? = nil
	function button.Update(info)
		hit.Visible = info.State ~= "none"
		if not hit.Visible then
			last = nil
			return
		end
		rightGrad.Rotation = math.clamp(info.Fill * 360, 0, 180)
		leftGrad.Rotation = math.clamp(info.Fill * 360, 180, 360)
		hit:SetAttribute("CanTap", info.CanTap)
		local calm = SettingsLogic.get("reducedMotion") == true
		if info.State ~= last then -- colours change only when the state does
			last = info.State
			local look = LOOK[info.State]
			fill.Color, rightStroke.Color, leftStroke.Color, star.ImageColor3 = look[1], look[2], look[2], look[3]
			star.Visible = info.State ~= "cooling"
			seconds.Visible = info.State == "cooling"
			if info.CanTap and not calm then
				scale.Scale = 0.6
				TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
		if info.State == "cooling" then
			seconds.Text = tostring(math.ceil(info.Left))
		end
		pulse.Visible = info.CanTap and not calm
		if pulse.Visible then
			local k = os.clock() % PULSE_SECONDS / PULSE_SECONDS
			pulse.Size = UDim2.fromScale(1 + 0.35 * k, 1 + 0.35 * k)
			pulseStroke.Transparency = 0.2 + 0.8 * k
		end
	end
	function button.Destroy()
		connection:Disconnect()
		hit:Destroy()
	end
	return button
end

return CastButton
