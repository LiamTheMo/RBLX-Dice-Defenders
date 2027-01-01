--!strict
-- Short layer builders for the grand per-ability beats of the World 1 Legendary / Mythic dice (L01, L02, M01). Pure data on top of
-- W1CommonsBuild.em: each helper fixes the curves and flags a recipe always uses (flat ring on the floor, one camera-facing pop,
-- a drag burst, a rising stream, an inward pull) so a profile states only what differs per beat. `o` overrides any layer field.
local B = require(script.Parent.W1CommonsBuild)
local em = B.em

local G = {}

local function merge(base: { [string]: any }, o: { [string]: any }?): { [string]: any }
	for k, v in o or {} do
		base[k] = v
	end
	return base
end

-- Flat ring / disc on the ground (RING, VelocityPerpendicular), one particle growing s0 -> size over `life` ms. `spin` deg/s.
function G.flat(id, tex, tier, at, life, size, colors, s0, spin, o)
	return em(
		id,
		"RING",
		tex,
		tier,
		at,
		life,
		size,
		colors,
		"outCubic",
		"linearOut",
		merge({
			count = 1,
			lifetime = life / 1000,
			size_start = s0,
			orient = "VelocityPerpendicular",
			emit_dir = "Top",
			rot_speed = if spin ~= 0 then { spin, spin } else nil,
			neon = true,
		}, o)
	)
end

-- One camera-facing pop (FLASH / CORE / GLOW) growing s0 -> size, fading out.
function G.pop(id, role, tex, tier, at, life, size, colors, s0, o)
	return em(
		id,
		role,
		tex,
		tier,
		at,
		life,
		size,
		colors,
		"easeOut",
		"decay",
		merge({
			count = 1,
			lifetime = life / 1000,
			size_start = s0,
			neon = true,
		}, o)
	)
end

-- Burst of chips that pop out fast and settle (kit specs: speed pop + drag).
function G.burst(id, tex, tier, at, dur, count, speedLo, speedHi, colors, o)
	return em(
		id,
		"SPARKS",
		tex,
		tier,
		at,
		dur,
		0.35,
		colors,
		"linearOut",
		"linearOut",
		merge({
			count = count,
			lifetime = dur / 1000,
			speed_range = { speedLo, speedHi },
			drag = 4,
			spread = 180,
			neon = true,
		}, o)
	)
end

-- Rate-driven stream that climbs (flame tongues, motes). Spread in degrees, emitted up.
function G.rise(id, role, tex, tier, at, dur, size, colors, rate, speedLo, speedHi, life, o)
	return em(
		id,
		role,
		tex,
		tier,
		at,
		dur,
		size,
		colors,
		"outCubic",
		"linearOut",
		merge({
			rate = rate,
			lifetime = life,
			speed_range = { speedLo, speedHi },
			spread = 20,
			emit_dir = "Top",
			neon = true,
		}, o)
	)
end

-- Pulled inward onto the die / the target from a sphere shell (Gravity needles, devour motes).
function G.pull(id, role, tex, tier, at, dur, size, colors, count, speedLo, speedHi, o)
	return em(
		id,
		role,
		tex,
		tier,
		at,
		dur,
		size,
		colors,
		"linearOut",
		"linearOut",
		merge({
			count = count,
			lifetime = dur / 1000,
			speed_range = { speedLo, speedHi },
			shape = "Sphere",
			shape_style = "Surface",
			shape_in_out = "Inward",
			neon = true,
		}, o)
	)
end

return G
