-- Distinguish shared legacy rigs on the arena floor until their own skinned
-- models arrive. All meshes are borrowed locally, never added to a template.
local Fx = require(script.Parent.Parent.FxLib)
local Clock = require(script.Parent.Parent.Parent.MatchClock)
local Ornaments = {}

local cf, rot, size = CFrame.new, CFrame.Angles, Vector3.new
local tau = math.pi * 2
local dark = Color3.fromHex("241629")
local shapes = {}

-- Shrine gate and twin swept horns, framed above the shoulders.
function shapes.W3B1(add, art, low)
	for _, s in { -1, 1 } do
		add("FxShared_Spike", art.accent, size(0.12, 0.42, 0.12), cf(s * 0.36, 0.88, 0) * rot(0, 0, -s * 0.55))
		add("Fx_C08_Slab", art.main, size(0.38, 0.05, 0.07), cf(s * 0.29, 0.73, 0.22) * rot(0, 0, 1.57))
	end
	add("Fx_C08_Slab", art.main, size(0.9, 0.055, 0.085), cf(0, 0.95, 0.22))
	if not low then
		add("Fx_C08_Slab", art.accent, size(0.73, 0.03, 0.065), cf(0, 0.87, 0.22))
	end
end

-- Three scanner pods orbit a turquoise emitter array.
function shapes.W3B2(add, art, low)
	add("FxShared_RingThin", art.main, size(1.11, 0.032, 1.11), cf(0, 0.8, 0))
	for i = 1, 3 do
		local localFrame = rot(0, i * tau / 3, 0) * cf(0, 0.8, -0.55)
		add("FxShared_Disc", art.accent, size(0.22, 0.07, 0.22), localFrame, 0.75)
		if not low then
			add("Fx_Diamond", art.main, size(0.026, 0.58, 0.026), localFrame * cf(0, -0.29, 0), 0.75)
		end
	end
end

-- The eye faces the local camera so the slit stays legible on the overhead board.
function shapes.W3B3(add, art, low)
	local eye = cf(0, 1.05, 0)
	add("FxShared_Orb", dark, size(0.68, 0.105, 0.32), eye, nil, true)
	add("FxShared_RingThin", art.main, size(0.68, 0.075, 0.32), eye, nil, true)
	add("FxShared_Orb", art.accent, size(0.096, 0.21, 0.29), eye, nil, true)
	if not low then
		for _, s in { -1, 1 } do
			add("FxShared_Spike", art.main, size(0.08, 0.48, 0.08), cf(s * 0.34, 0.76, 0) * rot(0, 0, -s * 0.66))
		end
	end
end

-- Extra fists of floating basalt, a glowing seam and tapering forearm on each side.
function shapes.W4B2(add, art, low)
	for _, s in { -1, 1 } do
		local fist = cf(s * 0.5, 0.58, -0.17) * rot(0, 0, s * 0.44)
		add("FxShared_RockChipA", dark, size(0.24, 0.29, 0.23), fist)
		add("FxShared_RingThick", art.accent, size(0.28, 0.042, 0.26), fist)
		add("Fx_Diamond", art.main, size(0.14, 0.36, 0.13), fist * cf(0, -0.2, 0))
		if not low then
			add("FxShared_Spike", art.main, size(0.13, 0.42, 0.12), cf(s * 0.32, 0.89, 0.1) * rot(0, 0, -s * 0.42))
		end
	end
end

-- Counter-wound tendrils wrap the silhouette. Small leaf tips frame its crown.
function shapes.W4B3(add, art, low)
	add("W2_UpdraftHelixA", art.main, size(1.14, 0.76, 1.14), cf(0, 0.46, 0), 0.43)
	if not low then
		add("W2_UpdraftHelixB", art.accent, size(1.08, 0.65, 1.08), cf(0, 0.49, 0), -0.53)
	end
	for i = 1, 4 do
		local pose = rot(0, i * tau / 4, 0) * cf(0, 0.87, -0.27) * rot(-0.74, 0, 0)
		add("Fx_Diamond", art.accent, size(0.14, 0.34, 0.04), pose, 0.43)
	end
end

function Ornaments.Attach(e, art, reduced)
	local compose = shapes[e.look]
	if not compose or not e.rig or e.rig.model.Name ~= e.variant then
		return nil
	end
	local parts = {}
	local function add(key, color, dimensions, localFrame, spin, face)
		local part = Fx.Part(key, {
			Color = color,
			Size = dimensions * e.size,
			Material = if color == dark then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			Transparency = if color == dark then 0.04 else 0.22,
		})
		if part then
			local offset = localFrame.Position * e.size
			table.insert(parts, {
				part = part,
				pose = cf(offset) * localFrame.Rotation,
				spin = if reduced then nil else spin,
				face = face,
			})
		end
	end
	compose(add, art, Fx.Tier(reduced) == "Low")
	if #parts == 0 then
		return nil
	end
	local t = 0
	local function step(dt)
		if not e.part.Parent then
			return true
		end
		t += dt * Clock.Mult()
		local base = e.rig.model:GetPivot()
		for _, slot in parts do
			local pose = if slot.spin then base * rot(0, slot.spin * t, 0) * slot.pose else base * slot.pose
			slot.part.CFrame = if slot.face then Fx.FaceCamera(pose) else pose
			if t == 0 then
				slot.part.Parent = workspace
			end
		end
		return false
	end
	local function release()
		for _, slot in parts do
			Fx.Release(slot.part)
		end
	end
	local handle = Fx.Run(step, release)
	if handle then
		step(0)
	else
		release()
	end
	return handle
end

return Ornaments
