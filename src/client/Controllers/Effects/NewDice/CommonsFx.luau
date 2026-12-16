--!nonstrict
-- Runtime for the Commons C14-XC11 effects that the shared RarityEffects pipeline does not draw itself: emitter extras
-- (heavy hit, Wager roll, ground dust), the Wager number burst, the Anvil x1.6 badge, the Shackle chain ring and its
-- cracked-link mark, the merge cue and the charge flash. Data comes from NewDiceStyles.profiles[id].fx (StylesCommons);
-- the rules are pure and tested in CommonsLogic. Client-only garnish: damage and gameplay never read any of this.
--
-- Hooks (RarityEffects / BoardView): OnFire(profile, shot, k) when the shot leaves, OnImpact(profile, shot, hit, k) when it
-- lands, Merge(typeId, cellPosition, dieSize, reduced) when a board die's pips grow, Clear() with the other status effects.
-- Pooling: billboards are built once per pool (caps below) and reused; chain links / ring borrow the FxLib part pool;
-- emitters come from the FxLib emitter pool through EmitterLayers. One shared Fx.Run loop drives every mark and stops
-- when none is left; every mark ends when its enemy part is gone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmitterLayers = require(script.Parent.Parent.EmitterLayers)
local MatchClock = require(script.Parent.Parent.Parent.MatchClock)
local FxCore = require(script.Parent.Parent.FxCore)
local NewDiceStyles = require(script.Parent.Parent.NewDiceStyles)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Logic = require(script.Parent.CommonsLogic)

local Ease = FxCore.Easing
local TAU = math.pi * 2

local CommonsFx = {}

CommonsFx.CAPS = table.freeze({ badge = 12, digit = 8, icon = 12, root = 6 })
local BADGE_LIFT = 3.2 -- studs above the enemy box centre offset by half its height: clear of the health bar
local DIGIT_LIFT = 1.5
local ICON_LIFT = 2.6

local host = nil -- FxLib in the game; specs may substitute a fake through setHost
function CommonsFx.setHost(h)
	host = h
end
local function fx()
	if host == nil then
		host = require(script.Parent.Parent.FxLib)
	end
	return host
end

-- Pooled billboard anchors ---------------------------------------------------------------------------------------

local function newPool(build, max)
	local list = {}
	local pool = {}
	function pool.take()
		for _, item in list do
			if not item.live then
				item.live = true
				return item
			end
		end
		if #list >= max then
			return nil
		end
		local item = build()
		item.live = true
		table.insert(list, item)
		return item
	end
	function pool.give(item)
		item.live = false
		item.part.Parent = nil
	end
	return pool
end

local function anchor()
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	return part
end

local function billboard(part, size)
	local g = Instance.new("BillboardGui")
	g.Size = size
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = part
	g.Parent = part
	return g
end

local function frame(parent, x, y, w, h)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
end

