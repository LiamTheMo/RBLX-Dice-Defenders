-- First-ever run hints (no blackout, nothing is held): SUMMON, the first merge, the hearts. Shown only while the profile has never
-- finished a run (snapshot RunsPlayed == 0); each hint leaves for good once its action is done.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local UiKit = require(script.Parent.UiKit)

local GOLD = Color3.fromRGB(255, 214, 64)
local BROWN = Color3.fromRGB(58, 30, 23)
local SUMMONS_TO_TEACH = 2
local HEARTS_AFTER, HEARTS_FOR = 4, 5 -- seconds into the first wave, then how long the hearts hint stays

local FirstRunHints = {}

local function onScreen(obj: GuiObject?): boolean
	return obj ~= nil and obj:IsDescendantOf(game) and obj.AbsoluteSize.X > 0 and obj.Visible
end

-- (hint text, target name or nil) for the snapshot, or nil for no hint. `state.waveAt` times the hearts hint.
function FirstRunHints.Pick(snap: any, state: any, now: number): (string?, string?)
	if type(snap) ~= "table" or snap.Phase ~= "Playing" or snap.Mode == "Duel" or snap.RunsPlayed ~= 0 then
		state.waveAt = nil
		return nil, nil
	end
	if (snap.Summons or 0) < SUMMONS_TO_TEACH then
		return "Tap SUMMON to add dice to your board!", "Summon"
	elseif (snap.Merges or 0) < 1 then
		return "Drag a die onto a matching die to merge them. Every merge buffs ALL your dice!", nil
	end
	if (snap.Wave or 0) >= 1 and not state.heartsDone then
		state.waveAt = state.waveAt or now
		local age = now - state.waveAt
		if age >= HEARTS_AFTER + HEARTS_FOR then
			state.heartsDone = true
		elseif age >= HEARTS_AFTER then
			return "Don't let enemies through!", "Hearts"
		end
	end
	return nil, nil
end

function FirstRunHints.Start()
	local gui = UiKit.make("ScreenGui", {
		Name = "FirstRunHints",
		ResetOnSpawn = false,
		DisplayOrder = 8,
		IgnoreGuiInset = true,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local card = Chrome.panel(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromOffset(420, 64),
		Radius = 14,
		ZIndex = 4,
	})
	local text =
		Parts.text(card, { Size = UDim2.new(1, -24, 1, -8), Position = UDim2.fromOffset(12, 4), TextSize = 24 })
	local arrow = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "\u{25BC}",
		TextSize = 44,
		TextColor3 = GOLD,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(48, 48),
		Visible = false,
		ZIndex = 5,
	}, gui)
	UiKit.make("UIStroke", { Color = BROWN, Thickness = 2 }, arrow)

	local state = {}
	local current: string?, targetName: string? = nil, nil
	local function place()
		local target = if targetName then Players.LocalPlayer.PlayerGui:FindFirstChild("Hud") else nil
		target = if target and targetName then target:FindFirstChild(targetName, true) else nil
		if target and onScreen(target) then
			local p, s = target.AbsolutePosition, target.AbsoluteSize
			local bob = math.sin(os.clock() * 6) * 6
			arrow.Visible = true
			arrow.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - 4 + bob)
			card.Position = UDim2.fromOffset(
				math.clamp(p.X + s.X / 2, 220, math.max(220, gui.AbsoluteSize.X - 220)),
				math.max(80, p.Y - 60)
			)
		else
			arrow.Visible = false
			card.Position = UDim2.fromScale(0.5, 0.78)
		end
	end
	local function refresh()
		local msg, name = FirstRunHints.Pick(NetClient.Last, state, os.clock())
		if msg ~= current then
			current = msg
			if msg then
				text.Text = msg
			end
		end
		targetName = name
		gui.Enabled = msg ~= nil
	end
	NetClient.State:Connect(refresh)
	RunService.RenderStepped:Connect(function()
		refresh() -- the hearts hint is timed
		if gui.Enabled then
			place()
		end
	end)
end

return FirstRunHints
