-- What a die just did, popping up over it: a MERGE shows its name and its result ("MANA BURST!" / "1.2M DAMAGE · 8 HIT"), an ultimate and a
-- proc only the result (smaller). DiceWiring asks AbilityText what to say. One short billboard each; nothing is held. Settings: Ability Texts.

local TweenService = game:GetService("TweenService")
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local RISE = 5 -- studs it climbs
local NAME, LINE, PROC = 44, 25, 21 -- text heights (px)
local MergeCallout = {}

-- One line of text in the billboard: y and height in px.
local function row(gui: Instance, text: string, color: Color3, y: number, height: number, thick: number)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0, y + height / 2)
	label.Size = UDim2.new(1, 0, 0, height)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(14, 16, 30)
	stroke.Thickness = thick
	stroke.Parent = label
	label.Parent = gui
	return label, stroke
end

-- text = the ability's name (nil: only the result), cf = the die's frame, size = its size in studs, still = Reduced Motion (no climb, no pop),
-- line = what it did, proc = a small text without a sound.
function MergeCallout.Show(
	text: string?,
	color: Color3,
	cf: CFrame,
	size: number,
	still: boolean?,
	line: string?,
	proc: boolean?
)
	if text and text ~= "Bond" then
		require(script.Parent.GameFeedbackAudio).Play("MergeCall", "sfxVolume", 0.66)
	end
	if not SettingsLogic.get("abilityTexts") then
		return
	end
	local part = Instance.new("Part")
	part.Name = "MergeCallout"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(cf.Position + Vector3.yAxis * size)
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local cam = workspace.CurrentCamera
	local k = if cam and cam.ViewportSize.Y < 500 then 0.7 else 1 -- phones: smaller, as the tap counters
	local top = if text then math.round(NAME * k) else 0
	local under = if line and line ~= "" then math.round((if proc then PROC else LINE) * k) else 0
	gui.Size = UDim2.fromOffset(math.round(480 * k), top + under)
	gui.Parent = part
	part.Parent = workspace
	local life = if under == 0 then 1.2 elseif proc then 1.3 else 2 -- a result takes longer to read than a name
	local pop = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local fade = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, life - 0.3)
	local function add(words: string, tint: Color3, y: number, height: number, thick: number)
		local label, stroke = row(gui, words, tint, y, height, thick)
		if not still then
			local full = label.Size
			label.Size = UDim2.new(0.4, 0, 0, height * 0.4)
			TweenService:Create(label, pop, { Size = full }):Play()
		end
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	if text then
		add(string.upper(text) .. (if string.match(text, "%p$") then "" else "!"), color, 0, top, 3)
	end
	if under > 0 then
		add(line :: string, if text then Color3.new(1, 1, 1) else color, top, under, 2.5)
	end
	if not still then
		TweenService:Create(part, TweenInfo.new(life), { CFrame = part.CFrame + Vector3.yAxis * RISE }):Play()
	end
	task.delay(life, part.Destroy, part)
end

return MergeCallout
