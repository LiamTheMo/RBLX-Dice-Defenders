--!nonstrict
-- Ripple's water stream and Ribbonlash's tapered whip share endpoint tracking,
-- the hard scene limit and cancellation on die replacement.
local RunService = game:GetService("RunService")

local Ribbon = {}
local active = {}
local count = 0
local MAX_RIBBONS = 8

local function point(value)
	if typeof(value) == "Vector3" then
		return value
	elseif typeof(value) == "Instance" and value:IsA("BasePart") and value.Parent then
		return value.Position
	end
	return nil
end

local function endpoint(parent)
	local part = Instance.new("Part")
	part.Name = "RippleRibbonAnchor"
	part.Size = Vector3.one
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	part.Parent = parent
	return part, attachment
end

local function bezierFrame(position, forward, bend, lateral)
	local tangent = forward + Vector3.yAxis * bend + forward:Cross(Vector3.yAxis) * lateral
	local x = if tangent.Magnitude > 0.001 then tangent.Unit else forward
	local up = Vector3.yAxis - x * x:Dot(Vector3.yAxis)
	if up.Magnitude < 0.001 then
		up = Vector3.zAxis
	end
	return CFrame.fromMatrix(position, x, up.Unit)
end

function Ribbon.Forget(key)
	local stops = {}
	for _, record in active do
		if not key or record.key == key or string.sub(record.key, 1, #key + 1) == key .. "#" then
			table.insert(stops, record.stop)
		end
	end
	for _, stop in stops do
		stop()
	end
end

function Ribbon.Play(name, ctx, quality, reduced, id)
	local lash = id == "C10"
	local flight = name == "flight"
	local sweep = lash and name == "ability[1]"
	local wash = lash and name == "ability[5]"
	if not (flight or name == "ability[2]" or sweep or wash) then
		return nil
	end
	if not point(ctx.from) or not point(ctx.to) then
		return nil
	end
	local parent = ctx.parent or workspace
	if not parent.Parent then
		return nil
	end
	local key = tostring(ctx.dieKey or id or "C06")
	local slot = key .. ":" .. name
	if active[slot] then
		active[slot].stop()
	end
	if count >= MAX_RIBBONS then
		return nil
	end
	local f = Instance.new("Folder")
	f.Name = if lash then "RibbonlashWhip" else "RippleWaterRibbon"
	f.Parent = parent
	local a, at = endpoint(f)
	local b, bt = endpoint(f)
	local beams = {}
	local layers = if quality == "Low" or reduced then 1 else 2
	for i = 1, layers do
		local beam = Instance.new("Beam")
		beam.Attachment0 = at
		beam.Attachment1 = bt
		beam.FaceCamera = true
		beam.Segments = 14
		beam.LightEmission = if i == 1 then 0.35 else 0.6
		beam.LightInfluence = 0
		beam.Color = if lash and i == 1 then ColorSequence.new(Color3.fromRGB(183, 38, 106), Color3.fromRGB(255, 94, 152))
			elseif lash then ColorSequence.new(Color3.fromRGB(255, 137, 193), Color3.fromRGB(255, 226, 238))
			elseif i == 1 then ColorSequence.new(Color3.fromRGB(35, 120, 220), Color3.fromRGB(40, 220, 255))
			else ColorSequence.new(Color3.fromRGB(25, 195, 255), Color3.fromRGB(180, 245, 255))
		beam.Parent = f
		table.insert(beams, beam)
	end
	local started = os.clock() - ((ctx.ageMs or 0) / 1000)
	local travel = if flight then math.max(ctx.flight or 0.2, 0.06) else 0
	local lifetime = if flight then travel + 0.14 elseif lash then 0.35 else 0.42
	local width = ((ctx.dieSize or 4) / 4) * (if wash then 1.25 elseif lash then 0.82 elseif flight then 1.35 else 1.05)
	local connection
	local stopped = false
	local stop
	stop = function()
		if stopped then
			return
		end
		stopped = true
		if connection then
			connection:Disconnect()
		end
		f:Destroy()
		count -= 1
		if active[slot] and active[slot].stop == stop then
			active[slot] = nil
		end
	end
	count += 1
	active[slot] = { key = key, stop = stop }
	local function update()
		if not parent.Parent or not f.Parent then
			stop()
			return
		end
		local elapsed = os.clock() - started
		local from, to = point(ctx.from), point(ctx.to)
		if elapsed >= lifetime or not from or not to then
			stop()
			return
		end
		local progress = if flight then math.clamp(elapsed / travel, 0, 1) else 1
		local tip = from:Lerp(to, math.max(0.01, progress))
		local direction = tip - from
		if direction.Magnitude < 0.01 then
			direction = Vector3.zAxis
		end
		local bend = if reduced then 0.3 else 0.82 + math.sin(elapsed * 15) * 0.25
		local lateral = 0
		local arc = lash and not (flight or wash)
		if lash and not reduced then
			-- Sweep bows sideways through the line, bounce arches up between
			-- recipients. Flight and Heartstring roll through an S bend.
			bend = if sweep then 0.12 elseif arc then 1.2 else math.cos(elapsed * 14) * 1.1
			lateral = if sweep then 1.15 else math.sin(elapsed * 14) * 0.75
		end
		a.CFrame = bezierFrame(from, direction.Unit, bend, lateral)
		b.CFrame = bezierFrame(tip, direction.Unit, if arc then -bend else bend, if arc then -lateral else lateral)
		local curve = math.clamp(direction.Magnitude * 0.72, 0.7, 6.0)
		local fade = if flight then math.clamp((elapsed - travel) / (lifetime - travel), 0, 1) else math.clamp(elapsed / lifetime, 0, 1)
		for i, beam in beams do
			beam.CurveSize0 = curve * (if i == 1 then 1 elseif lash then 0.87 else 0.65)
			beam.CurveSize1 = beam.CurveSize0
			beam.Width0 = width * (if i == 1 then 1 else 0.38) * (1 - 0.65 * fade)
			beam.Width1 = beam.Width0 * (if lash and not wash then 0.35 else 0.72)
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, math.min(1, 0.42 + fade)),
				NumberSequenceKeypoint.new(0.25, math.min(1, 0.12 + fade)),
				NumberSequenceKeypoint.new(0.75, math.min(1, 0.12 + fade)),
				NumberSequenceKeypoint.new(1, math.min(1, 0.65 + fade)),
			})
		end
	end
	update()
	if not stopped then
		connection = RunService.Heartbeat:Connect(update)
	end
	return stop
end

return Ribbon
