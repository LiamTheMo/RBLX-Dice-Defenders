--!strict
-- E01 Umbra: a violet shadow double. The 4-stud body stays readable while its shadow
-- gathers beneath it. The front panel releases a shadow bolt and its echo.
-- Reference: SasukeCurseAura ground/upward smoke, Astral Copy delayed impact and
-- overlapping spectral silhouettes. Keep the Epic live-particle and role budgets.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local E01 = {}
local ACC, BODY, DEEP, GLINT = "#C091F5", "#7D30D5", "#331451", "#E6CFFF"
local RAMP = { ACC, BODY, DEEP }
local HOT = { GLINT, ACC, BODY }
local DARK = { BODY, DEEP, DEEP }
local SOURCE = { 0, 0.35, -2.1 }

local function hit(suffix: string, scale: number, chips: number)
	return H.hit("e01", suffix, scale, chips, {
		flash = "CK_Burst12",
		chip = "E02_MirrorDiamond2",
		chipNeon = true,
		hot = HOT,
		ramp = RAMP,
		third = function(s, k)
			return G.ring("hit_eclipse" .. s, "OrbitDiamonds", "low", 65, 290, 3.4 * k, RAMP, {
				size_start = 1.1 * k,
				rot_speed = { -65, -65 },
			})
		end,
	})
end

