--!strict
-- Layer builders shared by the Secret identity profiles S01-S04 (docs/DICE_IDENTITY_VFX_BUILD_SECRET.md). Pure data, no Instances.
-- Thin wrappers over W1CommonsBuild.em so each profile states its sprites, colours and offsets once.
local B = require(script.Parent.W1CommonsBuild)
local em = B.em

local M = {}
M.em = em

export type Layer = { [string]: any }

local FLOOR = -1.9 -- die-local y of the floor under the die body

local function merge(base: Layer, o: Layer?): Layer
	for k, v in o or {} do
		base[k] = v
	end
	return base
end

-- Persistent idle element (role RING / GLOW / CORE): ONE steady particle (IdleRegistry.isSteady). o.ground = flat on the floor, o.vis = mid transparency.
function M.steady(
	id: string,
	role: string,
	tex: string,
	tier: string,
	size: number,
	colors: { string },
	o: Layer?
): Layer
	local opt: Layer = table.clone(o or {})
	local vis = opt.vis or 0.3
	local ground = opt.ground
	opt.vis, opt.ground = nil, nil
	local l = em(id, role, tex, tier, 0, 2000, size, colors, "linearOut", "linearOut", {
		rate = 1,
		lifetime = 2,
		size_start = size,
		alpha_keys = { { 0, 1 }, { 0.25, vis }, { 0.75, vis }, { 1, 1 } },
		neon = true,
		hold = true,
	})
	if ground then
		l.orient, l.emit_dir = "VelocityPerpendicular", "Top"
		l.att_offset = l.att_offset or { 0, FLOOR, 0 }
	end
	return merge(l, opt)
end

-- Idle stream (rate based, runs until the idle is cancelled).
function M.stream(
	id: string,
	role: string,
	tex: string,
	tier: string,
	size: number,
	colors: { string },
	o: Layer?
): Layer
	local opt: Layer = table.clone(o or {})
	local ground = opt.ground
	opt.ground = nil
	local l = em(
		id,
		role,
		tex,
		tier,
		0,
		2000,
		size,
		colors,
		"linearOut",
		"linearOut",
		merge({ hold = true, neon = true, alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } } }, opt)
	)
	if ground then
		l.orient, l.emit_dir = "VelocityPerpendicular", "Top"
	end
	return l
end

-- One-shot layer: count particles, lifetime = dur unless given. o.ground = flat on the floor of the effect point.
function M.burst(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	o: Layer?
): Layer
	local opt: Layer = table.clone(o or {})
	local ground = opt.ground
	opt.ground = nil
	local l = em(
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
		merge({ count = 1, lifetime = dur / 1000, neon = true }, nil)
	)
	if ground then
		l.orient, l.emit_dir = "VelocityPerpendicular", "Top"
	end
	return merge(l, opt)
end

-- Camera-facing 0.15-0.25 s flash.
function M.flash(id: string, tex: string, at: number, dur: number, size: number, colors: { string }, o: Layer?): Layer
	return em(
		id,
		"FLASH",
		tex,
		"low",
		at,
		dur,
		size,
		colors,
		"easeOut",
		"decay",
		merge({ count = 1, lifetime = dur / 1000, size_start = size * 0.4, neon = true }, o)
	)
end

-- Screen vignette / tint pulse of an ultimate (<= 0.3 s class of effect; strength <= 0.25, nudge <= 3 degrees).
function M.screen(id: string, at: number, dur: number, tint: number, color: string): Layer
	return {
		id = id,
		role = "SCREEN",
		kind = "screen",
		tier = "full",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "pulse", alpha = "pulse" },
		colors = { color },
		size_studs = { tint, 1.5, 1 },
		count = 0,
	}
end

function M.light(id: string, at: number, dur: number, range: number, bright: number, color: string): Layer
	return B.light(id, "full", at, dur, range, bright, color)
end

function M.beat(name: string, dur: number, layers: { Layer }, loop: boolean?): Layer
	return { name = name, dur_ms = dur, loop = loop, layers = layers }
end

M.FLOOR = FLOOR
return M
