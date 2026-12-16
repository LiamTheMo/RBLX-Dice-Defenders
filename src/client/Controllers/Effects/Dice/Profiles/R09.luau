--!strict
-- TEMPORARY profile for R09 Silkflip: a copy of the old R03 profile until this die gets its own VFX pass.
-- R09 Volley (Rare), schema 2, EMITTER-FIRST (W-155): look only, the server owns every number. Source:
-- _work_vfx\dice\R09\study.json + emitter_build.md. Zero meshes: the block-arrow bolt is a Spike emitter (thin pointed
-- streak, VelocityParallel) with a trail, hits are an unequal-ray Spike burst under a Star12 flare and a soft
-- R03_HaloRing. The old Fx_R03_Arrow / FxShared_Orb layers became emitters under the same layer ids.
-- Rare cap: 4 layers per beat. Screen nudge (spread_nudge) is refused for Rare by LayerFxLogic, so it is omitted.
local R09 = {}

-- Sheet is red only: WHITE is a bright red tint (no white stops), SOFT = base red so mids never read salmon/pink.
local WHITE, SOFT, RED, DEEP, EMBER = "#FF5A5A", "#FF3B3B", "#FF3B3B", "#D61F1F", "#B7192A"
local HOT = { WHITE, SOFT, RED } -- white core -> soft red -> red
local COOL = { RED, DEEP, EMBER }

-- Fills the shared defaults: s = size (studs, one number), size / alpha = curve names (default linearOut).
local function layer(t: { [string]: any }): { [string]: any }
	t.tier = t.tier or "full"
	t.count = t.count or 0
	t.curves = { size = t.size or "linearOut", alpha = t.alpha or "linearOut" }
	t.size_studs = { t.s, t.s, t.s }
	t.size, t.alpha, t.s = nil, nil, nil
	return t
end

-- Same emitter fired along another lane: one more arrow of the same role (one layer under W-078), own id and yaw.
local function lane(base: { [string]: any }, id: string, rz: number, over: { [string]: any }?): { [string]: any }
	local c = table.clone(base)
	c.id, c.att_angles = id, { 0, 0, rz } -- tilt about Z = distinct direction (yaw alone does nothing)
	c.curves, c.size_studs = table.clone(base.curves), table.clone(base.size_studs)
	for k, v in over or {} do
		c[k] = v
	end
	return c
end

