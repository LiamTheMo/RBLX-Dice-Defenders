--!strict
-- TEMPORARY profile for E08 Dissonance: a copy of the old E13 profile until this die gets its own VFX pass.
-- E08 Mint (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns the payout period and the Mp amount.
-- Source: _work_vfx\dice\E08\study.json + emitter_build.md. Zero meshes, zero beams: the coin is a flat HardGlow oval
-- (squash 0.5 -> 1.0, a tumble) over a bigger darker rim oval, glows are SoftGlow, spikes are VelocityParallel Streaks, the
-- timer is a flat RingThick on the die top plus motes drawn inward. Overgrowth recipe: three-key ramps, no white stop
-- (flash ramps start in a tint of the die colours, alpha capped ~0.7), unequal size / rot / speed, short dark smoke only.
-- Palette (study): base #2E8B57, coin #F4D35E, mint #A8F0B8, smoke #14402A; HI tints are a shade of mint / coin.
-- Epic cap: 5 layers, 6 emitters per beat, 100 live. Dropped study layers (not schema-2 layers or cap pressure): every LIGHT,
-- boss_nudge (screen), the +MP label and cap_badge BADGEs (R15), die_scale (the board's), the 4-gap decal ring (one flat
-- RingThick instead, a gapped texture is a framework gap).
-- Server truth: the payout period comes from E08.periodSeconds (10 s, 9 at class 11, 8 at class 15); the +MP amount is
-- ctx.mp via E08.mpText, never a literal. The timer fill rate cannot tween over the period in schema 2 (wiring: play the
-- telegraph beat at MintAt - 500 ms).
local E08 = {}

local HI, MID, BASE, DEEP = "#CFF5C0", "#A8F0B8", "#2E8B57", "#1F6A40"
local COIN, COINHI, COINDEEP = "#F4D35E", "#F4D35E", "#F4D35E" -- sheet yellow glint #F4D35E only (glints / chips / payout coins)
local FLASHC = { "#FFF6B0", COINHI }
local RAMP = { HI, MID, BASE }
local GLOWC = { MID, BASE, BASE }
local COINC = { MID, MID, BASE } -- coin face: sheet mint #A8F0B8, edge #2E8B57
local RIMC = { BASE, BASE, BASE } -- sheet edge green #2E8B57
local GOLDC = { COINHI, COIN, COINDEEP } -- payout coins / chips (yellow)
local SPIKEC = { COINHI, COIN, BASE }
local DARKC = { "#14402A", "#14402A", "#14402A" } -- dark smoke under the bright glow

-- Floating text label (schema-2 text layer): static text, or the server value from ctx.badgeText when text is nil.
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.4, rise, 2.4 },
		count = 0,
		anchor = anchor,
		text = text,
	}
end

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

-- R17: positive Squash makes a particle THIN; a round coin stays near 0 (tiny flip only).
local COINSQ = { { 0, 0 }, { 0.5, 0.1 }, { 1, 0 } }

-- A round coin: HardGlow face, or (rim) a RingThick rim in darker gold; both squash ~0.
local function coin(id: string, tier: string, at: number, dur: number, size: number, rim: boolean, o: { [string]: any })
	local t: { [string]: any } = {
		squash_keys = COINSQ,
		rot = { 10, 170 },
		neon = false,
		alpha_keys = { { 0, 0.2 }, { 0.7, 0.35 }, { 1, 1 } },
	}
	for k, v in o do
		t[k] = v
	end
	local tex = if rim then "RingThick" else "E13_Coin3" -- r13c: gold coin sprite
	return em(id, "CORE", tex, tier, at, dur, size, if rim then RIMC else COINC, "snap", "linearOut", t)
end

