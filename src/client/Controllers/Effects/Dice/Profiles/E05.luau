--!strict
-- TEMPORARY profile for E05 Penance: a copy of the old E01 profile until this die gets its own VFX pass.
-- E05 Emberstorm (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns the burn, the detonation timer / radius
-- and every number. Source: _work_vfx\dice\E05\study.json + emitter_build.md. Zero meshes: flame = Spike tongue (emit up,
-- VelocityParallel) over a SoftGlow, swirl = Spiral emitter (one curl direction), rays = outward Streak sparks, embers =
-- Ember, dashed rings = flat RingDash emitters, smoke = short Smoke1 (<= 0.3 s, size 1). Palette: pale gold #FFE48A flash /
-- core -> #FFD33A -> #FF8A00 -> #D73B00 -> dark red #8A2A08 (bright-ground read); never a white stop; flashes are SoftGlow.
-- Epic cap: 5 layers, 6 emitters per beat, Low keeps FLASH + <= 2 non-flash layers. Dropped study layers (no schema-2 slot
-- or cap pressure): every LIGHT, the Highlights (hit flash / spread target), the screen nudge, the die-scale mesh pop.
local E05 = {}

local HOT, GOLD, ORANGE, RED, DARK = "#FFF7A3", "#FFD33A", "#FF8A00", "#D73B00", "#3A1608" -- sheet palette only
local FIRE = { GOLD, ORANGE, RED } -- flame / swirl / embers
local HEAT = { ORANGE, RED, DARK } -- glow ends dark red so it reads on bright ground
local FLASHC = { HOT, GOLD }
local SMOKEC = { "#3A1608", "#2A1006", "#1A0A04" }
local HITC = { GOLD, ORANGE } -- hit / detonate / merge flashes: gold-orange, no pale stop
local RINGC = ORANGE -- ground danger / fill rings
local FLIGHTC = { ORANGE, ORANGE, RED } -- flight draft is orange-red, not yellow

E05.schema = 2
E05.id = "E05"
E05.name = "Penance"
E05.palette = { hot = GOLD, mid = ORANGE, cool = RED }
E05.detonationRadius = 10 -- Config\Dice E05 detonate radius; the live value comes from the event (see wiring notes)

local function em(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = "emitter",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o do
		l[k] = v
	end
	return l
end

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

-- Soft SoftGlow flash, tinted gold, never white.
local function flash(id: string, tier: string, at: number, dur: number, size: number, n: number, o: { [string]: any }?)
	local colors = FLASHC
	local alpha = SOFT(0.3, 0.45, 1)
	if o then
		colors, alpha = o.colors or colors, o.alpha_keys or alpha
	end
	return em(id, "FLASH", if o and o.tex then o.tex else "SoftGlow", tier, at, dur, size, colors, "easeOut", "decay", {
		count = n,
		lifetime = dur / 1000 + 0.02,
		size_start = 0.5 * size,
		alpha_keys = alpha,
		neon = true,
	})
end

-- Soft bloom, grows from a third of its peak.
local function glow(id: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = { size_start = 0.35 * size, alpha_keys = SOFT(0.4, 0.6, 1), neon = true }
	for k, v in o do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, size, HEAT, "outCubic", "linearOut", t)
end

-- Upright flame tongue: a Spike thrown up and aligned to its velocity, one pointed lick.
local function tongue(
	id: string,
	role: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	o: { [string]: any }
)
	local t: { [string]: any } = {
		speed_range = { 1.5, 3.5 },
		spread = 10,
		emit_dir = "Top",
		squash = 0, -- R17: positive squash = thin; Wisp2 is a soft flame blob, 0 keeps it full width
		orient = "VelocityParallel",
		size_keys = { { 0, 0.8 * size }, { 0.35, 1.25 * size }, { 1, 0.2 * size } },
		alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, role, "Wisp2", tier, at, dur, size, { GOLD, ORANGE, RED }, "linearOut", "linearOut", t)
end

local function embers(id: string, tier: string, at: number, dur: number, n: number, o: { [string]: any })
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.5,
		speed_range = { 3, 7 },
		spread = 180,
		accel = { 0, 5, 0 },
		rot = { 0, 360 },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "SPARKS", "Ember", tier, at, dur, 0.5, FIRE, "linearOut", "linearOut", t)
end

-- Flat spinning dashed ring lying just above the floor (flat carrier, rot never 0 / 90).
local function ring(id: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		att_offset = { 0, 1.2, 0 }, -- lifted so the ring is not cut by the ground plate
		rot = { 20, 22 },
		rot_speed = { -40, -25 },
		alpha_keys = SOFT(0.2, 0.35, 1),
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	local tex = t.tex or "RingDash"
	t.tex = nil
	local cols = t.colors or FIRE
	t.colors = nil
	return em(id, "RING", tex, tier, at, dur, size, cols, "outCubic", "linearOut", t)
end

-- Flat ground ring as a decal (always lies on the floor, scales with the beat). Size grows 0 -> size over dur.
local function groundRing(
	id: string,
	tier: string,
	tex: string,
	at: number,
	dur: number,
	size: number,
	sizeC: string,
	alphaC: string
)
	return em(id, "RING", tex, tier, at, dur, size, { RINGC }, sizeC, alphaC, { kind = "decal", anchor = "ground" })
end

-- Hit beat; k grows flash / puff / ring with the enemy (normal 1, heavy 1.4, boss 1.9). sfx = id suffix.
local function hit(sfx: string, k: number, puffs: number, ember: number, ringN: number)
	local s = k ^ 0.85
	local kp = if k >= 1.9 then 1.5 elseif k > 1 then 1.25 else 1 -- ring / puff grow slower than the flash (boss frame clipped)
	local sp = kp ^ 0.85
	local id = if sfx == "" then "" else sfx
	return {
		dur_ms = 600,
		layers = {
			flash(
				"flash" .. id,
				"low",
				0,
				150,
				6.5 * s, -- fix12: bigger star burst
				1 + (if k > 1 then 1 else 0),
				{
					tex = "Star12", -- fix13b: 12-spike star (the 4-arm Sparkle4 read as a soft cross)
					colors = { HOT, ORANGE, ORANGE }, -- fix13e: hot centre fading to orange
					alpha_keys = SOFT(0.2, 0.4, 1),
				}
			),
			em(
				"puff" .. id,
				"SMOKE-DUST",
				"Wisp2",
				"low",
				30,
				300,
				3.6 * sp, -- fix13b: bigger fire puff
				{ ORANGE, ORANGE, RED },
				"outCubic",
				"linearOut",
				{
					count = puffs, -- fix13f: puff outlives the star
					lifetime = 0.6,
					size_start = 3.0 * sp,
					rot = { 7, 330 },
					rot_speed = { -40, 40 },
					speed_range = { 0.5, 2 },
					spread = 180,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } }, -- fix13e: opaque orange cloud
					neon = false,
				}
			),
			em(
				"smoke" .. id,
				"FLASH",
				"SoftGlow",
				"full",
				0,
				300,
				3.0 * sp,
				{ DARK, DARK, DARK },
				"outCubic",
				"decay",
				{
					count = 1, -- fix8: was a dim Smoke1 smudge; now the solid fire body behind the star spikes
					lifetime = 0.5,
					size_keys = { { 0, 3.2 * sp }, { 1, 5.6 * sp } },
					alpha_keys = { { 0, 0.25 }, { 1, 1 } }, -- fix13i: opaque from t0
					neon = false,
				}
			),
			embers("hit_embers" .. id, "full", 100, 500, ember + 6, {
				lifetime = 1.0,
				speed_range = { 3, 8 },
				size_keys = { { 0, 1.8 }, { 1, 0.7 } },
				colors = { ORANGE, ORANGE, RED },
			}),
			ring("ring" .. id, "low", 0, 250 + 50 * (k - 1), 4.4 * sp, {
				count = ringN,
				colors = { ORANGE, ORANGE, RED },
				att_offset = { 0, 0.3, 0 }, -- fix12: on the hit point, not above the flare
				lifetime = 0.25 + 0.05 * (k - 1),
				size_keys = { { 0, 0.5 * sp }, { 1, 4.4 * sp } },
			}),
		},
	}
