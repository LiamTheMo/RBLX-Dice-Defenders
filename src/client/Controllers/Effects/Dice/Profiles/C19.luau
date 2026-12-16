--!strict
-- TEMPORARY profile for C19 Mender: a copy of the old C09 profile until this die gets its own VFX pass.
-- C19 Wager (Common), schema 2, EMITTER-FIRST (W-155): look only, the server owns every number. Source:
-- _work_vfx\dice\C19\study.json + emitter_build.md. Zero meshes: the coin is a flipping gold-rim + cream emblem emitter pair
-- (squash_keys fake the spin), the mini-dice are tinted square sprites with Pips4 / Pips5 over them, the hit is a spiky Burst
-- with Streak rays and Star5 stars, the merge ring is a flat RingThick. Common cap: 3 roles per beat, <= 6 emitters, live <= 30.
-- Palette: violet #7A3FB5, gold #F4D03F, pink #FF5CA8, cream #FFF6DD flash, smoke #C9C9C4; no white colour stops.
-- Not expressible: the roll digit (badge text is static; the badge here is a plate with "?"), hit bucket scaling (hit scale is
-- normal / heavy / boss only; normal is authored at about bucket 4). See emitter_build.md for the wiring needs.
local C19 = {}

local FLASH, GOLD, PINK, VIOLET, LAV, DARK, CREAM, SMOKE =
	"#FFF6DD", "#F4D03F", "#FF5CA8", "#7A3FB5", "#B27CFF", "#4A2478", "#FEE5B3", "#C9C9C4"
local AMBER = "#C98F1E"
local COIN = { GOLD, GOLD, AMBER } -- thick gold rim

local AURA = { LAV, VIOLET, DARK } -- violet glow body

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
		texture = if tex:sub(1, 1):lower() == tex:sub(1, 1) then tex else "FxTex_" .. tex, -- builtin keys (square) stay bare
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

local FLIP = { { 0, 0.05 }, { 0.5, 0.75 }, { 1, 0.05 } } -- coin turning about its up axis: round -> edge-on -> round

-- One hit beat; k grows the burst with the enemy (normal 1, heavy 1.25, boss 1.45), rays / stars with it.
local function hit(sfx: string, k: number, rays: number, stars: number)
	return {
		dur_ms = 500,
		layers = {
			em(
				"hit_burst" .. sfx,
				"CORE",
				"C09_Burst",
				"low",
				0,
				120,
				2.6 * k,
				{ PINK, PINK, VIOLET }, -- r13b: pink burst, not a cream ball
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					rot = { 0, 360 },
					rot_speed = { 0, 0 },
					size_keys = { { 0, 1.0 * k }, { 0.4, 2.6 * k }, { 1, 1.8 * k } },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
					att_offset = { 0, 1, 0 },
					neon = true,
				}
			),
			-- pink under-glow: bright-ground read behind the burst
			em(
				"hit_glow" .. sfx,
				"CORE",
				"SoftGlow",
				"full",
				0,
				350,
				2.1 * k,
				{ PINK, PINK, VIOLET },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.35,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.8 }, { 0.5, 0.85 }, { 1, 1 } },
					neon = false, -- r13i: additive pink over the gold 6 washed it cream
				}
			), -- rays: unequal streaks fanned over the hit
			em(
				"hit_rays" .. sfx,
				"SPARKS",
				"Streak",
				"low",
				30,
				300,
				1.5 * k,
				{ PINK, PINK, GOLD },
				"linearOut",
				"linearOut",
				{
					count = rays,
					lifetime = 0.5,
					speed_range = { 6 * k, 11 * k },
					spread = 180,
					drag = 4,
					squash = -0.7,
					orient = "VelocityParallel",
					rot = { 0, 360 },
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"hit_stars" .. sfx,
				"SPARKS",
				"C09_Star5",
				"full",
				50,
				450,
				1.0 * k,
				{ GOLD, GOLD, PINK },
				"easeOut",
				"linearOut",
				{
					count = stars,
					lifetime = 0.7,
					speed_range = { 3 * k, 8 * k },
					spread = 180,
					rot = { -30, 30 },
					rot_speed = { -180, 180 },
					accel = { 0, 0, 0 },
					size_keys = if stars <= 2
						then { { 0, 0.4 * k }, { 0.4, 0.8 * k }, { 1, 0.2 * k } } -- r13b: normal hits show 2 gold stars
						else { { 0, 0.5 * k }, { 0.4, 1.0 * k }, { 1, 0.2 * k } },
					att_offset = { 0, 1, 0 },
					neon = true,
				}
			),
			-- r13c: id kept (was an invisible ring); now the pink "7" numeral popup (wager roll)
			em(
				"hit_ring" .. sfx,
				"CORE",
				"C09_Numeral4", -- r17: solid gold 6
				"full",
				0,
				380,
				2.2 * k,
				{ GOLD, GOLD, AMBER },
				"backOut",
				"linearOut",
				{
					count = 1,
					lifetime = 0.4,
					speed = 0.01,
					spread = 0,
					rot = { -8, 8 },
					att_offset = { 0, 0.8, 0 },
					size_keys = { { 0, 0.8 * k }, { 0.3, 2.2 * k }, { 1, 1.4 * k } },
					alpha_keys = { { 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 } },
					neon = false,
				}
			),
		},
	}
