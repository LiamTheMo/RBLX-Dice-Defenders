--!strict
-- One-shot secondary geometry. Each profile supplies its own paths and palette.
-- The base particles and trail always work without these parts. No ambient clips
-- compete with the existing Twinvoid orbit or spend a slot for a whole match.
local Motion = {}
local clips: { [string]: any } = {}
local tau = math.pi * 2

-- Width, height and depth ratios preserve the template's working plane.
local shapes: { [string]: { any } } = {
	sickle = { "Fx_E11_ScytheArc", 0.055, 0.39 },
	segment = { "Fx_E11_RingSeg", 0.055, 1 },
	streak = { "W2_AirStreakArc", 0.28, 0.15 },
	helix = { "W2_UpdraftHelixA", 0.85, 1 },
	funnel = { "W2_UpdraftHelixB", 1.34, 1 },
	star = { "FxShared_Star8", 0.08, 1 },
	ring = { "FxShared_RingThin", 0.045, 1 },
	vortex = { "Fx_E03_Vortex", 0.045, 1 },
	frame = { "Fx_C02_RimFrame", 0.055, 1 },
	chain = { "FxShared_ChainLink", 0.22, 1.5 },
	spear = { "FxShared_Spike", 5, 1 },
	shard = { "FxShared_Shard", 2.4, 0.45 },
	gem = { "Fx_L02_Diamond", 1.15, 0.46 },
	die = { "Fx_L02_GhostDie", 1, 1 },
	orb = { "FxShared_Orb", 1, 1 },
	disc = { "FxShared_Disc", 0.12, 1 },
	rock = { "FxShared_RockChipA", 0.87, 0.86 },
	dart = { "Fx_R03_Arrow", 0.19, 0.22 },
}

-- Per track: shape, path, width in studs, tint, azimuth in degrees,
-- optional delay as fraction of beat, optional height offset in studs.
type Strand = { any }
type Pose = (number, number, number) -> (number, number, number, number, number, number)
-- radius, elevation, yaw, tilt, uniform scale and opacity. The path rotates
-- the local horizontal radius around Y, so pairs can mirror or spiral.
local paths: { [string]: Pose } = {
	sweep = function(t, a, w)
		local u = 1 - (1 - t) ^ 3
		return w * 0.22, 0.4 + 2 * math.sin(t * math.pi), a + u * 4.5, 0.36 * math.cos(a), 0.44 + 0.56 * u, 0.9
	end,
	wheel = function(t, a, w)
		return 0,
			0.4 + w * 0.32 * (1 - (1 - t) ^ 3),
			a + 1.6 * t,
			0.55 + math.sin(t * math.pi) * 0.6,
			0.28 + 0.72 * math.sin(t * math.pi * 0.8),
			0.78
	end,
	flare = function(t, a, _w)
		return 0, 0.25 + t * 0.9, a + 1.5 * t, 0.09, 0.16 + 0.95 * (1 - (1 - t) ^ 3), 0.8
	end,
	coil = function(t, a, w)
		return 0, w * (0.12 + 0.53 * t), a + tau * t, 0, 0.2 + 0.8 * math.sin(t * math.pi * 0.8), 0.64
	end,
	crown = function(t, a, w)
		return w * 0.49,
			0.25 + w * 0.46 * math.sin(t * math.pi),
			a + 3.8 * t,
			-0.4,
			0.45 + 0.55 * math.sin(t * math.pi),
			0.8
	end,
	fall = function(t, a, _w)
		local u = math.min(1, t / 0.62) ^ 2
		return (1 - u) * 2.4,
			7 * (1 - u) + 0.35,
			a + 0.35 * u,
			math.pi - 0.25 * (1 - u),
			1 - 0.65 * math.max(0, t - 0.62) / 0.38,
			0.9
	end,
	erupt = function(t, a, w)
		local u = 1 - (1 - t) ^ 3
		return 1.9 * u, w * (0.25 + 1.8 * u), a, 0.32, 0.12 + 0.88 * u, 0.9
	end,
	scatter = function(t, a, _w)
		return 1 + 3 * t, 0.4 + 3 * math.sin(t * math.pi), a + 0.54 * t, t * 5, 1 - 0.65 * t, 0.85
	end,
	rise = function(t, a, _w)
		return 0, 0.2 + 5 * t, a + t * 2.8, 0.08, 0.34 + 0.66 * math.sin(t * math.pi * 0.7), 0.82
	end,
	pull = function(t, a, _w)
		return 4.4 * (1 - t * t), 0.55 + 1.9 * math.sin(t * math.pi), a + 3.3 * t, t * 1.35, 1 - 0.7 * t * t, 0.86
	end,
	orbit = function(t, a, _w)
		return 2.9, 1.25 + 1.45 * math.sin(t * math.pi), a + 4.85 * t, 0.24, 0.68 + 0.32 * math.sin(t * math.pi), 0.85
	end,
	lens = function(t, a, _w)
		return 0, 1.4 + 0.5 * math.sin(t * math.pi), a + 3 * t, 0.48 * math.cos(a), 1 - 0.89 * t * t, 0.8
	end,
	skim = function(t, a, _w)
		return 0.46, 0.36 * math.sin(a + tau * t), a + tau * t, 0.3, 0.85 + 0.15 * math.sin(t * math.pi), 0.9
	end,
	dash = function(t, a, _w)
		return 0.6 + 10 * t, 0.58 + math.sin(t * math.pi), a, t * 0.6, 0.5 + 0.5 * math.sin(t * math.pi), 0.78
	end,
	hover = function(t, a, _w)
		return 0, 4.6 - 0.7 * math.sin(t * math.pi), a + tau * t, 0.09, 0.52 + 0.48 * math.sin(t * math.pi), 0.8
	end,
}

