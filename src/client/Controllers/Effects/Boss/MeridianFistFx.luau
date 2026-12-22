--!strict
-- W2B2. The server supplies the actual targets, swapped pairs and seal lifetime.
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local HIT_HEIGHT = Layout.PadTop + 4.15 - Layout.Y -- CellPosition is on the route plane, not the top of a die
local Settings = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local Clock = require(script.Parent.Parent.Parent.MatchClock)
local RigJoint = require(script.Parent.Parent.Parent.RigJoint)
local Fx = require(script.Parent.Parent.FxLib)
local Data = require(script.Parent.Parent.BossFxData)
local Counter = require(script.Parent.Parent.HitCounter)

local Fist = {}
local cyan = Color3.fromRGB(62, 228, 255)
local rose = Color3.fromRGB(255, 79, 183)
local white = Color3.fromRGB(237, 252, 255)
local up = Vector3.yAxis
local cell = Layout.CELL_SIZE
local tau = math.pi * 2
local active: { [any]: boolean } = {}
local objects: { [number]: any } = {}
local charges: { [Model]: any } = {}

-- One scheduler entry per sequence. Each draw slot keeps its mesh until cleanup.
local function sequence(seconds: number, render: any, onEnd: (() -> ())?)
	local reduced = Settings.get("reducedMotion") == true
	local low = reduced or Fx.Tier(false) == "Low"
	local slots: { [number]: MeshPart } = {}
	local slot = 0
	local function draw(key: string, color: Color3, cf: CFrame, size: Vector3, opacity: number)
		slot += 1
		local part = slots[slot]
		if not part then
			part = Fx.Part(key, { Material = Enum.Material.Neon })
			if not part then
				return
			end
			slots[slot] = part
			part.Parent = workspace
		end
		part.CFrame = cf
		part.Size = size
		part.Color = color
		part.Transparency = 1 - math.clamp(opacity, 0, 1)
	end

	local t = 0
	local handle: any
	local function finish()
		for _, part in slots do
			Fx.Release(part)
		end
		if handle then
			active[handle] = nil
		end
		if onEnd then
			onEnd()
		end
	end
	handle = Fx.Run(function(dt)
		slot = 0
		t += dt * math.max(1, Clock.Mult())
		render(draw, math.min(1, t / seconds), t, reduced, low)
		return t >= seconds
	end, finish)
	if handle then
		active[handle] = true
	else
		finish()
	end
	return handle
end

local function ring(draw: any, cf: CFrame, d: number, color: Color3, alpha: number)
	draw("Fx_Ring", color, cf, Vector3.new(d, 0.11, d), alpha)
end

-- Local Y is the long axis of the faceted shard and the normal of the pressure ring.
local function along(a: Vector3, b: Vector3): CFrame
	return CFrame.lookAt(a, b) * CFrame.Angles(-math.pi / 2, 0, 0)
end

local function compass(draw: any, cf: CFrame, d: number, alpha: number, low: boolean)
	ring(draw, cf, d, cyan, alpha)
	ring(draw, cf, d * 0.72, rose, alpha * 0.8)
	ring(draw, cf, d * 0.32, white, alpha)
	for i = 1, 12, if low then 2 else 1 do
		local axis = cf * CFrame.Angles(0, i * tau / 12, 0)
		local major = i % 2 == 1
		local p = axis * CFrame.new(0, 0, -d * 0.33) * CFrame.Angles(-math.pi / 2, 0, 0)
		draw("Fx_Diamond", if major then cyan else rose, p, Vector3.new(d * 0.047, d * (if major then 0.45 else 0.31), 0.1), alpha)
	end
end

local function burst(draw: any, pos: Vector3, u: number, color: Color3, low: boolean)
	local d = cell * (0.38 + 0.68 * u)
	local cf = CFrame.new(pos)
	ring(draw, cf, d, color, 1 - u)
	if not low then
		draw("Fx_Star8", white, cf, Vector3.new(d * 0.8, 0.18, d * 0.8), 0.64 * (1 - u) ^ 2)
		for i = 1, 6 do
			local axis = cf * CFrame.Angles(0, i * tau / 6, 0) * CFrame.Angles(-1.15, 0, 0)
			draw("Fx_Diamond", color, axis * CFrame.new(0, d * 0.58, 0), Vector3.new(0.22, 2.3, 0.2), 1 - u)
		end
	end
end

