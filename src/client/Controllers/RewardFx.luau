-- Reward fly-in: icons burst out across the screen, hang a moment, then stream into the HUD icon they belong to (coins and
-- gems into the currency pills, XP into the XP bar, a die or an item floats up and plops into the Bag button).
--   RewardFx.Fly({
--     Groups = { { Kind = "Coin" | "Gem" | "Xp" | "Die" | "Item" | "Pass", Id = string?, Amount = number? (icon count is logarithmic in it), Target = GuiObject?,
--                  Scatter = boolean? (one Die / Item that scatters over the screen like coins instead of floating up) } },
--     Origin = GuiObject?,             -- where the burst starts (default: screen centre)
--     OnCue = ((name: "Burst" | "Collect" | "Plop", kind: string, index: number) -> ())?,  -- sound hook (UiSounds.RewardCue)
--     OnDone = (() -> ())?,
--   })
-- Purely cosmetic: balances are the server's and already updated. A group whose Target is not on screen just fades away.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local BagSprites = require(script.Parent.Bag.BagSprites)
local Parts = require(script.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.QuestLog.QuestLogic)
local RewardFxLogic = require(script.Parent.RewardFxLogic)
local ResultsSprites = require(script.Parent.Results.ResultsSprites)
local ShopSprites = require(script.Parent.Shop.ShopSprites)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)
local TradeRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TradeRules"))

local RewardFx = { Sink = nil } -- Sink: the HUD whose gold / gems / XP numbers scroll as the icons land (Expect / Arrive / Finish)

local SCROLLED = { Coin = true, Gem = true, Crystal = true, RaidToken = true, Lapis = true, Xp = true }

local SIZE = { Coin = 26, Gem = 28, Crystal = 30, RaidToken = 28, Lapis = 28, Xp = 30, Die = 48, Item = 48, Pass = 64 }
local MARGIN = 200 -- icons scatter inside this border from every screen edge

local function shown(obj: GuiObject?): boolean
	if not obj or obj.AbsoluteSize.X <= 0 then
		return false
	end
	local o: Instance? = obj
	while o and not o:IsA("LayerCollector") do
		if o:IsA("GuiObject") and not o.Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("ScreenGui") or o.Enabled)
end

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, goal)
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style, dir), goal)
	t:Play()
	return t
end

-- A short scale bump on the thing that just received the icons.
local function bump(target: GuiObject, big: number)
	local scale = target:FindFirstChild("FxPop")
	if not scale then
		scale = UiKit.make("UIScale", { Name = "FxPop" }, target)
	end
	tween(scale, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = big }).Completed:Once(function()
		tween(scale, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	end)
end

local function makeIcon(kind: string, id: string?, parent: Instance)
	local img = UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 5,
	}, parent)
	if kind == "Coin" then
		img.Image = Sprites.Coin
	elseif kind == "Gem" then
		img.Image = Sprites.Gem
	elseif kind == "Crystal" then
		img.Image = Sprites.TraitCrystal
	elseif kind == "RaidToken" then
		img.Image = Sprites.RaidToken
	elseif kind == "Lapis" then
		img.Image = Sprites.Lapis
	elseif kind == "Xp" then
		img.Image = ResultsSprites.XpStar.Image
	elseif kind == "Die" or TradeRules.Parse(id) then -- a trade card flies as its die
		id = TradeRules.Parse(id) or id
		local art, tint = QuestLogic.dieArt(id or "")
		Parts.image(img, art)
		if tint then
			img.ImageColor3 = tint
		end
	elseif kind == "Pass" then
		Parts.image(img, ShopSprites[tostring(id)] or Sprites.Gem)
	else
		Parts.image(img, BagSprites["Mat" .. tostring(id)] or Sprites.Gem)
	end
	img.Size = UDim2.fromOffset(0, 0)
	return img
end

