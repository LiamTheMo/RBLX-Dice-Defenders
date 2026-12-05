--!strict
-- C01 Pebble, schema 2 (look only; the server owns every number). Source: _work_vfx\dice\C01\study.json (W-029/W-031/W-125).
-- EMITTER-FIRST rebuild (W-155/W-156): zero meshes, no clip. Chips = FxTex_Chip (squash + rot + rot_speed), streaks = Spike,
-- glints = Sparkle4, rings = Shockwave/Ripple/RingDash, dust = Mist/Smoke, mark = Crack decal; the matte ball (W-029) is a
-- matte SoftGlow + CometHead emitter pair. Common cap: 3 roles per beat (emitters of one role are one layer, W-078), live <= 30.
-- Not expressible: a per-emitter speed range (one speed per layer; unequal reads come from size/rot/squash ranges + 2 emitters).
local C01 = {}

local HI, MID, BASE, SMOKE, DARK, WHITE = "#C8CCD2", "#8F949C", "#6B6F76", "#A3A7AD", "#3E4247", "#FFFFFF"

-- "+N%" from the server's per-hit multiplier (Config\Dice vsKind); nil when the hit had no bonus.
function C01.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

local function curves(size: string, alpha: string)
	return { size = size, alpha = alpha }
end

-- One emitter layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, rot_speed, orient, neon).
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
		curves = curves(sizeC, alphaC),
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o do
		l[k] = v
	end
	return l
end

local RAMP = { HI, MID, BASE } -- chip / ball body: pale, mid, dark
local DARKROCK = { BASE, DARK, DARK } -- flight chips: no pale colour (white-spot fix)
local GLINT = { WHITE, HI, MID }
local DUSTY = { SMOKE, MID, DARK } -- smoke: light on top of a dark underlayer

-- Impact: flash + ring pop, chip / glint / streak burst, faceted core. One call per size class.
local function hit(sfx: string, durMs: number, k: number, chips: number, chips2: number, glints: number, speed: number)
	return {
		dur_ms = durMs,
		layers = {
			em(
				"hit_core" .. sfx,
				"SMOKE-DUST",
				"HardGlow",
				"low",
				0,
				160,
				1.4 * k,
				{ MID, MID, BASE },
				"outCubic",
				"linearOut",
				{
					count = 3, -- round grey rock mass (no starburst)
					lifetime = 0.26,
					speed_range = { 0.3, 1.2 },
					spread = 180,
					squash_keys = { { 0, 0.15 }, { 0.5, 0.3 }, { 1, 0.15 } },
					size_keys = { { 0, 0.7 * k }, { 0.4, 1.0 * k }, { 1, 0.8 * k } },
					alpha_keys = { { 0, 0.35 }, { 0.6, 0.5 }, { 1, 1 } },
					rot = { 0, 360 },
					neon = false,
				}
			),
			em(
				"hit_flash" .. sfx,
				"FLASH",
				"SoftGlow",
				"low",
				0,
				60,
				2.2 * k,
				{ WHITE, HI },
				"easeOut",
				"decay",
				{ count = 1, lifetime = 0.14, neon = true }
			),
			em(
				"hit_ripple" .. sfx,
				"FLASH",
				"Ripple",
				"full",
				0,
				220,
				2.4 * k,
				RAMP,
				"outCubic",
				"linearOut",
				{ count = 1, lifetime = 0.22, att_offset = { 0, 1, 0 }, neon = true }
			),
			em("hit_chips" .. sfx, "SPARKS", "HardGlow", "low", 0, 300, 1.0 * k, RAMP, "snap", "linearOut", {
				count = chips,
				lifetime = 0.3,
				speed_range = { speed * 0.5, speed },
				spread = 180,
				squash_keys = { { 0, 0.15 }, { 0.5, 0.25 }, { 1, 0.15 } },
				size_keys = { { 0, 1.0 * k }, { 1, 0.35 * k } },
				rot = { 0, 360 },
				accel = { 0, -12, 0 },
				drag = 2,
				neon = false,
			}),
			em("hit_chunk" .. sfx, "SPARKS", "HardGlow", "full", 0, 300, 0.55 * k, RAMP, "snap", "linearOut", {
				count = chips2,
				lifetime = 0.26,
				speed_range = { speed * 0.3, speed * 0.7 },
				spread = 180,
				squash_keys = { { 0, 0.2 }, { 1, 0.15 } },
				size_keys = { { 0, 0.55 * k }, { 1, 0.15 * k } },
				rot = { 0, 360 },
				accel = { 0, -12, 0 },
				drag = 2,
				neon = false,
			}),
			em(
				"hit_glints" .. sfx,
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				260,
				0.9,
				GLINT,
				"linearOut",
				"linearOut",
				{ count = glints, lifetime = 0.25, speed = speed * 0.8, spread = 180, rot = { 0, 90 }, neon = true }
			),
		},
	}
end

