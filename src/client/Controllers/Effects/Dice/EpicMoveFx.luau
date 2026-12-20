--!strict
-- Epic move layers, authored in four-stud die space. Zone frames already scale to the server radius.
local G = require(script.Parent.W1EpicRareFx)
local B = require(script.Parent.W1CommonsBuild)
local F = {}
type Palette = { string }
type Layer = { [string]: any }

function F.beat(name: string, duration: number, layers: { Layer }): Layer
	return { name = name, dur_ms = duration, layers = layers }
end

function F.link(id: string, colors: Palette, width: number, duration: number): Layer
	return {
		id = id,
		kind = "beam",
		role = "TRAIL",
		tier = "low",
		start_ms = 0,
		dur_ms = duration,
		count = 0,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = { colors[1], colors[2] },
		size_studs = { width, 1, 1 },
	}
end

-- Ground footprint stays at the gameplay radius. The moving crest fades while the zone persists.
function F.zone(name: string, texture: string, crest: string, colors: Palette, duration: number, spin: number, extra: Layer): Layer
	return F.beat(name, duration, {
		G.decal(name .. "_floor", texture, "low", duration, 12, 12, colors[2]),
		G.plate(name .. "_rim", crest, "low", 0, math.min(1600, duration), 11, colors, spin, { size_start = 9 }),
		extra,
	})
end

-- Keep one short silhouette and one directed wake on Low. Loose fragments stay behind the carrier.
function F.flight(core: string, tail: string, mote: string, colors: Palette, spin: number, ribbonWidth: number?): Layer
	return {
		dur_ms = 400,
		layers = {
			G.stream(
				"flight_core",
				"CORE",
				core,
				"low",
				0,
				400,
				14,
				0.02,
				1.9,
				colors,
				{ count = 1, lifetime = 0.14, size_start = 1.9, z_offset = 0.5, locked_to_part = true, rot_speed = { spin, spin } }
			),
			B.flightRibbon("shot", { colors[2], colors[3] }, ribbonWidth or 0.46),
			G.stream(
				"flight_tail",
				"TRAIL",
				tail,
				"full",
				0,
				400,
				15,
				0.3,
				1.9,
				colors,
				{
					count = 1,
					lifetime = 0.18,
					size_start = 1.5,
					emit_dir = "Front",
					spread = 0,
					orient = "VelocityParallel",
					aim = true,
					locked_to_part = true,
					att_offset = { 0, 0, 1.4 },
				}
			),
			G.stream(
				"flight_chips",
				"SPARKS",
				mote,
				"full",
				0,
				400,
				12,
				1.4,
				0.45,
				colors,
				{ count = 1, lifetime = 0.21, emit_dir = "Back", spread = 35, locked_to_part = false }
			),
		},
	}
end

function F.hits(flash: string, ring: string, chips: string, colors: Palette): Layer
	local function variant(suffix: string, k: number, n: number): Layer
		return {
			dur_ms = 420,
			layers = {
				G.flash("impact" .. suffix, flash, "low", 0, 2.45 * k, colors),
				G.ring("impact_wave" .. suffix, ring, "low", 60, 360, 3.6 * k, colors, { anchor = "ground" }),
				G.burst("impact_chips" .. suffix, chips, "full", 35, 0.35, n, 11 * k, 0.55 * k, colors),
			},
		}
	end
	return { normal = variant("", 1, 4), heavy = variant("_heavy", 1.3, 7), boss = variant("_boss", 1.65, 10) }
end

return F
