--!strict
-- Body tracks for the dice whose model packs have no baked animation. Build each set
-- once, on demand. The existing clip player owns blending, scale, LOD and reduced motion.
local Anim = require(script.Parent.FxAnimLogic)
type Clip = Anim.Clip
type Motion = { cycle: number, sway: number, twist: number, reach: number, action: string }
type Set = { idle: Clip, fire: Clip, cast: Clip }

local function motion(cycle: number, sway: number, twist: number, reach: number, action: string): Motion
	return { cycle = cycle, sway = sway, twist = twist, reach = reach, action = action }
end

-- Idle period, signed lean and cast twist in degrees, lateral reach in studs.
-- Negative reach reverses the lead side. Sweeps rotate through the release,
-- punches snap back, floats hang at the crest, pulses answer on the second beat.
local motions: { [string]: Motion } = {
	C06 = motion(2.8, 0.9, 2, 0.08, "float"), -- Ripple
	C07 = motion(1.8, -0.4, -2, 0.15, "snap"), -- Voltnap
	C08 = motion(2.1, 0.7, 3, -0.16, "sweep"), -- Feral
	C09 = motion(2.4, -0.8, -2, 0.08, "pulse"), -- Corvid
	C10 = motion(2.9, 1, 4, 0.18, "sweep"), -- Ribbonlash
	C11 = motion(1.65, 0.6, 1, -0.21, "snap"), -- Hustle
	C12 = motion(3.2, -0.4, 2, 0, "float"), -- Telekin
	C13 = motion(2.15, -1, 2, 0.06, "sweep"), -- Paper Tag
	C14 = motion(2.3, 0.9, -2, -0.09, "pulse"), -- Lucky Cat
	C15 = motion(2.7, 0.8, 3, 0.08, "pulse"), -- Shapeling
	C16 = motion(1.95, -1, -3, 0.32, "punch"), -- Echo Fist
	C17 = motion(3.1, 0.3, -1, -0.05, "pulse"), -- Hushword
	C18 = motion(2.65, -0.8, -4, -0.14, "sweep"), -- Glaive
	C19 = motion(3.3, 0.5, 1, 0.04, "float"), -- Mender
	C20 = motion(2.2, -1, 2, -0.12, "snap"), -- Poppet
	R05 = motion(3.4, -1.2, -3, 0.11, "float"), -- Haze
	R06 = motion(2, 1.3, 3, -0.08, "pulse"), -- Papilio
	R07 = motion(1.7, 0.6, 1, 0.03, "pulse"), -- Taiko
	R08 = motion(3, 1.1, -2, -0.09, "snap"), -- Bamboo
	R09 = motion(2.35, -1.4, 5, 0.21, "sweep"), -- Silkflip
	R10 = motion(3.15, 0.8, -4, -0.04, "float"), -- Maleye
	R11 = motion(1.9, -1.1, 3, 0.07, "pulse"), -- Bassline
	R12 = motion(2.75, 1.3, -5, -0.16, "sweep"), -- Brolly
	R13 = motion(2.6, -0.8, 2, -0.19, "snap"), -- Hemobow
	R14 = motion(3.65, 1.2, 4, 0.12, "float"), -- Duskveil
	R15 = motion(1.85, 1.4, -4, 0.22, "snap"), -- Clapswap
	R16 = motion(2.25, -1.2, 5, -0.1, "pulse"), -- Vowcoin
	E04 = motion(2.25, 1.5, 5, 0.17, "sweep"), -- Ardent
	E05 = motion(3.1, -1, 3, 0.04, "pulse"), -- Penance
	E06 = motion(1.85, -1.6, -5, -0.19, "sweep"), -- Scargale
	E07 = motion(3.25, 1, -4, -0.17, "float"), -- Grasp
	E08 = motion(1.8, 1.6, -4, 0.08, "pulse"), -- Dissonance
	E09 = motion(2.05, -1.5, 4, 0.35, "punch"), -- Snapfist
	E10 = motion(2.55, -1.4, -5, 0.21, "snap"), -- Shadowpack
	E11 = motion(3.45, 1.3, 5, -0.12, "float"), -- Soulmold
	E12 = motion(1.7, 1, -3, -0.29, "punch"), -- Black Spark
	L03 = motion(3.7, 2, 6, 0.18, "sweep"), -- Lunaris
	L04 = motion(3.25, -1.7, -4, -0.28, "snap"), -- Dream Rail
	L05 = motion(2.6, -1, 4, 0.12, "pulse"), -- Gigabot
	L06 = motion(4, -2, -6, 0.16, "float"), -- Phantom
	L07 = motion(3.35, 1.6, 6, 0.05, "float"), -- Sealcube
	L08 = motion(3.05, 1.9, -5, -0.13, "pulse"), -- Arbiter
	L09 = motion(3.4, 0.9, 3, 0.07, "punch"), -- Gavel
	L10 = motion(3.9, -1.5, 5, -0.21, "float"), -- Massfall
	L11 = motion(2.1, 1.3, -4, 0.25, "snap"), -- Framelock
	L12 = motion(2.6, -1.5, 5, 0.2, "snap"), -- Marionette
	L13 = motion(3.1, 1.9, -5, -0.24, "sweep"), -- Reefmaw
	M02 = motion(4.5, 2.3, 7, 0.14, "float"), -- Solstice
	M03 = motion(2.35, -2, -7, 0.33, "snap"), -- Hellrush
	M04 = motion(3, -2.3, 7, -0.22, "sweep"), -- Twin Void, one figure-eight lap
	M05 = motion(2.2, -1.8, 8, 0.2, "snap"), -- Joker
	M06 = motion(3.8, 1.2, 4, -0.1, "float"), -- Growth
	M07 = motion(2.75, -1.9, 6, 0.29, "snap"), -- Nullblade
	M08 = motion(4.1, 2.1, -7, -0.16, "sweep"), -- Maelstrom
	M09 = motion(3, 1.4, 4, 0.21, "snap"), -- Sevensplit
	S01 = motion(4.2, 2.6, -8, -0.2, "float"), -- Abductor
	S02 = motion(3.6, -2.4, 8, 0.24, "sweep"), -- Ruinshrine
	S05 = motion(4.4, 2.2, -6, 0.13, "float"), -- Soulbound
	S06 = motion(4, -2.1, 7, 0.18, "float"), -- Caldera
	S07 = motion(3.4, 1.8, -5, -0.19, "snap"), -- Patchwork
	C21 = motion(2.2, 0.7, 2, 0.12, "snap"), -- Clay Scribe
	C22 = motion(3.2, 1.1, 2, 0.14, "float"), -- Reed Boatman
	R17 = motion(2.3, -1, 4, 0.22, "punch"), -- Temple Lion
	R18 = motion(2.05, 1.3, -5, -0.2, "snap"), -- Scorpion Man
	E13 = motion(2.5, -1.4, 5, 0.26, "sweep"), -- Cedar Cutter
	E14 = motion(2.9, 1.6, -4, 0.16, "float"), -- Storm Bird
	L14 = motion(3.6, 1.8, 5, -0.18, "pulse"), -- Humbaba
	L15 = motion(3.3, -1.2, -3, 0.2, "punch"), -- Lamassu
	M10 = motion(2.7, 2, -6, 0.32, "punch"), -- Gugalanna
	M11 = motion(4.2, 1.4, 6, 0.08, "float"), -- Shamash
	S08 = motion(3.8, -1.9, 7, 0.24, "punch"), -- King Gilga
	S09 = motion(4.3, 2.3, -8, 0.17, "float"), -- Ashtara
	S10 = motion(3, 2, 6, -0.28, "punch"), -- Enkiru
	S11 = motion(4.6, -2, -6, -0.12, "float"), -- Ereshka
	S12 = motion(4.1, 2.1, 5, 0.22, "float"), -- Tiamat
}

