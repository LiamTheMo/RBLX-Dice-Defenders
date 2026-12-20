--!strict
-- Shorthand layer builders of the grand World 1 Epic / Rare profiles E01-E03, R01-R04 (pure data, no Instances) plus the rarity-scaled
-- merge / summon stings. Wraps W1CommonsBuild.em; every wrapper only fills the schema-2 boilerplate (curves, count, lifetime).
local B = require(script.Parent.W1CommonsBuild)
local em = B.em

local G = {}
G.em = em
G.decal = B.decal
G.light = B.light

type L = { [string]: any }

local function with(l: L, o: L?): L
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

-- Flat expanding ring (kit Meteor Spawn / Parry burst rings): dur ms, size = final studs.
function G.ring(id: string, tex: string, tier: string, at: number, dur: number, size: number, colors: { string }, o: L?): L
	return em(id, "RING", tex, tier, at, dur, size, colors, "outCubic", "linearOut", with({
		count = 1,
		lifetime = dur / 1000,
		size_start = size * 0.3,
		orient = "VelocityPerpendicular",
		emit_dir = "Top",
		neon = true,
	}, o))
end

-- Flat plate that turns (kit Summoning Free `Rotating`, TargetCircle): fades in and out.
function G.plate(id: string, tex: string, tier: string, at: number, dur: number, size: number, colors: { string }, spin: number, o: L?): L
	return em(id, "RING", tex, tier, at, dur, size, colors, "linearOut", "linearOut", with({
		count = 1,
		lifetime = dur / 1000,
		size_start = size * 0.6,
		rot_speed = { spin, spin },
		orient = "VelocityPerpendicular",
		emit_dir = "Top",
		alpha_keys = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
		neon = true,
	}, o))
end

-- 0.2 s flash sprite.
function G.flash(id: string, tex: string, tier: string, at: number, size: number, colors: { string }, o: L?): L
	return em(id, "FLASH", tex, tier, at, 220, size, colors, "easeOut", "decay", with({
		count = 1,
		lifetime = 0.2,
		size_start = size * 0.4,
		neon = true,
	}, o))
end

-- Omnidirectional pop-and-stop burst (kit burst sparks: drag 5). life seconds.
function G.burst(id: string, tex: string, tier: string, at: number, life: number, count: number, speed: number, size: number, colors: { string }, o: L?): L
	return em(id, "SPARKS", tex, tier, at, math.floor(life * 1000), size, colors, "snap", "linearOut", with({
		count = count,
		lifetime = life,
		speed = speed,
		drag = 5,
		spread = 180,
		rot = { 0, 90 },
		rot_speed = { 90, 260 },
		neon = true,
	}, o))
end

-- Soft glow wash.
function G.glow(id: string, tex: string, tier: string, at: number, dur: number, size: number, colors: { string }, o: L?): L
	return em(id, "GLOW", tex, tier, at, dur, size, colors, "easeOut", "linearOut", with({
		count = 1,
		lifetime = dur / 1000,
		size_start = size * 0.4,
		alpha_keys = { { 0, 0.5 }, { 1, 1 } },
		neon = true,
	}, o))
end

-- Continuous stream of one role (rate per second for dur ms).
function G.stream(id: string, role: string, tex: string, tier: string, at: number, dur: number, rate: number, speed: number, size: number, colors: { string }, o: L?): L
	return em(id, role, tex, tier, at, dur, size, colors, "easeOut", "linearOut", with({
		rate = rate,
		lifetime = math.min(dur / 1000, 0.6),
		speed = speed,
		spread = 20,
		neon = role ~= "SMOKE-DUST",
	}, o))
end

-- Rarity-scaled merge sting. c = { ramp, glint, ring, mote, plate? }; tier "E" (two rings + turning plate + motes + flash) or "R" (one ring + motes).
function G.merge(p: string, tier: string, c: L): L
	local ramp, glint = c.ramp, c.glint
	if tier == "E" then
		return {
			dur_ms = 540,
			layers = {
				G.ring(p .. "_mg_ring", c.ring, "low", 0, 400, 6, ramp, { att_offset = { 0, 1.8, 0 } }),
				G.ring(p .. "_mg_ring2", c.ring, "full", 120, 400, 4, { glint, ramp[1], ramp[2] }, { att_offset = { 0, 1.8, 0 } }),
				G.plate(p .. "_mg_plate", c.plate or c.ring, "low", 0, 500, 5, ramp, 90, { att_offset = { 0, -1.9, 0 } }),
				G.burst(p .. "_mg_motes", c.mote, "full", 0, 0.5, 6, 7, 0.45, { glint, ramp[1], ramp[3] }, { emit_dir = "Top", spread = 70 }),
				G.flash(p .. "_mg_flash", "Star4", "low", 0, 2.6, { glint, ramp[1], ramp[2] }, { att_offset = { 0, 1.5, 0 } }),
			},
		}
	end
	return {
		dur_ms = 420,
		layers = {
			G.ring(p .. "_mg_ring", c.ring, "low", 0, 300, 4, ramp, { att_offset = { 0, 1.8, 0 } }),
			G.burst(p .. "_mg_motes", c.mote, "low", 0, 0.4, 4, 6, 0.4, { glint, ramp[1], ramp[3] }),
		},
	}
end

-- Rarity-scaled summon sting (the new die lands): Epic gets a turning plate + glow + motes, Rare a glow + motes.
function G.summon(p: string, tier: string, c: L): L
	local ramp = c.ramp
	if tier == "E" then
		return {
			dur_ms = 450,
			layers = {
				G.plate(p .. "_sm_plate", c.plate or c.ring, "low", 0, 450, 4.4, ramp, -70, { att_offset = { 0, -1.9, 0 } }),
				G.glow(p .. "_sm_glow", "SoftGlow", "low", 0, 350, 3.2, ramp),
				G.burst(p .. "_sm_motes", c.mote, "full", 0, 0.45, 5, 3, 0.4, ramp, { emit_dir = "Top", spread = 60 }),
			},
		}
	end
	return {
		dur_ms = 420,
		layers = {
			G.glow(p .. "_sm_glow", "SoftGlow", "low", 0, 300, 2.4, ramp),
			G.burst(p .. "_sm_motes", c.mote, "low", 0, 0.4, 3, 2.5, 0.4, ramp, { spread = 60 }),
		},
	}
end

-- Basic-shot flight (400 ms): head sprite, a tail sprite of the die's own, trailing motes. Every layer rides the bolt, aimed Front with
-- the trail offset behind the head (memory vfx-trail-orientation-rule). c = { head, headSize, headOrient?, headSpin?, tail, tailSize, tailSq?,
-- mote, moteSize?, hot, ramp }.
function G.flight(c: L): L
	local head: L = {
		count = 1,
		rate = 20,
		lifetime = 0.25,
		speed = 1.5,
		emit_dir = "Front",
		orient = c.headOrient,
		locked_to_part = true,
		aim = true,
		alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
		neon = true,
	}
	if c.headSpin then
		head.rot_speed = { c.headSpin, c.headSpin }
	end
	return {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", c.head, "low", 0, 400, c.headSize, c.hot, "snap", "linearOut", head),
			em("fl_tail", "TRAIL", c.tail, "low", 0, 400, c.tailSize, c.ramp, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = c.tailSize * 0.65,
				squash = c.tailSq or -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, c.tailOffset or 3.3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_motes", "SPARKS", c.mote, "full", 0, 400, c.moteSize or 0.3, c.hot, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = true,
			}),
		},
	}
end

return G