end

C19.schema = 2
C19.id = "C19"
C19.name = "Mender"
C19.palette = { hot = FLASH, mid = GOLD, cool = VIOLET }
C19.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 2000, 3.6, AURA, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_start = 2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.85 }, { 0.4, 0.7 }, { 1, 1 } },
				neon = true,
			}),
			-- a gold glint now and then: the stake on the table
			em(
				"idle_glints",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				2000,
				1.0,
				{ GOLD, GOLD, PINK },
				"linearOut",
				"linearOut",
				{
					rate = 1.5,
					lifetime = 2,
					speed_range = { 0.3, 0.9 },
					spread = 60,
					rot = { 10, 70 },
					size_keys = { { 0, 0.03 }, { 1, 0.03 } }, -- stray cross killed, id kept
					alpha_keys = { { 0, 1 }, { 1, 1 } },
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}
			),
		},
	},
	fire = {
		dur_ms = 240,
		layers = {
			-- gather: a violet glow that contracts onto the top face
			em(
				"fire_glow_gather",
				"GLOW",
				"SoftGlow",
				"low",
				0,
				150,
				2.2,
				{ VIOLET, VIOLET, DARK },
				"easeIn",
				"linearOut",
				{
					count = 1,
					rate = 0,
					lifetime = 0.15,
					size_keys = { { 0, 2.2 }, { 1, 0.5 } },
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.55 }, { 0.6, 0.65 }, { 1, 1 } },
					neon = true,
				}
			), -- flick flash: spiky burst, hot cream -> pink
			em(
				"fire_core_flick",
				"FLASH",
				"C09_Burst",
				"low",
				40,
				150,
				0.8,
				{ GOLD, GOLD, AMBER },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.15,
					rot = { 0, 360 },
					size_keys = { { 0, 0.4 }, { 0.4, 0.8 }, { 1, 0.5 } }, -- sheet: a small gold flick
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					att_offset = { 0, 1, 0 },
					neon = true,
				}
			),
			em(
				"fire_sparks_flick",
				"SPARKS",
				"Streak",
				"full",
				40,
				200,
				0.5,
				{ GOLD, GOLD, PINK },
				"linearOut",
				"linearOut",
				{
					count = 2,
					lifetime = 0.35,
					speed_range = { 3, 7 },
					spread = 16,
					drag = 2,
					squash = -0.7,
					orient = "VelocityParallel",
					att_offset = { 0, 1.1, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	flight = {
		-- every emitter rides the coin (locked_to_part); window ~ the default 350 ms flight
		dur_ms = 350,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			-- coin: gold rim disc (anchor; CoinEmblem is a solid disc with pip holes) + cream face on top; flip never goes edge-on (squash <= 0.3, R17)
			em("flight_coin", "CORE", "C09_CoinEmblem", "low", 0, 350, 1.44, COIN, "snap", "linearOut", {
				count = 1,
				rate = 0,
				lifetime = 0.35,
				locked_to_part = true,
				squash_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 0.5 } },
				rot = { 10, 30 },
				rot_speed = { 300, 540 },
				alpha_keys = { { 0, 0.05 }, { 0.7, 0.1 }, { 1, 0.5 } },
				neon = false,
			}),
			-- non-rotating pink aura so the coin is never blank, and a thick pink ribbon behind it
			em(
				"flight_glow",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				350,
				3.6,
				{ VIOLET, VIOLET, DARK },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 0,
					lifetime = 0.35,
					locked_to_part = true,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"flight_trail",
				"SPARKS",
				"CometTail",
				"low",
				0,
				350,
				2.6,
				{ PINK, PINK, VIOLET },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 0,
					lifetime = 0.3,
					locked_to_part = true,
					att_offset = { 0, 0, 3.8 }, -- r13b: one-sided tapered tail (was a symmetric Streak lens)
					speed_range = { 0.2, 0.5 },
					spread = 3,
					squash = -0.8,
					orient = "VelocityParallel",
					aim = true,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.45 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 1, 3, 2),
		heavy = hit("_heavy", 1.25, 6, 3),
		boss = hit("_boss", 1.45, 10, 4),
	},
	ability = {
		{
			name = "wager_roll", -- the roll readout: a plate on the enemy (the digit is static text here, see emitter_build.md)
			dur_ms = 620,
			layers = {
				{
					id = "hit_numeral_badge",
					role = "BADGE",
					kind = "badge",
					tier = "low",
					texture = "FxTex_BadgePlate",
					start_ms = 0,
					dur_ms = 560,
					curves = { size = "backOut", alpha = "snap" },
					colors = { GOLD, GOLD }, -- r13c: gold badge (sheet #F4D03F)
					size_studs = { 2.6, 2.6, 2.6 },
					text = "?",
					count = 0,
					anchor = "enemy",
				},
				-- gather flicker over the enemy while the number rolls (20 Hz)
				em(
					"roll_flicker",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					150,
					2.0,
					{ LAV, VIOLET, DARK },
					"snap",
					"linearOut",
					{
						count = 1,
						rate = 0,
						lifetime = 0.15,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		{
			-- die-face settle (design sec. 5 resolve): gold face + pips pop on the top face (~120 ms hold), then dissolve (~400 ms)
			name = "settle",
			dur_ms = 520,
			layers = {
				em(
					"settle_face",
					"CORE",
					"square",
					"low",
					0,
					520,
					1.8,
					{ GOLD, GOLD, AMBER },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						flat = true,
						att_offset = { 0, 1.1, 0 },
						size_keys = { { 0, 1.2 }, { 0.25, 1.8 }, { 1, 1.5 } },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
						neon = false,
					}
				),
				em(
					"settle_pips",
					"CORE",
					"C09_Pips4",
					"full",
					0,
					520,
					1.5,
					{ FLASH, FLASH, CREAM },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						flat = true,
						att_offset = { 0, 1.15, 0 },
						size_keys = { { 0, 1.0 }, { 0.25, 1.5 }, { 1, 1.3 } },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"settle_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					400,
					2.6,
					{ PINK, VIOLET, DARK },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						att_offset = { 0, 1.1, 0 },
						alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
		{
			-- high-bucket variant (wiring: Wg 5-6 plays this, Wg 1-4 plays settle): same beat with the Pips5 face; was: gold face + pips pop on the top face (~120 ms hold), then dissolve (~400 ms)
			name = "settle_high",
			dur_ms = 520,
			layers = {
				em(
					"settle_face_hi",
					"CORE",
					"square",
					"low",
					0,
					520,
					1.8,
					{ GOLD, GOLD, AMBER },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						flat = true,
						att_offset = { 0, 1.1, 0 },
						size_keys = { { 0, 1.2 }, { 0.25, 1.8 }, { 1, 1.5 } },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
						neon = false,
					}
				),
				em(
					"settle_pips_hi",
					"CORE",
					"C09_Pips5",
					"full",
					0,
					520,
					1.5,
					{ FLASH, FLASH, CREAM },
					"backOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						flat = true,
						att_offset = { 0, 1.15, 0 },
						size_keys = { { 0, 1.0 }, { 0.25, 1.5 }, { 1, 1.3 } },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"settle_glow_hi",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					400,
					2.6,
					{ PINK, VIOLET, DARK },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.5,
						att_offset = { 0, 1.1, 0 },
						alpha_keys = { { 0, 0.45 }, { 0.5, 0.6 }, { 1, 1 } },
						neon = true,
					}
				),
			},
		},
	},
	status = {
		-- A violet-pink afterglow where the numeral sits (the draft has no status mark; kept visible per R12, droppable).
		start = {
			dur_ms = 800,
			layers = {
				em(
					"status_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					400,
					1.0,
					{ VIOLET, VIOLET, DARK },
					"outCubic",
					"linearOut",
					{
						count = 1,
						rate = 0,
						lifetime = 0.8,
						size_start = 0.5,
						att_offset = { 0, 0.9, 0 },
						alpha_keys = { { 0, 0.95 }, { 0.5, 0.97 }, { 1, 1 } },
						neon = true,
					}
				),
				-- the rolled numeral (1..6) on the hit, 500-800 ms: text comes from ctx.badgeText only (no static digit)
				{
					id = "status_numeral",
					role = "BADGE",
					kind = "text",
					tier = "full",
					start_ms = 500,
					dur_ms = 300,
					curves = { size = "backOut", alpha = "snap" },
					colors = { GOLD, VIOLET },
					size_studs = { 1.6, 0.4, 1.6 },
					count = 0,
					anchor = "enemy",
				},
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			-- flat grey ring that opens wide (0.5 -> 5 studs, doubled)
			em(
				"merge_ring",
				"RING",
				"RingThick",
				"low",
				0,
				300,
				5,
				{ SMOKE, SMOKE, "#8C84A0" },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					speed = 0.01,
					spread = 0,
					orient = "VelocityPerpendicular",
					upright = true,
					att_offset = { 0, 1.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"merge_stars",
				"SPARKS",
				"C09_Star5",
				"low",
				0,
				300,
				1.7,
				{ GOLD, GOLD, GOLD },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.5,
					speed_range = { 6, 10 },
					spread = 180,
					rot = { -30, 30 },
					rot_speed = { -180, 180 },
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}
			),
		},
	},
	summon = {
		dur_ms = 400,
		layers = {
			-- two mini-dice drop 2.5 studs onto the top face: gold (4 pips) and pink (5 pips)
			em("summon_mini_dice", "CORE", "square", "low", 0, 300, 1.6, { GOLD, GOLD, AMBER }, "snap", "linearOut", {
				count = 1,
				lifetime = 0.3,
				speed = 0.01,
				accel = { 0, -55, 0 },
				rot = { 0, 20 },
				rot_speed = { 300, 400 },
				att_offset = { -0.6, 3.5, 0 },
				alpha_keys = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } },
				neon = false,
			}),
			em(
				"summon_mini_dice2",
				"CORE",
				"square",
				"low",
				0,
				300,
				1.4,
				{ PINK, PINK, "#B03070" },
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					speed = 0.01,
					accel = { 0, -55, 0 },
					rot = { 20, 45 },
					rot_speed = { -400, -300 },
					att_offset = { 0.6, 3.2, 0 },
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } },
					neon = false,
				}
			),
			em(
				"summon_pips4",
				"CORE",
				"C09_Pips4",
				"full",
				0,
				300,
				1.3,
				{ FLASH, FLASH, CREAM },
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					speed = 0.01,
					accel = { 0, -55, 0 },
					rot = { 0, 20 },
					rot_speed = { 300, 400 },
					att_offset = { -0.6, 3.5, 0 },
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"summon_pips5",
				"CORE",
				"C09_Pips5",
				"full",
				0,
				300,
				1.1,
				{ FLASH, FLASH, CREAM },
				"snap",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					speed = 0.01,
					accel = { 0, -55, 0 },
					rot = { 20, 45 },
					rot_speed = { -400, -300 },
					att_offset = { 0.6, 3.2, 0 },
					alpha_keys = { { 0, 0.05 }, { 0.8, 0.1 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"summon_sparks",
				"SPARKS",
				"Streak",
				"full",
				300,
				100,
				1.2,
				{ GOLD, GOLD, PINK },
				"linearOut",
				"linearOut",
				{
					count = 3,
					lifetime = 0.4,
					speed_range = { 3, 7 },
					spread = 180,
					squash = -0.7,
					orient = "VelocityParallel",
					att_offset = { 0, 1.1, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"summon_glow",
				"GLOW",
				"SoftGlow",
				"full",
				300,
				100,
				4,
				{ PINK, VIOLET, DARK },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1.1, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
}

return C19