end

E05.beats = {
	-- Idle (2000 loop): a licking rim flame in a heat halo, embers rise (the point light is dropped).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			tongue("rim_flame", "CORE", "low", 0, 2000, 0.4, {
				count = 1,
				rate = 2,
				lifetime = 1.5,
				att_offset = { 0, 0.8, 0 },
				speed_range = { 0.8, 1.8 },
			}),
			glow("idle_glow", "low", 0, 2000, 2.6, {
				count = 1,
				rate = 1.5,
				lifetime = 2,
				size_start = 1.8,
				alpha_keys = SOFT(0.45, 0.3, 0.45), -- SoftGlow body behind the tongues
				att_offset = { 0, 0.8, 0 },
			}),
			embers("embers", "full", 0, 2000, 1, {
				rate = 2.5,
				lifetime = 1.2,
				speed_range = { 0.6, 1.6 },
				spread = 30,
				emit_dir = "Top",
				att_offset = { 0, 0.8, 0 },
			}),
		},
	},
	-- Fire (320, launch 100): embers gather in, flare + Spiral swirl + glow at the muzzle, a streak fan out.
	fire = {
		dur_ms = 320,
		layers = {
			embers("gather", "full", 0, 100, 4, {
				lifetime = 0.1,
				speed_range = { 6, 10 },
				att_offset = { 0, 1, 0 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
			}),
			flash("flare", "low", 70, 100, 2.0, 1, { alpha_keys = SOFT(0.3, 0.3, 0.6) }),
			em("swirl", "CORE", "Wisp2", "low", 70, 200, 1.0, FIRE, "outCubic", "linearOut", {
				count = 3, -- sheet: exactly five flame puffs, one curl
				lifetime = 0.35,
				size_start = 0.6,
				size_keys = { { 0, 0.6 }, { 1, 1.0 } },
				rot = { 7, 83 },
				rot_speed = { 200, 260 },
				alpha_keys = SOFT(0.3, 0.45, 1),
				neon = true,
			}),
			glow("glow", "low", 70, 250, 3.0, { count = 1, lifetime = 0.4 }),
			em("muzzle", "SPARKS", "Streak", "full", 90, 100, 1.4, { HOT, ORANGE, RED }, "linearOut", "linearOut", {
				count = 2,
				lifetime = 0.15,
				speed_range = { 8, 12 },
				spread = 25,
				squash = -0.8,
				orient = "VelocityParallel",
				neon = true,
			}),
		},
	},
	-- Flight: pale head + Spiral swirl + glow ride the projectile (locked), flame wake aimed back, ember tail in the world.
	flight = {
		dur_ms = 400,
		layers = {
			em("core", "CORE", "HardGlow", "low", 0, 400, 1.2, FLIGHTC, "snap", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.24,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"flight_swirl",
				"CORE",
				"E01_EmberBall2",
				"full",
				0,
				400,
				1.4,
				{ "#FFFFFF", "#FFFFFF", RED },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 14,
					lifetime = 0.44,
					locked_to_part = true,
					rot = { 7, 83 },
					rot_speed = { -240, -160 }, -- gpt4: EmberBall2 swirl reads CCW; spin the other way (sign unverified in Studio)
					alpha_keys = SOFT(0.2, 0.4, 1),
					neon = true,
				}
			),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 400, 3.0, HEAT, "snap", "linearOut", {
				count = 1,
				rate = 9,
				lifetime = 0.5,
				locked_to_part = true,
				alpha_keys = SOFT(0.35, 0.55, 1),
				neon = true,
			}),
			em("wake", "SPARKS", "CometTail", "low", 0, 400, 1.4, { ORANGE, RED, RED }, "snap", "linearOut", {
				rate = 25,
				lifetime = 0.4,
				att_offset = { 0, 0, 1.72 }, -- one-sided tail texture: head end sits on the projectile
				emit_dir = "Front",
				aim = true,
				speed_range = { 0.2, 0.8 },
				spread = 4,
				squash = -0.5,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("ember_tail", "SPARKS", "Ember", "full", 0, 400, 1.0, FLIGHTC, "linearOut", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.8,
				size_keys = { { 0, 0.55 }, { 1, 0 } },
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 6, 12 },
				spread = 35,
				rot = { 0, 360 },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 2, 6, 1),
		heavy = hit("_heavy", 1.4, 3, 10, 1),
		boss = hit("_boss", 1.9, 4, 14, 1),
	},
	-- ability[1] = DETONATION (Wiring.Marker, ground point of the event), [2] = telegraph (5.4-6.0 s), [3] = the 5.4 s fill.
	ability = {
		{
			name = "detonate",
			dur_ms = 700,
			layers = {
				tongue("flame", "CORE", "low", 0, 400, 1.2, {
					count = 2,
					lifetime = 0.3,
					speed_range = { 0.5, 1.5 },
					spread = 40,
					att_offset = { 0, 0.8, 0 },
					colors = { ORANGE, ORANGE, RED },
					alpha_keys = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = false,
				}),
				flash(
					"star",
					"low",
					60,
					100,
					4.0,
					1,
					{ tex = "Sparkle4", colors = HITC, alpha_keys = SOFT(0.45, 0.6, 1) }
				),
				-- ring: 0 -> 9 studs over 60-615 ms (the wiring scales the whole beat by radius / 10)
				groundRing("det_ring", "low", "RingDash", 60, 555, 9, "outCubic", "linearOut"),
				em(
					"streaks",
					"SPARKS",
					"Streak",
					"full",
					70,
					400,
					2.4,
					{ GOLD, ORANGE, RED },
					"linearOut",
					"linearOut",
					{
						emit_dir = "Top",
						count = 8,
						lifetime = 0.4,
						speed_range = { 10, 16 },
						drag = 3,
						squash = -0.8,
						orient = "VelocityParallel",
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Outward",
						neon = true,
					}
				),
				embers("det_embers", "full", 130, 550, 6, { lifetime = 0.8, speed_range = { 3, 9 }, spread = 180 }),
			},
		},
		{
			name = "telegraph",
			dur_ms = 600,
			layers = {
				glow("swell", "low", 0, 600, 3.0, {
					rate = 8,
					lifetime = 0.5,
					size_start = 1.6,
					att_offset = { 0, 0.9, 0 },
				}),
				groundRing("danger_ring", "low", "RingDash", 0, 600, 12, "outCubic", "pulse"),
				tongue(
					"swell_flame",
					"CORE",
					"full",
					0,
					600,
					0.6,
					{ rate = 7, lifetime = 0.6, att_offset = { 0, 0.8, 0 } }
				),
			},
		},
		{
			name = "fill",
			dur_ms = 5400,
			layers = {
				embers("motes", "low", 0, 5400, 1, {
					rate = 8,
					lifetime = 0.8,
					size_keys = { { 0, 1.0 }, { 1, 0.2 } },
					speed_range = { 1, 3 },
					att_offset = { 0, 0.6, 0 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
				}),
				groundRing("fill_ring", "low", "RingDash", 0, 5400, 20, "outCubic", "snap"),
			},
		},
	},
	-- Status (burn on an enemy, server 3 s): flame start, pulsing loop (tick burst at 1.3 s), fade + a short dark puff.
	status = {
		start = {
			dur_ms = 300,
			layers = {
				glow(
					"status_flame_start",
					"full",
					0,
					250,
					1.5,
					{ count = 2, lifetime = 0.25, att_offset = { 0, 0.9, 0 }, alpha_keys = SOFT(0.7, 0.7, 1) }
				),
				tongue(
					"status_core",
					"CORE",
					"low",
					0,
					300,
					0.5,
					{ rate = 7, lifetime = 0.5, att_offset = { 0, 0.8, 0 } }
				),
			},
		},
		loop = {
			dur_ms = 1500,
			loop = true,
			layers = {
				tongue(
					"status_flame",
					"CORE",
					"low",
					0,
					1500,
					0.6,
					{ count = 1, rate = 6, lifetime = 1.0, att_offset = { 0, 0.8, 0 } }
				),
				glow("status_glow", "low", 0, 1500, 1.6, {
					count = 1,
					rate = 2.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = SOFT(0.6, 0.6, 0.6), -- constant floor: no gap at the loop seam
				}),
				embers("status_embers", "full", 0, 1500, 1, {
					rate = 2.5,
					lifetime = 1.2,
					speed_range = { 1, 3 },
					spread = 40,
					emit_dir = "Top",
					att_offset = { 0, 0.8, 0 },
				}),
				embers(
					"tick",
					"full",
					1300,
					200,
					2,
					{ lifetime = 0.5, speed_range = { 2, 5 }, att_offset = { 0, 0.8, 0 } }
				),
			},
		},
		stop = {
			dur_ms = 450,
			layers = {
				tongue(
					"flame_fade",
					"CORE",
					"low",
					0,
					200,
					1.1,
					{ count = 2, lifetime = 0.2, att_offset = { 0, 0.8, 0 } }
				),
				em("smoke_puff", "SMOKE-DUST", "Smoke1", "full", 0, 350, 1.0, SMOKEC, "outExpo", "linearOut", {
					count = 1,
					lifetime = 0.25,
					speed_range = { 0.5, 2 },
					spread = 60,
					att_offset = { 0, 1, 0 },
					neon = false,
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				}),
			},
		},
	},
	-- Merge (650): flat Spiral vortex, gold stars, flare, shock ring, rising motes (the light is dropped).
	merge = {
		dur_ms = 650,
		layers = {
			em("ember_vortex", "RING", "Spiral", "low", 50, 600, 5.6, { ORANGE, RED, RED }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.6,
				flat = true,
				att_offset = { 0, 0.5, 0 },
				rot = { 20, 22 },
				rot_speed = { 180, 220 },
				size_keys = { { 0, 2 }, { 1, 5.6 } },
				alpha_keys = SOFT(0.4, 0.5, 1),
				neon = true,
			}),
			em("stars", "SPARKS", "Sparkle4", "low", 0, 300, 0.9, { HOT, GOLD, ORANGE }, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.3,
				speed_range = { 10, 16 },
				spread = 180,
				rot = { 6, 70 },
				alpha_keys = { { 0, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			flash("merge_flare", "low", 0, 120, 1.6, 1, { colors = HITC, alpha_keys = SOFT(0.65, 0.7, 1) }),
			embers(
				"merge_motes",
				"full",
				80,
				570,
				5,
				{ lifetime = 0.9, speed_range = { 2, 5 }, emit_dir = "Top", spread = 40 }
			),
			em("shockwave", "RING", "Shockwave", "full", 0, 350, 2.5, { GOLD, RED, RED }, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.65, 0.75, 1),
				neon = true,
			}),
		},
	},
	-- Summon (450): flare, flat ground ring, rising embers (the die scale pop is the board's).
	summon = {
		dur_ms = 450,
		layers = {
			flash("summon_flare", "low", 0, 100, 2.4, 1),
			ring("ground_ring", "low", 0, 250, 3.2, {
				tex = "Shockwave",
				count = 1,
				lifetime = 0.25,
				size_keys = { { 0, 1 }, { 1, 3.2 } },
			}),
			embers(
				"summon_embers",
				"full",
				100,
				300,
				5,
				{ lifetime = 0.6, speed_range = { 2, 6 }, emit_dir = "Top", spread = 40 }
			),
			glow("summon_glow", "full", 0, 300, 3.0, { count = 1, lifetime = 0.3, att_offset = { 0, 1, 0 } }),
		},
	},
}

return E05