C01.schema = 2
C01.id = "C01"
C01.name = "Pebble"
C01.palette = { hot = HI, mid = MID, cool = BASE }
C01.beats = {
	idle = {
		dur_ms = 1000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "Crack", "full", 0, 1000, 2.6, { BASE, MID, BASE }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = false,
			}),
			em("idle_halo", "GLOW", "SoftGlow", "full", 0, 1000, 3.2, { MID, BASE, BASE }, "easeOut", "snap", {
				rate = 4,
				lifetime = 1.6,
				size_start = 2,
				alpha_keys = { { 0, 1 }, { 0.4, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"idle_glints",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				1000,
				0.3,
				GLINT,
				"pulse",
				"pulse",
				{ rate = 3, lifetime = 0.5, speed = 0.4, spread = 90, neon = true }
			),
		},
	},
	fire = {
		dur_ms = 350,
		layers = {
			em(
				"fire_crack",
				"GLOW",
				"Crack",
				"low",
				0,
				250,
				2.4,
				{ MID, HI, WHITE },
				"outCubic",
				"pulse",
				{ count = 1, lifetime = 0.25, neon = true }
			),
			em(
				"fire_halo",
				"GLOW",
				"SoftGlow",
				"full",
				80,
				250,
				2.6,
				{ HI, MID, BASE },
				"easeOut",
				"pulse",
				{ count = 1, lifetime = 0.22, neon = true }
			),
			em("fire_chips", "SMOKE-DUST", "Chip", "low", 60, 290, 0.3, RAMP, "snap", "linearOut", {
				count = 5,
				lifetime = 0.28,
				speed = 1.6,
				spread = 50,
				squash = 0.4,
				rot = { 0, 90 },
				rot_speed = { 90, 260 },
				neon = false,
			}),
			em(
				"fire_dust",
				"SMOKE-DUST",
				"Mist",
				"full",
				40,
				300,
				1.1,
				DUSTY,
				"outExpo",
				"linearOut",
				{ count = 3, lifetime = 0.3, speed = 0.8, spread = 40, neon = false }
			),
			em(
				"fire_glints",
				"SPARKS",
				"Sparkle4",
				"full",
				100,
				250,
				0.35,
				GLINT,
				"linearOut",
				"linearOut",
				{ count = 4, lifetime = 0.25, speed = 2, spread = 60, neon = true }
			),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			-- round grey rock head (HardGlow) + soft halo + chips + dust trail, all riding the projectile
			em("flight_head", "CORE", "HardGlow", "low", 0, 400, 1.1, { MID, BASE, BASE }, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true,
				squash = 0, -- round ball, not an oval
				alpha_keys = { { 0, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }, -- no white hot spot
				neon = false,
			}),
			em("flight_ball", "CORE", "SoftGlow", "full", 0, 400, 1.9, { MID, BASE, BASE }, "snap", "linearOut", {
				rate = 20,
				lifetime = 0.25,
				locked_to_part = true,
				alpha_keys = { { 0, 0.75 }, { 0.5, 0.8 }, { 1, 1 } }, -- no pale centre (white oval)
				neon = false,
			}),
			em("flight_core", "CORE", "SoftGlow", "full", 0, 400, 0.6, { BASE, DARK, DARK }, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.2,
				locked_to_part = true, -- centred (no att_offset): one shaded ball, not a second bulb
				alpha_keys = { { 0, 0.3 }, { 0.7, 0.4 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_chips", "SPARKS", "HardGlow", "full", 0, 400, 0.55, DARKROCK, "snap", "linearOut", {
				rate = 16,
				lifetime = 0.2,
				locked_to_part = true,
				emit_dir = "Back", -- trails right behind the head
				speed_range = { 2, 4 },
				spread = 25,
				squash_keys = { { 0, 0.6 }, { 1, 0.5 } }, -- chunky rock, not an oval
				size_keys = { { 0, 0.55 }, { 1, 0.2 } },
				rot = { 0, 360 },
				neon = false,
			}),
			em("flight_chip2", "SPARKS", "HardGlow", "full", 0, 400, 0.35, DARKROCK, "snap", "linearOut", {
				rate = 10,
				lifetime = 0.2,
				locked_to_part = true,
				emit_dir = "Back",
				speed_range = { 2, 4 },
				spread = 30,
				squash_keys = { { 0, 0.6 }, { 1, 0.5 } },
				size_keys = { { 0, 0.38 }, { 1, 0.14 } },
				rot = { 0, 360 },
				neon = false,
			}),
			em("flight_smoke", "SMOKE-DUST", "Smoke2", "low", 0, 400, 1.0, DUSTY, "outExpo", "linearOut", {
				rate = 25,
				lifetime = 0.3,
				speed = 0.3,
				spread = 30,
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 2, 1, 5, 12),
		heavy = hit("_heavy", 450, 1.2, 2, 2, 5, 5.5),
		boss = hit("_boss", 500, 1.6, 3, 1, 5, 4.5),
	},
	ability = {
		{
			name = "grunt_bonus",
			dur_ms = 600,
			layers = {
				em("proc_chip", "SPARKS", "HardGlow", "low", 0, 350, 1.8, RAMP, "snap", "linearOut", {
					count = 1,
					lifetime = 0.35,
					speed_range = { 5, 9 },
					emit_dir = "Left", -- one chip left, one right (no downward drift)
					spread = 20,
					squash_keys = { { 0, 0.15 }, { 1, 0.15 } },
					size_keys = { { 0, 1.8 }, { 1, 0.2 } },
					rot = { 0, 360 },
					neon = false,
				}),
				em("proc_chip2", "SPARKS", "HardGlow", "full", 0, 350, 1.0, RAMP, "snap", "linearOut", {
					count = 1,
					lifetime = 0.3,
					speed_range = { 3, 6 },
					emit_dir = "Right",
					spread = 20,
					squash_keys = { { 0, 0.2 }, { 1, 0.15 } },
					size_keys = { { 0, 1.0 }, { 1, 0.16 } },
					rot = { 0, 360 },
					neon = false,
				}),
				em(
					"proc_streaks",
					"SPARKS",
					"Streak",
					"full",
					0,
					300,
					0.5,
					{ HI, MID, BASE },
					"linearOut",
					"linearOut",
					{
						count = 2,
						lifetime = 0.2,
						speed = 7,
						spread = 180, -- short soft streaks trailing the chips outward
						squash = 0.5,
						orient = "VelocityParallel",
						neon = true,
					}
				),
				em(
					"proc_glow",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					450,
					0.75,
					{ MID, MID, BASE },
					"easeOut",
					"snap",
					{ count = 1, lifetime = 0.35, alpha_keys = { { 0, 0.75 }, { 0.5, 0.8 }, { 1, 1 } }, neon = true }
				),
			},
		},
	},
	status = {
		-- The hit mark (no status on C01): DiceWiring plays this stage on every landed hit.
		start = {
			dur_ms = 2500,
			layers = {
				{
					id = "status_crack_mark",
					role = "DECAL",
					kind = "decal",
					tier = "low",
					texture = "FxTex_Crack",
					start_ms = 0,
					dur_ms = 2500,
					curves = curves("outCubic", "snap"),
					colors = { MID },
					size_studs = { 4, 1, 4 }, -- the Crack texture fills ~40% of its square: 4 draws a ~1.6 stud crack
					count = 0,
					anchor = "ground",
				},
				em("status_puff", "SMOKE-DUST", "Mist", "full", 0, 700, 1.8, DUSTY, "outExpo", "linearOut", {
					count = 6,
					lifetime = 0.8,
					speed = 0.6,
					spread = 80,
					att_offset = { 0, 0.9, 0 },
					neon = false,
				}),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em(
				"merge_ring",
				"RING",
				"Shockwave",
				"low",
				0,
				300,
				4,
				RAMP,
				"outCubic",
				"linearOut",
				{ count = 1, lifetime = 0.3, att_offset = { 0, 1.8, 0 }, neon = true }
			),
			em("merge_dash", "RING", "RingDash", "full", 0, 300, 3, GLINT, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				rot = { 0, 90 },
				rot_speed = { 60, 360 },
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
			em(
				"merge_glints",
				"SPARKS",
				"Sparkle4",
				"low",
				0,
				350,
				0.4,
				GLINT,
				"linearOut",
				"linearOut",
				{ count = 6, lifetime = 0.3, speed = 6, spread = 180, rot = { 0, 90 }, neon = true }
			),
			em("merge_chips", "SPARKS", "Chip", "full", 0, 350, 0.35, RAMP, "snap", "linearOut", {
				count = 5,
				lifetime = 0.3,
				speed = 4,
				spread = 180,
				squash = 0.45,
				rot = { 0, 360 },
				rot_speed = { -300, 300 },
				neon = false,
			}),
		},
	},
	summon = {
		dur_ms = 300,
		layers = {
			em(
				"summon_smoke",
				"SMOKE-DUST",
				"Smoke1",
				"low",
				0,
				300,
				1.6,
				DUSTY,
				"outExpo",
				"linearOut",
				{ count = 3, lifetime = 0.35, speed = 0.8, spread = 80, neon = false }
			),
			em(
				"summon_mist",
				"SMOKE-DUST",
				"Mist",
				"full",
				0,
				300,
				1.4,
				DUSTY,
				"outExpo",
				"linearOut",
				{ count = 2, lifetime = 0.35, spread = 80, neon = false }
			),
			em("summon_chips", "SPARKS", "Chip", "low", 0, 300, 0.4, RAMP, "snap", "linearOut", {
				count = 5,
				lifetime = 0.3,
				speed = 2.5,
				spread = 60,
				squash = 0.45,
				rot = { 0, 360 },
				rot_speed = { -250, 250 },
				neon = false,
			}),
			em(
				"summon_ripple",
				"RING",
				"Ripple",
				"full",
				0,
				250,
				2.2,
				RAMP,
				"outCubic",
				"linearOut",
				{ count = 1, lifetime = 0.25, att_offset = { 0, 1.1, 0 }, neon = true }
			),
		},
	},
}

return C01
