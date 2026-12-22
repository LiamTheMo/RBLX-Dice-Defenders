-- Character-specific emitter recipes for the Spiral Town and Cursed City kits.
-- Distances, target IDs, cast times and interruptibility stay with the server.
local Patterns = {}

-- Each fallback has its own joint names. Prefer the current character, then
-- fall back to the conventional names on future skinned rigs.
local actors = {
	W3B1 = { crest = "ShrineGate", orbit = "W1WindRing", chip = "SealTag", hand = "CK_Flame", joints = { "HandL", "HandR" } },
	W3B2 = { crest = "UfoSaucer", orbit = "RadarSweep", chip = "CrystalShard", hand = "DroneDot", joints = { "ArmL", "Scepter" } },
	W3B3 = { crest = "FearEye", orbit = "W2FrostSweep", chip = "BloodBead", hand = "ThreeEyes", joints = { "HandL", "HandR" } },
	W4B1 = { crest = "BladeRose", orbit = "W1WindRing", chip = "Leaf", hand = "W2FrostSweep", joints = { "Fist_L", "Fist_R" } },
	W4B2 = { crest = "FlameCrown", orbit = "CK_CrackWeb", chip = "Chip", hand = "CK_Flame", joints = { "HandS", "HandF" } },
	W4B3 = { crest = "Leaf", orbit = "KA_ThornRing", chip = "Leaf", hand = "Leaf", joints = { "WingTipL", "WingTipR" } },
}
Patterns.Actors = actors

-- Shape, relative height and timing of the public windup and its release.
local moves = {
	CurseTalisman = { action = "seal", wave = "MO_RuneSeal" },
	SpiritCall = { action = "summon", wave = "W1WindRing", child = "Wisp1" },
	Stampede = { action = "dash", wave = "CK_CrackLine" },
	AbductionBeam = { action = "beam", wave = "RadarSweep" },
	DroneDeploy = { action = "summon", wave = "RingDash", child = "DroneDot" },
	ShieldGrid = { action = "shield", wave = "PipHoneycomb" },
	SpiralCharge = { action = "scan", wave = "RadarSweep", tint = "F035A5" },
	EyeBloom = { action = "summon", wave = "W1WindRing", child = "FearEye" },
	Engulf = { action = "pull", wave = "W1WindRing" },
	GazeLock = { action = "seal", wave = "PipEyeGlyph" },
	SpiralWail = { action = "wail", wave = "RingThin" },
	DomainBarrier = { action = "shield", wave = "GlyphRing" },
	CursedMend = { action = "heal", wave = "W1WindRing", tint = "A7F98C" },
	StitchSwap = { action = "swap", wave = "CutLines" },
	MagmaVent = { action = "vent", wave = "CK_CrackWeb" },
	MoltenStride = { action = "dash", wave = "CK_CrackWeb" },
	Eruption = { action = "eruption", wave = "MO_CrackWeb" },
	RootBind = { action = "root", wave = "KA_ThornRing" },
	Bloom = { action = "heal", wave = "BladeRose", tint = "FFE67B" },
	Saplings = { action = "summon", wave = "KA_ThornRing", child = "Leaf" },
	BarkArmor = { action = "shield", wave = "ShellScales" },
}
Patterns.Moves = moves

local function color(art, move)
	return if move.tint then Color3.fromHex(move.tint) else art.accent
end

local function ring(tex, tint, width, alpha, spin, at, life)
	return {
		texture = "FxTex_" .. tex, color = tint, lifetime = life or 0.78, at = at or 0,
		burst = 1, flash = true, lightEmission = 0.4, speed = 0.02, orientation = "VelocityPerpendicular",
		rotSpeed = spin, size = { { 0, width * 0.32 }, { 0.45, width * 0.92 }, { 1, width } },
		transparency = { { 0, 1 }, { 0.12, alpha }, { 0.64, alpha + 0.08 }, { 1, 1 } },
	}
end

local function face(tex, tint, width, height, at, life)
	local l = ring(tex, tint, width, 0.25, 0, at, life)
	l.orientation = "FacingCameraWorldUp"
	l.attOffset = { 0, height, 0 }
	l.size = { { 0, width * 0.58 }, { 0.23, width }, { 1, width * 0.88 } }
	return l
end

local function scatter(tex, tint, count, speed, size, at)
	return {
		texture = "FxTex_" .. tex, color = tint, burst = count, spark = true, at = at or 0,
		lifetime = { 0.42, 0.84 }, speed = { speed * 0.55, speed }, spread = 95,
		rotation = { -38, 38 }, rotSpeed = { -115, 115 }, drag = 5, lightEmission = 0.46,
		size = { { 0, size * 0.6 }, { 0.23, size }, { 1, 0 } },
		transparency = { { 0, 0.18 }, { 0.65, 0.36 }, { 1, 1 } },
	}
