--!strict
-- Ribbonlash: rose-colored looping whip and narrow ribbon cuts.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#FFE2EE", "#FF5E98", "#8B285D"
local RAMP = { HOT, MID, COOL }

local function lash(id: string, size: number, n: number)
	return M.pop(id, "CK_Crescent", RAMP, size, "ThinStreak", RAMP, n)
end

-- RippleRibbon draws the curved connection between victims.
local function bounce()
	local beat = M.pop("bounce", "RibbonHeart", RAMP, 2.4, "ThinStreak", RAMP, 3)
	beat.layers[1].rot = { 22, 22 }
	beat.layers[1].rot_speed = { -165, -165 }
	return beat
end

local function carry()
	local beat = M.pop("carry", "S01_PaintWhip", RAMP, 2.7, "RibbonHeart", RAMP, 3)
	beat.layers[1].rot_speed = { 380, 380 }
	beat.layers[2].emit_dir = "Top"
	beat.layers[2].spread = 40
	return beat
end

local function heartstring()
	local beat = M.signal("heartstring_cast", "Spiral", RAMP, 4.5, "Sparkle4", RAMP, 5)
	table.insert(beat.layers, em("heartstring_heart", "FLASH", "RibbonHeart", "low", 0, 550, 4.2, RAMP, "outCubic", "linearOut", {
		count = 1, lifetime = 0.55, size_start = 1.8,
		att_offset = { 0, 1.9, 0 }, orient = "FacingCameraWorldUp",
		alpha_keys = { { 0, 0.1 }, { 0.55, 0.2 }, { 1, 1 } }, neon = true,
	}))
	return beat
end

local function flight()
	local beat = M.flight("RibbonHeart", "S01_PaintWhip", RAMP, RAMP, 1.2, 2.5, 0.36)
	beat.layers[1].orient = "FacingCameraWorldUp"
	return beat
end

return {
	schema = 2,
	id = "C10",
	name = "Ribbonlash",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { sweep = { 1 }, bounce = { 2 }, carry = { 3 }, heartstring = { 4, 5 } },
	beats = {
		idle = M.idle("RibbonHeart", RAMP, 1.15, { texture = "W1WindRing", radius = 4.8, height = -0.95, spin = -65 }, true),
		fire = M.fire("CK_Crescent", RAMP, 1.7),
		flight = flight(),
		hit = { normal = lash("normal", 1.7, 2), heavy = lash("heavy", 2.2, 3), boss = lash("boss", 2.6, 4) },
		ability = {
			{
				name = "sweep",
				dur_ms = 350,
				layers = {
					em("sweep_outer", "FLASH", "CK_Crescent", "low", 0, 260, 3.1, RAMP, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.26,
						rot = { 15, 15 }, rot_speed = { 270, 270 },
						neon = true,
					}),
					em("sweep_inner", "FLASH", "E11_Arc", "full", 60, 220, 2.5, RAMP, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.22,
						rot = { -35, -35 }, rot_speed = { 320, 320 },
						neon = true,
					}),
				},
			},
			bounce(),
			carry(),
			heartstring(),
			M.pop("heartstring_sweep", "E11_ScytheArc2", RAMP, 3.4, "Sparkle4", RAMP, 5),
		},
		merge = B.merge("c10", RAMP, HOT, "Sparkle4", "Spiral"),
		summon = B.summon("c10", RAMP, "Sparkle4", "RibbonHeart"),
	},
}
