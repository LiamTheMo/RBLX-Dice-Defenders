--!strict
-- S04 Sanguine oath blades: up to 8 small neon blades fanned behind the floating helm, one per oath held (the server meter
-- `Mt.oath` of every S04 marker). Brighten on oathedge, go dark and re-form on crimsonvow. Plain Parts (a block is 12 tris:
-- 96 tris for all 8, under the 120 budget), one shared Heartbeat while any blade lives, anchored by pose each step to the die
-- anchor (so they follow its scale and vanish with it). Low quality and reduced motion: no bob, 20 updates per second.
-- slot() is pure (tests/luau/dice_overhaul.spec.luau).

local RunService = game:GetService("RunService")

local OathBlades = {}

OathBlades.MAX = 8
local HELM = { x = 1.0, y = 3.3, z = 1.69 } -- OrnamentData S04 hover, die-local
local ARC_DEG = 70 -- half fan angle
local BASE = Color3.fromHex("#D81D3F")
local HOT = Color3.fromHex("#FFE3E8")
local DARK = Color3.fromHex("#2A0710")
local BLADE = Vector3.new(0.14, 0.9, 0.05)

type Blade = { part: Part, slot: number }
type Entry = { anchor: BasePart, blades: { Blade }, count: number, hotAt: number?, vowAt: number?, t0: number }

local entries: { [BasePart]: Entry } = {}
local conn: RBXScriptConnection? = nil
local lowMotion = false

-- Slot i of n (1-based; the first oath hangs in the middle, the next ones alternate right and left): die-local offset
-- from the die centre (studs for the 4-stud die) and the roll in degrees.
function OathBlades.slot(i: number, n: number): (number, number, number, number)
	local order = (if i % 2 == 1 then (i - 1) / 2 else -i / 2) -- 0, -1, 1, -2, 2 ...
	local spread = ARC_DEG / math.max(1, math.min(OathBlades.MAX, math.max(n, 3)) / 2)
	local deg = math.clamp(order * math.min(spread, 20), -ARC_DEG, ARC_DEG)
	local rad = math.rad(deg)
	return HELM.x + math.sin(rad) * 1.05, HELM.y + 0.15 + math.cos(rad) * 0.55, HELM.z + 0.45, deg
end

function OathBlades.SetQuality(isLow: boolean, reduced: boolean)
	lowMotion = isLow or reduced
end

local function newPart(anchor: BasePart): Part
	local p = Instance.new("Part")
	p.Name = "OathBlade"
	p.Material = Enum.Material.Neon
	p.Color = BASE
	p.Size = BLADE
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Transparency = 1
	p.Parent = anchor
	return p
end

local function pose(e: Entry, now: number)
	local k = e.anchor.Size.X / 4
	local n = #e.blades
	local fade = 1
	if e.vowAt then
		local u = (now - e.vowAt) / 1.4
		fade = if u < 0.25 then 1 - u / 0.25 else math.min(1, (u - 0.25) / 0.75) -- dark, then re-form
		if u >= 1 then
			e.vowAt = nil
		end
	end
	local hot = 0
	if e.hotAt then
		hot = math.max(0, 1 - (now - e.hotAt) / 0.35)
		if hot <= 0 then
			e.hotAt = nil
		end
	end
	for _, b in e.blades do
		local x, y, z, roll = OathBlades.slot(b.slot, n)
		local bob = if lowMotion then 0 else math.sin((now - e.t0) * 2 + b.slot) * 0.04
		b.part.CFrame = e.anchor.CFrame * CFrame.new(x * k, (y + bob) * k, z * k) * CFrame.Angles(0, 0, math.rad(-roll))
		b.part.Size = BLADE * k
		b.part.Color = BASE:Lerp(HOT, hot):Lerp(DARK, if e.vowAt and fade < 1 then 1 - fade else 0)
		b.part.Transparency = math.clamp(0.1 + (1 - fade) * 0.9, 0, 1)
	end
end

local function step()
	local now = os.clock()
	for anchor, e in entries do
		if not anchor:IsDescendantOf(game) then
			OathBlades.Remove(anchor) -- die removed / sold / destroyed
		elseif anchor:IsDescendantOf(workspace) then
			pose(e, now)
		end
	end
	if next(entries) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

function OathBlades.Remove(anchor: BasePart)
	local e = entries[anchor]
	if e then
		for _, b in e.blades do
			b.part:Destroy()
		end
		entries[anchor] = nil
	end
end

-- Match the blade count to the oath meter (0 removes them all).
function OathBlades.Set(anchor: BasePart, oaths: number)
	local count = math.clamp(math.floor(oaths + 0.5), 0, OathBlades.MAX)
	local e = entries[anchor]
	if count == 0 then
		OathBlades.Remove(anchor)
		return
	end
	if e == nil then
		e = { anchor = anchor, blades = {}, count = 0, t0 = os.clock() }
		entries[anchor] = e
	end
	local entry = e :: Entry
	while #entry.blades < count do
		table.insert(entry.blades, { part = newPart(anchor), slot = #entry.blades + 1 })
	end
	while #entry.blades > count do
		local b = table.remove(entry.blades) :: Blade
		b.part:Destroy()
	end
	entry.count = count
	pose(entry, os.clock())
	if conn == nil then
		conn = RunService.Heartbeat:Connect(step)
	end
end

-- "edge": oathedge brightens the blades for a moment; "vow": crimsonvow darkens them and they re-form.
function OathBlades.Pulse(anchor: BasePart, kind: string)
	local e = entries[anchor]
	if e then
		if kind == "edge" then
			e.hotAt = os.clock()
		elseif kind == "vow" then
			e.vowAt = os.clock()
		end
	end
end

function OathBlades.Count(): number
	local n = 0
	for _, e in entries do
		n += #e.blades
	end
	return n
end

function OathBlades.Clear()
	for anchor in entries do
		OathBlades.Remove(anchor)
	end
	if conn then
		conn:Disconnect()
		conn = nil
	end
end

return OathBlades