local function buildBadge()
	local part = anchor()
	local g = billboard(part, UDim2.fromOffset(78, 30))
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BorderSizePixel = 0
	plate.Parent = g
	corner(plate, UDim.new(0, 7))
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = plate
	local glyph = { -- a 2D anvil: face, waist, base
		frame(plate, 6, 7, 22, 5),
		frame(plate, 11, 12, 12, 5),
		frame(plate, 8, 17, 18, 5),
	}
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(32, 0)
	label.Size = UDim2.new(1, -36, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = plate
	return { part = part, plate = plate, stroke = stroke, glyph = glyph, label = label }
end

local function buildDigit()
	local part = anchor()
	local g = billboard(part, UDim2.fromScale(2, 2))
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { part = part, gui = g, label = label, stroke = stroke, scale = scale }
end

local function buildIcon() -- a cracked chain link: two links and a diagonal crack
	local part = anchor()
	local g = billboard(part, UDim2.fromOffset(30, 30))
	local links = {}
	for i = 1, 2 do
		local link = frame(g, if i == 1 then 2 else 12, 10, 16, 10)
		link.BackgroundTransparency = 1
		link.Rotation = if i == 1 then -30 else 30
		corner(link, UDim.new(1, 0))
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Parent = link
		links[i] = stroke
	end
	local crack = frame(g, 14, 5, 3, 20)
	crack.Rotation = 35
	return { part = part, links = links, crack = crack }
end

local badgePool = newPool(buildBadge, CommonsFx.CAPS.badge)
local digitPool = newPool(buildDigit, CommonsFx.CAPS.digit)
local iconPool = newPool(buildIcon, CommonsFx.CAPS.icon)

-- Live marks ---------------------------------------------------------------------------------------------------------

local badges = {} -- enemy part -> pooled badge
local digits = {} -- list of { item, target, age, still }
local roots = {} -- enemy part -> { cfg, chain, ring, links, start, ending, icon, ... }
local iconOrder = {} -- enemy parts holding an icon, oldest first (evicted when the pool is full)
local loop = nil

local function dropBadge(target)
	local item = badges[target]
	if item then
		badgePool.give(item)
		badges[target] = nil
	end
end

local function dropDigit(i)
	digitPool.give(digits[i].item)
	table.remove(digits, i)
end

local function dropIcon(e)
	if e.icon then
		iconPool.give(e.icon)
		e.icon = nil
		local at = table.find(iconOrder, e.target)
		if at then
			table.remove(iconOrder, at)
		end
	end
end

local function releaseChain(e)
	if e.chain then
		fx().Release(e.ring)
		for _, part in e.links do
			fx().Release(part)
		end
		e.ring, e.links, e.chain = nil, {}, false
	end
end

local function dropRoot(target)
	local e = roots[target]
	if e then
		releaseChain(e)
		dropIcon(e)
		roots[target] = nil
	end
end

local function releaseAll()
	for target in badges do
		dropBadge(target)
	end
	for i = #digits, 1, -1 do
		dropDigit(i)
	end
	for target in roots do
		dropRoot(target)
	end
end

local function meshSize(key)
	return fx().Meshes[key].Size
end

local function stepRoot(target, e, now)
	local cfg = e.cfg
	local pos = target.Position
	if e.chain then
		if now >= e.ending then
			releaseChain(e)
		else
			local wrap, arc, snap = Logic.rootState(now, e.start, e.ending)
			if e.reduced then
				wrap = 1
			end
			local r = math.max(cfg.radius, target.Size.X * 0.55)
			local wrapR = r * (1 + 0.6 * (1 - Ease.quadOut(wrap)))
			local base = Vector3.new(pos.X, e.groundY + 0.1, pos.Z)
			if snap > 0 and not e.snapped then
				e.snapped = true
				EmitterLayers.Play(cfg.shatter, CFrame.new(base + Vector3.new(0, 0.3, 0)), e.reduced, 1)
			end
			local ring = e.ring
			ring.CFrame = CFrame.new(base)
			ring.Size = meshSize(cfg.ringMesh) * (r * 2.3)
			if e.low then -- Low tier: one static ring that fades as the timer runs out
				ring.Transparency = 1 - (0.25 + 0.4 * arc)
			else
				ring.Transparency = 1 - (1 - cfg.ringTransparency) * wrap * (1 - snap)
				local visible = if snap > 0 then cfg.links else Logic.visibleLinks(arc, cfg.links)
				local spin = if e.reduced then 0 else now * 0.6
				for i = 1, cfg.links do
					local part = e.links[i]
					local a = (i / cfg.links) * TAU + spin
					local p = base + Vector3.new(math.cos(a) * wrapR, 0.15, math.sin(a) * wrapR)
					local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
					part.CFrame = CFrame.lookAt(p, p + tangent) * CFrame.Angles(-math.pi / 2, 0, 0)
					part.Size = cfg.linkSize * (1 + 0.8 * snap)
					part.Transparency = if i > visible then 1 else 1 - wrap * (1 - snap)
				end
			end
		end
	end
	if not e.chain and not e.icon and now >= e.ending then
		if #iconOrder >= CommonsFx.CAPS.icon then
			dropIcon(roots[iconOrder[1]]) -- oldest mark makes room
		end
		local item = iconPool.take()
		if item then
			e.icon = item
			table.insert(iconOrder, target)
			for _, stroke in item.links do
				stroke.Color = cfg.icon.link
			end
			item.crack.BackgroundColor3 = cfg.icon.crack
			item.part.Parent = e.parent
		end
	end
	if e.icon then
		e.icon.part.Position = pos + Vector3.new(0, target.Size.Y / 2 + ICON_LIFT, 0)
	end
end

local function step(dt)
	local now = MatchClock.Now()
	for target, item in badges do
		if target.Parent == nil then
			dropBadge(target)
		else
			item.part.Position = target.Position + Vector3.new(0, target.Size.Y / 2 + BADGE_LIFT, 0)
		end
	end
	for i = #digits, 1, -1 do
		local d = digits[i]
		d.age += dt
		if d.age >= Logic.DIGIT.life then
			dropDigit(i)
		else
			local fade = Logic.digitFade(d.age)
			d.item.scale.Scale = math.max(Logic.digitScale(d.age, d.still), 0.01)
			d.item.label.TextTransparency = fade
			d.item.stroke.Transparency = fade
			if d.target.Parent then
				d.at = d.target.Position + Vector3.new(0, d.target.Size.Y / 2 + DIGIT_LIFT, 0)
			end
			d.item.part.Position = d.at
		end
	end
	for target, e in roots do
		if target.Parent == nil then
			dropRoot(target)
		else
			stepRoot(target, e, now)
		end
	end
	return next(badges) == nil and #digits == 0 and next(roots) == nil
end

local function ensureLoop(): boolean
	if loop ~= nil and not loop.isDone() then
		return true
	end
	loop = fx().Run(step, function()
		loop = nil
		releaseAll()
	end)
	return loop ~= nil
end

-- Marks --------------------------------------------------------------------------------------------------------------

local function showBadge(shot, cfg)
	local target = shot.target
	if not target or not target.Parent or badges[target] or not ensureLoop() then
		return
	end
	local item = badgePool.take()
	if item == nil then
		return
	end
	item.plate.BackgroundColor3 = cfg.plate
	item.stroke.Color = cfg.stroke
	item.label.Text = cfg.text
	item.label.TextColor3 = cfg.ink
	for _, bar in item.glyph do
		bar.BackgroundColor3 = cfg.ink
	end
	item.part.Position = target.Position + Vector3.new(0, target.Size.Y / 2 + BADGE_LIFT, 0)
	item.part.Parent = shot.parent
	badges[target] = item
end

local function showDigit(shot, bucket, cfg)
	local target = shot.target
	if not target or not target.Parent or not ensureLoop() then
		return
	end
	local item = digitPool.take()
	if item == nil then
		return
	end
	local studs = Logic.digitStuds(bucket)
	item.part.Parent = shot.parent
	item.label.Text = tostring(bucket)
	item.label.TextColor3 = cfg.fill
	item.stroke.Color = cfg.stroke
	item.label.TextTransparency, item.stroke.Transparency = 0, 0
	item.gui.Size = UDim2.fromScale(studs, studs)
	local still = shot.reducedMotion or fx().Tier(shot.reducedMotion) == "Low"
	local at = target.Position + Vector3.new(0, target.Size.Y / 2 + DIGIT_LIFT, 0)
	item.part.Position = at
	table.insert(digits, { item = item, target = target, age = 0, still = still, at = at })
end

local function startRoot(shot, cfg, ending)
	local target = shot.target
	local now = MatchClock.Now()
	if not target or not target.Parent or roots[target] or ending <= now then
		return -- once per enemy ever (the server enforces it too); a stale record draws nothing
	end
	local count = 0
	for _ in roots do
		count += 1
	end
	if count >= CommonsFx.CAPS.root or not ensureLoop() then
		return
	end
	local low = fx().Tier(shot.reducedMotion) == "Low"
	local e = {
		cfg = cfg,
		target = target,
		parent = shot.parent,
		groundY = shot.ground.Y,
		start = now,
		ending = ending,
		reduced = shot.reducedMotion,
		low = low,
		chain = false,
		links = {},
	}
	local function borrow(mesh, color)
		return fx().Part(mesh, {
			Parent = shot.parent,
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
	end
	e.ring = borrow(cfg.ringMesh, cfg.ringColor)
	if e.ring then
		e.chain = true
		if not low then -- Low tier keeps only the fading ring
			for i = 1, cfg.links do
				local part = borrow(cfg.linkMesh, cfg.colors[(i - 1) % #cfg.colors + 1])
				if part == nil then
					for _, held in e.links do
						fx().Release(held)
					end
					e.links, e.low = {}, true -- pool short of parts: degrade to the ring-only look
					break
				end
				table.insert(e.links, part)
			end
		end
	end
	roots[target] = e
	local ground = Vector3.new(target.Position.X, shot.ground.Y + 0.15, target.Position.Z)
	EmitterLayers.Play(cfg.wrapGlow, CFrame.new(ground), shot.reducedMotion, 1)
end

-- Hooks ---------------------------------------------------------------------------------------------------------------

function CommonsFx.OnFire(profile, shot, k)
	local fxData = profile.fx
	if fxData and fxData.charge then
		EmitterLayers.Play(fxData.charge, CFrame.new(shot.from), shot.reducedMotion, k)
	end
end

function CommonsFx.OnImpact(profile, shot, hit, k)
	local fxData = profile.fx
	if not fxData then
		return
	end
	local plan = Logic.plan(fxData, shot.attack)
	for _, play in plan.plays do
		local at = if play.at == "hit" then hit else shot.ground + Vector3.new(0, 0.15, 0)
		EmitterLayers.Play(play.layers, CFrame.new(at), shot.reducedMotion, k)
	end
	if plan.digit then
		showDigit(shot, plan.digit, fxData.digit)
	end
	if plan.badge then
		showBadge(shot, fxData.badge)
	end
	if plan.root then
		startRoot(shot, fxData.root, plan.root)
	end
end

function CommonsFx.Merge(id: string, cf: CFrame, reduced: boolean, k: number?)
	local profile = NewDiceStyles.profiles[id]
	local list = profile and profile.fx and profile.fx.merge
	if list then
		EmitterLayers.Play(list, cf, reduced, k)
	end
end

function CommonsFx.Clear()
	if loop ~= nil then
		loop.cancel() -- onEnd releases everything
	end
	releaseAll()
end

return CommonsFx