end

local function hold(layer)
	layer.steady = { life = 2, period = 1.75 }
	layer.lifetime, layer.lockedToPart = 2, true
	layer.size = layer.size[2][2]
	return layer
end

local function optional(layer)
	layer.low = "skip"
	return layer
end

function Patterns.Idle(art, diameter, phase)
	local actor = actors[art.look]
	local floor = hold(ring(art.seal, art.main, diameter, 0.52, phase * 9))
	local orbit = hold(ring(actor.orbit, art.accent, diameter * 1.21, 0.48, -22 * phase))
	orbit.attOffset = { 0, 0.25, 0 }
	local motes = scatter(art.mote, art.accent, 1, 2, 0.7)
	motes.steady = { life = 1.25, period = 0.84 }
	motes.lifetime, motes.lockedToPart = 1.25, true
	motes.attOffset, motes.spread, motes.drag = { 0, 4.5, 0 }, 125, 0.65
	motes.size = { { 0, 0.5 }, { 0.5, 1.1 }, { 1, 0 } }
	return { floor, optional(orbit), optional(motes) }
end

function Patterns.Milestone(art, stage)
	local actor = actors[art.look]
	local death = stage == "death"
	local d = if death then 15 elseif stage == "entry" then 14 elseif stage == 3 then 16 else 12
	local stamp = ring(art.seal, art.main, d, 0.32, if death then -80 else 55, 0, 0.97)
	local crest = face(actor.crest, art.accent, d * 0.4, 5.6, 0.12, 0.8)
	crest.speed = if death then 0.25 else 3
	if death then
		crest.size = { { 0, 6 }, { 0.45, 4.8 }, { 1, 0 } }
		stamp.size = { { 0, d }, { 0.3, d * 0.9 }, { 1, 1 } }
	end
	local burst = scatter(if death then actor.chip else art.mote, art.accent, if death then 18 else 10, 17, 1.6, if death then 0.38 else 0.13)
	burst.attOffset = { 0, if death then 5 else 0, 0 }
	burst.accel = Vector3.new(0, if death then -32 else -9, 0)
	local second = ring(actor.orbit, art.accent, d * 1.14, 0.38, -135, 0.19, 0.75)
	local smoke = scatter("Wisp2", art.main, 5, 10, 3.4)
	smoke.lightEmission = 0.08
	smoke.transparency = { { 0, 1 }, { 0.18, 0.74 }, { 1, 1 } }
	return { stamp, crest, burst, optional(second), optional(smoke) }
end

function Patterns.Charge(art, id, duration)
	local move = moves[id]
	local tint = color(art, move)
	local crest = hold(face(art.marks[id], tint, 4.8, 5.8))
	crest.zOffset = 1.25
	local channel = hold(ring(move.wave, art.main, 13, 0.35, -54))
	local lock = ring("RingThin", tint, 13, 0.22, 0, math.max(0, duration - 1), math.min(1, duration))
	lock.size = { { 0, 13 }, { 0.77, 6 }, { 1, 4.5 } }
	local sparks = scatter(art.mote, tint, 3, 9, 1.05)
	sparks.rate, sparks.window = 8, { 0, duration }
	sparks.tween = { Rate = { { 0, 4 }, { duration, 8 } } }
	return { channel, crest, lock, optional(sparks) }
end

