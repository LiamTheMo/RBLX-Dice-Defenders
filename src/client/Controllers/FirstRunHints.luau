-- First-match onboarding (only the first SUMMON darkens everything but its button; the merge step lights the two dice and drags a finger
-- from one to the other; the later ones only point, with the fight in full view): the ordered steps of OnboardingSteps (summon,
-- merge, again, hearts, speed, cast), and in the first run a reminder to keep summoning. Shown only while the profile's Onboarded flag is false; a skip X ends it, and finishing or skipping
-- the first merge tells the server (FinishOnboarding) so it never shows again, in Solo, Co-op or Duel.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local BoardView = require(script.Parent.BoardView)
local EnemyView = require(script.Parent.EnemyView)
local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local UiKit = require(script.Parent.UiKit)
local Spotlight = require(script.Parent.Spotlight)
local OnboardingSteps = require(script.Parent.OnboardingSteps)
local SharedSprites = require(script.Parent.SharedSprites)

local ENEMY_GAP = 6 -- seconds the cast hint stays up with an empty lane: it blinked between spawns and in the 4 s between waves

local FirstRunHints = {}

local function onScreen(obj: GuiObject?): boolean
	if obj == nil or not obj:IsDescendantOf(game) or obj.AbsoluteSize.X <= 0 then
		return false
	end
	local o: Instance? = obj
	while o and o:IsA("GuiObject") do -- a hidden group hides what is in it (the 2x cell in the speed pill)
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	return true
end

