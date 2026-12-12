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
		return "Drag a die onto a matching die to merge!", nil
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
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, -- same space as the Hud, so its AbsolutePosition targets line up
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local card = Chrome.panel(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromOffset(420, 64),
		Radius = 14,
		ZIndex = 4,
	})
	local text = Parts.text(card, {
		Size = UDim2.new(1, -24, 1, -8),
		Position = UDim2.fromOffset(12, 4),
		TextSize = 24,
		TextWrapped = true, -- long hints take two lines instead of being cut off
		TextTruncate = Enum.TextTruncate.None,
	})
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
	local cTarget: GuiObject?, cGeo: GuiObject?, cTop: Instance? = nil, nil, nil
	local resolvedName: string?, resolvedAt, hotAt = nil, 0, 0
	local hotArt: { GuiObject } = {}
	local function place()
		local phone = gui.AbsoluteSize.Y < 500 -- small screens: a smaller card and arrow
		local cw, ch = if phone then 230 else 440, if phone then 30 else 56
		card.Size = UDim2.fromOffset(cw, ch)
		text.TextSize = if phone then 12 else 22
		arrow.Size = UDim2.fromOffset(32, 32)
		arrow.TextSize = if phone then 28 else 40
		-- AbsolutePosition is in screen space; Position on our cards is relative to this gui
		local off = -gui.AbsolutePosition
		local now = os.clock()
		-- Hud lookups are cached; re-resolved on State, a name change, a lost instance, or every 0.25 s
		if resolvedName ~= targetName or (cTarget and cTarget.Parent == nil) or now - resolvedAt >= 0.25 then
			resolvedAt, resolvedName = now, targetName
			local hudRoot = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
			cTarget = if hudRoot and targetName then hudRoot:FindFirstChild(targetName, true) else nil
			cGeo = if cTarget then cTarget:FindFirstChild("Face", true) or cTarget else nil
			cTop = if cTarget then cTarget:FindFirstAncestor("Top") else nil
		end
		local target = cTarget
		if target and onScreen(target) then
			local geo = cGeo or target -- the drawn face, not the taller hit box
			local p, s = geo.AbsolutePosition + off, geo.AbsoluteSize
			local bob = math.sin(os.clock() * 6) * 6
			local cx = math.clamp(p.X + s.X / 2, cw / 2 + 8, math.max(cw / 2 + 8, gui.AbsoluteSize.X - cw / 2 - 8))
			arrow.Visible = true
			if p.Y < gui.AbsoluteSize.Y * 0.35 then -- a target at the top (the hearts): the card goes under it, never over it
				-- compact so it doesn't cover the top HUD / lane below the hearts
				cw = if phone then 200 else 280
				card.Size = UDim2.fromOffset(cw, if phone then 28 else 38)
				text.TextSize = if phone then 12 else 16
				cx = math.clamp(p.X + s.X / 2, cw / 2 + 8, math.max(cw / 2 + 8, gui.AbsoluteSize.X - cw / 2 - 8))
				-- clear the whole top HUD (bar + wave track), not just the hearts frame
				local topHud = cTop
				local below = if topHud then topHud.AbsolutePosition.Y + off.Y + topHud.AbsoluteSize.Y else p.Y + s.Y
				-- the arrow hangs above the hearts, pointing down at them: right under the bar it read as pointing at the enemy track
				arrow.Text, arrow.AnchorPoint = "\u{25BC}", Vector2.new(0.5, 1)
				arrow.Position = UDim2.fromOffset(p.X + s.X / 2, math.max(arrow.AbsoluteSize.Y, p.Y) - 2 + bob)
				card.AnchorPoint = Vector2.new(0.5, 0)
				card.Position = UDim2.fromOffset(cx, below + 4)
			else
				arrow.Text, arrow.AnchorPoint = "\u{25BC}", Vector2.new(0.5, 1)
				arrow.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - 4 + bob)
				card.AnchorPoint = Vector2.new(0.5, 1)
				card.Position = UDim2.fromOffset(cx, math.max(80, p.Y - 4 - arrow.AbsoluteSize.Y))
			end
		else
			arrow.Visible = false
			card.AnchorPoint = Vector2.new(0.5, 1)
			local bottom = gui.AbsoluteSize.Y * 0.78
			-- right above the hotbar (dice slots / SUMMON, whichever sits higher)
			if now - hotAt >= 0.25 then -- the Hud scan is cached; only the cheap Y reads below run per frame
				hotAt = now
				table.clear(hotArt)
				local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
				if hud then
					-- the drawn art, not the hit boxes (those are taller than what you see)
					for _, o in hud:GetDescendants() do
						if
							o:IsA("GuiObject")
							and (
								(o.Name == "Face" and o.Parent and o.Parent.Name == "Summon")
								or (o.Name == "Art" and o.Parent and string.sub(o.Parent.Name, 1, 8) == "PowerUp_")
							)
						then
							table.insert(hotArt, o)
						end
					end
				end
			end
			local top = math.huge
			for _, o in hotArt do
				if o.Parent and onScreen(o) then
					top = math.min(top, o.AbsolutePosition.Y + off.Y)
				end
			end
			if top < math.huge then
				bottom = top - 6
			end
			card.Position = UDim2.fromOffset(gui.AbsoluteSize.X / 2, bottom)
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
	NetClient.State:Connect(function()
		refresh()
		resolvedAt, hotAt = 0, 0 -- re-resolve the cached Hud targets on the next place()
	end)
	RunService.RenderStepped:Connect(function()
		refresh() -- the hearts hint is timed
		if gui.Enabled then
			place()
		end
	end)
end

return FirstRunHints
