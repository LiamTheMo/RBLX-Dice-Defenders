--!strict
-- M05 Marauder (Mythic, Goblin King boss die), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number
-- (6 Grunts, the 0.35 s gap, the lane Seat, the MP payout, the Mr marker). Nothing here gates a reward or damage.
-- Source: spec M05-marauder.md + _work_vfx\dice\M05\study.json, emitter_build.md. Zero meshes, textures or badges of its own:
-- the sack is a lumpy tumbling brass `square` (spin + squash) with a deeper-brass rim and a lime stitch glow, coins are small
-- round HardGlow dots with gravity (R17: never a thin billboard), the portal is the Spiral texture on a RingThick rim with a
-- dark moss backing, claws are dark Spike fingers, smoke is short moss Smoke2, rings are flat Shockwave / RingThin.
-- Palette: #2F5D2A moss / #9BFF2E lime / #B8742A brass, plus intermediate shades so no ramp ends invisible. No white stop
-- anywhere (flashes start on a pale lime #D2FF93), every flash is SoftGlow with alpha <= ~0.7.
-- Mythic: <= 6 layers (roles incl. light / screen / decal) and <= 6 emitters per beat, Low keeps <= 2 non-flash layers.
local M05 = {}

local MOSS, MOSS2, DEEP = "#2F5D2A", "#3F7A36", "#1C3A19"
local LIME, PALE = "#9BFF2E", "#D2FF93"
local BRASS, GOLD, DBRASS = "#B8742A", "#E3A64B", "#7B4A1B"
local TIE = "#8A3A1E" -- the sack's red-brown tie (sheet)
local GLOWR = { LIME, LIME, MOSS } -- soft glow: ends moss so it reads on bright ground
local FLASHR = { "#C4FF6E", LIME, MOSS2 }
local PORTAL = { LIME, MOSS2, MOSS }
local RINGR = { LIME, MOSS2, MOSS } -- rings keep one bright SOFT stop
local COIN = { GOLD, BRASS, DBRASS }
local SMOKE = { MOSS2, MOSS, DEEP }
local CLAW = { MOSS2, MOSS, DEEP }

M05.schema = 2
M05.id = "M05"
M05.name = "Marauder"
M05.palette = { hot = LIME, mid = BRASS, cool = MOSS }

-- Floating text label (schema-2 text layer): static text, or the server value from ctx.badgeText when it is set.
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
		texture = if tex:sub(1, 1):match("%l") then tex else "FxTex_" .. tex,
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

local function plain(
	id: string,
	role: string,
	kind: string,
	tier: string,
	at: number,
	dur: number,
	size: { number },
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }?
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = kind,
		tier = tier,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = size,
		count = 0,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local function light(id: string, at: number, dur: number, range: number, peak: number, color: string, alphaC: string)
	return plain(id, "LIGHT", "light", "full", at, dur, { range, peak, 1 }, { color }, "easeInOut", alphaC, {
		anchor = "die",
	})
end

-- Soft glow pop / halo.
local function glow(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } =
		{ count = 1, lifetime = dur / 1000, size_start = 0.35 * s, alpha_keys = SOFT(0.4, 0.6, 1), neon = true }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flash: SoftGlow tinted to the die colour, alpha capped ~0.7.
local function flash(id: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } =
		{ count = 1, lifetime = 0.12, size_start = 0.5 * s, alpha_keys = SOFT(0.4, 0.55, 1), neon = true }
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", tier, at, dur, s, FLASHR, "easeOut", "decay", t)
end

-- Flat ring lying on the floor (upright + VelocityPerpendicular + speed 0.01, R4).
local function flat(id: string, tex: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.2 * s,
		upright = true,
		orient = "VelocityPerpendicular",
		speed = 0.01,
		spread = 0,
		att_offset = { 0, 0.6, 0 },
		alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", tex, tier, at, dur, s, RINGR, "outCubic", "linearOut", t)
end

-- Brass coins: small round dots (squash 0), thrown out and falling. s = peak size.
local function coins(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	s: number,
	speed: { number },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.3,
		speed_range = speed,
		spread = 180,
		accel = { 0, -16, 0 },
		drag = 3,
		squash = 0,
		size_keys = { { 0, s }, { 0.6, 0.8 * s }, { 1, 0.4 * s } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 0.8, 0 },
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "HardGlow", tier, at, dur, s, COIN, "linearOut", "linearOut", t)
end

-- Goblin claws: dark moss Spike fingers reaching out, unequal and tilted (never an equal cross).
local function claws(id: string, tier: string, at: number, dur: number, n: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = dur / 1000,
		speed_range = { 2, 5 },
		spread = 40,
		shape = "Disc",
		shape_style = "Surface",
		shape_in_out = "Outward",
		orient = "VelocityParallel",
		squash = -0.3,
		size_keys = { { 0, 0.3 * s }, { 0.3, s }, { 1, 0.2 * s } },
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 1.2, 0 },
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Spike", tier, at, dur, s, CLAW, "outCubic", "linearOut", t)
end

-- The portal: a spinning Spiral, camera-facing, lime fading to moss. size_keys carry open / hold / close.
local function portal(id: string, role: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		rot = { 12, 80 },
		rot_speed = { 200, 260 },
		alpha_keys = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 0.75 } },
		att_offset = { 0, 1.2, 0 },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, role, "Spiral", tier, at, dur, s, PORTAL, "outCubic", "linearOut", t)