function Patterns.Cast(art, id)
	local move = moves[id]
	local tint = color(art, move)
	local action = move.action
	local wave = ring(move.wave, art.main, 13, 0.26, 50)
	local mark = face(art.marks[id], tint, 5.5, 4.8, 0, 0.8)
	local motes = scatter(art.mote, art.accent, 10, 16, 1.35, 0.05)
	local echo = ring(actors[art.look].orbit, tint, 15, 0.41, -130, 0.16)
	local spec = { wave, mark, motes, optional(echo) }
	if action == "summon" then
		mark.speed = 2.5
		mark.size = { { 0, 2 }, { 0.25, 7.2 }, { 1, 6 } }
	elseif action == "shield" then
		local shell = if id == "BarkArmor" then "ShellScales" else "KA_HexDome"
		mark.texture = "FxTex_" .. shell
		mark.lifetime, mark.attOffset, mark.lightEmission = 1.45, { 0, 4, 0 }, 0.3
		mark.size = { { 0, 5 }, { 0.25, 13.5 }, { 1, 14.5 } }
		mark.transparency = { { 0, 1 }, { 0.2, 0.52 }, { 0.8, 0.62 }, { 1, 1 } }
		echo.attOffset, echo.speed = { 0, 1.1, 0 }, 4
	elseif action == "pull" then
		wave.size = { { 0, 18 }, { 0.65, 9 }, { 1, 2 } }
		mark.color, mark.lightEmission = Color3.fromHex("230E30"), 0.08
		mark.size = { { 0, 3 }, { 0.38, 7 }, { 1, 0.5 } }
		motes.shape, motes.shapeStyle, motes.shapeInOut, motes.shapeRadius = "Disc", "Surface", "Inward", 7
		motes.drag, motes.speed = 2, 14
	elseif action == "wail" then
		echo.texture = "FxTex_RingThin"
		echo.at, echo.low = 0.2, nil
		table.insert(spec, optional(ring("RingThin", tint, 18, 0.4, 0, 0.4)))
	elseif action == "heal" then
		mark.texture = "FxTex_KA_Plus"
		mark.speed = 3.5
		motes.texture, motes.spread, motes.drag = "FxTex_Leaf", 64, 2
		local crosses = scatter("KA_Plus", tint, 5, 7, 1.25, 0.12)
		crosses.shape, crosses.shapeStyle, crosses.shapeRadius = "Disc", "Surface", 4.6
		crosses.rotSpeed, crosses.rotation, crosses.drag = 0, 0, 1
		table.insert(spec, optional(crosses))
	elseif action == "scan" then
		wave.rotSpeed, wave.lifetime, wave.color = 320, 1.2, tint
		mark.texture = "FxTex_PipHoneycomb"
	elseif action == "beam" then
		mark.size = { { 0, 2 }, { 0.17, 7 }, { 1, 4 } }
		motes.orientation, motes.spread = "VelocityParallel", 14
	elseif action == "swap" then
		mark.rotSpeed = 145
		echo.rotSpeed = -200
	elseif action == "eruption" or action == "vent" then
		mark.speed, motes.speed, motes.drag = 4, 24, 3
		motes.accel = Vector3.new(0, -36, 0)
		table.insert(spec, optional(scatter("Chip", Color3.fromHex("692428"), 8, 19, 1.2, 0.07)))
	elseif action == "root" then
		mark.texture, mark.speed = "FxTex_Leaf", 3
		echo.color = Color3.fromHex("BF8D55")
	elseif action == "dash" then
		mark.speed = 2
		motes.texture = "FxTex_ThinStreak"
		motes.orientation, motes.speed, motes.drag = "VelocityParallel", 23, 8
	elseif action == "seal" then
		mark.speed, mark.lifetime = 3, 0.65
		echo.rotSpeed = -190
	end
	return spec
end

-- Individual recipients get a compact symbol. No secondary burst on Low.
function Patterns.Target(art, id)
	local move = moves[id]
	local tint = color(art, move)
	local pad = ring(art.seal, art.main, 5.1, 0.3, -50)
	local mark = face(art.marks[id], tint, 3.8, 4.55, 0.04, 0.72)
	local motes = scatter(art.mote, art.accent, 4, 6, 0.75)
	if id == "AbductionBeam" then
		mark.size = { { 0, 5 }, { 0.35, 7 }, { 1, 3 } }
		motes.texture, motes.orientation, motes.speed = "FxTex_ThinStreak", "VelocityParallel", 16
		motes.spread, motes.drag = 8, 1.5
	elseif id == "MagmaVent" or id == "Eruption" then
		local height = if id == "Eruption" then 7.8 else 5
		mark.attOffset, mark.speed = { 0, 2.6, 0 }, 4
		mark.size = { { 0, 0.7 }, { 0.24, height }, { 1, height * 0.63 } }
		pad.texture = "FxTex_CK_CrackWeb"
		motes.speed, motes.spread, motes.drag = 20, 30, 2.5
		motes.accel = Vector3.new(0, -34, 0)
	elseif id == "RootBind" then
		mark = ring("KA_ThornRing", tint, 5, 0.15, -190, 0, 0.85)
		mark.speed = 3.7
		pad.color = Color3.fromHex("AE7649")
	elseif id == "CurseTalisman" then
		mark.texture = "FxTex_SealTag"
		mark.emissionDirection, mark.speed = "Bottom", 3.2
		mark.attOffset, mark.rotation = { 0, 6, 0 }, { -18, 18 }
	elseif id == "StitchSwap" then
		mark.rotSpeed = 160
	elseif id == "SpiralCharge" then
		mark = ring("RadarSweep", tint, 5.6, 0.22, 360)
		mark.speed = 3
	end
	return { pad, mark, optional(motes) }
end

function Patterns.Follow(art, id, index, gap)
	local move = moves[id]
	local summon = move.action == "summon"
	local sprite = move.child or (if id == "Stampede" then "ClawMark" else "CK_Flame")
	local at = (index - 1) * gap
	local glyph = face(sprite, art.accent, if summon then 3.2 else 4, if summon then 2 else 0.4, at, 0.64)
	glyph.speed = if summon then 6 else 1
	local pad = ring(if summon then "RingThin" else move.wave, art.main, 5.6, 0.24, 65, at)
	return { pad, glyph }
end

return Patterns