local function pressure(draw: any, from: Vector3, to: Vector3, u: number, color: Color3, low: boolean)
	local cf = along(from, to)
	local length = (to - from).Magnitude
	local head = math.min(1, u * 1.8)
	local tail = math.max(0, u * 2 - 1)
	local alpha = 1 - tail
	local mid = cf * CFrame.new(0, (head + tail) * length / 2, 0)
	local span = math.max(0.05, (head - tail) * length)
	draw("Fx_Diamond", color, mid, Vector3.new(1, span, 1), alpha * 0.65)
	draw("Fx_Diamond", white, mid, Vector3.new(0.42, span, 0.42), alpha)
	for i = 1, if low then 1 else 3 do
		ring(draw, cf * CFrame.new(0, length * head * i / 4, 0), 1 + i * u, if i == 2 then rose else cyan, alpha)
	end
end

-- Placeholder rigs may face across the path. Propagate the pulse along the nearest lane segment.
local function laneDirection(position: Vector3, info: any): Vector3
	local path = Layout.Path(info.Seat, info.Arena)
	local best, direction = math.huge, Vector3.zAxis
	for i = 2, #path do
		local offset = position - path[i - 1]
		local delta = path[i] - path[i - 1]
		local closest = delta * math.clamp(offset:Dot(delta) / delta:Dot(delta), 0, 1)
		local distance = (offset - closest).Magnitude
		if distance <= best then
			best, direction = distance, delta.Unit
		end
	end
	return direction
end

function Fist.Ability(id: string, hook: string, model: Model, rig: any, info: any)
	if hook ~= "Cast" and hook ~= "Windup" then
		return
	end
	if charges[model] then
		charges[model].cancel()
	end
	local p = info.Position
	local floor = Vector3.new(p.X, Layout.Y + 0.17, p.Z)
	local cf = CFrame.new(floor)
	local forward = laneDirection(floor, info)
	local fist = RigJoint.Position(rig, "Hand_R") or floor + up * cell * 0.82 + forward * 2
	if hook == "Windup" then
		local duration = math.clamp(info.CastAt - Clock.Now(), 0.2, 3)
		charges[model] = sequence(duration, function(draw, u, _, reduced, low)
			local spin = if reduced then 0 else 1 - (1 - u) ^ 3
			if id == "MeridianCompass" then
				compass(draw, cf * CFrame.Angles(0, spin, 0), cell * (2 + spin), 0.45 + u * 0.5, low)
			else
				local color = if id == "SkyHammer" then cyan else rose
				local pos = if id == "SkyHammer" then RigJoint.Position(rig, "Hand_R") or fist else floor + up * 0.65
				local axis = if id == "PulseStep" then along(pos, pos + forward + up * 0.68) else CFrame.new(pos)
				ring(draw, axis, cell * (1.8 - spin), color, 0.5 + u * 0.5)
				ring(draw, axis, cell * (1.6 - spin), white, u * 0.7)
			end
		end, function()
			charges[model] = nil
		end)
		-- The core spawns immediately before the windup. Stop charging as soon as it breaks.
		if id == "PulseStep" then
			for _, obj in objects do
				if obj.boss == info.Id and obj.kind == "PulseCore" then
					obj.charge = charges[model]
				end
			end
		end
		return
	end
	local result = info.Info or {}
	if result.Cancelled then
		return
	end
	local targets: { Vector3 } = {}
	for _, index in result.Cells or {} do
		local point = Layout.CellPosition(index, info.Seat, info.Arena)
		table.insert(targets, point + up * HIT_HEIGHT)
	end
	sequence(0.78, function(draw, u, _, reduced, low)
		local progress = if reduced then 0.6 else u
		if id == "MeridianCompass" then
			compass(draw, cf * CFrame.Angles(0, 1, 0), cell * (3 + progress), 1 - u, low)
		elseif id == "PulseStep" then
			local start = floor + up * 3
			local axis = along(start, start + forward + up * 0.68)
			for i = 1, 4 do
				local v = math.clamp(progress * 1.45 - (i - 1) * 0.15, 0, 1)
				local wave = axis + forward * (3 + v * 18)
				local alpha = (1 - u) * math.min(1, v * 10)
				ring(draw, wave, 4 + 9 * v, if i % 2 == 0 then rose else cyan, alpha)
				if not low then
					ring(draw, wave + forward * 0.24, 3.6 + 9 * v, white, alpha * 0.8)
				end
			end
			if not reduced then
				pressure(draw, start, start + forward * 20, u, rose, low)
			end
		elseif id == "FaultlineKick" then
			-- Leave room in the shared diamond pool for a simultaneous Duel cast.
			local count = if low then 8 else 12
			for i = 1, count do
				local k = i / count
				local arc = cf * CFrame.Angles(0, progress * tau - k * 4.6 + math.pi, 0) * CFrame.new(0, 2.8, -cell * 1.3)
				draw("Fx_Diamond", if i == 1 then cyan else rose, arc * CFrame.Angles(0, 0, math.pi / 2),
					Vector3.new(0.6, 73 / count, 3.2 * (1.1 - k)), 1 - u)
				if not low then
					draw("Fx_Spark", cyan, arc * CFrame.new(0, 0, -1.6 * (1.1 - k)) * CFrame.Angles(0, 0, math.pi / 2),
						Vector3.new(0.3, 78 / count, 0.55), 1 - u)
				end
			end
		end
		for i, target in targets do
			local v = math.clamp(progress * 1.3 - (i - 1) * 0.08, 0, 1)
			if id == "FaultlineKick" then
				local other = targets[if i % 2 == 1 then i + 1 else i - 1]
				if other then
					local at = other:Lerp(target, progress) + up * math.sin(progress * math.pi) * (if i % 2 == 1 then 5 else 2)
					ring(draw, CFrame.new(at), cell * 0.9, if i % 2 == 1 then rose else cyan, 1 - u)
				end
			elseif id == "SkyHammer" and not reduced then
				-- The three pressure rays meet at the knuckles before fanning out.
				pressure(draw, fist, target, v, if i == 2 then rose else cyan, low)
			elseif id == "MeridianCompass" and not reduced then
				local ray = target - floor
				draw("Fx_Diamond", cyan, along(floor + ray / 2, target), Vector3.new(0.17, ray.Magnitude, 0.17), 1 - u)
			end
			local impact = if reduced or id ~= "SkyHammer" then u else math.clamp((v - 0.55) / 0.45, 0, 1)
			-- Exchange rings already mark the four dice. Save the flying shards for punches.
			burst(draw, target, if v < 0.55 and id == "SkyHammer" then 1 else impact, rose, low or id == "FaultlineKick")
		end
	end)
