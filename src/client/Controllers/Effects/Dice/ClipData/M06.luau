--!strict
-- M06 Growth: motion of the modelled leaves, vines, flowers and thorns (mockups: Assets/Models/Dice/_overhaul_v3/W3/M06_Growth/vfx_concept*.png).
-- Clip seconds match the beats of Profiles/M06.luau.
local P = require(script.Parent.Parent.PropMotion)
local span, out, back, fade, FLOOR = P.span, P.out, P.back, P.fade, P.FLOOR
local sin, tau = math.sin, math.pi * 2

-- Something that pops up out of the ground (y = its floor), stands, and withdraws.
local function sprout(from: number, up: number, size: number, floor: number, spin: number)
	return function(t: number)
		local u = back(span(t, from, from + up))
		local down = span(t, 0.8, 1)
		return {
			y = floor,
			yaw = spin * (1 - out(span(t, from, 1))),
			s = size * (0.35 + 0.65 * u),
			sy = math.max(0.02, u * (1 - 0.6 * down)),
			a = fade(span(t, from, 1), 0.1, 0.78),
		}
	end
end

return {
	-- Two broad leaves beat slowly behind the die, two vines wind round it, grass and flowers grow at its foot. 8 s loop.
	M06_idle = P.clip(8, true, {
		wings = {
			"GrowWings",
			function(t)
				local beat = sin(3 * tau * t)
				return {
					y = 0.1 + 0.08 * beat,
					lean = 0.08 * beat,
					s = 0.82,
					sy = 1 + 0.12 * beat,
					sx = 1 - 0.04 * beat,
				}
			end,
		},
		vines = {
			"GrowVines",
			function(t)
				return { y = 0.08 * sin(2 * tau * t), yaw = tau * t, s = 0.86 }
			end,
		},
		garden = {
			"GrowGarden",
			function(t)
				return { y = FLOOR, yaw = 0.05 * sin(2 * tau * t), s = 0.85, sy = 1 + 0.08 * sin(4 * tau * t) }
			end,
		},
	}),
	-- A golden seed cracks on the floor and the flower opens round the new die.
	M06_summon = P.clip(1, false, {
		seed = {
			"GrowSeed",
			function(t)
				return {
					y = FLOOR,
					s = 0.3 + 1.3 * back(span(t, 0, 0.3)),
					sx = 0.55 + 0.45 * out(span(t, 0.2, 0.45)),
					a = fade(t, 0.08, 0.7),
				}
			end,
		},
		bloom = { "GrowBlossom", sprout(0.22, 0.36, 1.35, FLOOR + 0.3, 1.8) },
	}),
	-- Growing: two thick vines wind up round the die and a leaf crown opens over it.
	M06_merge = P.clip(0.95, false, {
		twist = {
			"GrowTwist",
			function(t)
				local u = out(span(t, 0, 0.5))
				return {
					y = -1.8 * (1 - u),
					yaw = 4.5 * out(t),
					s = 0.86,
					sy = math.max(0.02, u),
					a = fade(t, 0.08, 0.75),
				}
			end,
		},
		bloom = { "GrowBlossom", sprout(0.32, 0.3, 0.8, 3, 2.4) },
	}),
	-- The basic shot: a golden seed whirling on four leaves.
	M06_flight = P.clip(0.4, false, {
		seed = {
			"GrowBolt",
			function(t)
				return { lean = 0.35, yaw = 2 * tau * t, s = 0.85 }
			end,
		},
	}, "flight"),
	M06_thorn = P.clip(0.9, false, { thorns = { "GrowThorns", sprout(0, 0.24, 1.25, 0, 0.7) } }),
	-- A seed pod swells over the target and pops, sprouts come up all round it.
	M06_spore = P.clip(1.1, false, {
		pod = {
			"GrowPod",
			function(t)
				local u, pop = back(span(t, 0, 0.3)), span(t, 0.5, 0.68)
				return {
					y = 3.2 + 0.5 * u,
					yaw = 2 * t,
					s = 1.25 * u * (1 + 0.5 * pop),
					a = math.min(1, t / 0.08) * (1 - pop),
				}
			end,
		},
		sprouts = { "GrowSprouts", sprout(0.18, 0.3, 1.2, 0, 0.5) },
	}),
	M06_wildbloom = P.clip(0.95, false, {
		bloom = { "GrowBlossom", sprout(0, 0.38, 1.5, FLOOR + 0.1, 1.5) },
		roots = { "GrowRoots", sprout(0.05, 0.3, 1, FLOOR, 0.4) },
	}),
	M06_wildbloom_hit = P.clip(0.7, false, { bloom = { "GrowBlossom", sprout(0, 0.35, 0.9, 0, 1.6) } }),
	-- Ultimate 1, the roots: the die takes root and a seed of light gathers over it.
	M06_harvest_gather = P.clip(0.95, false, {
		roots = { "GrowRoots", sprout(0, 0.45, 0.95, FLOOR, 0.8) },
		seed = {
			"GrowBud",
			function(t)
				local u = back(span(t, 0.15, 0.6))
				return { y = 3.4 + 0.6 * u, yaw = 4 * t, s = 0.95 * u, a = fade(span(t, 0.1, 1), 0.15, 0.82) }
			end,
		},
		twist = {
			"GrowTwist",
			function(t)
				local u = out(span(t, 0.05, 0.6))
				return {
					y = -1.8 * (1 - 0.7 * u),
					yaw = -5 * t,
					s = 0.86,
					sy = math.max(0.02, 0.7 * u),
					a = fade(t, 0.15, 0.7),
				}
			end,
		},
	}),
	-- Ultimate 2, the vines: the bramble (20 studs, modelled centred) grows out of the die down the lane (-Z).
	M06_harvest_vines = (function()
		local function run(from: number, size: number, length: number, roll: number)
			return function(t: number)
				local u = out(span(t, from, from + 0.5))
				return {
					y = 0.1,
					z = -1 - 10 * size * length * u,
					yaw = roll,
					s = size,
					sz = math.max(0.02, length * u),
					a = fade(span(t, from, 1), 0.08, 0.74),
				}
			end
		end
		return P.clip(
			1.1,
			false,
			{ bramble = { "GrowBramble", run(0, 1, 1.55, 0) }, runner = { "GrowBramble", run(0.12, 0.6, 2.1, 0) } },
			"lane"
		)
	end)(),
	-- Ultimate 3, the great bloom: one gigantic flower opens over the lane.
	M06_harvest_bloom = P.clip(1.4, false, {
		flower = { "GrowBlossom", sprout(0.08, 0.32, 3, 1.2, 1.2) },
		bud = { "GrowBud", sprout(0.02, 0.26, 2.5, 2, -1.2) },
		sprouts = { "GrowSprouts", sprout(0.16, 0.26, 1.7, 0, 0.6) },
	}),
}