E01.schema = 2
E01.id = "E01"
E01.name = "Umbra"
E01.palette = { hot = GLINT, mid = ACC, cool = DEEP }
E01.moveBeats = { echo = { 1 }, rise = { 2 }, surge = { 3 }, extract = { 4, 5 } }
E01.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			-- A dark diamond orbit hugs the foot of the cube; the top remains clear.
			G.plate("idle_eclipse", "RingDash", "low", 0, 2000, 5.3, { ACC, BODY, DEEP }, -24, {
				rate = 0.5,
				count = 0,
				size_start = 4.6,
				att_offset = { 0, -1.92, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.2 }, { 1, 0.55 } },
				hold = true,
			}),
			-- Only two wisps at a time, drifting up the opposite side of the muzzle.
			em("idle_shadow", "SMOKE-DUST", "CK_Crescent", "low", 0, 2000, 2.2, DARK, "easeOut", "linearOut", {
				rate = 2,
				lifetime = 1.2,
				speed = 1.5,
				spread = 14,
				size_start = 0.55,
				emit_dir = "Top",
				att_offset = { -1.75, -1.65, 0.4 },
				alpha_keys = { { 0, 0.85 }, { 0.25, 0.35 }, { 1, 1 } },
				rot_speed = { -30, 30 },
				neon = false,
				hold = true,
			}),
			-- Dim panels form the illusion of a displaced shadow behind the live cube.
			em("idle_card_echo", "SPARKS", "UmbraCard", "full", 0, 2000, 3.6, RAMP, "linearOut", "linearOut", {
				rate = 1.5,
				lifetime = 1.4,
				speed = 0.75,
				spread = 12,
				emit_dir = "Top",
				att_offset = { -1.45, 0.65, 1.2 },
				rot = { -15, 15 },
				rot_speed = { -25, 25 },
				alpha_keys = { { 0, 0.85 }, { 0.3, 0.52 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_shadow_chips", "SPARKS", "E02_MirrorDiamond2", "full", 0, 2000, 0.3, HOT, "linearOut", "linearOut", {
				rate = 3,
				lifetime = 0.75,
				speed = 2.2,
				spread = 55,
				emit_dir = "Top",
				att_offset = { -1.75, -1.6, 0.4 },
				alpha_keys = { { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } },
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_card", "L05_Tile4", "low", 0, 2.2, HOT, {
				lifetime = 0.18,
				att_offset = SOURCE,
				size_start = 0.8,
			}),
			G.flash("fire_twin", "L05_Tile4", "full", 65, 2.2, RAMP, {
				lifetime = 0.16,
				dur_ms = 185,
				att_offset = { -1.0, 0.5, -1.55 },
				size_start = 0.8,
			}),
			G.burst("fire_splinters", "E02_MirrorDiamond2", "low", 25, 0.2, 3, 5, 0.3, HOT, {
				emit_dir = "Top",
				spread = 45,
				att_offset = SOURCE,
			}),
		},
	},
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "L05_Tile4", "low", 0, 400, 1.9, HOT, "snap", "linearOut", {
				count = 1,
				size_start = 1.9,
				z_offset = 0.5,
				rate = 22,
				lifetime = 0.16,
				speed = 0.1,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.05 }, { 0.75, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			B.flightRibbon("e01", RAMP, 0.46),
			em("fl_tail", "TRAIL", "StreakClean", "full", 0, 400, 1.9, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.22,
				speed = 0.2,
				size_start = 2.6,
				squash = -0.78,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 1.7 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.22 }, { 0.55, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			-- Unlocked ghost cards deliberately remain at the bolt's previous positions.
			em("fl_ghosts", "SPARKS", "E02_MirrorDiamond2", "full", 0, 400, 2.5, DARK, "linearOut", "linearOut", {
				rate = 7,
				lifetime = 0.28,
				speed = 0,
				att_offset = { 0, 0, 0.7 },
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.65 }, { 1, 1 } },
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 5),
		heavy = hit("_heavy", 1.25, 7),
		boss = hit("_boss", 1.7, 9),
	},
	ability = {
		{ -- echo: the repeated damage stamps two offset shadows over the same victim.
			name = "echo",
			dur_ms = 420,
			layers = {
				G.flash("echo_left", "L05_Tile4", "low", 0, 3.4, HOT, {
					lifetime = 0.18,
					att_offset = { -0.6, 0.35, 0 },
					size_start = 2.7,
					rot = { -25, -25 },
				}),
				G.flash("echo_right", "L05_Tile4", "low", 170, 4, HOT, {
					lifetime = 0.2,
					att_offset = { 0.6, 0.35, 0 },
					size_start = 2.8,
					rot = { 25, 25 },
				}),
				G.ring("echo_eclipse", "OrbitDiamonds", "full", 170, 240, 4.8, RAMP, {
					size_start = 1.7,
				}),
				G.burst("echo_chips", "E02_MirrorDiamond2", "full", 170, 0.24, 6, 12, 0.38, HOT),
			},
		},
		{ -- rise: the summon creates a shadow double, lifting its image out of a dark seal.
			name = "rise",
			dur_ms = 680,
			layers = {
				G.plate("rise_portal", "Spiral", "low", 0, 680, 5.4, RAMP, -65, {
					anchor = "ground",
					size_start = 2.1,
				}),
				G.stream("rise_smoke", "SMOKE-DUST", "CurlSmoke1", "low", 30, 520, 20, 4, 2.6, DARK, {
					emit_dir = "Top",
					att_offset = { 0, -1.75, 0 },
					size_start = 0.7,
					spread = 30,
					alpha_keys = { { 0, 0.3 }, { 0.45, 0.4 }, { 1, 1 } },
				}),
				G.burst("rise_twin", "UmbraCard", "full", 180, 0.45, 2, 7, 2.5, HOT, {
					emit_dir = "Top",
					spread = 5,
					att_offset = { 0, -1.1, 0 },
					rot_speed = { -12, 12 },
					alpha_keys = { { 0, 0.65 }, { 0.25, 0.15 }, { 1, 1 } },
				}),
				G.ring("rise_crown", "OrbitDiamonds", "full", 270, 360, 5.8, HOT, {
					att_offset = { 0, 1.9, 0 },
					rot_speed = { 90, 90 },
				}),
			},
		},
		{ -- surge: after merging, the contracting shadow snaps into a bright empowered crest.
			name = "surge",
			dur_ms = 520,
			layers = {
				G.plate("surge_contract", "RingDash", "low", 0, 280, 2.8, RAMP, -120, {
					size_start = 6.2,
					att_offset = { 0, 1.5, 0 },
				}),
				G.flash("surge_card", "L05_Tile4", "low", 240, 4.5, HOT, {
					lifetime = 0.25,
					att_offset = { 0, 0.6, 0 },
				}),
				G.burst("surge_chips", "E02_MirrorDiamond2", "full", 240, 0.28, 8, 10, 0.55, HOT, {
					emit_dir = "Top",
					spread = 70,
				}),
			},
		},
		{ -- extract: copy a die's form. A shadow seal collapses into two superposed cards.
			name = "extract",
			dur_ms = 720,
			layers = {
				G.plate("ex_pull", "Spiral", "low", 0, 360, 2.8, RAMP, -120, {
					size_start = 6.8,
					anchor = "ground",
				}),
				G.stream("ex_smoke", "SMOKE-DUST", "CurlSmoke1", "low", 40, 480, 16, 5, 2.5, DARK, {
					emit_dir = "Top",
					att_offset = { 0, -1.7, 0 },
					spread = 30,
					size_start = 0.8,
				}),
				G.flash("ex_card", "UmbraCard", "low", 300, 5.5, HOT, {
					lifetime = 0.24,
					rot = { -15, -15 },
					att_offset = { -0.95, 2.5, 0 },
					size_start = 3.8,
				}),
				G.flash("ex_twin", "UmbraCard", "full", 420, 5.5, RAMP, {
					lifetime = 0.25,
					rot = { 15, 15 },
					att_offset = { 0.95, 2.8, 0 },
					size_start = 3.8,
				}),
				G.ring("ex_orbit", "Spiral", "full", 360, 350, 7.5, HOT, {
					rot_speed = { 150, 150 },
					att_offset = { 0, 2, 0 },
				}),
			},
		},
		{ -- While borrowed, the violet card crest remains visible over the copied form.
			name = "extract_ring",
			dur_ms = 1500,
			loop = true,
			layers = {
				G.plate("exr_orbit", "RingDash", "low", 0, 1500, 4.8, HOT, -85, {
					rate = 0.7,
					count = 0,
					size_start = 4.4,
					att_offset = { 0, 2.4, 0 },
					hold = true,
				}),
				em("exr_card", "SPARKS", "L05_Tile4", "low", 0, 1500, 2, HOT, "linearOut", "linearOut", {
					rate = 0.7,
					lifetime = 1.2,
					speed = 0.5,
					emit_dir = "Top",
					att_offset = { 0, 2.4, 0 },
					alpha_keys = { { 0, 1 }, { 0.3, 0.15 }, { 0.7, 0.35 }, { 1, 1 } },
					hold = true,
				}),
				em("exr_chips", "SPARKS", "E02_MirrorDiamond2", "full", 0, 1500, 0.42, HOT, "linearOut", "linearOut", {
					rate = 3,
					lifetime = 0.8,
					speed = 1.5,
					spread = 40,
					emit_dir = "Top",
					att_offset = { 0, 2.2, 0 },
					neon = true,
					hold = true,
				}),
			},
		},
	},
	merge = G.merge("e01", "E", { ramp = RAMP, glint = GLINT, ring = "OrbitDiamonds", mote = "L05_Tile4" }),
	summon = G.summon("e01", "E", { ramp = RAMP, ring = "OrbitDiamonds", mote = "L05_Tile4" }),
}

return E01
