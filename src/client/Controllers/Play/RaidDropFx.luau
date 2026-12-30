-- The particles of the drop films (DropFilms): named effects, each a stack of emitters, fired by the clock of the show.
--   Fx.Build(stage, rows) -> step(t)
--     row = { seconds, effect, at, Color, Scale?, N? = more or fewer, To? = a stream runs until then, Wide? = the box it comes from, Dir? = Enum.NormalId }
--   Every emitter exists before the first frame; a phone draws half the particles.
local Effects = script.Parent.Parent.Effects
local Quality = require(Effects.Dice.Quality)

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local V2, V3, R = Vector2.new, Vector3.new, NumberRange.new
local FLAT, ALONG = Enum.ParticleOrientation.VelocityPerpendicular, Enum.ParticleOrientation.VelocityParallel
local ROUND = V2(180, 180)
local MAX_RATE = 100

local Fx = {}

-- time, value, time, value ...; every value times k. One pair = that value all the way (the engine refuses a curve of one key).
local function seq(k: number, ...: number): NumberSequence
	local list, points = { ... }, {}
	if #list == 2 then
		return NumberSequence.new(list[2] * k)
	end
	for i = 1, #list, 2 do
		points[(i + 1) / 2] = NumberSequenceKeypoint.new(list[i], list[i + 1] * k)
	end
	return NumberSequence.new(points)
end

local function hues(a: Color3, b: Color3, c: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(0.35, b),
		ColorSequenceKeypoint.new(1, c),
	})
end

