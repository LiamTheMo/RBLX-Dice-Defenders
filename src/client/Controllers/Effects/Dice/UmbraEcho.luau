--!nonstrict
-- Umbra's afterimages use the same uploaded die mesh as the real die.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Echo = {}
local active = {}
local activeCount = 0
local MAX_GHOSTS = 8
local VIOLET = Color3.fromRGB(124, 42, 192)

local function point(value)
	if typeof(value) == "Vector3" then
		return value
	elseif typeof(value) == "Instance" and value:IsA("BasePart") and value.Parent then
		return value.Position
	end
	return nil
end

local function sourcePips(ctx)
	local anchor = ctx.anchor
	if anchor and anchor.Parent then
		local visuals = anchor:FindFirstChild("Visuals")
		if visuals then
			for _, instance in visuals:GetDescendants() do
				if instance:IsA("BasePart") then
					local pip = tonumber(string.match(instance.Name, "Umbra_(%d+)_Body"))
					if pip then
						return pip
					end
				end
			end
		end
	end
	return math.clamp(tonumber(ctx.pips) or 1, 1, 7)
end

local function modelFor(pip)
	local folder = ReplicatedStorage:FindFirstChild("DiceModels")
	local template = folder and folder:FindFirstChild("E01_" .. pip)
	return if template and template:IsA("Model") then template else nil
end

local function clone(template, scale, parent)
	local model = template:Clone()
	model.Name = "UmbraAfterimage"
	model:ScaleTo(scale)
	local parts = {}
	for _, instance in model:GetDescendants() do
		if instance:IsA("BasePart") then
			instance.Anchored = true
			instance.CanCollide = false
			instance.CanTouch = false
			instance.CanQuery = false
			instance.CastShadow = false
			instance.Color = instance.Color:Lerp(VIOLET, 0.4)
			instance.Transparency = 1
			table.insert(parts, instance)
		elseif not (instance:IsA("Model") or instance:IsA("Folder") or instance:IsA("SurfaceAppearance")) then
			instance:Destroy()
		end
	end
	model.Parent = parent
	return { model = model, parts = parts }
end

function Echo.Forget(key)
	local stops = {}
	for slot, record in active do
		if key == nil or record.key == key or string.sub(record.key, 1, #key + 1) == key .. "#" then
			table.insert(stops, record.stop)
		end
	end
	for _, stop in stops do
		stop()
	end
end

function Echo.Play(name, ctx, quality, reduced, duration)
	local idle = name == "idle"
	local flight = name == "flight"
	local summon = name == "summon" or name == "ability[2]"
	local surge = name == "merge" or name == "ability[3]"
	local extract = name == "ability[4]"
	if not (idle or flight or summon or surge or extract) then
		return nil
	end
	if (flight and reduced) or (idle and ctx.anchor == nil and ctx.follow == nil) then
		return nil
	end
	local key = tostring(ctx.dieKey or "E01")
	local slot = key .. ":" .. name
	local parent = ctx.parent or workspace
	if not parent.Parent then
		return nil
	end
	local pip = sourcePips(ctx)
	local template = modelFor(pip)
	if not template then
		return nil
	end
	if active[slot] then
		active[slot].stop()
	end
	local count = math.min(if quality == "Low" or reduced then 1 else 2, MAX_GHOSTS - activeCount)
	if count < 1 then
		return nil
	end
	local size = (ctx.dieSize or 4) / 4
	local ghosts = {}
	local scale = size * (if flight then 0.56 elseif idle then 0.68 else 0.82)
	for _ = 1, count do
		table.insert(ghosts, clone(template, scale, parent))
	end
	activeCount += count
	local start = os.clock() - ((ctx.ageMs or 0) / 1000)
	local lifetime = math.max(0.12, if flight then (ctx.flight or duration) else duration)
	local nextPipCheck = start + 0.4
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
		for _, ghost in ghosts do
			ghost.model:Destroy()
		end
		activeCount -= count
		if active[slot] and active[slot].stop == stop then
			active[slot] = nil
		end
	end
	active[slot] = { key = key, stop = stop }

	local function update()
		if not parent.Parent or (ctx.anchor and not ctx.anchor.Parent) then
			stop()
			return
		end
		local now = os.clock()
		local elapsed = now - start
		if idle and now >= nextPipCheck then
			nextPipCheck = now + 0.4
			local newPip = sourcePips(ctx)
			local replacement = if newPip ~= pip then modelFor(newPip) else nil
			if replacement then
				pip = newPip
				for index, ghost in ghosts do
					ghost.model:Destroy()
					ghosts[index] = clone(replacement, scale, parent)
				end
			end
		end
		if not idle and elapsed >= lifetime then
			stop()
			return
		end
		local from, to = point(ctx.from), point(ctx.to)
		local cf = if ctx.follow then ctx.follow() else ctx.cf
		if flight and from and to and (to - from).Magnitude >= 0.01 then
			cf = CFrame.lookAt(from, to)
		end
		if typeof(cf) ~= "CFrame" then
			stop()
			return
		end
		local progress = math.clamp(elapsed / lifetime, 0, 1)
		local motion = if reduced then 0 else math.sin(elapsed * 2.4) * 0.15
		local fade = if idle then 0.72 elseif flight then 0.57 + progress * 0.35 else 0.59 + progress ^ 2 * 0.38
		for index, ghost in ghosts do
			if not ghost.model.Parent then
				stop()
				return
			end
			local offset
			if flight and from and to then
				local fraction = math.max(0, progress - 0.18 * index)
				offset = CFrame.new(from:Lerp(to, fraction)) * cf.Rotation
			else
				local direction = if idle then -1 else (if index == 1 then -1 else 1)
				local x = direction * size * (if idle then 0.7 + index * 1.15 else 3.0 + progress * 0.8)
				local y = size * (if idle then 0.5 + index * 0.52 + motion else 0.4 + progress * 1.45)
				offset = cf * CFrame.new(x, y, size * 1.4) * CFrame.Angles(0, math.rad(direction * 12), 0)
			end
			ghost.model:PivotTo(offset)
			for _, part in ghost.parts do
				local isPip = string.find(part.Name, "Pips") ~= nil
				local bodyFade = if isPip then fade + 0.12 else fade - 0.08
				part.Transparency = math.clamp(bodyFade + (index - 1) * 0.09, 0, 0.99)
			end
		end
	end
	update()
	if not stopped then
		connection = RunService.Heartbeat:Connect(update)
	end
	return stop
end

return Echo