end

function Fist.Object(record: any)
	local info = record.Info
	local id = info.ObjectId
	local key = "obj" .. id
	local old = objects[id]
	if info.Op == "hit" then
		if old then
			old.flashUntil = os.clock() + 0.18
			Counter.Set(key, old.counter, info.Hits, info.MaxHits)
		end
		return
	end
	if old then
		if old.charge and info.Op == "break" then
			old.charge.cancel()
		end
		if old.handle then
			old.handle.cancel()
		else
			old.dispose()
		end
		if info.Op ~= "spawn" then
			local color = if info.Op == "break" then cyan else rose
			sequence(0.34, function(draw, u, _, _, low)
				burst(draw, old.pos, u, color, low)
			end)
		end
	end
	if info.Op ~= "spawn" then
		return
	end
	local base = if info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
		else Data.Socket(info.Arena, info.Seat, info.Socket)
	if not base then
		return
	end
	local pos = base + up * (if info.Cell then 6 else 3)
	local color = if info.Cell then cyan else rose
	local obj: any = { pos = pos, counter = CFrame.new(pos + up * 3), flashUntil = 0 }
	obj.boss, obj.kind = record.Id, info.Kind
	objects[id] = obj
	Counter.Set(key, obj.counter, info.Hits, info.MaxHits)
	function obj.dispose()
		if objects[id] == obj then
			objects[id] = nil
			Counter.Set(key, nil, nil, nil)
		end
	end
	local life = math.clamp((info.ExpireAt or (Clock.Now() + 7)) - Clock.Now(), 0.2, 10) + 0.5
	obj.handle = sequence(life, function(draw, _, t, reduced, low)
		local spin = if reduced then 0 else t * 2
		local cf = CFrame.new(pos + up * math.sin(spin) * 0.3) * CFrame.Angles(0, spin, 0)
		local flash = math.clamp((obj.flashUntil - os.clock()) / 0.18, 0, 1)
		draw("Fx_Diamond", color:Lerp(white, flash), cf, Vector3.new(2.4, 4.6, 2.4), 0.8)
		draw("Fx_Diamond", white, cf, Vector3.new(1, 3.6, 1), 1)
		ring(draw, cf, 4.3, white, 0.9)
		if not low then
			ring(draw, cf * CFrame.Angles(1.15, 0, 0), 5.2, if info.Cell then rose else cyan, 0.75)
		end
	end, obj.dispose)
	if not obj.handle then
		-- A saturated scheduler must still leave the interactive counter available.
		objects[id] = obj
		Counter.Set(key, obj.counter, info.Hits, info.MaxHits)
		task.delay(life, obj.dispose)
	end
end

function Fist.Clear()
	for handle in active do
		handle.cancel()
	end
	for _, obj in objects do
		obj.dispose()
	end
end

return Fist