-- One hit beat; only the flare texture, ray count, sizes and halo grow with the enemy.
local function hit(
	sfx: string,
	durMs: number,
	flare: string,
	rays: number,
	flash: number,
	star: number,
	halo: number,
	boss: boolean?
)
	return {
		dur_ms = durMs,
		layers = {
			layer({
				id = "hit_flash" .. sfx,
				role = "FLASH",
				kind = "emitter",
				texture = "FxTex_SoftGlow",
				start_ms = 0,
				dur_ms = 160,
				size = "easeOut",
				colors = { SOFT, RED, DEEP },
				s = flash * 1.15,
				size_start = flash * 0.9, -- fix13b: big from t0 (no tiny-dot gap)
				alpha_keys = { { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } }, -- fix13c: holds into the ring (no empty frame)
				count = 1,
				lifetime = 0.16,
				tier = "low",
			}),
			layer({
				id = "hit_core" .. sfx,
				role = "CORE",
				kind = "emitter",
				texture = "FxTex_Spike",
				start_ms = 0,
				dur_ms = 200,
				size = "easeOut",
				colors = { SOFT, RED, DEEP }, -- fix13c: deeper red, less cream/pink-white
				s = star * 0.8,
				size_start = star * 0.5,
				alpha_keys = { { 0, 0.05 }, { 1, 1 } },
				count = rays,
				lifetime = 0.2,
				speed = if boss then 9 else 5,
				spread = 180,
				orient = "VelocityParallel",
				squash = -0.2,
				rot = { -8, 8 },
				tier = "low",
			}),
			layer({
				id = "hit_sparks" .. sfx,
				role = "SPARKS",
				kind = "emitter",
				texture = flare,
				start_ms = 0,
				dur_ms = 250,
				size = "easeOut",
				colors = { WHITE, RED, DEEP },
				s = star,
				size_start = star * 0.6,
				count = 1,
				lifetime = 0.25,
				rot = { -8, 8 },
				tier = "low",
			}),
			layer({
				id = "hit_ring" .. sfx,
				role = "RING",
				kind = "emitter",
				texture = "FxTex_R03_HaloRing",
				start_ms = 0,
				dur_ms = durMs - 10,
				size = "easeOut",
				colors = if boss then { RED, RED, DEEP } else COOL, -- no white stops
				alpha_keys = if boss then { { 0, 0.3 }, { 1, 1 } } else { { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }, -- boss ring opacity <= 0.7; fix13c: ring visible from frame 1
				size_start = (if boss then 4.5 else halo) * 0.55,
				s = if boss then 4.5 else halo,
				count = 1,
				lifetime = (durMs - 10) / 1000,
			}),
		},
	}
end

R09.id = "R09"
R09.schema = 2
R09.name = "Silkflip"
R09.palette = { hot = WHITE, mid = RED, cool = DEEP }
-- Thin shaft: squash -0.85 + small size so three lanes never merge into a slab; pink-red, never white, opacity <= 0.8.
local SHAFT = { SOFT, RED, DEEP }
local SHAFT_A = { { 0, 0.25 }, { 0.5, 0.3 }, { 1, 1 } } -- transparency keys: opacity peaks 0.75
local function arrow(id: string, over: { [string]: any }): { [string]: any }
	local t: { [string]: any } = {
		id = id,
		role = "CORE",
		kind = "emitter",
		texture = "FxTex_Spike",
		start_ms = 0,
		colors = SHAFT,
		alpha_keys = SHAFT_A,
		neon = false,
		spread = 0,
		squash = -0.85,
		rot = { 0, 0 },
		orient = "VelocityParallel",
		tier = "full",
	}
	for k, v in over do
		t[k] = v
	end
	return layer(t)
end

-- Small chevron head riding one lane (own tiny emitter, same att_angles / att_offset as its shaft).
local function head(id: string, shaft: { [string]: any }, over: { [string]: any }?): { [string]: any }
	local t = table.clone(shaft)
	t.id, t.texture, t.squash, t.colors = id, "FxTex_C02_Dart", 0, { SOFT, RED, DEEP }
	t.size_studs, t.curves = { 0.55, 0.55, 0.55 }, table.clone(shaft.curves)
	for k, v in over or {} do
		t[k] = v
	end
	return t
end

-- Three lanes of one shaft: angles (rz, or rx for flight) and offsets are per lane.
local function lanes(base: { [string]: any }, ids: { string }, angles: { { number } }, offs: { { number } })
	local out = {}
	for i, id in ids do
		out[i] = lane(base, id, 0, { att_angles = angles[i], att_offset = offs[i], tier = "full" })
	end
	return out
end

local idleSpike = arrow("idle_spike", {
	role = "SPARKS",
	dur_ms = 2000,
	s = 0.7,
	size_start = 0.6, -- burst at t=0 (count 1) so the first frames are not empty
	count = 1,
	rate = 1.5,
	lifetime = 1.5,
	speed = 0.3,
	att_angles = { 0, 0, -90 }, -- emission +X: three aligned horizontal arrows
	att_offset = { 0, 1.2, 0 },
})
-- Round 10: three lanes at y +0.35 / 0 / -0.35 (centre = mesh arrow), flanks staggered in x by 0.3.
local IDLE_OFF = { { 0.3, 0.35, 0 }, { 0, 0, 0 }, { -0.3, -0.35, 0 } }
local FLAT = { { 0, 0, -90 }, { 0, 0, -90 }, { 0, 0, -90 } }

local fireArrow = arrow("fire_core", {
	dur_ms = 90,
	s = 0.5,
	size_start = 0.4,
	count = 1,
	lifetime = 0.15,
	speed = 8,
	att_angles = { 0, 0, -90 },
})
local FIRE_ANG = { { 0, 0, -90 }, { 0, 0, -90 }, { 0, 0, -90 } } -- parallel: no collapse into a cross
local FIRE_OFF = { { 0.3, 0.35, 0 }, { 0, 0, 0 }, { -0.3, -0.35, 0 } }

local spreadArrow = arrow("spread_core", {
	dur_ms = 120,
	s = 0.5,
	size_start = 0.4,
	count = 1,
	lifetime = 0.16,
	speed = 18, -- 3 studs of travel: the +-30 deg lanes diverge ~1.5 studs from one point
})
local SPR_ANG = { { 0, 0, -120 }, { 0, 0, -90 }, { 0, 0, -60 } }
local SPR_OFF = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }

local idleShafts = lanes(idleSpike, { "idle_spike", "idle_spike2", "idle_spike3" }, FLAT, IDLE_OFF)
local fireShafts = lanes(fireArrow, { "fire_core", "fire_arrow2", "fire_arrow3" }, FIRE_ANG, FIRE_OFF)
local spreadShafts = lanes(spreadArrow, { "spread_core", "spread_core2", "spread_core3" }, SPR_ANG, SPR_OFF)

-- Round 9 (W-167): the centre arrow of each beat is ONE small accent mesh layer (Fx_R03_Arrow, camera-facing, snap = held
-- opaque); the two flank lanes stay emitter shafts + Dart heads (att_angles / att_offset). Soft glow halo, trail and sparks
-- are restored around them. Layers per beat: mesh, CORE emitters (flank shafts+heads), GLOW emitters, SPARKS or trail = 4.
local function heads(shafts: { { [string]: any } }, ids: { string }, over: { [string]: any })
	local out = {}
	for i, sh in shafts do
		out[i] = head(ids[i], sh, over)
		out[i].tier = "full"
	end
	return out
end
local function cat(...: { { [string]: any } }): { { [string]: any } }
	local out = {}
	for _, list in { ... } do
		for _, v in list do
			table.insert(out, v)
		end
	end
	return out
end
local function flanks(shafts: { { [string]: any } }, headIds: { string }, over: { [string]: any }?)
	local f = { shafts[1], shafts[3] }
	return cat(f, heads(f, headIds, over or {}))
end
-- Round 10: pink-red (the mesh layer always renders Neon, opaque until 85% of its life via snap). s = longest side in
-- studs for Layers.buildMesh (1.2 -> arrow 1.2 x 0.26 x 0.3); the flight core is a cube of s / 1.4 studs (buildTravel),
-- so the flight mesh is kept tiny (0.4 -> 0.29 stud dot) instead of the old 0.79 stud white blob.
local function meshArrow(id: string, durMs: number, s: number): { [string]: any }
	return layer({
		id = id,
		role = "CORE",
		kind = "mesh",
		mesh = "Fx_R03_Arrow",
		start_ms = 0,
		dur_ms = durMs,
		colors = { RED },
		s = s,
		alpha = "snap",
		tier = "low",
	})
end
local GLOW_A = { { 0, 0.7 }, { 1, 1 } } -- soft halo: peak opacity 0.3, so the arrows read through it
local function glow(id: string, durMs: number, over: { [string]: any }): { [string]: any }
	local t: { [string]: any } = {
		id = id,
		role = "GLOW",
		kind = "emitter",
		texture = "FxTex_SoftGlow",
		start_ms = 0,
		dur_ms = durMs,
		colors = { SOFT, RED, DEEP },
		alpha_keys = GLOW_A,
		s = 1.5,
		size_start = 0.9,
		count = 1,
		lifetime = 0.5,
		tier = "low",
	}
	for k, v in over do
		t[k] = v
	end
	return layer(t)
