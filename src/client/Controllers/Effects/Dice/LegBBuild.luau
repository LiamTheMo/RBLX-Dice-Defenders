--!strict
-- Shared layer builders of the LEG_B Legendary dice L05 Gigabot, L06 Phantom, L07 Sealcube, L08 Arbiter (docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Pure data on top of W1CommonsBuild.em / W1GrandBuild: the steady idle element, a gentle idle stream, the shot beats (fire, flight), the
-- hit trio with heavy / boss escalation and the merge / summon stings, so a profile only states its colours, sprites and offsets.
local B = require(script.Parent.W1CommonsBuild)
local H = require(script.Parent.W1EpicsBuild)
local G = require(script.Parent.W1GrandBuild)
local em = B.em

local K = {}

type Layer = { [string]: any }

local function merge(base: Layer, o: Layer?): Layer
	for k, v in o or {} do
		base[k] = v
	end
	return base
end

-- ONE persistent idle element (IdleRegistry steady: RING / GLOW / CORE, rate x lifetime <= 4, no drift). spin deg/s turns it in place.
-- `tr` is the steady transparency (0 solid .. 1 gone), the mid of the authored alpha curve.
function K.steady(
	id: string,
	role: string,
	tex: string,
	tier: string,
	size: number,
	colors: { string },
	spin: number,
	off: { number },
	tr: number?,
	o: Layer?
): Layer
	local t = tr or 0.35
	return em(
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
		merge({
			rate = 1,
			lifetime = 2,
			size_start = size,
			rot_speed = if spin ~= 0 then { spin, spin } else nil,
			att_offset = off,
			alpha_keys = { { 0, 1 }, { 0.25, t }, { 0.75, t }, { 1, 1 } },
			neon = true,
			hold = true,
		}, o)
	)
end

-- Gentle idle stream (SPARKS / SMOKE-DUST), die-anchored.
function K.stream(
	id: string,
	role: string,
	tex: string,
	tier: string,
	size: number,
	colors: { string },
	rate: number,
	life: number,
	speed: number,
	spread: number,
	off: { number },
	o: Layer?
): Layer
	return em(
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
		merge({
			rate = rate,
			lifetime = life,
			speed = speed,
			spread = spread,
			emit_dir = "Top",
			att_offset = off,
			neon = true,
			hold = true,
		}, o)
	)
end

-- Windup + aimed bolt (kit comet: head + tail + smoke), look only.
function K.fire(p: string, hot: { string }, ramp: { string }, flashTex: string, chipTex: string, muzzle: { number }): Layer
	return {
		dur_ms = 250,
		layers = {
			em(
				p .. "_fire_flare",
				"FLASH",
				flashTex,
				"low",
				0,
				150,
				2.4,
				hot,
				"easeOut",
				"decay",
				{ count = 1, lifetime = 0.15, size_start = 0.9, neon = true, att_offset = muzzle }
			),
			em(
				p .. "_fire_chips",
				"SPARKS",
				chipTex,
				"full",
				0,
				250,
				0.3,
				ramp,
				"linearOut",
				"linearOut",
				{ count = 4, lifetime = 0.25, speed = 4, spread = 180, neon = true, att_offset = muzzle }
			),
		},
	}
end

function K.flight(p: string, head: string, tail: string, ramp: { string }, smoke: { string }): Layer
	return {
		dur_ms = 400,
		layers = {
			em(p .. "_fl_head", "CORE", head, "low", 0, 400, 2.1, ramp, "snap", "linearOut", {
				count = 1,
				size_start = 2.1,
				z_offset = 0.5,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			B.flightRibbon(p, { ramp[2], ramp[3] }, 0.6),
			em(p .. "_fl_tail", "TRAIL", tail, "full", 0, 400, 2.1, ramp, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.7,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 2.85 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em(p .. "_fl_smoke", "SMOKE-DUST", "CurlSmoke1", "full", 0, 400, 1.2, smoke, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.8 },
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = false,
			}),
		},
	}
end

export type HitCfg = {
	flash: string,
	chip: string,
	ring: string,
	hot: { string },
	ramp: { string },
	heavy: (sfx: string, k: number) -> Layer,
	boss: (sfx: string, k: number) -> Layer,
}

-- Hit trio (flash, chips, ring) + heavy adds one layer, boss one more. Roles stay <= 3 (the extras reuse CORE / SPARKS).
function K.hit(p: string, c: HitCfg, sfx: string, k: number, chips: number, level: number): Layer
	local b = H.hit(p, sfx, k, chips, {
		flash = c.flash,
		chip = c.chip,
		chipNeon = true,
		hot = c.hot,
		ramp = c.ramp,
		third = function(s, kk)
			return em(p .. "_hit_ring" .. s, "RING", c.ring, "low", 0, 450, 5 * kk, c.ramp, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1.2 * kk,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			})
		end,
	})
	if level >= 2 then
		table.insert(b.layers, c.heavy(sfx, k))
	end
	if level >= 3 then
		table.insert(b.layers, c.boss(sfx, k))
	end
	b.dur_ms = 450
	return b
end

-- Merge / summon stings from layer lists (dur in ms).
function K.sting(dur: number, layers: { Layer }): Layer
	return { dur_ms = dur, layers = layers }
end

K.G = G
K.em = em
K.B = B

return K
