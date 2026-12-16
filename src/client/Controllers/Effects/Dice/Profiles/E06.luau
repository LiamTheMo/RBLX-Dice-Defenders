--!strict
-- TEMPORARY profile for E06 Scargale: a copy of the old E02 profile until this die gets its own VFX pass.
-- E06 Mirror (Epic), schema 2, EMITTER-FIRST (W-155): look only, the server owns every number (the copied pips, the merge
-- and the damage are the server's; nothing here gates a reward). Source: _work_vfx\dice\E06\study.json + emitter_build.md.
-- Zero meshes: glass glints are Sparkle4 emitters, the mirror pane on a merge is one flat Chip emitter, rings are Shockwave /
-- RingThin / RingThick emitters or ground decals, glows are SoftGlow over a dark teal under-layer (bright-ground read).
-- Palette: pale teal #7FFFF0 (never white) -> #00FFE6 -> #008C7A. Epic: <= 5 layers and <= 6 emitters per beat, Low keeps
-- <= 2 non-flash layers, flight emitters locked_to_part. Copy beam needs ctx.from / ctx.to (the marker already passes them).
local E06 = {}

local HI, TEAL, DEEP = "#EFFFFF", "#00FFE6", "#008C7A" -- sheet palette only
local RAMP = { HI, TEAL, DEEP }
local GLOWC = { TEAL, TEAL, DEEP }
local FLATC = { TEAL, TEAL, DEEP }

E06.schema = 2
E06.id = "E06"
E06.name = "Scargale"
E06.palette = { hot = HI, mid = TEAL, cool = DEEP }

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

-- Flat decal on the ground (merge / summon shockwave).
local function dc(
	id: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string }
): { [string]: any }
	return {
		id = id,
		role = "RING",
		kind = "decal",
		tier = tier,
		texture = "FxTex_Shockwave",
		start_ms = at,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = "linearOut" },
		colors = colors,
		size_studs = { size, 1, size },
		count = 0,
		anchor = "ground",
	}
end

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