end
local function sparks(id: string, durMs: number, over: { [string]: any }): { [string]: any }
	local t: { [string]: any } = {
		id = id,
		role = "SPARKS",
		kind = "emitter",
		texture = "FxTex_Sparkle4",
		start_ms = 0,
		dur_ms = durMs,
		colors = { WHITE, SOFT, RED },
		s = 0.5,
		size_start = 0.4,
		count = 2,
		lifetime = 0.3,
		speed = 3,
		spread = 180,
		tier = "full",
	}
	for k, v in over do
		t[k] = v
	end
	return layer(t)
end

R09.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = cat(
			{
				meshArrow("idle_arrow", 2000, 1.2),
			},
			flanks(idleShafts, { "idle_head1", "idle_head3" }),
			{
				glow("idle_glow", 2000, { rate = 1.5, lifetime = 2, s = 1.1, size_start = 0.8 }),
				sparks("idle_motes", 2000, { count = 1, rate = 2, lifetime = 1.5, speed = 0.8, s = 0.5 }),
			}
		),
	},
	fire = {
		dur_ms = 90,
		layers = cat(
			{
				meshArrow("fire_arrow", 90, 1.2),
			},
			flanks(fireShafts, { "fire_heads", "fire_head3" }),
			{
				glow("fire_glow", 90, { s = 1.3, size_start = 0.9, lifetime = 0.15 }),
				sparks("fire_sparks", 90, { lifetime = 0.15, speed = 6, spread = 40 }),
			}
		),
	},
	flight = { -- one per bolt; every emitter rides the bolt (locked_to_part). Fix 5: one red lance head, soft streak tail behind, no flank shards
		dur_ms = 300,
		layers = {
			-- pointed 1.4 x 0.45 stud lance (FxTex_R03_Lance), red-led, Front-aimed so it points along the shot
			layer({
				id = "fl_core",
				role = "CORE",
				kind = "emitter",
				texture = "FxTex_R03_Lance2",
				start_ms = 0,
				dur_ms = 300,
				colors = { RED, RED, DEEP }, -- fix6: pure red centre, no pink-white
				alpha_keys = { { 0, 0.3 }, { 0.8, 0.3 }, { 1, 1 } }, -- fix8: opacity cap 0.7 so additive stacking stays red
				s = 1.6,
				size_start = 1.4,
				count = 1,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				neon = true,
				tier = "low",
			}),
			-- tapered soft streak shed BEHIND the head (soft ramp, deep red), replaces the flat trail bar
			layer({
				id = "fl_trail",
				role = "SPARKS",
				kind = "emitter",
				texture = "FxTex_StreakClean",
				start_ms = 0,
				dur_ms = 300,
				colors = { RED, DEEP, DEEP },
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.5 }, { 1, 1 } },
				s = 2.4,
				size_start = 1.8,
				count = 1,
				rate = 20,
				lifetime = 0.5,
				speed = 0.4,
				spread = 4,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.3 },
				locked_to_part = true,
				aim = true,
				neon = true,
				tier = "low",
			}),
			glow("fl_glow", 300, {
				role = "SPARKS",
				alpha_keys = { { 0, 0.85 }, { 1, 1 } },
				rate = 10,
				count = 1,
				lifetime = 0.35,
				s = 1.0,
				size_start = 0.6,
				locked_to_part = true,
				tier = "full",
			}),
			-- shed behind only, back axis, narrow cone, small
			sparks("fl_sparks", 300, {
				count = 1,
				rate = 5,
				lifetime = 0.4,
				speed = 3,
				s = 0.3,
				size_start = 0.25,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				spread = 15,
				locked_to_part = true,
				tier = "full",
			}),
		},
	},
	hit = {
		normal = hit("", 560, "FxTex_Star12", 4, 2.0, 3.0, 3.4),
		heavy = hit("_heavy", 640, "FxTex_StarFine", 7, 3.4, 5.0, 5.8),
		boss = hit("_boss", 760, "FxTex_StarBurst", 9, 5.0, 8.5, 9.5, true),
	},
	ability = {
		{
			name = "spread",
			dur_ms = 120,
			layers = cat(
				{
					meshArrow("spread_arrow", 120, 1.2),
				},
				flanks(spreadShafts, { "spread_head1", "spread_head3" }, { size_studs = { 0.8, 0.8, 0.8 } }),
				{
					glow("spread_glow", 120, { s = 1.9, size_start = 0.9, lifetime = 0.16 }),
					sparks("spread_sparks", 120, { lifetime = 0.16, speed = 8, spread = 60 }),
				}
			),
		},
	},
	status = {
		start = {
			dur_ms = 560,
			layers = {
				layer({
					id = "st_embers",
					role = "SPARKS",
					kind = "emitter",
					texture = "FxTex_Ember",
					start_ms = 0,
					dur_ms = 560,
					colors = { RED, DEEP, EMBER },
					alpha_keys = { { 0, 0.2 }, { 1, 1 } }, -- visible from t=0
					s = 0.7,
					size_start = 0.6,
					count = 3,
					lifetime = 0.9,
					speed = 2.5,
					spread = 40,
					tier = "low",
				}),
				layer({
					id = "st_glow",
					role = "GLOW",
					kind = "emitter",
					texture = "FxTex_SoftGlow",
					start_ms = 0,
					dur_ms = 560,
					size = "easeOut",
					alpha = "linearOut",
					colors = COOL,
					s = 3,
					size_start = 1.6,
					count = 1,
					lifetime = 0.55,
				}),
			},
		},
	},
	merge = {
		dur_ms = 500,
		layers = {
			layer({
				id = "mg_ring",
				role = "RING",
				kind = "decal",
				texture = "FxTex_R03_HaloRing",
				start_ms = 0,
				dur_ms = 350,
				size = "easeOut",
				colors = { SOFT, RED },
				s = 3,
				anchor = "ground",
				tier = "low",
			}),
			layer({
				id = "mg_stars",
				role = "SPARKS",
				kind = "emitter",
				texture = "FxTex_Sparkle4",
				start_ms = 0,
				dur_ms = 350,
				colors = HOT,
				s = 0.6,
				count = 3,
				lifetime = 0.5,
				speed = 5,
				spread = 180,
				rot = { 0, 45 },
				tier = "low",
			}),
			layer({
				id = "mg_flash",
				role = "FLASH",
				kind = "emitter",
				texture = "FxTex_Star8",
				start_ms = 0,
				dur_ms = 200,
				size = "easeOut",
				colors = HOT,
				s = 2.6,
				count = 1,
				lifetime = 0.2,
			}),
			layer({
				id = "mg_motes",
				role = "SPARKS",
				kind = "emitter",
				texture = "FxTex_Spiral",
				start_ms = 0,
				dur_ms = 500,
				colors = { SOFT, RED, DEEP },
				s = 0.9,
				size_start = 0.5,
				rate = 12,
				rot = { 0, 360 },
				rot_speed = { 180, 360 },
				lifetime = 0.6,
				speed = 3,
				spread = 180,
			}),
		},
	},
	summon = {
		dur_ms = 400,
		layers = {
			layer({
				id = "sm_sparks",
				role = "SPARKS",
				kind = "emitter",
				texture = "FxTex_Spike",
				start_ms = 0,
				dur_ms = 300,
				size = "easeOut",
				colors = HOT,
				s = 3,
				size_start = 1.4,
				count = 2,
				lifetime = 0.3,
				speed = 7,
				spread = 30,
				orient = "VelocityParallel",
				tier = "low",
			}),
			layer({
				id = "sm_ring",
				role = "RING",
				kind = "decal",
				texture = "FxTex_R03_HaloRing",
				start_ms = 0,
				dur_ms = 280,
				size = "easeOut",
				colors = { SOFT, RED },
				s = 2.6,
				anchor = "ground",
				tier = "low",
			}),
			layer({
				id = "sm_glow",
				role = "GLOW",
				kind = "emitter",
				texture = "FxTex_SoftGlow",
				start_ms = 0,
				dur_ms = 400,
				size = "easeOut",
				colors = COOL,
				s = 2.4,
				count = 1,
				lifetime = 0.4,
			}),
		},
	},
}

return R09