end

-- Vertical streak (the lane slit): orient VelocityParallel + emit Top stands the sprite up.
local function slit(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		speed = 0.01,
		spread = 0,
		squash = -0.6,
		orient = "VelocityParallel",
		emit_dir = "Top",
		size_keys = { { 0, 0.4 * s }, { 0.5, s }, { 1, 0.8 * s } },
		alpha_keys = { { 0, 0.2 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 1.0, 0 },
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "Streak", "low", at, dur, s, { PALE, LIME, MOSS2 }, "outCubic", "linearOut", t)
end

-- Hit beat. p = { dur, fl, bl, nb, core, gl, glow, nc, cs, rg, ring, ns }: normal / heavy / boss grow clearly.
local function hit(sfx: string, p: { [string]: any }): { [string]: any }
	return {
		dur_ms = p.dur,
		layers = {
			flash("hit_flash" .. sfx, "low", 0, p.fl, p.flash, { att_offset = { 0, 0.8, 0 } }),
			-- lime leaf blades (the draft's curved blades): unequal Spikes thrown out of the strike
			em(
				"hit_core" .. sfx,
				"CORE",
				"Spike",
				"low",
				0,
				160,
				p.core,
				{ PALE, LIME, MOSS2 },
				"easeOut",
				"linearOut",
				{
					count = p.nb,
					lifetime = 0.16,
					size_start = 0.4 * p.core,
					speed_range = { 5, 11 },
					spread = 180,
					orient = "VelocityParallel",
					squash = -0.3,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
				}
			),
			coins("hit_coins" .. sfx, "low", 0, p.cl, p.nc, 0.55, p.cs),
			glow("hit_glow" .. sfx, "full", 20, p.gl, p.glow, GLOWR, { att_offset = { 0, 0.8, 0 } }),
			flat(
				"hit_ring" .. sfx,
				"Shockwave",
				"full",
				40,
				p.rg,
				p.ring,
				{ lifetime = p.rg / 1000, size_start = 0.5 }
			),
			em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 50, 280, 1.0, SMOKE, "outCubic", "linearOut", {
				count = p.ns,
				lifetime = 0.28,
				size_start = 0.5,
				speed_range = { 0.5, 1.5 },
				spread = 120,
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } },
				neon = false,
			}),
		},
	}
end

-- discrete painted gold coins (FxTex_M05_Coin), never the round blobs the hit coins use
local function flightCoins(
	id: string,
	tier: string,
	at: number,
	dur: number,
	n: number,
	sz: number,
	speed: { number },
	o: { [string]: any }
)
	local l = coins(id, tier, at, dur, n, sz, speed, o)
	l.texture = "FxTex_M05_Coin"
	l.colors = { "#F8F4EE", "#F8F4EE", "#F8F4EE" }
	l.rot = { 0, 360 }
	l.rot_speed = { -300, 300 }
	return l
end