-- Soft bloom, starts small so it grows (alpha never starts at 0).
local function glow(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.4 * s,
		alpha_keys = SOFT(0.4, 0.6, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, GLOWC, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow tinted to the die colour, alpha capped near 0.7 (no white blob).
local function flash(id: string, at: number, dur: number, s: number, tex: string?)
	return em(id, "FLASH", tex or "SoftGlow", "low", at, dur, s, { HI, TEAL }, "easeOut", "decay", {
		count = 1,
		lifetime = 0.1,
		size_start = 0.6 * s,
		att_offset = { 0, 1, 0 }, -- fix13c: same centre as the ring
		alpha_keys = SOFT(0.0, 0.4, 1),
	})
end

-- Camera-facing ring that lies around the die / enemy (lifted off the floor plate).
local function ring(id: string, tex: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.4 * s,
		att_offset = { 0, 1, 0 },
		alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	local sc = t.sizeC or "outCubic"
	t.sizeC = nil
	return em(id, "RING", tex, tier, at, dur, s, RAMP, sc, "linearOut", t)
end

-- Glass glints: round HardGlow dots (the sheet forbids star sparks and shards anywhere).
local function glints(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		lifetime = 0.4,
		size_start = 0.25 * s,
		squash = 0,
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "HardGlow", tier, at, dur, 0.5 * s, RAMP, "outCubic", "linearOut", t)
end

-- Hit beat. p = { dur, flash, ring, ringMs, faint, faintMs, shards }; normal has flecks, heavy / boss a second RingThick.
-- Sizes are peaks in studs: boss > heavy > normal clearly. Rings end well inside the frame (<= 50%).
local function hit(sfx: string, p: { number }, ring2: number): { [string]: any }
	local layers = {
		flash("hit_flash" .. sfx, 0, 150, p[2] * 3.4), -- fix13c: round bright flash (the held opaque diamond read as a bare gem)
		dc("hit_ring" .. sfx, "low", 80, p[4] + 120, p[3] * 2.2, { TEAL, TEAL, DEEP }), -- fix13d: ground decal (the camera-facing emitter ring never showed)
		glow("hit_faint" .. sfx, "full", 200, p[6], p[5], { alpha_keys = SOFT(0.7, 0.8, 1) }),
	}
	table.insert(
		layers,
		glints(
			"hit_flecks" .. sfx,
			"full",
			0,
			300,
			0.7,
			{ count = 4, lifetime = 0.5, speed_range = { 2, 5 }, spread = 180, drag = 4, att_offset = { 0, 1, 0 } }
		)
	)
	if ring2 ~= 0 then
		table.insert(
			layers,
			ring("hit_ring2" .. sfx, "Shockwave", "full", 180, p[4] + 40, ring2, { att_offset = { 0, 1.2, 0 } })
		)
	end
	if sfx == "_boss" then -- boss: a 60 ms pale flare (sheet: camera flare)
		table.insert(layers, flash("hit_flare_boss", 0, 60, 1.5))
	end
	return { dur_ms = p[1], layers = layers }
end

E06.beats = {
	-- Idle: soft rim glow over the die, a slow glass glint, a few teal motes (point light dropped).
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			em("rim_glow", "GLOW", "SoftGlow", "low", 0, 4000, 2.6, GLOWC, "easeInOut", "pulse", {
				rate = 1.5,
				lifetime = 2,
				size_start = 1.6,
				alpha_keys = SOFT(0.75, 0.55, 0.75),
			}),
			glints("glint_sweep", "low", 0, 4000, 1.4, {
				rate = 1,
				lifetime = 1.2,
				att_offset = { 0.8, 1.1, 0.8 },
			}),
			em("motes", "SPARKS", "HardGlow", "full", 0, 4000, 0.3, RAMP, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 2,
				speed = { 0.4, 1 },
				spread = 30,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
	-- Fire (100): teal motes close in on the die, then a small flash and halo at the launch.
	fire = {
		dur_ms = 100,
		layers = {
			em("gather", "SPARKS", "HardGlow", "full", 0, 100, 0.4, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.1,
				speed = 6,
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
			}),
			flash("fire_flash", 30, 70, 1.8),
			glow("halo", "low", 30, 70, 2.6, { lifetime = 0.1 }),
		},
	},
	-- Flight (100 -> 500): bright orb head, soft halo, tapered streak and trail, all riding the projectile.
	flight = {
		dur_ms = 500,
		layers = {
			em(
				"orb",
				"CORE",
				"E02_MirrorDiamond2",
				"low",
				0,
				500,
				0.9, -- fix13e: gem reads as the orb core inside the cyan halo
				{ "#E8FFFF", TEAL, TEAL },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 12,
					lifetime = 0.24,
					locked_to_part = true,
					squash = 0,
					alpha_keys = { { 0, 0.15 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = false,
				}
			),
			em("glow", "SPARKS", "SoftGlow", "full", 0, 500, 3.0, GLOWC, "linearOut", "linear", {
				neon = true, -- fix13c: orb halo behind the gem
				count = 1,
				rate = 8,
				lifetime = 0.44,
				size_start = 3.0,
				locked_to_part = true,
				alpha_keys = { { 0, 0.35 }, { 0.6, 0.5 }, { 1, 1 } }, -- fix13e: halo now shows -- fix13b: bolder cyan halo -- fix12: stronger cyan halo behind the gem
			}),
			-- Core of the tail: hot thin Back-only line right behind the orb (id kept for the study id list).
			em("streak", "SPARKS", "HardGlow", "full", 0, 500, 0.45, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.5,
				speed = { 0.5, 1.5 },
				spread = 2,
				squash = -0.8,
				orient = "VelocityParallel",
				emit_dir = "Back",
				aim = true,
				locked_to_part = false,
			}),
			-- One continuous comet tail: Back-only, unlocked, dense and short-lived so it touches the orb (no forward lobe).
			em("trail", "SPARKS", "CometTail", "low", 0, 500, 1.8, { TEAL, TEAL, DEEP }, "linearOut", "linearOut", {
				count = 1,
				rate = 40,
				lifetime = 0.75,
				att_offset = { 0, 0, 2.34 }, -- one-sided tail texture: head end sits on the orb
				speed = { 0.1, 0.5 },
				spread = 1,
				squash = -0.6,
				orient = "VelocityParallel",
				aim = true,
				emit_dir = "Front",
				locked_to_part = false,
				alpha_keys = { { 0, 0.3 }, { 1, 0.8 } },
			}),
			glints("flight_glints", "full", 0, 500, 0.8, {
				count = 1,
				rate = 4,
				lifetime = 1.0,
				speed = { 0, 0.3 },
				spread = 30,
				emit_dir = "Back",
				squash = -0.95,
				orient = "VelocityParallel",
				aim = true,
				locked_to_part = true,
			}),
		},
	},
	-- Hit: three soft stages (flash 0, ring +100, faint glow +300) plus glass flecks / shards. Highlight and light dropped.
	hit = {
		normal = hit("", { 600, 1.6, 2.8, 200, 3.0, 300 }, 2.8), -- fix13f: lifted hit-point ring
		heavy = hit("_heavy", { 600, 2.4, 3.9, 200, 3.3, 300 }, 3.3),
		boss = hit("_boss", { 700, 3.2, 4.8, 200, 4.5, 400 }, 4.5),
	},
	-- Ability 1 = the server CopiedCell copy: shell on the die, rim ring, link beam source -> die, rising glints.
	ability = {
		{
			name = "copy",
			dur_ms = 800,
			layers = {
				glow("shell", "low", 40, 450, 4.6, { alpha_keys = SOFT(0.5, 0.55, 1), size_start = 2 }),
				ring("rim", "RingThin", "full", 80, 350, 5.4, {
					att_offset = { 0, 0.9, 0 },
					size_start = 5.4,
					size_keys = { { 0, 5.4 }, { 1, 3.6 } }, -- sheet: the rim ring CLOSES IN 5.4 -> 3.6
					sizeC = "easeIn",
				}),
				{
					id = "beam",
					role = "TRAIL",
					kind = "beam",
					tier = "low",
					start_ms = 0,
					dur_ms = 300,
					curves = { size = "linearOut", alpha = "snap" },
					colors = { TEAL },
					size_studs = { 0.4, 0.05, 0.05 }, -- glow beam 0.4 -> 0.05
					count = 0,
				},
				{
					id = "beam_core",
					role = "TRAIL",
					kind = "beam",
					tier = "full",
					start_ms = 0,
					dur_ms = 300,
					curves = { size = "linearOut", alpha = "snap" },
					colors = { HI },
					size_studs = { 0.14, 0.02, 0.02 }, -- white-ish core beam 0.14 -> 0.02
					count = 0,
				},
				glints("copy_motes", "full", 150, 650, 0.9, {
					count = 3,
					lifetime = 0.8,
					speed = { 1, 3 },
					spread = 40,
					accel = { 0, 1.5, 0 },
				}),
			},
		},
	},
	-- Merge (650): glow shell, the flat mirror pane on the top face, flare, ground shockwave, source -> die link beam.
	merge = {
		dur_ms = 650,
		layers = {
			glow("merge_shell", "full", 0, 450, 4.6, { alpha_keys = SOFT(0.5, 0.55, 1), size_start = 2 }),
			em(
				"diamond",
				"CORE",
				"E02_MirrorDiamond2",
				"low",
				0,
				300,
				1.8,
				{ "#FFFFFF", "#FFFFFF", "#FFFFFF" },
				"backOut",
				"linearOut",
				{
					flat = true,
					count = 1,
					lifetime = 0.3,
					size_start = 0.6,
					rot = { 0, 0 }, -- gpt4: sprite is already a diamond, point up
					squash = 0,
					att_offset = { 0, 1.3, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
				}
			),
			flash("merge_flare", 0, 120, 1.6),
			dc("ground_shockwave", "low", 0, 350, 8, FLATC),
			{
				id = "merge_beam", -- source die -> merged die (needs ctx.from / ctx.to; skipped without them)
				role = "TRAIL",
				kind = "beam",
				tier = "full",
				start_ms = 0,
				dur_ms = 300,
				curves = { size = "linearOut", alpha = "snap" },
				colors = { TEAL },
				size_studs = { 0.4, 0.05, 0.05 },
				count = 0,
			},
		},
	},
	-- Summon (450): glow shell, rim ring, ground shockwave, flare, rising glints (die scale is the board's).
	summon = {
		dur_ms = 450,
		layers = {
			glow("sm_shell", "low", 0, 450, 4.6, { alpha_keys = SOFT(0.5, 0.55, 1), size_start = 2 }),
			ring("sm_rim", "RingThin", "full", 60, 340, 3.2, { att_offset = { 0, 0.9, 0 } }),
			dc("ground", "low", 0, 250, 6, FLATC),
			flash("sm_flare", 0, 100, 2.2),
			glints("sm_glints", "full", 50, 350, 0.8, {
				count = 3,
				lifetime = 0.4,
				speed = { 2, 5 },
				spread = 50,
				emit_dir = "Top",
			}),
		},
	},
}

return E06
