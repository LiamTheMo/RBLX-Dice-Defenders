--!strict
-- M05 Hasoko: motion of the modelled cards, crown and card halves (mockups: Assets/Models/Dice/_overhaul_v3/W3/M05_Joker/vfx_concept*.png).
-- Clip seconds match the beats of Profiles/M05.luau.
local P = require(script.Parent.Parent.PropMotion)
local span, out, back, fade, FLOOR = P.span, P.out, P.back, P.fade, P.FLOOR
local sin, cos, tau = math.sin, math.cos, math.pi * 2

return {
	-- Five cards circle the die, the jester crown floats over it, a gold glint runs the other way drawing the ribbon. One 6 s lap.
	M05_idle = P.clip(6, true, {
		cards = {
			"JokerCards",
			function(t)
				return { y = 0.1 + 0.2 * sin(2 * tau * t), lean = 0.14, yaw = tau * t, s = 0.92 }
			end,
		},
		crown = {
			"JokerCrown",
			function(t)
				return {
					y = 4 + 0.18 * sin(2 * tau * t),
					lean = -0.18,
					yaw = 0.4 * sin(tau * t),
					roll = 0.07 * sin(2 * tau * t),
					s = 0.8,
				}
			end,
		},
		glint = {
			"Fx_Diamond",
			function(t)
				local a = -2 * tau * t
				return { x = 3.5 * sin(a), y = -0.5 + 0.7 * sin(a + 0.8), z = 3.5 * cos(a), yaw = a }
			end,
		},
	}),
	-- A card opens on the floor as a portal, the deck spirals out of it, the crown drops onto the die.
	M05_summon = P.clip(1, false, {
		portal = {
			"JokerCard",
			function(t)
				return {
					y = FLOOR + 0.1,
					pitch = math.pi / 2,
					roll = 0.3,
					s = 2.1 * back(span(t, 0, 0.3)),
					a = fade(t, 0.1, 0.7),
				}
			end,
		},
		cards = {
			"JokerCards",
			function(t)
				local u = out(span(t, 0.12, 0.9))
				return {
					y = FLOOR + 2.6 * u,
					lean = 0.1,
					yaw = 9 * u,
					s = 0.2 + 1.05 * u,
					a = fade(span(t, 0.1, 1), 0.15, 0.75),
				}
			end,
		},
		crown = {
			"JokerCrown",
			function(t)
				local u = span(t, 0.4, 0.75)
				return { y = 7 - 3.4 * back(u), yaw = 5 * (1 - u), s = 0.8, a = fade(span(t, 0.38, 1), 0.2, 0.8) }
			end,
		},
	}),
	-- The die is folded between a pink and a gold card half and flicked open as something new.
	M05_merge = (function()
		local function half(phase: number)
			return function(t: number)
				local shut, open = out(span(t, 0, 0.42)), out(span(t, 0.55, 1))
				return {
					yaw = phase + 7.5 * shut + 1.6 * open,
					y = 0.2,
					s = 1.5 - 0.52 * shut + 0.75 * open,
					a = fade(t, 0.12, 0.72),
				}
			end
		end
		return P.clip(0.8, false, {
			pink = { "JokerHalfPink", half(0) },
			gold = { "JokerHalfGold", half(math.pi) },
			cards = {
				"JokerCards",
				function(t)
					return { lean = 1.15, yaw = -8 * out(t), s = 0.7 + 0.55 * out(t), a = fade(t, 0.15, 0.7) }
				end,
			},
		})
	end)(),
	-- The basic shot: one flat spinning card.
	M05_flight = P.clip(0.4, false, {
		card = {
			"JokerCard",
			function(t)
				return { lean = 0.35, yaw = 2.5 * tau * t, pitch = math.pi / 2, s = 0.85 }
			end,
		},
	}, "flight"),
	-- Card trick: a big card slams onto the target and folds away.
	M05_trick = P.clip(0.7, false, {
		slam = {
			"JokerCard",
			function(t)
				local u = span(t, 0, 0.3) ^ 2
				local squash = 1 - 0.18 * sin(math.pi * span(t, 0.3, 0.55))
				return {
					y = 7.5 - 4.6 * u, -- lands on the enemy, not inside it
					lean = 0.95,
					yaw = 0.35 - 1.6 * (1 - u),
					s = 1.6,
					sy = squash,
					a = fade(t, 0.1, 0.72),
				}
			end,
		},
	}),
	-- Two-card throw: one card cuts through each victim (the ribbon back to the die is the beat's beam layer).
	M05_cards = P.clip(0.4, false, {
		cut = {
			"JokerCard",
			function(t)
				local u = out(t)
				return {
					x = -3.4 + 6.8 * u,
					y = 2.4 - 2.2 * u,
					z = -1.8,
					lean = 0.35,
					yaw = 0.3,
					roll = 0.6 + 10 * u,
					s = 1.05,
					a = fade(t, 0.08, 0.6),
				}
			end,
		},
	}),
	-- Encore: two cards cross over the target in an X.
	M05_encore = (function()
		local function slash(side: number, from: number)
			return function(t: number)
				local u = out(span(t, from, from + 0.55))
				return {
					x = side * (-4.2 + 8.4 * u),
					y = 4.4 - 5 * u,
					z = -0.4,
					yaw = side * 0.3,
					roll = side * (0.8 + 7 * u),
					s = 0.8,
					a = fade(span(t, from, from + 0.7), 0.1, 0.7),
				}
			end
		end
		return P.clip(0.6, false, { left = { "JokerCard", slash(1, 0) }, right = { "JokerCard", slash(-1, 0.14) } })
	end)(),
	-- Ultimate 1, the deal: a hand of seven fans open over the die while loose cards are drawn in.
	M05_finale_deal = P.clip(0.95, false, {
		fan = {
			"JokerFan",
			function(t)
				local u = back(span(t, 0, 0.4))
				return {
					y = -0.6 + 0.9 * u,
					z = 1.3,
					lean = 0.12,
					s = 0.25 + 1.05 * u,
					sx = 0.25 + 0.75 * u,
					a = fade(t, 0.12, 0.82),
				}
			end,
		},
		draw = {
			"JokerCards",
			function(t)
				return { y = -0.3 + 1.4 * t, lean = 0.1, yaw = -9 * t * t, s = 2 - 1.7 * t * t, a = fade(t, 0.2, 0.8) }
			end,
		},
	}),
	-- Ultimate 2, the storm: two rolling streams of cards race down the lane (-Z).
	M05_finale_storm = (function()
		local function stream(from: number, spin: number, size: number)
			return function(t: number)
				local u = span(t, from, from + 0.86)
				return {
					y = 1.1,
					z = -4 - 30 * u,
					roll = spin * u,
					s = size * (0.75 + 0.4 * u),
					a = fade(u, 0.12, 0.75),
				}
			end
		end
		return P.clip(
			1,
			false,
			{ stream_a = { "JokerStorm", stream(0, 11, 1.1) }, stream_b = { "JokerStorm", stream(0.14, -8, 0.8) } },
			"lane"
		)
	end)(),
	-- Ultimate 3, the reveal: the joker card itself spins up out of the lane, the crown lands on it.
	M05_finale_reveal = P.clip(1.2, false, {
		joker = {
			"JokerCard",
			function(t)
				local u = back(span(t, 0, 0.38))
				return {
					y = -3 + 12.6 * u, -- clear of the dice on the board
					yaw = 2 * tau * (1 - out(span(t, 0, 0.5))),
					s = 1.2 + 2.2 * u,
					a = fade(t, 0.08, 0.82),
				}
			end,
		},
		crown = {
			"JokerCrown",
			function(t)
				local u = span(t, 0.36, 0.55)
				return { y = 19 - 3.6 * back(u), s = 1.7, a = fade(span(t, 0.34, 1), 0.15, 0.74) }
			end,
		},
		cards = {
			"JokerCards",
			function(t)
				local u = out(span(t, 0.12, 1))
				return { y = 1 + 1.6 * u, yaw = 5 * u, s = 0.4 + 2.2 * u, a = fade(t, 0.2, 0.68) }
			end,
		},
	}),
}
