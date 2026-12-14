-- First-ever run hints (everything but the pointed-at button, arrow and card is darkened): SUMMON, the first merge, the hearts. Shown only while the profile has never
-- finished a run (snapshot RunsPlayed == 0); each hint leaves for good once its action is done.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local UiKit = require(script.Parent.UiKit)
local SharedSprites = require(script.Parent.SharedSprites)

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
	local speed = snap.Speed -- after the hearts: point at the speed button until the player has pressed it
	if type(speed) == "table" then
		state.speedDone = state.speedDone or speed.Mine == true
		if state.heartsDone and not state.speedDone then
			return "Tap to play at 2x speed!", "Speed"
		end
	end
	return nil, nil
end

function FirstRunHints.Start()
	local gui = UiKit.make("ScreenGui", {
		Name = "FirstRunHints",
		ResetOnSpawn = false,
		DisplayOrder = 9, -- above the dim (8), which is above the Hud (7)
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, -- same space as the Hud, so its AbsolutePosition targets line up
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- Four bars darken the whole screen except a hole over the pointed-at target (the Hud shows through and stays tappable).
	local dimGui = UiKit.make("ScreenGui", {
		Name = "FirstRunDim",
		ResetOnSpawn = false,
		DisplayOrder = 8,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local bars = {}
	for i = 1, 4 do
		bars[i] = UiKit.make("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 1,
		}, dimGui)
	end
	local function dim(target: GuiObject?, block: boolean)
		dimGui.Enabled = target ~= nil
		if not target then
			return
		end
		local p, s = target.AbsolutePosition - dimGui.AbsolutePosition, target.AbsoluteSize
		local x0, y0 = math.floor(p.X - 6), math.floor(p.Y - 6)
		local x1, y1 = math.ceil(p.X + s.X + 6), math.ceil(p.Y + s.Y + 6)
		local w, M = dimGui.AbsoluteSize.X, 4000
		bars[1].Position, bars[1].Size = UDim2.fromOffset(-M, -M), UDim2.fromOffset(w + 2 * M, y0 + M)
		bars[2].Position, bars[2].Size = UDim2.fromOffset(-M, y1), UDim2.fromOffset(w + 2 * M, M * 2)
		bars[3].Position, bars[3].Size = UDim2.fromOffset(-M, y0), UDim2.fromOffset(x0 + M, y1 - y0)
		bars[4].Position, bars[4].Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(M * 2, y1 - y0)
		for _, b in bars do
			b.Visible, b.Active = true, block -- the short hearts hint only darkens; SUMMON also swallows stray taps
		end
	end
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
	local arrow = UiKit.make("ImageLabel", { -- the menu arrow art points right; Rotation 90 points it down
		BackgroundTransparency = 1,
		Image = SharedSprites.MenuArrowRight.Image,
		ImageColor3 = Color3.fromRGB(255, 40, 40),
		ScaleType = Enum.ScaleType.Fit,
		Rotation = 90,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(48, 48),
		Visible = false,
		ZIndex = 5,
	}, gui)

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
		arrow.Size = if phone then UDim2.fromOffset(28, 28) else UDim2.fromOffset(40, 40)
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
			dim(geo, targetName ~= "Hearts") -- the short timed hearts hint only darkens; the others also swallow stray taps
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
				-- a target at the very top has no room above it (the arrow was clamped onto it): the arrow hangs BELOW it, pointing up
				arrow.Rotation = -90
				arrow.AnchorPoint = Vector2.new(0.5, 0)
				arrow.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y + s.Y + 2 - bob)
				card.AnchorPoint = Vector2.new(0.5, 0)
				card.Position = UDim2.fromOffset(cx, math.max(below, p.Y + s.Y + 2 + arrow.AbsoluteSize.Y) + 4)
			else
				arrow.Rotation = 90
				arrow.AnchorPoint = Vector2.new(0.5, 1)
				arrow.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - 4 + bob)
				card.AnchorPoint = Vector2.new(0.5, 1)
				card.Position = UDim2.fromOffset(cx, math.max(80, p.Y - 4 - arrow.AbsoluteSize.Y))
			end
		else
			arrow.Visible = false
			dim(nil, false)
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
		if not gui.Enabled then
			dimGui.Enabled = false
		end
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
