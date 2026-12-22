--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

-- Note1Mini's stationary note, short rotating wave and rising flecks in the model's ivory and lavender.
local GOLD = { "#FFF2CD", "#D9C7A0", "#8C6447" }
local GHOST = { "#F0E3FF", "#B69ACD", "#605276" }
local sting = { ramp = GOLD, glint = GOLD[1], ring = "RingThin", mote = "RecitalNote" }

local function chime(id: string, at: number, size: number)
	return G.ring(id, "RingThin", "low", at, 535, size, GOLD, { att_offset = FOOT })
end

local function notes(id: string, count: number, speed: number)
	return G.burst(id, "RecitalNote", "full", 0, 0.78, count, speed, 0.94, GOLD, {
		att_offset = TIP,
		emit_dir = "Top",
		spread = 62,
		rot = { -12, 12 },
		rot_speed = { -28, 28 },
		drag = 1,
	})
end

return {
	schema = 2,
	id = "E08",
	name = "Dissonance",
	palette = { hot = GOLD[1], mid = GOLD[2], cool = GHOST[3] },
	muzzleOffset = TIP,
	moveBeats = { recital = { 1, 2 }, note = { 3 }, verse = { 4 }, haunt = { 5 }, duet = { 6 }, encore = { 7 }, finale = { 8, 9 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.ring("idle_resonance", "RingThin", "low", 0, 2000, 5.2, GOLD, { count = 0, rate = 1, hold = true, att_offset = FOOT }),
				G.stream(
					"idle_score",
					"SPARKS",
					"RecitalNote",
					"low",
					0,
					2000,
					2,
					1.34,
					0.72,
					GOLD,
					{ lifetime = 1.6, hold = true, emit_dir = "Top", spread = 56, att_offset = TIP }
				),
				G.stream(
					"idle_souls",
					"SPARKS",
					"SoulWisp",
					"full",
					0,
					2000,
					2,
					1.65,
					1.15,
					GHOST,
					{ lifetime = 1.8, hold = true, emit_dir = "Top", spread = 42, att_offset = { -1.9, 0.95, 1.4 } }
				),
			},
		},
		fire = {
			dur_ms = 330,
			layers = {
				G.flash("struck", "RecitalNote", "low", 0, 1.6, GOLD, { att_offset = TIP }),
				G.plate("vibration", "ArcCircle", "low", 20, 300, 3.2, GHOST, 400, { att_offset = TIP }),
				G.burst("flecks", "Star4", "full", 0, 0.28, 4, 6, 0.35, GOLD, { att_offset = TIP }),
			},
		},
		flight = F.flight("RecitalNote", "Wisp2", "Star4", GOLD, 0),
		hit = F.hits("RecitalNote", "RingThin", "SoulWisp", GOLD),
		ability = {
			F.beat("recital", 900, {
				chime("recital_chord", 0, 7),
				G.burst(
					"recital_portraits",
					"UmbraCard",
					"low",
					0,
					0.84,
					6,
					9,
					1.55,
					GHOST,
					{ att_offset = TIP, emit_dir = "Top", spread = 84, drag = 2, rot_speed = { -50, 50 } }
				),
				notes("recital_notes", 6, 6),
			}),
			F.beat("recital_hit", 600, {
				F.link("recital_voice", GHOST, 0.14, 310),
				G.glow("recital_ghost", "SoulWisp", "low", 0, 520, 2.9, GHOST, { speed = 2, emit_dir = "Top" }),
				G.flash("recital_strike", "Star4", "low", 100, 2.2, GOLD),
			}),
			F.beat("note", 800, {
				G.glow("note_gain", "RecitalNote", "low", 0, 800, 1.1, GOLD, { att_offset = TIP, speed = 1.55, emit_dir = "Top" }),
				G.ring("note_pulse", "RingThin", "full", 0, 390, 3.8, GOLD, { att_offset = TIP }),
			}),
			F.beat("verse", 950, {
				G.glow("verse_soul", "SoulWisp", "low", 0, 920, 2.5, GHOST, { att_offset = TIP, speed = 3, emit_dir = "Top" }),
				notes("verse_note", 1, 4),
			}),
			F.beat("haunt", 2000, {
				G.plate("haunt_slow", "SoulSpiral", "low", 0, 2000, 15, GHOST, -50),
				G.burst("haunt_wisps", "SoulWisp", "low", 0, 1.4, 6, 7, 1.8, GHOST, { drag = 1, spread = 90, emit_dir = "Top" }),
			}),
			F.beat("duet", 840, {
				chime("duet_first", 0, 7.4),
				chime("duet_second", 225, 6.4),
				notes("duet_notes", 2, 5),
			}),
			F.beat("encore", 960, {
				G.plate("encore_halo", "OrbitDiamonds", "low", 0, 920, 6.6, GOLD, 160, { att_offset = TIP }),
				G.burst("encore_stars", "Star4", "low", 135, 0.54, 5, 17, 1.12, GOLD, {
					att_offset = TIP, emit_dir = "Front", spread = 42, drag = 2, rot = { 0, 0 }, rot_speed = { 0, 0 },
				}),
				G.flash("encore_flash", "Star8", "low", 120, 3.3, GOLD, { att_offset = TIP }),
				notes("encore_notes", 6, 9),
			}),
			F.beat("finale", 980, {
				chime("finale_chord", 0, 13),
				chime("finale_echo", 210, 10),
				G.burst(
					"finale_choir",
					"SoulWisp",
					"full",
					50,
					0.9,
					6,
					14,
					2.6,
					GHOST,
					{ att_offset = TIP, emit_dir = "Top", spread = 66 }
				),
				notes("finale_notes", 6, 11),
			}),
			F.beat("finale_hit", 690, {
				F.link("finale_thread", GOLD, 0.22, 345),
				G.flash("finale_curl", "E11_Arc", "full", 90, 4.7, GOLD, {
					rot = { -30, -30 }, rot_speed = { 255, 255 }, att_offset = { 0, 0.5, 0 },
				}),
				G.ring("finale_wave", "Shockwave", "low", 0, 610, 6.3, GOLD, { anchor = "ground" }),
				G.flash("finale_chorus", "RecitalNote", "low", 75, 3.15, GOLD),
			}),
		},
		merge = G.merge("e08", "E", sting),
		summon = G.summon("e08", "E", sting),
	},
}