-- name = { picture, how many (a burst) or how many a second (a stream), properties(k) }; k = { hot, mid, dark, s = size }
local LAYERS = {
	-- one frame of light
	Flash = {
		"SoftGlow",
		1,
		function(k)
			return {
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 8, 0.12, 26, 1, 0),
				Transparency = seq(1, 0, 0, 0.3, 0.1, 1, 1),
				Lifetime = R(0.28),
				Speed = R(0),
				ZOffset = 2,
			}
		end,
	},
	Spikes = {
		"Flare",
		2,
		function(k)
			return {
				Color = ColorSequence.new(k.hot),
				Size = seq(k.s, 0, 5, 0.12, 34, 1, 0),
				Lifetime = R(0.24, 0.36),
				Speed = R(0),
				Rotation = R(-14, 14),
				ZOffset = 2.5,
			}
		end,
	},
	-- rings
	Ring = {
		"RingThin",
		1,
		function(k)
			return {
				Orientation = FLAT,
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 2, 0.35, 32, 1, 46),
				Transparency = seq(1, 0, 0, 0.5, 0.2, 1, 1),
				Lifetime = R(0.42),
				Speed = R(0.01),
			}
		end,
	},
	Wave = {
		"Shockwave",
		1,
		function(k)
			return {
				Orientation = FLAT,
				Color = ColorSequence.new(k.mid),
				Size = seq(k.s, 0, 2, 0.35, 40, 1, 62),
				Transparency = seq(1, 0, 0.25, 0.4, 0.5, 1, 1),
				Lifetime = R(0.7),
				Speed = R(0.01),
			}
		end,
	},
	Halo = { -- faces the camera
		"RingThin",
		1,
		function(k)
			return {
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 2, 0.4, 26, 1, 38),
				Transparency = seq(1, 0, 0.1, 0.5, 0.4, 1, 1),
				Lifetime = R(0.34),
				Speed = R(0),
			}
		end,
	},
	-- things that fly
	Sparks = {
		"Streak",
		44,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.7, 1, -0.85),
				Color = hues(k.hot, k.mid, k.mid),
				Size = seq(k.s, 0, 1.4, 0.3, 2.4, 1, 0),
				Lifetime = R(0.25, 0.75),
				Speed = R(45 * k.s, 135 * k.s),
				Drag = 4,
				SpreadAngle = ROUND,
			}
		end,
	},
	Spray = { -- sparks that spring off the ground
		"Streak",
		20,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.7, 1, -0.85),
				Color = hues(k.hot, k.mid, k.dark),
				Size = seq(k.s, 0, 1, 0.3, 1.8, 1, 0),
				Lifetime = R(0.3, 0.8),
				Speed = R(24 * k.s, 70 * k.s),
				Acceleration = V3(0, -80, 0),
				Drag = 1,
				SpreadAngle = V2(62, 62),
			}
		end,
	},
	Chunks = {
		"W2ShardA",
		12,
		function(k)
			return {
				Color = ColorSequence.new(k.dark:Lerp(k.mid, 0.25), k.dark),
				LightEmission = 0,
				Size = seq(k.s, 0, 1.7, 0.8, 1.5, 1, 0),
				Lifetime = R(0.7, 1.5),
				Speed = R(24 * k.s, 66 * k.s),
				Acceleration = V3(0, -75, 0),
				Drag = 0.8,
				SpreadAngle = V2(72, 72),
				Rotation = R(0, 360),
				RotSpeed = R(-500, 500),
			}
		end,
	},
	Grit = {
		"W2ShardB",
		14,
		function(k)
			return {
				Color = ColorSequence.new(k.mid, k.dark),
				LightEmission = 0.2,
				Size = seq(k.s, 0, 0.8, 0.8, 0.7, 1, 0),
				Lifetime = R(0.6, 1.3),
				Speed = R(30 * k.s, 90 * k.s),
				Acceleration = V3(0, -80, 0),
				Drag = 1.2,
				SpreadAngle = V2(80, 80),
				Rotation = R(0, 360),
				RotSpeed = R(-700, 700),
			}
		end,
	},
	Dome = { -- embers that burst out, slow down and hang
		"Ember",
		46,
		function(k)
			return {
				Color = hues(k.hot, k.mid, k.dark),
				Size = seq(k.s, 0, 0.5, 0.15, 1.5, 0.6, 1, 1, 0),
				Lifetime = R(1.3, 3),
				Speed = R(14 * k.s, 62 * k.s),
				Drag = 2.6,
				Acceleration = V3(0, -3, 0),
				SpreadAngle = ROUND,
			}
		end,
	},
	-- smoke
	Dust = { -- a wall that rolls out along the ground
		"Smoke1",
		22,
		function(k)
			return {
				Shape = Enum.ParticleEmitterShape.Cylinder,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
				Color = hues(k.mid:Lerp(k.dark, 0.2), k.mid:Lerp(k.dark, 0.65), k.dark),
				LightEmission = 0.3,
				Size = seq(k.s, 0, 3, 0.3, 7, 1, 11), -- any larger and it rolls over the lens
				Transparency = seq(1, 0, 0.45, 0.4, 0.7, 1, 1),
				Lifetime = R(0.6, 1.2),
				Speed = R(16 * k.s, 40 * k.s),
				Drag = 3.6,
				Acceleration = V3(0, 3, 0),
				Rotation = R(0, 360),
				RotSpeed = R(-50, 50),
				ZOffset = -1,
			}
		end,
		V3(5, 0.4, 5),
	},
	Billow = { -- lit from inside
		"Smoke2",
		12,
		function(k)
			return {
				Color = hues(k.hot, k.mid, k.dark),
				LightEmission = 0.7,
				Size = seq(k.s, 0, 3, 0.3, 9, 1, 13),
				Transparency = seq(1, 0, 0.45, 0.4, 0.7, 1, 1),
				Lifetime = R(0.4, 0.9),
				Speed = R(8 * k.s, 26 * k.s),
				Drag = 4,
				SpreadAngle = ROUND,
				Rotation = R(0, 360),
				RotSpeed = R(-70, 70),
			}
		end,
	},
	Smoke = {
		"Smoke1",
		9,
		function(k)
			return {
				Color = hues(k.dark:Lerp(k.mid, 0.2), k.dark, BLACK),
				LightEmission = 0,
				Size = seq(k.s, 0, 5, 1, 19),
				Transparency = seq(1, 0, 1, 0.15, 0.4, 0.6, 0.6, 1, 1),
				Lifetime = R(1.8, 3.4),
				Speed = R(7 * k.s, 13 * k.s),
				SpreadAngle = V2(16, 16),
				Rotation = R(0, 360),
				RotSpeed = R(-25, 25),
				ZOffset = -2,
			}
		end,
	},
	Steam = { -- pale and thin
		"Smoke1",
		9,
		function(k)
			return {
				Color = hues(k.mid, k.mid, k.mid:Lerp(k.dark, 0.5)),
				LightEmission = 0.15,
				Size = seq(k.s, 0, 1.2, 1, 8),
				Transparency = seq(1, 0, 1, 0.12, 0.5, 0.5, 0.72, 1, 1),
				Lifetime = R(1.8, 3),
				Speed = R(6 * k.s, 9 * k.s),
				Acceleration = V3(1, 0, 0),
				SpreadAngle = V2(6, 6),
				Rotation = R(0, 360),
				RotSpeed = R(-30, 30),
			}
		end,
	},
	Glow = { -- the fire inside that smoke
		"Smoke2",
		7,
		function(k)
			return {
				Color = hues(k.hot, k.mid, k.dark),
				LightEmission = 1,
				Size = seq(k.s, 0, 5, 1, 11),
				Transparency = seq(1, 0, 1, 0.2, 0.62, 1, 1),
				Lifetime = R(0.8, 1.5),
				Speed = R(5 * k.s, 10 * k.s),
				SpreadAngle = V2(14, 14),
				Rotation = R(0, 360),
			}
		end,
	},
	-- streams
	Flames = {
		"S01_FlameTongue",
		18,
		function(k)
			return {
				Color = hues(k.mid:Lerp(WHITE, 0.35), k.mid, k.dark), -- they pile up to white by themselves
				Size = seq(k.s, 0, 2.4, 0.3, 5, 1, 1.6),
				Transparency = seq(1, 0, 0.6, 0.15, 0.1, 0.6, 0.3, 1, 1),
				Lifetime = R(0.3, 0.6),
				Speed = R(3 * k.s, 7 * k.s),
				SpreadAngle = V2(9, 9),
				Rotation = R(-12, 12),
			}
		end,
	},
	Bed = {
		"S01_FlamePuff",
		10,
		function(k)
			return {
				Color = hues(k.mid:Lerp(WHITE, 0.25), k.mid, k.dark),
				Size = seq(k.s, 0, 3, 0.4, 4.4, 1, 2),
				Transparency = seq(1, 0, 0.7, 0.2, 0.25, 1, 1),
				Lifetime = R(0.3, 0.5),
				Speed = R(1, 3),
				Rotation = R(-8, 8),
			}
		end,
	},
	Embers = {
		"Ember",
		40,
		function(k)
			return {
				Color = hues(k.hot, k.mid, k.dark),
				Size = seq(k.s, 0, 0, 0.1, 1, 0.5, 0.6, 1, 0),
				Lifetime = R(1.4, 3.4),
				Speed = R(4 * k.s, 15 * k.s),
				Acceleration = V3(2.5, 2, 1),
				SpreadAngle = V2(26, 26),
			}
		end,
	},
	Drift = { -- bits that blow past the lens
		"Streak",
		26,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.4),
				Color = hues(k.hot, k.mid, k.mid),
				Size = seq(k.s, 0, 0, 0.2, 0.9, 1, 0.3),
				Lifetime = R(0.9, 1.6),
				Speed = R(20, 46),
				SpreadAngle = V2(14, 14),
			}
		end,
	},
	Lines = { -- speed lines
		"Streak",
		90,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.9),
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 2, 0.3, 6, 1, 2),
				Transparency = seq(1, 0, 0.5, 0.3, 0.2, 1, 1),
				Lifetime = R(0.25, 0.45),
				Speed = R(150, 260),
				SpreadAngle = V2(3, 3),
			}
		end,
	},
	Ash = { -- falls as slowly as snow: Dir = Bottom, Wide = the room it falls through
		"Ember",
		40,
		function(k)
			return {
				Color = hues(k.mid, k.mid, k.mid),
				LightEmission = 0.1,
				Size = seq(k.s, 0, 0, 0.12, 1, 0.85, 0.9, 1, 0),
				Lifetime = R(4, 7),
				Speed = R(1.5, 4),
				Acceleration = V3(0.3, -0.2, 0.2),
				SpreadAngle = V2(24, 24),
			}
		end,
	},
	Inward = {
		"Streak",
		80,
		function(k)
			return {
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
				Orientation = ALONG,
				Squash = seq(1, 0, -0.5, 1, -0.88),
				Color = hues(k.dark, k.mid, k.hot),
				Size = seq(k.s, 0, 0, 0.3, 2.2, 1, 1.2),
				Lifetime = R(0.42, 0.5),
				Speed = R(44 * k.s, 52 * k.s),
			}
		end,
		V3(48, 48, 48),
	},
	Fountain = {
		"Streak",
		60,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.35, 1, -0.7),
				Color = hues(k.hot, k.mid, k.dark),
				Size = seq(k.s, 0, 2.2, 0.5, 1.8, 1, 0),
				Lifetime = R(0.9, 1.6),
				Speed = R(34 * k.s, 62 * k.s),
				Acceleration = V3(0, -64, 0),
				SpreadAngle = V2(15, 15),
			}
		end,
	},
	-- one of a kind
	Bolts = {
		"W2Pillar4",
		3,
		function(k)
			return {
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 30, 1, 34),
				Transparency = seq(1, 0, 0, 0.3, 0.7, 0.4, 0, 1, 1),
				Lifetime = R(0.14, 0.3),
				Speed = R(0),
				Rotation = R(-40, 40),
			}
		end,
	},
	Forks = {
		"W2CrackVein",
		3,
		function(k)
			return {
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 10, 0.3, 17, 1, 18),
				Transparency = seq(1, 0, 0, 0.3, 0.5, 0.45, 0, 1, 1),
				Lifetime = R(0.12, 0.26),
				Speed = R(0),
				Rotation = R(0, 360),
				ZOffset = 1,
			}
		end,
	},
	Beam = { -- a pillar of light that comes down
		"SoftGlow",
		2,
		function(k)
			return {
				Color = ColorSequence.new(k.hot, k.mid),
				Size = seq(k.s, 0, 60, 1, 44),
				Squash = seq(1, 0, 2.2, 1, 3),
				Transparency = seq(1, 0, 0.1, 0.4, 0.4, 1, 1),
				Lifetime = R(0.5, 0.7),
				Speed = R(0),
			}
		end,
	},
	Bombs = { -- lava, thrown high
		"S01_PaintFireball",
		12,
		function(k)
			return {
				Size = seq(k.s, 0, 2, 0.2, 4.4, 1, 2.6),
				Transparency = seq(1, 0, 0, 0.8, 0.1, 1, 1),
				Lifetime = R(1.2, 2),
				Speed = R(40 * k.s, 72 * k.s),
				Acceleration = V3(0, -62, 0),
				SpreadAngle = V2(42, 42),
				Rotation = R(0, 360),
				RotSpeed = R(-200, 200),
			}
		end,
	},
	Cuts = { -- blades of light across the whole picture
		"L07_Slash3",
		3,
		function(k)
			return {
				Color = ColorSequence.new(WHITE, k.mid),
				Size = seq(k.s, 0, 20, 0.2, 64, 1, 76),
				Squash = seq(1, 0, 0.5, 0.3, 0, 1, -0.6),
				Transparency = seq(1, 0, 0, 0.5, 0.1, 1, 1),
				Lifetime = R(0.3, 0.5),
				Speed = R(0),
				Rotation = R(-28, 28),
				ZOffset = 3,
			}
		end,
	},
	Petals = {
		"Leaf",
		32,
		function(k)
			return {
				Color = hues(k.mid, k.mid, k.dark),
				LightEmission = 0.35,
				Size = seq(k.s, 0, 0, 0.1, 1, 0.8, 0.9, 1, 0),
				Lifetime = R(1.6, 3.2),
				Speed = R(6 * k.s, 24 * k.s),
				Drag = 1,
				Acceleration = V3(5, -3, 3),
				SpreadAngle = V2(70, 70),
				Rotation = R(0, 360),
				RotSpeed = R(-220, 220),
			}
		end,
	},
	Feathers = {
		"PipFeathers",
		16,
		function(k)
			return {
				Color = hues(k.hot, k.mid:Lerp(k.hot, 0.5), k.mid),
				LightEmission = 0.6,
				Size = seq(k.s, 0, 0, 0.1, 1, 0.8, 0.9, 1, 0),
				Lifetime = R(1.8, 3.2),
				Speed = R(8 * k.s, 26 * k.s),
				Drag = 1.6,
				Acceleration = V3(0, -5, 0),
				SpreadAngle = ROUND,
				Rotation = R(0, 360),
				RotSpeed = R(-120, 120),
			}
		end,
	},
	Coins = {
		"M05_Coin",
		16,
		function(k)
			return {
				LightEmission = 0.15,
				Size = seq(k.s, 0, 2, 1, 1.8),
				Squash = seq(1, 0, 0, 0.12, 1.6, 0.25, 0, 0.38, 1.6, 0.5, 0, 0.62, 1.6, 0.75, 0, 0.88, 1.6, 1, 0), -- turns over
				Lifetime = R(0.9, 1.6),
				Speed = R(24 * k.s, 56 * k.s),
				Acceleration = V3(0, -58, 0),
				SpreadAngle = V2(55, 55),
				Rotation = R(-30, 30),
				RotSpeed = R(-160, 160),
			}
		end,
	},
	Scraps = { -- cloth
		"Confetti",
		26,
		function(k)
			return {
				Color = hues(k.mid, k.dark:Lerp(k.mid, 0.5), k.dark),
				LightEmission = 0.1,
				Size = seq(k.s, 0, 1.4, 0.8, 1.6, 1, 0),
				Squash = seq(1, 0, 0, 0.25, 1.4, 0.5, -0.4, 0.75, 1.4, 1, 0),
				Lifetime = R(1.1, 2.4),
				Speed = R(18 * k.s, 60 * k.s),
				Drag = 2.4,
				Acceleration = V3(0, -10, 0),
				SpreadAngle = ROUND,
				Rotation = R(0, 360),
				RotSpeed = R(-260, 260),
			}
		end,
	},
	Threads = {
		"ThinStreak",
		30,
		function(k)
			return {
				Orientation = ALONG,
				Squash = seq(1, 0, -0.3),
				Color = hues(k.hot, k.mid, k.mid),
				Size = seq(k.s, 0, 4, 0.2, 14, 1, 10),
				Transparency = seq(1, 0, 0, 0.6, 0.2, 1, 1),
				Lifetime = R(0.3, 0.6),
				Speed = R(50 * k.s, 110 * k.s),
				Drag = 2,
				SpreadAngle = ROUND,
			}
		end,
	},
}