M05.beats = {
	-- Idle (4000 loop): a small portal swirl breathes on the die, lime motes drawn in, brass glints, light pulses.
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			light("idle_light", 0, 4000, 5.0, 0.4, LIME, "pulse"),
			portal("idle_portal_swirl", "CORE", "low", 0, 4000, 1.2, {
				count = 1,
				rate = 3,
				lifetime = 2.0,
				size_keys = { { 0, 1.0 }, { 0.5, 1.2 }, { 1, 1.0 } },
				rot_speed = { 100, 140 },
				alpha_keys = SOFT(0.5, 0.35, 0.6),
			}),
			em(
				"idle_motes",
				"SPARKS",
				"HardGlow",
				"low",
				0,
				4000,
				0.4,
				{ LIME, LIME, MOSS2 },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 4,
					lifetime = 0.8,
					speed_range = { 1.5, 3 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 1.2, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
				}
			),
			em(
				"idle_glint",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				4000,
				0.6,
				{ GOLD, GOLD, BRASS },
				"linearOut",
				"linearOut",
				{
					rate = 1.5,
					lifetime = 0.6,
					speed_range = { 0.3, 1 },
					spread = 180,
					rot = { 8, 52 },
					rot_speed = { -90, 90 },
					att_offset = { 0, 1.4, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				}
			),
		},
	},
	-- Fire (180): loot gathers in, the portal flares on the face, light; the sack leaves at 120.
	fire = {
		dur_ms = 180,
		layers = {
			em(
				"fire_gather",
				"SPARKS",
				"HardGlow",
				"low",
				0,
				120,
				0.55,
				{ GOLD, BRASS, LIME },
				"linearOut",
				"linearOut",
				{
					count = 6,
					lifetime = 0.12,
					speed_range = { 4, 8 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 1.2, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
				}
			),
			portal("fire_portal_flare", "CORE", "low", 40, 140, 1.4, {
				lifetime = 0.14,
				size_keys = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 0.3 } },
				alpha_keys = SOFT(0.2, 0.35, 1),
			}),
			flash("fire_flash", "full", 40, 120, 1.3, { att_offset = { 0, 1.2, 0 } }),
			light("fire_light", 0, 150, 5.0, 1.6, LIME, "linearOut"),
		},
	},
	-- Flight (300, timing follows the server flight stamp): a tumbling lumpy brass sack with a deeper-brass rim and a lime
	-- stitch glow, coins fall behind and a lime streak trails (unlocked, Back only). sack / rim / stitch / glow ride the part.
	flight = {
		dur_ms = 300,
		layers = {
			-- R17: round HardGlow blob with a squash wobble reads as a lumpy sack, not a crisp crate; count 1 at t=0 (R19)
			-- sack: bright gold body (contrast vs the dark board), opaque almost to the end of its life
			em(
				"flight_sack",
				"SPARKS",
				"M05_Sack",
				"low",
				0,
				300,
				1.6,
				{ "#F8F4EE", "#F8F4EE", "#F8F4EE" },
				"snap",
				"linearOut",
				{
					count = 1,
					rate = 25,
					lifetime = 0.2,
					locked_to_part = true,
					size_start = 1.6,
					rot = { -10, 10 },
					rot_speed = { -60, 60 },
					squash = 0,
					alpha_keys = { { 0, 0 }, { 0.8, 0.05 }, { 1, 0.6 } },
					neon = false,
				}
			),
			-- travelScale anchor: the only non-SPARKS layer, near-invisible, sets the projectile scale (1.3 key -> ~1x)
			em("flight_anchor", "CORE", "HardGlow", "full", 0, 300, 1.3, { TIE, TIE, DBRASS }, "snap", "linearOut", {
				count = 1,
				rate = 25,
				lifetime = 0.2,
				locked_to_part = true,
				size_start = 1.3,
				squash = 0,
				alpha_keys = { { 0, 0.97 }, { 1, 0.97 } },
				neon = false,
			}),
			em(
				"flight_stitch",
				"SPARKS",
				"Sparkle4",
				"full",
				0,
				300,
				1.0,
				{ LIME, LIME, MOSS2 },
				"linearOut",
				"linearOut",
				{
					count = 3,
					rate = 30,
					lifetime = 0.2,
					locked_to_part = true,
					spread = 180,
					speed_range = { 1, 2 },
					rot = { 8, 52 },
					rot_speed = { -200, 200 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				}
			),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 300, 4.6, GLOWR, "easeOut", "linear", {
				count = 2,
				rate = 24,
				lifetime = 0.3,
				size_start = 3.2,
				locked_to_part = true,
				alpha_keys = SOFT(0.15, 0.3, 1),
				neon = false,
			}),
			-- locked: the coin cluster rides the part and fans out behind it; world-space coins over the 0.3 s window left 2-3 dots.
			-- burst 10 + rate 40 x 0.5 s: live est ~30
			flightCoins("flight_coins", "low", 0, 300, 8, 0.35, { 5, 10 }, {
				rate = 20,
				lifetime = 0.4,
				colors = { GOLD, GOLD, BRASS },
				alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 0.8 } },
				spread = 35,
				emit_dir = "Back",
				locked_to_part = true,
				accel = { 0, -40, 0 },
				drag = 0,
				att_offset = { 0, 0, 2.0 },
			}),
			em(
				"flight_trail",
				"SPARKS",
				"Streak",
				"full",
				0,
				300,
				3.2,
				{ LIME, LIME, MOSS2 },
				"linearOut",
				"linearOut",
				{
					count = 2,
					rate = 60,
					lifetime = 0.35,
					speed_range = { 1, 3 },
					spread = 4,
					squash = -0.8,
					orient = "VelocityParallel",
					aim = true,
					att_offset = { 0, 0, 2.4 },
					emit_dir = "Back",
					alpha_keys = { { 0, 0.2 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	},
	hit = {
		normal = hit("", {
			dur = 400,
			fl = 90,
			flash = 1.8,
			nb = 5,
			core = 1.45,
			gl = 300,
			glow = 2.6,
			nc = 10,
			cl = 320,
			cs = { 8, 15 },
			rg = 220,
			ring = 1.6,
			ns = 2,
		}),
		heavy = hit("_heavy", {
			dur = 450,
			fl = 100,
			flash = 2.4,
			nb = 7,
			core = 2.05,
			gl = 320,
			glow = 3.2,
			nc = 14,
			cl = 340,
			cs = { 7, 13 },
			rg = 340,
			ring = 2.6,
			ns = 3,
		}),
		boss = hit("_boss", {
			dur = 650,
			fl = 110,
			flash = 3.0,
			nb = 9,
			core = 2.75,
			gl = 400,
			glow = 4.0,
			nc = 18,
			cl = 420,
			cs = { 6, 11 },
			rg = 420,
			ring = 3.6,
			ns = 3,
		}),
	},
	-- Abilities (merge of two Marauders; wired from the Mr marker, see emitter_build.md). Duel = [1]-[4], Co-op = [5].
	ability = {
		-- [1] raid_telegraph (C1, 0-400, on the merged die, cf aimed at the lane mouth): lime motes arc out, a tear slit
		-- opens and crackles, light.
		{
			name = "raid_telegraph",
			dur_ms = 400,
			layers = {
				em("send", "SPARKS", "HardGlow", "low", 0, 400, 0.5, { LIME, GOLD, BRASS }, "linearOut", "linearOut", {
					rate = 60,
					lifetime = 0.25,
					speed_range = { 16, 22 },
					emit_dir = "Front",
					spread = 6,
					accel = { 0, 6, 0 },
					att_offset = { 0, 1.4, 0 },
					squash = 0,
					alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				}),
				slit("slit", 100, 300, 2.4, { att_offset = { 0, 1.7, 0 } }),
				em(
					"crackle",
					"SPARKS",
					"Sparkle4",
					"full",
					100,
					300,
					0.6,
					{ PALE, LIME, MOSS2 },
					"linearOut",
					"linearOut",
					{
						rate = 30,
						lifetime = 0.2,
						speed_range = { 1, 3 },
						spread = 180,
						rot = { 8, 52 },
						rot_speed = { -150, 150 },
						att_offset = { 0, 1.7, 0 },
						alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
					}
				),
				light("c1_light", 100, 300, 8, 2.0, LIME, "easeIn"),
			},
		},
		-- [2] raid_portal (C2 + the lane ground crack, 1450 = 400-1850 of the raid, on the lane spot): the portal rips open
		-- (backOut) and holds swirling inside a lime rim, claws reach out, lime drips fall, moss smoke drifts.
		{
			name = "raid_portal",
			dur_ms = 1450,
			layers = {
				em("rim", "RING", "RingThick", "low", 0, 1450, 3.0, RINGR, "backOut", "linearOut", {
					rate = 4,
					lifetime = 1.0,
					size_keys = { { 0, 0.6 }, { 0.2, 3.0 }, { 0.4, 2.8 }, { 1, 2.6 } },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 0.7 } },
					att_offset = { 0, 2.3, 0 },
					rot = { 12, 80 },
					rot_speed = { -30, 30 },
					neon = true,
				}),
				portal("swirl", "CORE", "low", 0, 1450, 3.0, {
					count = 1,
					rate = 4,
					lifetime = 1.0,
					size_keys = { { 0, 2.2 }, { 0.3, 3.0 }, { 1, 2.8 } },
					rot_speed = { 220, 260 },
					alpha_keys = SOFT(0.35, 0.4, 0.7),
					att_offset = { 0, 2.3, 0 },
				}),
				flash("flash", "full", 0, 120, 5.0, { att_offset = { 0, 2.3, 0 } }),
				claws("hands", "full", 50, 1350, 3, 2.2, {
					rate = 6,
					lifetime = 0.5,
					att_offset = { 0, 2.3, 0 },
				}),
				em(
					"spittle",
					"SPARKS",
					"HardGlow",
					"full",
					0,
					1450,
					0.35,
					{ LIME, LIME, MOSS2 },
					"linearOut",
					"linearOut",
					{
						rate = 20,
						lifetime = 0.5,
						speed_range = { 1, 3 },
						spread = 40,
						emit_dir = "Bottom",
						accel = { 0, -10, 0 },
						att_offset = { 0, 2.3, 0 },
						squash = 0,
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
					}
				),
				em("smoke", "SMOKE-DUST", "Smoke2", "full", 0, 1450, 1.0, SMOKE, "outCubic", "linearOut", {
					rate = 10,
					lifetime = 0.3,
					size_start = 0.5,
					speed_range = { 0.5, 1.5 },
					spread = 120,
					att_offset = { 0, 1.0, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } },
					neon = false,
				}),
				plain(
					"ground_crack",
					"DECAL",
					"decal",
					"full",
					0,
					1450,
					{ 6, 1, 6 },
					{ MOSS, LIME },
					"outCubic",
					"snap",
					{
						texture = "FxTex_Crack",
						anchor = "ground",
					}
				),
			},
		},
		-- [3] raid_pour (C3, 250, once per Grunt on its spawn frame): a lime glow pops out of the portal with a spray of
		-- lime / brass dots and one comet streak. Never more than one live at a time.
		{
			name = "raid_pour",
			dur_ms = 250,
			layers = {
				glow("pour_burst", "low", 0, 250, 3.2, { LIME, GOLD, MOSS2 }, { att_offset = { 0, 1.4, 0 } }),
				coins("pour_dots", "low", 0, 250, 8, 0.45, { 6, 12 }, { lifetime = 0.25, att_offset = { 0, 1.4, 0 } }),
				em(
					"pour_comet",
					"TRAIL",
					"Streak",
					"full",
					0,
					250,
					2.0,
					{ GOLD, LIME, MOSS2 },
					"linearOut",
					"linearOut",
					{
						count = 2,
						lifetime = 0.25,
						speed_range = { 6, 12 },
						spread = 50,
						emit_dir = "Front",
						orient = "VelocityParallel",
						squash = -0.5,
						att_offset = { 0, 1.4, 0 },
						alpha_keys = { { 0, 0.25 }, { 1, 1 } },
					}
				),
			},
		},
		-- [4] raid_close (C4, 550 = 1850-2400): the swirl and rim shrink away, the slit seals, a short moss puff.
		{
			name = "raid_close",
			dur_ms = 550,
			layers = {
				em("rim_close", "RING", "RingThick", "low", 0, 350, 3.0, RINGR, "easeIn", "linearOut", {
					count = 1,
					lifetime = 0.35,
					size_keys = { { 0, 3.0 }, { 0.6, 1.6 }, { 1, 0.4 } },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.4 }, { 1, 1 } },
					att_offset = { 0, 2.3, 0 },
					neon = true,
				}),
				portal("close_swirl", "CORE", "low", 0, 350, 3.0, {
					lifetime = 0.35,
					size_keys = { { 0, 3.0 }, { 0.6, 1.5 }, { 1, 0.3 } },
					rot_speed = { 120, 160 },
					alpha_keys = SOFT(0.4, 0.5, 1),
					att_offset = { 0, 2.3, 0 },
				}),
				slit("slit_seal", 150, 250, 2.4, {
					lifetime = 0.25,
					tier = "full",
					size_keys = { { 0, 2.4 }, { 0.6, 1.2 }, { 1, 0.3 } },
					att_offset = { 0, 1.7, 0 },
				}),
				em("puff", "SMOKE-DUST", "Smoke2", "full", 0, 550, 4.0, SMOKE, "outCubic", "linearOut", {
					count = 4,
					lifetime = 0.5,
					size_keys = { { 0, 4.0 }, { 1, 0.4 } },
					speed_range = { 0.5, 1.5 },
					spread = 120,
					att_offset = { 0, 1.8, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } },
					neon = false,
				}),
			},
		},
		-- [5] loot_coop (Co-op / Solo, 1500, on the merged die): the sack-portal swells, a ring of coins lifts, a coin
		-- stream pours up and out toward the MP counter with a lime / brass glow trail. The +MP count-up and counter pulse
		-- are UI tweens in the wiring (not particles).
		{
			name = "loot_coop",
			dur_ms = 1500,
			layers = {
				portal("telegraph_swell", "GLOW", "full", 0, 300, 2.8, {
					size_keys = { { 0, 1.6 }, { 0.5, 2.6 }, { 1, 2.0 } },
					alpha_keys = SOFT(0.3, 0.4, 1),
					lifetime = 0.3,
				}),
				coins("lift", "low", 0, 300, 12, 0.5, { 2, 3 }, {
					shape = "Disc",
					shape_style = "Surface",
					emit_dir = "Top",
					spread = 20,
					accel = { 0, 2, 0 },
					att_offset = { 0, 1.2, 0 },
				}),
				coins("coin_stream", "low", 300, 800, 4, 0.9, { 14, 20 }, {
					rate = 90,
					lifetime = 0.45,
					colors = { GOLD, GOLD, BRASS },
					alpha_keys = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } },
					neon = true,
					spread = 20,
					emit_dir = "Top",
					accel = { 0, 4, 0 },
					drag = 0.5,
					att_offset = { 0, 1.6, 0 },
					size_keys = { { 0, 0.9 }, { 0.7, 0.75 }, { 1, 0.4 } },
				}),
				em(
					"coin_glints",
					"SPARKS",
					"Sparkle4",
					"full",
					300,
					800,
					0.6,
					{ GOLD, GOLD, BRASS },
					"linearOut",
					"linearOut",
					{
						rate = 20,
						lifetime = 0.3,
						speed_range = { 10, 16 },
						emit_dir = "Top",
						spread = 14,
						rot = { 8, 52 },
						rot_speed = { -150, 150 },
						att_offset = { 0, 1.6, 0 },
						alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					}
				),
				em(
					"trail",
					"TRAIL",
					"Wisp1",
					"full",
					300,
					1100,
					1.2,
					{ GOLD, LIME, MOSS2 },
					"linearOut",
					"linearOut",
					{
						rate = 40,
						lifetime = 0.2,
						speed_range = { 8, 14 },
						emit_dir = "Top",
						spread = 16,
						att_offset = { 0, 1.6, 0 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.6 }, { 1, 1 } },
					}
				),
				tx("mp_label", 500, 1000, "+MP", GOLD, "die", 1.4),
				light("loot_light", 0, 500, 5, 1.6, GOLD, "linearOut"),
			},
		},
		-- [6] raid_receiver (Duel, 800, RECEIVER only, play at the raid T+0 on the opponent's own screen): moss tint 0.12
		-- for 300 ms plus a 0.08-stud camera nudge, both at +400 when the portal opens. Look only.
		{
			name = "raid_receiver",
			dur_ms = 800,
			layers = {
				plain(
					"recv_tint",
					"SCREEN",
					"screen",
					"full",
					400,
					300,
					{ 0.12, 0.08, 0.12 },
					{ MOSS },
					"pulse",
					"pulse"
				),
				-- lane-side lime spittle + moss puff when the portal opens (visible, not screen-only)
				em(
					"recv_spit",
					"SPARKS",
					"HardGlow",
					"low",
					400,
					400,
					0.5,
					{ LIME, LIME, MOSS2 },
					"linearOut",
					"linearOut",
					{
						count = 6,
						rate = 20,
						lifetime = 0.4,
						speed_range = { 4, 9 },
						spread = 70,
						emit_dir = "Top",
						accel = { 0, -12, 0 },
						att_offset = { 0, 1.2, 0 },
						squash = 0,
						alpha_keys = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
					}
				),
				em("recv_puff", "SMOKE-DUST", "Smoke2", "full", 400, 400, 1.2, SMOKE, "outCubic", "linearOut", {
					count = 3,
					rate = 8,
					lifetime = 0.4,
					size_start = 0.6,
					speed_range = { 0.5, 1.5 },
					spread = 120,
					att_offset = { 0, 1.0, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = false,
				}),
			},
		},
	},
	-- Merge (1400, the signature, both modes): flare + ground ring at 0, the die's own portal opens (backOut), holds, closes
	-- (one Spiral particle whose size keys carry open / hold / close); the sack bursts into lumps and coins at 350 and four
	-- claws reach out 350-700; lime light, one lime screen tint at 200-800. The mode fork (SEND / loot stream) is ability [1] / [5].
	merge = {
		dur_ms = 1400,
		layers = {
			flash("ma_flare", "full", 0, 120, 3.6, { att_offset = { 0, 1.4, 0 } }),
			flat("mb_ground_ring", "RingThin", "full", 0, 500, 3.6, { lifetime = 0.5, size_start = 1.0 }),
			portal("md_portal_open", "CORE", "low", 0, 1400, 2.6, {
				lifetime = 1.4,
				size_keys = { { 0, 0.4 }, { 0.25, 2.6 }, { 0.35, 2.5 }, { 0.7, 2.5 }, { 1, 0.3 } },
				rot_speed = { 280, 320 },
				alpha_keys = { { 0, 0.45 }, { 0.25, 0.25 }, { 0.8, 0.3 }, { 1, 0.85 } },
				att_offset = { 0, 2.0, 0 },
			}),
			em(
				"md_sack_burst",
				"SPARKS",
				"square",
				"low",
				350,
				900,
				0.5,
				{ BRASS, BRASS, DBRASS },
				"linearOut",
				"linearOut",
				{
					count = 8,
					lifetime = 0.7,
					speed_range = { 10, 20 },
					spread = 180,
					accel = { 0, -16, 0 },
					drag = 1,
					squash = 0.15,
					rot = { 0, 360 },
					rot_speed = { -400, 400 },
					att_offset = { 0, 2.0, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = false,
				}
			),
			coins("md_coins", "full", 350, 900, 10, 0.55, { 10, 20 }, {
				lifetime = 0.7,
				accel = { 0, -16, 0 },
				drag = 1,
				att_offset = { 0, 2.0, 0 },
			}),
			claws("md_hand_reach", "full", 350, 350, 4, 1.6, { att_offset = { 0, 2.0, 0 } }),
			light("mb_light", 0, 650, 6, 3.0, LIME, "pulse"),
			plain("mc_tint", "SCREEN", "screen", "full", 200, 600, { 0.25, 0.1, 0.25 }, { LIME }, "pulse", "pulse"),
		},
	},
	-- Summon (500): the portal pops on the die (backOut), coins spill, claws grab and let go, lime glints.
	summon = {
		dur_ms = 500,
		layers = {
			portal("portal_pop", "CORE", "low", 0, 350, 1.95, {
				lifetime = 0.35,
				size_keys = { { 0, 0.3 }, { 0.5, 1.95 }, { 1, 1.4 } },
				alpha_keys = SOFT(0.2, 0.35, 1),
				att_offset = { 0, 1.4, 0 },
			}),
			coins("coins", "low", 80, 370, 8, 0.5, { 4, 8 }, { lifetime = 0.37, att_offset = { 0, 1.4, 0 } }),
			claws("summon_hands", "full", 100, 300, 3, 1.5, { att_offset = { 0, 1.4, 0 } }),
			em(
				"sparkle",
				"SPARKS",
				"Sparkle4",
				"full",
				200,
				300,
				0.7,
				{ PALE, LIME, MOSS2 },
				"linearOut",
				"linearOut",
				{
					count = 8,
					lifetime = 0.3,
					speed_range = { 6, 12 },
					spread = 180,
					rot = { 8, 52 },
					rot_speed = { -120, 120 },
					att_offset = { 0, 1.4, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				}
			),
		},
	},
}

return M05