-- Flat ring lying just above the top face (rot never 0 / 90).
local function ring(id: string, tex: string, tier: string, at: number, dur: number, size: number, o: { [string]: any })
	local t: { [string]: any } = {
		flat = true,
		att_offset = { 0, 0.5, 0 },
		rot = { 11, 37 },
		alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o do
		t[k] = v
	end
	return em(id, "RING", tex, tier, at, dur, size, RAMP, "outCubic", "linearOut", t)
end

-- Hit beat; k grows flash / glow / spikes with the enemy (normal 1, heavy 1.4, boss 1.9). Heavy and boss add coin chips.
local function hit(sfx: string, k: number, spikes: number, smoke: number, chips: number)
	local s = k ^ 0.85
	local layers = {
		em(
			"hit_flash" .. sfx,
			"FLASH",
			"Sparkle4",
			"low",
			0,
			180,
			4.0 * s,
			{ "#FFD020", "#FFE060" },
			"easeOut",
			"decay",
			{
				count = if k > 1.5 then 2 else 1,
				lifetime = 0.18,
				rot = { 10, 70 },
				size_start = 4.0 * s, -- fix13g 3->4; fix13c: big and opaque from t0 (hit_00/01 were blank)
				alpha_keys = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
				neon = true,
			}
		),
		em("hit_spikes" .. sfx, "SPARKS", "Streak", "low", 0, 330, 3.0 * s, SPIKEC, "linearOut", "linearOut", {
			count = spikes,
			lifetime = 0.35,
			alpha_keys = { { 0, 0.25 }, { 0.5, 0.45 }, { 1, 1 } },
			speed_range = { 6, 13 },
			spread = 180,
			squash = -0.3, -- fix13b: fatter spikes (-0.8 read as hairlines)
			orient = "VelocityParallel",
			neon = true,
		}),
		em(
			"hit_glow" .. sfx,
			"GLOW",
			"SoftGlow",
			"full",
			0,
			310,
			5.5 * s,
			{ "#A8F0B8", "#2EB857", "#2EB857" },
			"easeOut",
			"linearOut",
			{
				count = 1,
				lifetime = 0.31,
				size_start = 4.5 * s,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 0.9 } }, -- fix13d: bloom survives to hit_03 -- fix13b: visible green glow core
				neon = true,
			}
		),
		em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 40, 330, 0.8, DARKC, "outCubic", "linearOut", {
			count = smoke,
			lifetime = 0.45,
			speed_range = { 1, 3 },
			spread = 180,
			alpha_keys = { { 0, 0.05 }, { 0.5, 0.2 }, { 1, 1 } },
			neon = false,
		}),
	}
	if chips > 0 then
		table.insert(
			layers,
			coin("hit_chips" .. sfx, "full", 0, 320, 1.75 * s, false, {
				count = chips,
				lifetime = 0.3,
				speed_range = { 6, 12 },
				spread = 180,
				accel = { 0, -12, 0 },
				drag = 2,
				colors = GOLDC,
				size_keys = { { 0, 1.75 * s }, { 1, 0.6 } },
			})
		)
	end
	return { dur_ms = 450, layers = layers }
end

E08.schema = 2
E08.id = "E08"
E08.name = "Dissonance"
E08.palette = { hot = HI, mid = MID, cool = BASE }
E08.POP_MS = 150
E08.TELEGRAPH_MS = 500

-- Server period (DiceClasses E08: every 10, 9 at class 11, 8 at class 15).
function E08.periodSeconds(class: number): number
	if class >= 15 then
		return 8
	elseif class >= 11 then
		return 9
	end
	return 10
end

function E08.mpText(mp: any): string?
	if type(mp) ~= "number" or mp <= 0 then
		return nil
	end
	return ("+%d MP"):format(math.floor(mp + 0.5))
end