function RewardFx.Fly(opts)
	task.spawn(function()
		local groups = opts.Groups or {}
		local mirror: GuiObject? = opts.Origin
		for _, g in groups do
			mirror = mirror or g.Target
		end
		local gui = UiKit.make("ScreenGui", {
			Name = "RewardFx",
			ResetOnSpawn = false,
			DisplayOrder = 11,
			IgnoreGuiInset = true,
		}, Players.LocalPlayer:WaitForChild("PlayerGui"))
		local src = if mirror then mirror:FindFirstAncestorOfClass("ScreenGui") else nil
		if src then -- the same coordinate space as the HUD pieces we fly to
			gui.IgnoreGuiInset, gui.ScreenInsets = src.IgnoreGuiInset, src.ScreenInsets
		end
		local layer = UiKit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
		task.wait() -- the layer's AbsolutePosition / AbsoluteSize exist after one frame
		local W, H = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		local function centre(obj: GuiObject): Vector2
			return obj.AbsolutePosition + obj.AbsoluteSize / 2 - layer.AbsolutePosition
		end
		local origin = if opts.Origin and shown(opts.Origin) then centre(opts.Origin) else Vector2.new(W / 2, H / 2)
		local cue = opts.OnCue or function() end
		local rng = Random.new()

		local pending = 0
		local burstPlayed = false
		local sink = RewardFx.Sink
		local kinds = {}
		local function finish()
			pending -= 1
			if pending <= 0 then
				if sink then
					for kind in kinds do
						sink:Finish(kind) -- whatever the icons did not hand out is released
					end
				end
				gui:Destroy()
				if opts.OnDone then
					opts.OnDone()
				end
			end
		end

		for gi, g in groups do
			local single = false -- every die and item scatters over the screen like coins and gems
			local n = if single
				then 1
				elseif g.Kind == "Die" or g.Kind == "Pass" then 1
				elseif g.Kind == "Item" then math.clamp(g.Amount or 1, 1, 5)
				else g.Count or RewardFxLogic.count(g.Amount)
			local target: GuiObject? = if shown(g.Target) then g.Target else nil
			local arrived = 0
			pending += n
			if sink and target and SCROLLED[g.Kind] then
				kinds[g.Kind] = true
				sink:Expect(g.Kind, n) -- the HUD number climbs one share per icon that lands
			end
			for i = 1, n do
				task.delay(
					(gi - 1) * (if g.Kind == "Die" or g.Kind == "Item" then 0.05 else 0.1) + (i - 1) * 0.025,
					function()
						local icon = makeIcon(g.Kind, g.Id, layer)
						local size = SIZE[g.Kind] or 44
						icon.Position = UDim2.fromOffset(origin.X, origin.Y)
						if not burstPlayed then
							burstPlayed = true
							cue("Burst", g.Kind, 0)
						end
						if single then -- float up, bob, then plop into the target
							icon.Position = UDim2.fromOffset(W / 2, H / 2 + 30)
							tween(icon, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
								Size = UDim2.fromOffset(size, size),
								Position = UDim2.fromOffset(W / 2, H / 2 - 20),
							}).Completed:Wait()
							tween(icon, 0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, {
								Position = UDim2.fromOffset(W / 2, H / 2 - 44),
							}).Completed:Wait()
						else -- burst to a random spot on the screen and hang there
							local mx, my = math.min(MARGIN, W * 0.3), math.min(MARGIN, H * 0.3)
							local spot = Vector2.new(rng:NextNumber(mx, W - mx), rng:NextNumber(my, H - my))
							icon.Rotation = rng:NextNumber(-25, 25)
							tween(icon, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
								Size = UDim2.fromOffset(size, size),
								Position = UDim2.fromOffset(spot.X, spot.Y),
								Rotation = 0,
							}).Completed:Wait()
							task.wait(rng:NextNumber(0.04, 0.22))
						end
						if target and target.Parent then
							local to = centre(target)
							tween(icon, if single then 0.5 else 0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
								Position = UDim2.fromOffset(to.X, to.Y),
								Size = UDim2.fromOffset(size * 0.35, size * 0.35),
							}).Completed:Wait()
							arrived += 1
							if sink and SCROLLED[g.Kind] then
								sink:Arrive(g.Kind)
							end
							cue(if g.Kind == "Die" or g.Kind == "Item" then "Plop" else "Collect", g.Kind, arrived)
							if (single or arrived == n) and g.Kind ~= "Xp" then -- the XP bar only fills: no jump of the profile
								bump(target, if single then 1.3 else 1.15)
							end
						else
							tween(icon, 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { ImageTransparency = 1 }).Completed:Wait()
						end
						icon:Destroy()
						finish()
					end
				)
			end
		end
		if pending == 0 then
			gui:Destroy()
			if opts.OnDone then
				opts.OnDone()
			end
		end
	end)
end

return RewardFx