-- The first visible Hud object called `name` (a deck has one Cast star per die: point at one that can be pressed).
local function findVisible(root: Instance, name: string): Instance?
	for _, o in root:GetDescendants() do
		if o.Name == name and o:IsA("GuiObject") and onScreen(o) and o:GetAttribute("CanTap") ~= false then
			return o
		end
	end
	return root:FindFirstChild(name, true)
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
	local sp = Spotlight.new({
		DimParent = dimGui,
		ArrowParent = gui,
		Transparency = 0.3,
		DimZ = 1,
		Block = false,
		Name = "Dim",
	})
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
		TextScaled = true, -- the card is sized for the English line: a longer translation shrinks or wraps inside it
	})
	local textMax = UiKit.make("UITextSizeConstraint", { MinTextSize = 9 }, text)
	local arrow = sp.Arrow
	local hand = UiKit.make("ImageLabel", {
		Name = "Finger",
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
	}, gui)

	local state, nudgeState, idleState = {}, {}, {}
	local step: any = nil
	local nudge = false -- no step, but a pair has waited: only the finger
	local enemyAt = -math.huge -- os.clock() an enemy was last on the lane
	local skip = UiKit.make("ImageButton", {
		Name = "Skip",
		BackgroundTransparency = 1,
		Image = SharedSprites.CloseX.Image,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 66), -- under the top bar
		Size = UDim2.fromOffset(52, 52),
		ZIndex = 6,
	}, gui)
	skip.Activated:Connect(function()
		state.skipped = true
	end)
	local current: string?, targetName: string? = nil, nil
	local cTarget: GuiObject?, cGeo: GuiObject?, cTop: Instance? = nil, nil, nil
	local resolvedName: string?, resolvedAt, hotAt = nil, 0, 0
	local hotArt: { GuiObject } = {}
	-- the finger presses on one die, drags to its match, lifts, over and over
	local function drag(phone: boolean)
		local camera = workspace.CurrentCamera
		local from, to = BoardView.GuidePair()
		if not (camera and from and to) then
			return
		end
		local a, b = camera:WorldToScreenPoint(from), camera:WorldToScreenPoint(to)
		local t = os.clock() % 2.1
		local k = math.clamp(t - 0.6, 0, 1)
		local at = Vector2.new(a.X, a.Y):Lerp(Vector2.new(b.X, b.Y), k * k * (3 - 2 * k)) - gui.AbsolutePosition
		local fade = if t < 0.4 then t / 0.4 else math.clamp((1.9 - t) / 0.3, 0, 1)
		local art = if t >= 0.4 and t < 1.6 then SharedSprites.FingerPress else SharedSprites.Finger
		local width = if phone then 60 else 96
		hand.Image, hand.AnchorPoint = art.Image, art.Tip -- the fingertip sits on the die
		hand.Size = UDim2.fromOffset(width, width * art.Size.Y / art.Size.X)
		hand.Position = UDim2.fromOffset(at.X, at.Y)
		hand.ImageTransparency = 1 - fade
		hand.Visible = fade > 0
	end
	local function place()
		hand.Visible = false
		local phone = gui.AbsoluteSize.Y < 500 -- small screens: a smaller card and arrow
		card.Visible, skip.Visible = not nudge, not nudge and (step == nil or step.Id ~= "Hold") -- a standing match has no way past the star
		if nudge then
			sp:Hide()
			dimGui.Enabled = false
			drag(phone)
			return
		end
		local function fit(size: number, height: number): number -- the card is as wide as its one line of text
			local width = TextService:GetTextSize(text.Text, size, text.Font, Vector2.new(10000, 10000)).X + 40
			textMax.MaxTextSize = size
			card.Size = UDim2.fromOffset(width, height)
			return width
		end
		local cw = fit(if phone then 15 else 22, if phone then 36 else 52)
		arrow.Size = if phone then UDim2.fromOffset(28, 28) else UDim2.fromOffset(40, 40)
		-- AbsolutePosition is in screen space; Position on our cards is relative to this gui
		local off = -gui.AbsolutePosition
		local now = os.clock()
		-- Hud lookups are cached; re-resolved on State, a name change, a lost instance, or every 0.25 s
		if resolvedName ~= targetName or (cTarget and cTarget.Parent == nil) or now - resolvedAt >= 0.25 then
			resolvedAt, resolvedName = now, targetName
			local hudRoot = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
			local from = if hudRoot
					and step
					and step.Id == "Hold" -- that star and no other
				then hudRoot:FindFirstChild("DieTile_" .. tostring(NetClient.Last.Lent), true)
				else hudRoot
			cTarget = if from and targetName then findVisible(from, targetName) else nil
			cGeo = if cTarget then cTarget:FindFirstChild("Face", true) or cTarget else nil
			cTop = if cTarget then cTarget:FindFirstAncestor("Top") else nil
		end
		local target = cTarget
		if target and onScreen(target) then
			local geo = cGeo or target -- the drawn face, not the taller hit box
			local p, s = geo.AbsolutePosition + off, geo.AbsoluteSize
			local top = p.Y < gui.AbsoluteSize.Y * 0.35 -- a target at the top (the hearts): the arrow hangs below it, pointing up
			dimGui.Enabled = step ~= nil and (step.Id == "Summon" or step.Id == "Hold") -- mid-fight the target is only pointed at: nothing is dark or blocked
			sp:Show(geo, {
				Arrow = if top then "up" else "down",
				Gap = if top then 2 else 4,
				Pad = 6,
				Block = dimGui.Enabled, -- the first SUMMON also swallows stray taps
			})
			local cx = math.clamp(p.X + s.X / 2, cw / 2 + 8, math.max(cw / 2 + 8, gui.AbsoluteSize.X - cw / 2 - 8))
			if top then -- the card goes under it, never over it
				-- compact so it doesn't cover the top HUD / lane below the hearts
				cw = fit(if phone then 14 else 17, if phone then 32 else 40)
				-- 72: the skip X in the top right corner
				cx = math.clamp(p.X + s.X / 2, cw / 2 + 8, math.max(cw / 2 + 8, gui.AbsoluteSize.X - cw / 2 - 72))
				-- clear the whole top HUD (bar + wave track), not just the hearts frame
				local topHud = cTop
				local below = if topHud then topHud.AbsolutePosition.Y + off.Y + topHud.AbsoluteSize.Y else p.Y + s.Y
				card.AnchorPoint = Vector2.new(0.5, 0)
				card.Position = UDim2.fromOffset(cx, math.max(below, p.Y + s.Y + 2 + arrow.AbsoluteSize.Y) + 4)
			else
				card.AnchorPoint = Vector2.new(0.5, 1)
				card.Position = UDim2.fromOffset(cx, math.max(80, p.Y - 4 - arrow.AbsoluteSize.Y))
			end
		else
			sp:Hide()
			dimGui.Enabled = false
			card.AnchorPoint = Vector2.new(0.5, 1)
			local middle = gui.AbsoluteSize.X / 2
			-- right above the hotbar (dice slots / SUMMON, whichever sits higher). On a phone those stand left and right: the card then
			-- goes to the bottom edge between them, never over the board's top row and the very dice it talks about.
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
								or (o.Name == "Art" and o.Parent and string.sub(o.Parent.Name, 1, 8) == "DieTile_")
							)
						then
							table.insert(hotArt, o)
						end
					end
				end
			end
			local top = math.huge
			for _, o in hotArt do
				local x = o.AbsolutePosition.X + off.X
				if o.Parent and onScreen(o) and x < middle + cw / 2 and x + o.AbsoluteSize.X > middle - cw / 2 then
					top = math.min(top, o.AbsolutePosition.Y + off.Y)
				end
			end
			card.Position = UDim2.fromOffset(middle, math.min(top, gui.AbsoluteSize.Y) - 6)
			if step and step.Id == "Merge" then
				drag(phone)
			end
		end
	end
	local function refresh()
		local picked, save = OnboardingSteps.Pick(NetClient.Last, state, os.clock())
		if save and not state.sending then
			state.sending = true
			task.spawn(function()
				local ok = NetClient.Request("FinishOnboarding")
				if ok then
					state.sent = true
				else
					task.wait(5)
				end
				state.sending = false
			end)
		end
		if EnemyView.Any() then
			enemyAt = os.clock()
		end
		if picked and picked.Id == "Cast" and os.clock() - enemyAt > ENEMY_GAP then
			picked = nil -- a cast needs a target: the star would refuse the press
		end
		if
			OnboardingSteps.IsIdle(NetClient.Last, idleState, os.clock())
			and not state.skipped
			and (picked == nil or picked.Timed or picked.Id == "Cast")
		then
			picked = OnboardingSteps.Idle -- losing the run matters more than hearts, speed or a cast
		end
		if NetClient.Last and NetClient.Last.CastHold then
			picked = OnboardingSteps.Hold
		end
		step = picked
		local msg, name = if picked then picked.Text else nil, if picked then picked.Target else nil
		if msg ~= current then
			current = msg
			if msg then
				text.Text = msg
			end
		end
		targetName = name
		nudge = OnboardingSteps.Nudge(NetClient.Last, nudgeState, os.clock())
			and picked == nil
			and not BoardView.IsDragging()
		BoardView.SetGuide(nudge or (picked ~= nil and picked.Id == "Merge"), "FirstRun")
		gui.Enabled = msg ~= nil or nudge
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
