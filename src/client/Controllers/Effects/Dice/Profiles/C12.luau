--!strict
-- Telekin: cyan repulsion arcs and inward magenta compression.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#7DF3FF", "#FF7AC8", "#2A1F4D"
local CYAN = { "#C2FBFF", HOT, "#2699B6" }
local PINK = { "#FFD4EC", MID, COOL }

local function shove(id: string, size: number, count: number)
	return M.pop(id, "PipWindArcs", CYAN, size, "Sparkle4", PINK, count)
end

local function grab(id: string, size: number)
	-- Rescue reverses the pressure front. Snatch and Crush close over the
	-- target from above and below, keeping the harsher magenta for Crush.
	if id == "rescue" then
		return {
			name = id, dur_ms = 400,
			layers = {
				em("rescue_ring", "RING", "Ripple", "low", 0, 390, size, CYAN, "outCubic", "linearOut", {
					count = 1, lifetime = 0.39, size_start = 0.9, anchor = "ground", speed = 0.01,
					emit_dir = "Top", orient = "VelocityPerpendicular", neon = true,
				}),
				em("rescue_arcs", "SPARKS", "PipWindArcs", "low", 0, 340, size, CYAN, "easeIn", "linearOut", {
					count = 1, lifetime = 0.34, size_start = 1.4, rot = { 180, 180 },
					emit_dir = "Back", aim = true, speed = 8, drag = 5, neon = true,
				}),
			},
		}
	end
	local colors = if id == "crush" then PINK else CYAN
	local function band(suffix: string, side: number)
		return em(id .. suffix, "RING", "RingThick", "low", 0, 390, size * 0.55, colors, "easeIn", "linearOut", {
			count = 1, lifetime = 0.39, size_keys = { { 0, size }, { 1, size * 0.55 } },
			att_offset = { 0, side * 1.15, 0 }, speed = 3, emit_dir = if side == 1 then "Bottom" else "Top",
			orient = "VelocityPerpendicular", alpha_keys = { { 0, 0.22 }, { 0.74, 0.1 }, { 1, 1 } }, neon = true,
		})
	end
	return {
		name = id, dur_ms = 500,
		layers = {
			band("_ring", 1), band("_lower", -1),
			em(id .. "_arcs", "SPARKS", "PipChevrons", "full", 0, 450, size * 0.65, colors, "easeIn", "linearOut", {
				count = 1, lifetime = 0.45, size_start = size, neon = true,
			}),
		},
	}
end

local function crushZone()
	local beat = M.signal("crush_zone", "RingThin", PINK, 9.5, "PipWindArcs", CYAN, 4)
	-- Two brief, thin rims accent the pick on each damage tick.
	beat.dur_ms = 1000
	local ring = beat.layers[1]
	ring.anchor = "ground"
	ring.size_start = 4
	ring.alpha_keys = { { 0, 0.25 }, { 0.5, 0.5 }, { 1, 1 } }
	ring.light_emission = 0.35
	local echo = table.clone(ring)
	echo.id, echo.start_ms = "crush_zone_echo", 500
	table.insert(beat.layers, echo)
	return beat
end

return {
	schema = 2,
	id = "C12",
	name = "Telekin",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { shove = { 1 }, slam = { 2 }, rescue = { 3 }, snatch = { 4 }, crush = { 5, 6 } },
	beats = {
		idle = M.idle("PipWindArcs", CYAN, 1.15, { texture = "ArcCircle", radius = 4.6, height = -0.5, spin = 35 }, true),
		fire = M.fire("PipWindArcs", CYAN, 1.5),
		flight = M.flight("PipWindArcs", "ThinStreak", CYAN, PINK, 1.35, 1.8, 0.28),
		hit = { normal = M.pop("normal", "StarBurst", CYAN, 1.9, "Sparkle4", CYAN, 2), heavy = M.pop("heavy", "StarBurst", CYAN, 2.4, "Sparkle4", CYAN, 3), boss = M.pop("boss", "StarBurst", CYAN, 2.9, "Sparkle4", CYAN, 4) },
		ability = {
			shove("shove", 2.4, 3),
			M.pop("slam", "ShadowHand", PINK, 3.1, "PipWindArcs", CYAN, 3),
			grab("rescue", 3),
			grab("snatch", 3.8),
			grab("crush", 4.3),
			crushZone(),
		},
		merge = B.merge("c12", CYAN, HOT, "Sparkle4", "Ripple"),
		summon = B.summon("c12", PINK, "ArcCircle", "ShadowHand"),
	},
}