-- effect = its layers; { name, times as many } for more or fewer of one. A row with `To` runs them as streams.
Fx.Effects = {
	Slam = { "Flash", "Spikes", "Ring", "Wave", "Dust", "Chunks", "Grit", { "Sparks", 0.7 }, "Spray" },
	Strike = { { "Spray", 0.6 }, "Halo", { "Grit", 0.5 } },
	Ignite = { "Flash", "Billow", { "Spray", 0.7 } },
	Nova = { "Flash", "Spikes", "Halo", "Ring", "Billow", "Sparks", "Dome", "Chunks", "Dust" },
	Crash = { "Bolts", "Forks", "Flash", "Spray" },
	Tear = { "Scraps", "Threads", "Flash", "Halo" },
	Fire = { "Flames", "Bed", { "Embers", 0.3 }, { "Smoke", 0.4 } },
	Plume = { "Smoke", "Glow" },
}
for name in LAYERS do
	Fx.Effects[name] = Fx.Effects[name] or { name }
end

Fx.Textures = {}
for _, layer in LAYERS do
	if not table.find(Fx.Textures, layer[1]) then
		table.insert(Fx.Textures, layer[1])
	end
end

function Fx.Build(stage, rows)
	local load = if Quality.current() == "Low" then 0.5 else 1
	local streams = {}
	for _, row in rows do
		local at, to, scale = row[1], row.To, row.Scale or 1
		local k = {
			hot = row.Color:Lerp(WHITE, 0.62),
			mid = row.Color,
			dark = row.Color:Lerp(BLACK, 0.8),
			s = scale,
		}
		for _, entry in Fx.Effects[row[2]] do
			local name, more = entry, 1
			if type(entry) == "table" then
				name, more = entry[1], entry[2]
			end
			if stage.reduced and (name == "Lines" or name == "Spikes" or name == "Bolts") then
				continue
			end
			local layer = LAYERS[name]
			local n = layer[2] * more * (row.N or 1)
			n = if n < 4 then n else n * load
			local props = layer[3](k)
			props.EmissionDirection = row.Dir
			if to then
				props.Rate = math.min(n, MAX_RATE)
			end
			local wide = row.Wide or (layer[4] and layer[4] * scale)
			local emitter = stage.emitter(layer[1], props, row[3], wide)
			if to then
				table.insert(streams, { emitter, at, to })
			else
				stage.at(at, function()
					emitter:Emit(math.max(math.round(n), 1))
				end)
			end
		end
	end
	return function(t: number) -- by the clock, not by events: a skip must not leave one running
		for _, s in streams do
			s[1].Enabled = t >= s[2] and t < s[3]
		end
	end
end

return Fx
