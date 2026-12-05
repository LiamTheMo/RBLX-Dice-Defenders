--!strict
-- C01 Pebble, schema 2 (look only; the server owns every number). Source: _work_vfx\dice\C01\study.json (W-029/W-031/W-125).
-- Clip layers (ClipData\C01.luau, generated): mesh size_studs = the mesh's native size, the clip scale does the sizing.
-- Fallbacks used: the smooth matte Ball part (W-029) has no layer kind yet, so the flight / hit
-- core uses FxShared_Orb (tinted matte, neon = false). Decal 45 degree rotation is not expressible and is skipped.
local C01 = {}

local HI, MID, BASE, SMOKE, WHITE = "#C8CCD2", "#8F949C", "#6B6F76", "#A3A7AD", "#FFFFFF"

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

local function hit(
	sfx: string,
	durMs: number,
	flashMs: number,
	flash: number,
	core: number,
	sparkMs: number,
	sparks: number,
	speed: number,
	life: number,
	spark: number
)
	return {
		dur_ms = durMs,
		clip = "C01_hit",
		layers = {
			{
				id = "hit_flash" .. sfx,
				role = "FLASH",
				kind = "emitter",
				tier = "low",
				texture = "FxTex_Star8",
				start_ms = 0,
				dur_ms = flashMs,
				curves = curves("easeOut", "decay"),
				colors = { WHITE },
				size_studs = { flash, flash, flash },
				count = 1,
				lifetime = 0.12,
				neon = true,
			},
			{
				id = "hit_core" .. sfx,
				role = "CORE",
				kind = "mesh",
				tier = "low",
				mesh = "FxShared_Orb",
				start_ms = 0,
				dur_ms = 160,
				curves = curves("outCubic", "linearOut"),
				colors = { BASE },
				size_studs = { core, core, core },
				count = 0,
				clip_track = "core",
				neon = false,
				anchor = "enemy",
			},
			{
				id = "hit_sparks" .. sfx,
				role = "SPARKS",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Star4",
				start_ms = 0,
				dur_ms = sparkMs,
				curves = curves("linearOut", "linearOut"),
				colors = { HI },
				size_studs = { spark, spark, spark },
				count = sparks,
				lifetime = life,
				speed = speed,
				spread = 180, -- the draft scatters the sparks all round (one direction stacked them into a single star)
				neon = true,
			},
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
		clip = "C01_idle",
		loop = true,
		layers = {
			{
				id = "idle_glow",
				role = "GLOW",
				kind = "mesh",
				tier = "full",
				mesh = "Fx_C01_CrackLine",
				start_ms = 0,
				dur_ms = 1000,
				curves = curves("linear", "linear"),
				colors = { HI },
				size_studs = { 2.2, 0.15, 0.4354 },
				count = 0,
				clip_track = "crack",
				neon = true,
			},
		},
	},
	fire = {
		dur_ms = 350,
		clip = "C01_fire",
		layers = {
			{
				id = "fire_crack",
				role = "GLOW",
				kind = "mesh",
				tier = "full",
				mesh = "Fx_C01_CrackLine",
				start_ms = 0,
				dur_ms = 250,
				curves = curves("linear", "linear"),
				colors = { HI },
				size_studs = { 2.2, 0.15, 0.4354 },
				count = 0,
				clip_track = "crack",
				neon = true,
			},
			{
				id = "fire_halo", -- review C1 fix 2: soft glow about 1.5x the crack, peaking near 250 ms
				role = "GLOW",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_SoftGlow",
				start_ms = 80,
				dur_ms = 250,
				curves = curves("linear", "pulse"),
				colors = { MID },
				size_studs = { 2.6, 2.6, 2.6 },
				count = 1,
				lifetime = 0.22,
				neon = true,
			},
			{
				id = "fire_dust", -- review C1 fix 3: 5 chunky chips, opaque and full size at birth, rising
				role = "SMOKE-DUST",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Ember",
				start_ms = 60,
				dur_ms = 290,
				curves = curves("snap", "linearOut"),
				colors = { HI },
				size_studs = { 0.3, 0.3, 0.3 },
				count = 5,
				lifetime = 0.28,
				speed = 1.2,
				spread = 50,
				neon = true,
			},
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			{
				id = "flight_core",
				role = "CORE",
				kind = "mesh",
				tier = "low",
				mesh = "FxShared_Orb",
				start_ms = 0,
				dur_ms = 400,
				curves = curves("linear", "linear"),
				colors = { MID },
				size_studs = { 0.9, 0.9, 0.9 },
				count = 0,
				neon = false,
			},
			{
				id = "flight_dust_stream",
				role = "SMOKE-DUST",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Smoke1",
				start_ms = 0,
				dur_ms = 400,
				curves = curves("outExpo", "linearOut"),
				colors = { SMOKE },
				size_studs = { 0.8, 0.8, 0.8 }, -- review C1 fix 5 (study 0.5-1.0; W-125's 0.2 left the stream invisible)
				count = 0,
				rate = 70,
				lifetime = 0.3,
				neon = false,
			},
			{
				id = "flight_shed",
				role = "SPARKS",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Ember",
				start_ms = 0,
				dur_ms = 400,
				curves = curves("snap", "linearOut"),
				colors = { HI },
				size_studs = { 0.3, 0.3, 0.3 }, -- review C1 fix 6: chips that stay visible behind the ball
				count = 0,
				rate = 20,
				lifetime = 0.3,
				neon = true,
			},
		},
	},
	hit = {
		normal = hit("", 400, 33, 2.2, 0.9, 250, 5, 15, 0.25, 0.45),
		heavy = hit("_heavy", 450, 33, 2.6, 1.2, 300, 8, 4.5, 0.3, 0.35),
		boss = hit("_boss", 500, 50, 3.6, 1.6, 350, 10, 3.5, 0.35, 0.4),
	},
	ability = {
		{
			name = "grunt_bonus",
			dur_ms = 600,
			clip = "C01_proc",
			layers = {
				{
					id = "proc_chip",
					role = "CORE",
					kind = "mesh",
					tier = "low",
					mesh = "FxShared_RockChipA",
					start_ms = 0,
					dur_ms = 350,
					curves = curves("outCubic", "linearOut"),
					colors = { MID },
					size_studs = { 1.6786, 1.159, 1.4976 }, -- review C1 fix 11: 2x (clip scale ~0.22 left 0.18 stud chips)
					count = 0,
					clip_track = "chip_a",
					neon = false,
					anchor = "enemy",
				},
				{
					id = "proc_chip_b",
					role = "CORE",
					kind = "mesh",
					tier = "full",
					mesh = "FxShared_RockChipB",
					start_ms = 0,
					dur_ms = 350,
					curves = curves("outCubic", "linearOut"),
					colors = { MID },
					size_studs = { 1.9334, 1.1956, 1.4676 },
					count = 0,
					clip_track = "chip_b",
					neon = false,
					anchor = "enemy",
				},
				{
					id = "proc_badge",
					role = "BADGE",
					kind = "badge",
					tier = "low",
					texture = "FxTex_BadgePlate",
					start_ms = 60,
					dur_ms = 540,
					curves = curves("backOut", "snap"), -- "back-out then fade" (study): decay was ~90% transparent at full size
					colors = { HI, MID },
					size_studs = { 1, 1, 1 },
					count = 0,
					text = "+5%",
					anchor = "enemy",
				},
			},
		},
	},
	status = {
		-- The hit mark (no status on C01): DiceWiring plays this stage on every landed hit.
		start = {
			dur_ms = 400,
			layers = {
				{
					id = "status_crack_mark",
					role = "DECAL",
					kind = "decal",
					tier = "full",
					texture = "FxTex_Crack",
					start_ms = 0,
					dur_ms = 400,
					curves = curves("outCubic", "snap"), -- size grows fast, alpha holds then fades (review C1 fix 10); BASE = SHADOW
					colors = { BASE },
					size_studs = { 2.4, 1, 2.4 }, -- the Crack texture fills ~40% of its square: 2.4 draws a ~1 stud crack (review C1 fix 10)
					count = 0,
					anchor = "ground",
				},
			},
		},
	},
	merge = {
		dur_ms = 350,
		clip = "C01_merge",
		layers = {
			{
				id = "merge_ring",
				role = "RING",
				kind = "mesh",
				tier = "low",
				mesh = "FxShared_RingThick",
				start_ms = 0,
				dur_ms = 300,
				curves = curves("easeOut", "linearOut"),
				colors = { MID },
				size_studs = { 1, 0.2, 1 },
				count = 0,
				clip_track = "ring",
				neon = false,
				flat = true,
			},
			{
				id = "merge_sparks",
				role = "SPARKS",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Star4",
				start_ms = 0,
				dur_ms = 350,
				curves = curves("linearOut", "linearOut"),
				colors = { HI },
				size_studs = { 0.3, 0.3, 0.3 },
				count = 6,
				lifetime = 0.3,
				speed = 6,
				spread = 180,
				neon = true,
			},
		},
	},
	summon = {
		dur_ms = 300,
		clip = "C01_summon",
		layers = {
			{
				id = "summon_smoke_dust",
				role = "SMOKE-DUST",
				kind = "emitter",
				tier = "full",
				texture = "FxTex_Smoke1",
				start_ms = 0,
				dur_ms = 300,
				curves = curves("outExpo", "linearOut"), -- review C1 fix 12: puff peaks early, fills the 100 ms gap
				colors = { SMOKE },
				size_studs = { 1.6, 1.6, 1.6 },
				count = 3,
				lifetime = 0.35,
				neon = false,
			},
			{
				id = "summon_chip",
				role = "CORE",
				kind = "mesh",
				tier = "low",
				mesh = "FxShared_RockChipB",
				start_ms = 0,
				dur_ms = 300,
				curves = curves("outCubic", "linearOut"),
				colors = { BASE },
				size_studs = { 0.9667, 0.5978, 0.7338 },
				count = 0,
				clip_track = "chip",
				neon = false,
			},
		},
	},
}

return C01