local rank: { [string]: number } = { C = 1, R = 2, E = 3, L = 4, M = 5, S = 6 }
local cache: { [string]: Set } = {}

local function build(m: Motion, rarity: number, kind: string): Clip
	local idle, cast = kind == "idle", kind == "cast"
	local frames = if idle then 24 elseif cast then 17 else 9
	local duration = if idle then m.cycle elseif cast then 0.4 + rarity * 0.025 else 0.23
	local pos, rot, scale = {}, {}, {}
	for i = 0, frames - 1 do
		local t = i / (if idle then frames else frames - 1)
		local wave = math.sin(t * 2 * math.pi)
		local x, y, roll, yaw = 0, 0, 0, 0
		if idle then
			local crest = (1 - math.cos(t * 2 * math.pi)) / 2
			if m.action == "pulse" or m.action == "punch" then
				crest = 0.65 * crest + 0.35 * wave * wave
			end
			y = (0.03 + 0.022 * rarity) * crest
			roll, yaw = m.sway * wave, m.twist * 0.3 * crest
			if m.action == "float" then
				x = m.reach * 0.35 * wave
			end
		else
			-- A brief windup, release and smaller rebound. Echo Fist gets a
			-- second forward strike at 0.35 seconds on its hit-triggered cast.
			local function peak(at: number, span: number): number
				local u = math.min(1, math.abs(t - at) / span)
				return 1 - u * u * (3 - 2 * u)
			end
			local wind = peak(0.125, 0.125)
			local release = peak(0.375, 0.25)
			local rebound = peak(0.75, 0.25)
			local drive = release - 0.4 * wind - 0.15 * rebound
			local lift = release + 0.18 * rebound
			if m.action == "float" then
				lift = math.sin(t * math.pi)
				drive = lift - 0.25 * wind
			elseif m.action == "sweep" then
				drive = -wave
			elseif m.action == "pulse" then
				lift += 0.5 * rebound
				drive += 0.8 * rebound
			elseif m.action == "punch" and cast then
				drive = release - 0.45 * wind + 0.75 * peak(0.35 / duration, 0.16)
				lift += 0.45 * rebound
			end
			local strength = if cast then 1 else 0.62
			local squash = (0.04 + rarity * 0.01) * (0.58 * lift - wind - 0.18 * rebound)
			x = m.reach * drive * strength
			y = (if cast then 0.09 + 0.05 * rarity else 0.04 + 0.012 * rarity) * lift + 2 * squash
			roll, yaw = -m.reach * 16 * drive * strength, m.twist * drive * strength
			local wide = 1 - squash * 0.5
			table.insert(scale, wide)
			table.insert(scale, 1 + squash)
			table.insert(scale, wide)
		end
		table.insert(pos, x)
		table.insert(pos, y)
		table.insert(pos, 0)
		local a, b = math.rad(yaw) / 2, math.rad(roll) / 2
		table.insert(rot, math.sin(a) * math.sin(b))
		table.insert(rot, math.sin(a) * math.cos(b))
		table.insert(rot, math.cos(a) * math.sin(b))
		table.insert(rot, math.cos(a) * math.cos(b))
	end
	return {
		Fps = (if idle then frames else frames - 1) / duration,
		Frames = frames,
		Duration = duration,
		Loop = idle,
		Tracks = { die = { Pos = pos, Rot = rot, Scale = if idle then nil else scale } },
	}
end

local function get(id: string): (Clip?, Clip?, Clip?)
	local m = motions[id]
	if not m then
		return nil, nil, nil
	end
	local clips = cache[id]
	if not clips then
		local r = rank[id:sub(1, 1)]
		clips = { idle = build(m, r, "idle"), fire = build(m, r, "fire"), cast = build(m, r, "cast") }
		cache[id] = clips
	end
	return clips.idle, clips.fire, clips.cast
end

return { get = get }
