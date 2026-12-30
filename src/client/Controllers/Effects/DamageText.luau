-- Floating damage numbers and HP text formatting. Presentation only: nothing here feeds back
-- into damage, rewards or the server. The pure half (Format / newCoalescer) is headless-tested.

local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local DamageText = {}

DamageText.MAX_LIVE = 30
DamageText.WINDOW = 0.3 -- hits on one enemy inside this are summed into one number
DamageText.LIFE = 0.75
DamageText.STILL_LIFE = 0.4 -- reducedMotion: static fade, no drift or pop
DamageText.DRIFT = 2
DamageText.POP_FROM, DamageText.POP_TIME = 1.35, 0.12
-- White = a hit, orange = an ability, gold with a "!" = a crit. A thick dark outline keeps all three readable on every map.
DamageText.NORMAL_COLOR = Color3.fromRGB(255, 255, 255)
DamageText.SKILL_COLOR = Color3.fromRGB(255, 166, 61)
DamageText.CRIT_COLOR = Color3.fromRGB(255, 232, 77)
local STROKE = Color3.fromRGB(20, 14, 30)
local CRIT_STROKE = Color3.fromRGB(120, 22, 0)

local NORMAL_SIZE, SKILL_SIZE, CRIT_SIZE = 20, 25, 31

local UNITS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

-- 950 -> "950", 1234 -> "1.2K", 3400000 -> "3.4M". Truncates, so a shown value never exceeds the real one.
function DamageText.Format(n: number): string
	n = math.max(0, math.floor(n or 0))
	for _, u in UNITS do
		if n >= u[1] then
			local v = math.floor(n / u[1] * 10) / 10
			if v >= 1000 and u[2] ~= "T" then
				v = 999.9
			end
			return (if v % 1 == 0 then string.format("%d", v) else string.format("%.1f", v)) .. u[2]
		end
	end
	return string.format("%d", n)
end

-- Pure coalescer. Add() sums hits per enemy id; Flush(now, room) returns the numbers due:
-- an enemy emits at most once per window. Beyond `room` live numbers, due entries are dropped, never queued.
export type Entry = { id: number, pos: Vector3, damage: number, crit: boolean, skill: boolean }

function DamageText.newCoalescer(window: number?)
	local gap = window or DamageText.WINDOW
	local pending = {} -- id -> { pos, damage, crit, skill }
	local lastEmit = {} -- id -> time
	local self = {}

	function self.Add(id: number, pos: Vector3, damage: number, crit: boolean?, skill: boolean?)
		if type(damage) ~= "number" or damage <= 0 then
			return
		end
		local p = pending[id]
		if p then
			p.damage += damage
			p.crit = p.crit or crit == true
			p.skill = p.skill or skill == true
			p.pos = pos
		else
			pending[id] = { pos = pos, damage = damage, crit = crit == true, skill = skill == true }
		end
	end

	function self.Flush(now: number, room: number): { Entry }
		local out = {}
		for id, p in pending do
			local last = lastEmit[id]
			if last == nil or now - last >= gap then
				pending[id] = nil
				lastEmit[id] = now
				if #out < room then
					table.insert(out, { id = id, pos = p.pos, damage = p.damage, crit = p.crit, skill = p.skill })
				end
			end
		end
		return out
	end

	function self.Clear()
		table.clear(pending)
		table.clear(lastEmit)
	end

	return self
end

--------------------------------------------------------------------------- rendering (Studio only)

local coalescer = DamageText.newCoalescer()
local folder: Folder?
local pool = {} -- { part, label, stroke, scale, age, life, crit, still, base, live }
local liveCount = 0
local flip = {} -- enemy id -> +1 / -1, last side used

local function build()
	local part = Instance.new("Part")
	part.Name = "DamageText"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Parent = label
	return { part = part, label = label, stroke = stroke, scale = scale, age = 0, life = 1, live = false }
end

local function acquire()
	for _, n in pool do
		if not n.live then
			return n
		end
	end
	if #pool >= DamageText.MAX_LIVE then
		return nil
	end
	local n = build()
	table.insert(pool, n)
	return n
end

local function release(n)
	n.live = false
	liveCount -= 1
	n.part.Parent = nil
end

local function show(entry: Entry, reducedMotion: boolean)
	local n = acquire()
	if n == nil or folder == nil then
		return
	end
	n.live, n.age, n.crit, n.still = true, 0, entry.crit, reducedMotion
	n.life = if reducedMotion then DamageText.STILL_LIFE else DamageText.LIFE
	liveCount += 1
	local label, stroke = n.label, n.stroke
	label.Text = DamageText.Format(entry.damage) .. (if entry.crit then "!" else "")
	label.Font = Enum.Font.GothamBlack
	label.TextSize = if entry.crit then CRIT_SIZE elseif entry.skill then SKILL_SIZE else NORMAL_SIZE
	label.TextColor3 = if entry.crit
		then DamageText.CRIT_COLOR
		elseif entry.skill then DamageText.SKILL_COLOR
		else DamageText.NORMAL_COLOR
	label.TextTransparency = 0
	stroke.Color = if entry.crit then CRIT_STROKE else STROKE
	stroke.Thickness = if entry.crit then 3 else 2.5
	stroke.Transparency = 0
	n.scale.Scale = if entry.crit and not reducedMotion then DamageText.POP_FROM else 1
	-- alternate sides per enemy instead of random x/z: random offsets made one enemy's numbers hop around
	flip[entry.id] = -(flip[entry.id] or 1)
	n.base = entry.pos + Vector3.new(flip[entry.id] * 0.5, 0, 0)
	n.part.Position = n.base
	n.part.Parent = folder
end

-- worldPos: where the number starts (the enemy's centre), skill = an ability did it. Hits are coalesced, then shown on the next Step.
function DamageText.Add(id: number, worldPos: Vector3, damage: number?, critical: boolean?, skill: boolean?)
	local shown = SettingsLogic.get("damageNumbers")
	if damage and (shown == "All" or (shown == "Crits" and critical)) then
		coalescer.Add(id, worldPos, damage, critical, skill)
	end
end

function DamageText.Step(dt: number, reducedMotion: boolean?)
	local still = reducedMotion == true
	for _, e in coalescer.Flush(os.clock(), DamageText.MAX_LIVE - liveCount) do
		show(e, still)
	end
	for _, n in pool do
		if n.live then
			n.age += dt
			local t = n.age / n.life
			if t >= 1 then
				release(n)
			else
				if not n.still then
					n.part.Position = n.base + Vector3.new(0, DamageText.DRIFT * (1 - (1 - t) ^ 2), 0)
					if n.crit then
						n.scale.Scale = 1 + (DamageText.POP_FROM - 1) * math.max(0, 1 - n.age / DamageText.POP_TIME)
					end
				end
				local fade = if n.still then t else t * t
				n.label.TextTransparency = fade
				n.stroke.Transparency = fade
			end
		end
	end
end

-- Arena torn down or effects reset: drop pending numbers and hide live ones. Pooled instances are kept.
function DamageText.Clear()
	coalescer.Clear()
	table.clear(flip)
	for _, n in pool do
		if n.live then
			release(n)
		end
	end
end

function DamageText.Start(parent: Instance)
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "DamageText"
	folder.Parent = parent
end

return DamageText