local function bake(spec: Strand, frames: number, onset: number)
	local pose = assert(paths[spec[2]], "Unknown motion path " .. tostring(spec[2]))
	local angle = math.rad(spec[5] or 0)
	local delay = onset + (1 - onset) * (spec[6] or 0)
	local pos, rot, size, alpha =
		table.create(frames * 3), table.create(frames * 4), table.create(frames * 3), table.create(frames)
	for i = 0, frames - 1 do
		local t = math.clamp((i / frames - delay) / (1 - delay) * frames / (frames - 1), 0, 1)
		local r, y, yaw, tilt, s, opacity = pose(t, angle, spec[3])
		local cy, sy = math.cos(yaw * 0.5), math.sin(yaw * 0.5)
		local cx, sx = math.cos(tilt * 0.5), math.sin(tilt * 0.5)
		local p, q = i * 3, i * 4
		-- Lane casts face local -Z. Darts and streaks are authored long on X.
		local bearing = if spec[2] == "dash" then yaw + math.pi / 2 else yaw
		pos[p + 1], pos[p + 2], pos[p + 3] = r * math.sin(bearing), y + (spec[7] or 0), r * math.cos(bearing)
		rot[q + 1], rot[q + 2], rot[q + 3], rot[q + 4] = cy * sx, sy * cx, -sy * sx, cy * cx
		size[p + 1], size[p + 2], size[p + 3] = s, s, s
		alpha[i + 1] = if i == frames - 1 then 0 else opacity * math.min(1, t * 9, (1 - t) * 3.6)
	end
	return { Pos = pos, Rot = rot, Scale = size, Alpha = alpha }
end

local function roleOf(beat: any): string
	local seen = {}
	for _, layer in beat.layers do
		seen[layer.role] = true
	end
	for _, role in { "CORE", "RING", "GLOW" } do
		if seen[role] then
			return role
		end
	end
	return if seen.FLASH then "FLASH" else "CORE"
end

local function attach(profile: any, name: string, beat: any, strands: { Strand })
	local key = profile.id .. "_grand_" .. name
	assert(beat.clip == nil and not beat.loop, "Cannot replace a clip or hold on " .. key)
	local role = roleOf(beat)
	local duration = beat.dur_ms / 1000
	local onset = beat.dur_ms
	for _, layer in beat.layers do
		onset = math.min(onset, layer.start_ms)
	end
	local frames = math.max(8, math.ceil(duration * 30))
	local tracks = {}
	for i, spec in strands do
		local shape = assert(shapes[spec[1]], "Unknown motion shape " .. tostring(spec[1]))
		local track = "accent_" .. i
		local w = spec[3]
		tracks[track] = bake(spec, frames, onset / beat.dur_ms)
		table.insert(beat.layers, {
			id = "grand_" .. name .. "_" .. i,
			kind = "mesh",
			tier = "full",
			role = role,
			start_ms = onset,
			dur_ms = beat.dur_ms - onset,
			curves = { size = "snap", alpha = "snap" },
			colors = { spec[4] or profile.palette.mid },
			size_studs = { w, w * shape[2], w * shape[3] },
			mesh = shape[1],
			clip_track = track,
			count = 0,
			neon = spec[1] ~= "rock" and spec[4] ~= "#140C22",
		})
	end
	beat.clip = key
	clips[key] = {
		Fps = frames / duration,
		Frames = frames,
		Duration = duration,
		Loop = false,
		Tracks = tracks,
		Events = if name == "flight" then { impact = frames } else {},
	}
end

function Motion.apply(profile: any, plans: { [string]: { Strand } })
	local beats = profile.beats
	local lookup: { [string]: any } = { summon = beats.summon, merge = beats.merge, flight = beats.flight }
	for _, beat in beats.ability do
		lookup[beat.name] = beat
	end
	for name, plan in plans do
		if name == "hit" then
			for variant, beat in beats.hit do
				attach(profile, "hit_" .. variant, beat, plan)
			end
		else
			attach(profile, name, assert(lookup[name], name), plan)
		end
	end
end

function Motion.get(key: string): any?
	return clips[key]
end

return Motion