-- shortcut: legacy Loop phase kept only because DiceWiring still calls profile.statusPhase for E08 (the wiring is not
-- schema-2 yet); delete with that call once the wiring plays beats.status. Nothing else reads it.
function E08.statusPhase(periodS: number)
	local p = math.clamp(periodS, 1, 10)
	local function fade(a: string, b: string, d: string)
		return { { 0, Color3.fromHex(a) }, { 0.35, Color3.fromHex(b) }, { 1, Color3.fromHex(d) } }
	end
	return {
		layers = {
			ring = {
				kind = "emitter",
				texture = "vortex",
				color = fade(MID, MID, BASE),
				rate = 3,
				window = { 0, p },
				hold = true,
				lifetime = 0.7,
				size = { { 0, 3.0 }, { 1, 3.0 } },
				transparency = { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.4 }, { 1, 1 } },
				speed = 0.01,
				orientation = "VelocityPerpendicular",
				lightEmission = 0.8,
				lockedToPart = true,
			},
			fill = {
				kind = "emitter",
				texture = "dot",
				color = fade(HI, MID, BASE),
				rate = 2,
				window = { 0, p },
				hold = true,
				lifetime = 0.35,
				size = { { 0, 0.22 }, { 1, 0 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				speed = { 2, 4 },
				shape = "Disc",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				lightEmission = 1,
				lockedToPart = true,
				tween = { Rate = { { 0, 2 }, { p, 30 } } },
				spark = true,
				low = "halve",
			},
		},
		timeline = { { t = 0, layer = "ring" }, { t = 40, layer = "fill" } },
	}
end

E08.beats = {
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			em("idle_glow", "GLOW", "SoftGlow", "low", 0, 3000, 3.0, GLOWC, "easeOut", "snap", {
				rate = 1.5,
				lifetime = 2,
				size_start = 2,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.4, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			ring("idle_ring", "RingThick", "low", 0, 3000, 3.4, {
				rate = 1.5,
				lifetime = 2,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
			}),
			em(
				"idle_glint",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				3000,
				0.9,
				{ COINHI, COIN, COINDEEP },
				"linearOut",
				"linearOut",
				{
					rate = 1,
					lifetime = 1,
					att_offset = { 0.9, 1.1, 0.9 },
					speed_range = { 0.1, 0.4 },
					spread = 180,
					rot = { 10, 70 },
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_gather", "SPARKS", "HardGlow", "low", 0, 100, 0.7, { MID, MID, BASE }, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.09,
				speed_range = { 4, 8 },
				att_offset = { 0, 1, 0 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				squash = 0,
				neon = true,
			}),
			em("fire_flare", "FLASH", "SoftGlow", "low", 70, 100, 1.6, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"fire_stamp",
				"SPARKS",
				"Sparkle4",
				"low",
				60,
				100,
				0.9,
				{ COINHI, COIN, COINDEEP },
				"linearOut",
				"linearOut",
				{
					count = 2,
					lifetime = 0.1,
					att_offset = { 0, 1.2, 0 },
					speed_range = { 1, 3 },
					spread = 180,
					rot = { 10, 70 },
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	flight = {
		-- coin head + rim ride the part (locked); streaks stay behind it (unlocked, Back). live ~19
		dur_ms = 400,
		layers = {
			coin("flight_coin", "low", 0, 400, 2.9, false, {
				colors = { "#FFF0A0", "#FFE070", COIN }, -- fix13c: lighter yellow (sprite read orange)
				neon = false,
				count = 1,
				squash_keys = { { 0, 0.5 }, { 0.5, 0.15 }, { 1, 0.5 } }, -- sheet: pill-shaped tumbling coin; fix8: deeper edge-on flip
				rot = { 0, 360 },
				rot_speed = { 540, 720 },
				rate = 10,
				lifetime = 0.3,
				locked_to_part = true,
			}),
			coin(
				"flight_rim",
				"full",
				0,
				400,
				1.2,
				true,
				{ -- yellow rim ring round the green body (sheet: green body, yellow glint)
					colors = { COINHI, COIN, COIN },
					neon = true,
					count = 1,
					rot = { 0, 360 },
					rot_speed = { -540, 540 },
					rate = 10,
					lifetime = 0.3,
					locked_to_part = true,
					alpha_keys = { { 0, 0.5 }, { 0.7, 0.7 }, { 1, 1 } },
				}
			),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 400, 2.4, { COIN, MID, MID }, "snap", "linearOut", {
				count = 1,
				rate = 8,
				lifetime = 0.45,
				locked_to_part = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } }, -- fix13f: mint halo
				neon = true,
			}),
			em(
				"flight_streak_gold",
				"SPARKS",
				"CometTail",
				"low",
				0,
				400,
				2.2,
				{ "#C9A010", "#C9A010", BASE }, -- yellow-green streak
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 20,
					lifetime = 0.6, -- fix13c: longer + slower so copies overlap (no dashes)
					att_offset = { 0, 0, 2.86 }, -- Back = +Z of the aimed attachment; one-sided tail, head end on the coin
					emit_dir = "Front",
					speed_range = { 0.1, 0.3 },
					spread = 2,
					squash = -0.6,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.15 }, { 1, 1 } },
					neon = true,
				}
			),
			em(
				"flight_streak_mint",
				"SPARKS",
				"CometTail",
				"full",
				0,
				400,
				2.0,
				{ "#5FD08A", MID, BASE },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 9, -- fix13g
					lifetime = 0.7,
					att_offset = { 0, 0, 2.75 },
					emit_dir = "Front",
					speed_range = { 0.1, 0.3 }, -- r13: overlap copies, no dashes
					spread = 2,
					squash = -0.7,
					orient = "VelocityParallel",
					aim = true,
					alpha_keys = { { 0, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", 1, 4, 1, 0),
		heavy = hit("_heavy", 1.4, 7, 1, 3),
		boss = hit("_boss", 1.9, 9, 2, 4),
	},
	-- ability[1] = the payout (wiring plays "proc" with ctx.mp); ability[2] = the last-500-ms timer telegraph.
	ability = {
		{
			name = "payout",
			dur_ms = 900,
			layers = {
				tx("pay_mp", 0, 900, nil, COINHI, "die", 1.2), -- "+MP": the server's payout (ctx.badgeText)
				em("pay_pop", "FLASH", "SoftGlow", "low", 0, 150, 4.0, { MID, COIN, COINDEEP }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					att_offset = { 0, 1, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				coin("pay_coins", "low", 0, 450, 3.0, false, {
					colors = GOLDC,
					count = 4,
					lifetime = 0.45,
					speed_range = { 6, 10 },
					emit_dir = "Top",
					spread = 45,
					att_offset = { 0, 1, 0 },
					accel = { 0, 8, 0 },
					size_keys = { { 0, 3.0 }, { 1, 1.2 } },
				}),
				em(
					"pay_glints",
					"SPARKS",
					"Sparkle4",
					"full",
					40,
					300,
					1.8,
					{ COINHI, COIN, BASE },
					"linearOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.3,
						att_offset = { 0, 1, 0 },
						speed_range = { 3, 7 },
						spread = 90,
						emit_dir = "Top",
						rot = { 10, 70 },
						alpha_keys = { { 0, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"pay_trail",
					"SPARKS",
					"HardGlow",
					"full",
					150,
					500,
					2.0,
					{ COINHI, COIN, COINDEEP },
					"linearOut",
					"linearOut",
					{
						rate = 30,
						lifetime = 0.6,
						att_offset = { 0, 1.5, 0 },
						speed_range = { 3, 7 },
						emit_dir = "Top",
						spread = 20,
						squash = 0,
						neon = true,
					}
				),
				ring("pay_ring", "RingThin", "full", 0, 300, 3.5, {
					count = 1,
					lifetime = 0.3,
					size_keys = { { 0, 0.8 }, { 1, 3.5 } },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
				}),
			},
		},
		{
			name = "telegraph",
			dur_ms = 500,
			layers = {
				ring("tele_ring", "RingThick", "low", 0, 500, 3.4, {
					rate = 5,
					lifetime = 0.45,
					size_keys = { { 0, 3.0 }, { 1, 3.4 } },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.2 }, { 1, 1 } },
				}),
				em("tele_glow", "GLOW", "SoftGlow", "low", 0, 500, 5.0, GLOWC, "outCubic", "linearOut", {
					rate = 8,
					lifetime = 0.4,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("tele_motes", "SPARKS", "HardGlow", "full", 0, 500, 0.6, RAMP, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.45,
					speed_range = { 3, 6 },
					att_offset = { 0, 1, 0 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					squash = 0,
					neon = true,
				}),
			},
		},
	},
	status = {
		start = {
			dur_ms = 300,
			layers = {
				em("st_start_glow", "FLASH", "SoftGlow", "full", 0, 250, 2.2, GLOWC, "backOut", "decay", {
					count = 2,
					lifetime = 0.25,
					att_offset = { 0, 1.2, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				ring("st_start_ring", "RingThick", "low", 0, 250, 2.8, {
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1.2, 0 },
					size_keys = { { 0, 2.0 }, { 1, 2.8 } },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
				}),
				em(
					"st_start_fill",
					"SPARKS",
					"HardGlow",
					"low",
					0,
					250,
					0.5,
					{ MID, MID, BASE },
					"linearOut",
					"linearOut",
					{
						rate = 10,
						lifetime = 0.3,
						speed_range = { 2, 4 },
						att_offset = { 0, 0.9, 0 },
						shape = "Disc",
						shape_style = "Surface",
						shape_in_out = "Inward",
						squash = 0,
						neon = true,
					}
				),
			},
		},
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				ring("st_ring", "RingThick", "low", 0, 2000, 2.6, {
					rate = 1.5,
					lifetime = 2,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				em("st_fill", "SPARKS", "HardGlow", "low", 0, 2000, 2.4, GLOWC, "linearOut", "linearOut", {
					rate = 4,
					lifetime = 0.7,
					speed_range = { 2, 4 },
					att_offset = { 0, 0.9, 0 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					squash = 0,
					alpha_keys = { { 0, 0.25 }, { 0.7, 0.45 }, { 1, 1 } },
					neon = true,
				}),
				em("st_glow", "GLOW", "SoftGlow", "full", 0, 2000, 2.6, GLOWC, "outCubic", "linearOut", {
					rate = 1.5,
					lifetime = 2,
					size_start = 1.4,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.65 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		stop = {
			dur_ms = 350,
			layers = {
				ring("st_end_ring", "RingThin", "low", 0, 250, 2.6, {
					count = 1,
					lifetime = 0.25,
					att_offset = { 0, 1.2, 0 },
					size_keys = { { 0, 2.8 }, { 1, 2.4 } },
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
				}),
				em("st_end_glow", "GLOW", "SoftGlow", "full", 0, 300, 2.8, GLOWC, "easeOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					att_offset = { 0, 0.9, 0 },
					alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
	},
	merge = {
		dur_ms = 650,
		layers = {
			em("merge_slash", "SPARKS", "Streak", "low", 90, 260, 3.2, SPIKEC, "backOut", "linearOut", {
				count = 1,
				lifetime = 0.26,
				att_offset = { 0.3, 1.4, 0 },
				rot = { 43, 47 },
				squash = -0.9,
				speed = 0.01,
				spread = 0,
				size_keys = { { 0, 0.8 }, { 0.5, 3.2 }, { 1, 2.4 } },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_rays", "SPARKS", "Streak", "low", 0, 450, 2.2, RAMP, "linearOut", "linearOut", {
				count = 8,
				lifetime = 0.5,
				att_offset = { 0, 1.4, 0 },
				speed_range = { 8, 14 },
				spread = 180,
				squash = -0.85,
				orient = "VelocityParallel",
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_flare", "FLASH", "SoftGlow", "full", 0, 200, 2.4, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("merge_motes", "SPARKS", "HardGlow", "full", 80, 570, 0.6, GLOWC, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.8,
				speed_range = { 1.5, 3.5 },
				spread = 60,
				emit_dir = "Top",
				accel = { 0, 2, 0 },
				att_offset = { 0, 1.4, 0 },
				squash = 0,
				neon = true,
			}),
			ring("merge_ring", "Shockwave", "full", 0, 350, 5.0, {
				count = 1,
				lifetime = 0.35,
				att_offset = { 0, 1.4, 0 },
				rot = { 0, 0 },
			}),
		},
	},
	summon = {
		dur_ms = 450,
		layers = {
			em("sm_flare", "FLASH", "SoftGlow", "low", 0, 100, 1.8, FLASHC, "backOut", "decay", {
				count = 1,
				lifetime = 0.1,
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			coin("sm_coins", "low", 100, 300, 1.8, false, {
				colors = GOLDC,
				count = 1,
				lifetime = 0.3,
				speed_range = { 6, 10 },
				emit_dir = "Top",
				spread = 50,
				att_offset = { 0, 1, 0 },
				accel = { 0, -14, 0 },
				size_keys = { { 0, 1.8 }, { 1, 0.6 } },
			}),
			ring("sm_ring", "Shockwave", "full", 0, 250, 3.0, {
				count = 1,
				lifetime = 0.25,
				att_offset = { 0, 1, 0 },
				rot = { 0, 0 },
			}),
			em("sm_rays", "SPARKS", "Streak", "full", 100, 250, 1.8, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				att_offset = { 0, 1, 0 },
				speed_range = { 5, 9 },
				spread = 70,
				emit_dir = "Top",
				squash = -0.85,
				orient = "VelocityParallel",
				neon = true,
			}),
		},
	},
}

-- Cap badge (three coin slots, built from emitters because BillboardGui badges do not render, R15): extra ability[] entries
-- (status has only start / loop / stop): ability[2 + n] = a held badge with n filled slots (n 1..3, gold coin = a Mint in the
-- active three, green disc with a gold rim = empty). Slot i sits at x = (i - 2) * 1.0 on the die top. Cosmetic only.
local function capBadge(n: number)
	local layers = {}
	for i = 1, 3 do
		local filled = i <= n
		local at = { (i - 2) * 1.0, -0.8, 0 }
		local alpha = { { 0, 0.6 }, { 0.25, 0.15 }, { 0.75, 0.15 }, { 1, 0.6 } }
		local tier = if i == 1 then "low" else "full"
		table.insert(
			layers,
			em(
				("cap%d_disc%d"):format(n, i),
				"CORE",
				"HardGlow",
				tier,
				0,
				2000,
				0.7,
				if filled then GOLDC else { BASE, BASE, DEEP },
				"snap",
				"snap",
				{
					count = 1,
					rate = 2,
					lifetime = 1.5,
					squash = 0,
					att_offset = at,
					alpha_keys = alpha,
					neon = false,
				}
			)
		)
		table.insert(
			layers,
			em(
				("cap%d_rim%d"):format(n, i),
				"RING",
				"RingThin",
				tier,
				0,
				2000,
				1.05,
				if filled then { BASE, BASE, DEEP } else GOLDC,
				"snap",
				"snap",
				{
					count = 1,
					rate = 2,
					lifetime = 1.5,
					squash = 0,
					att_offset = at,
					alpha_keys = alpha,
					neon = false,
				}
			)
		)
	end
	return { name = ("badge%d"):format(n), dur_ms = 2000, loop = true, layers = layers }
end

for n = 1, 3 do
	table.insert(E08.beats.ability, capBadge(n))
end

return E08
