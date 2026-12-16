-- Schema-2 dice VFX profile (ProfileSchema, structure only) plus the Dice.validate dispatch and beat resolution.
-- Not covered (needs Studio): playing a beat (Dice.Play schema-2 path) with real emitters / meshes.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Schema = require(Effects.Dice.ProfileSchema)
local Logic = require(Effects.Dice.DiceVfxLogic)

local NONE = "<none>" -- override value that removes a field

local function layer(id, over)
	local l = {
		id = id,
		role = "CORE",
		kind = "mesh",
		tier = "low",
		mesh = "Fx_Orb",
		start_ms = 0,
		dur_ms = 200,
		curves = { size = "backOut", alpha = "decay" },
		colors = { "#E6FDFF", "#7FEFFF" },
		size_studs = { 1, 1, 1 },
		count = 0,
		neon = true,
	}
	for k, v in over or {} do
		l[k] = if v == NONE then nil else v
	end
	return l
end

local function profile()
	return {
		schema = 2,
		id = "R05",
		name = "Frost",
		palette = { hot = "#E6FDFF", mid = "#7FEFFF", cool = "#2A6FB0" },
		beats = {
			fire = { dur_ms = 300, layers = { layer("fire_core") } },
			hit = {
				normal = {
					dur_ms = 500,
					clip = "R01_hit",
					layers = {
						layer("hit_flash", { role = "FLASH", tier = "low", clip_track = "flash" }),
						layer("hit_sparks", {
							role = "SPARKS",
							kind = "emitter",
							mesh = NONE,
							texture = "sparkles",
							tier = "full",
							count = 8,
							rate = 20,
							lifetime = 0.5,
						}),
					},
				},
				heavy = { dur_ms = 600, layers = { layer("heavy_core") } },
			},
			ability = { { name = "freeze", dur_ms = 400, layers = { layer("freeze_ring", { role = "RING" }) } } },
			status = { start = { dur_ms = 300, layers = { layer("status_start") } } },
		},
	}
end

local function mutate(fn)
	local p = profile()
	fn(p)
	return Schema.validate("R05", p)
end

test("a full example profile validates", function()
	expect(Schema.validate("R05", profile()) == nil, tostring(Schema.validate("R05", profile())))
	expect(Dice.validate("R05", profile() :: any) == nil, "Dice.validate dispatches schema 2 and passes")
end)

test("header fields", function()
	expect(mutate(function(p)
		p.schema = 1
	end) ~= nil, "schema")
	expect(mutate(function(p)
		p.id = "XR02"
	end) ~= nil, "id mismatch")
	expect(mutate(function(p)
		p.name = ""
	end) ~= nil, "name")
	expect(mutate(function(p)
		p.palette.hot = "red"
	end) ~= nil, "palette hex")
	expect(mutate(function(p)
		p.beats = {}
	end) ~= nil, "no beats")
	expect(mutate(function(p)
		p.beats.bogus = p.beats.fire
	end) ~= nil, "unknown beat")
	expect(Schema.validate("X1", profile()) ~= nil, "bad id")
end)

test("beat variants", function()
	expect(mutate(function(p)
		p.beats.hit.normal = nil
	end) ~= nil, "hit.normal required")
	expect(mutate(function(p)
		p.beats.hit.mega = p.beats.hit.normal
	end) ~= nil, "unknown hit variant")
	expect(mutate(function(p)
		p.beats.status.mid = p.beats.status.start
	end) ~= nil, "unknown status variant")
	expect(mutate(function(p)
		p.beats.ability[1].name = "Bad Name"
	end) ~= nil, "ability name")
	expect(mutate(function(p)
		p.beats.ability = {}
	end) ~= nil, "empty ability")
	expect(mutate(function(p)
		p.beats.fire.dur_ms = 0
	end) ~= nil, "dur_ms")
	expect(mutate(function(p)
		p.beats.fire.layers = {}
	end) ~= nil, "no layers")
	expect(mutate(function(p)
		p.beats.fire.extra = 1
	end) ~= nil, "unknown beat field")
end)

test("layer fields", function()
	local function bad(over, why)
		expect(mutate(function(p)
			p.beats.fire.layers[1] = layer("fire_core", over)
		end) ~= nil, why)
	end
	bad({ id = "Bad" }, "id regex")
	bad({ role = "BLOB" }, "role vocabulary")
	bad({ kind = "text" }, "kind vocabulary")
	bad({ role = "SPARKS", kind = "mesh" }, "role/kind pairing")
	bad({ tier = "huge" }, "tier")
	bad({ start_ms = -1 }, "start_ms")
	bad({ dur_ms = 0 }, "dur_ms")
	bad({ start_ms = 200, dur_ms = 200 }, "runs past the beat")
	bad({ curves = { size = "nope", alpha = "decay" } }, "curve name")
	bad({ colors = {} }, "colors")
	bad({ colors = { "#12345" } }, "hex colour")
	bad({ size_studs = { 1, 1 } }, "size_studs arity")
	bad({ size_studs = { 1, 1, 99 } }, "size_studs range")
	bad({ count = 41 }, "burst cap")
	bad({ rate = 101 }, "rate cap")
	bad({ lifetime = 3 }, "lifetime cap")
	bad({ clip_track = "x" }, "clip_track without a beat clip")
	bad({ mesh = NONE }, "mesh layer needs a mesh")
	bad({ kind = "emitter", role = "GLOW", mesh = NONE, texture = NONE, count = 5 }, "emitter needs texture")
	bad({ kind = "emitter", role = "GLOW", mesh = NONE, texture = "glow", count = 0 }, "emitter needs count or rate")
	bad({ typo = 1 }, "unknown field")
	bad({ neon = "yes" }, "boolean flag")
	expect(mutate(function(p)
		p.beats.fire.layers[2] = layer("fire_core")
	end) ~= nil, "duplicate id inside a beat")
	expect(mutate(function(p)
		p.beats.merge = { dur_ms = 300, layers = { layer("fire_core") } }
	end) ~= nil, "layer ids are unique per die")
	expect(mutate(function(p)
		p.beats.fire.layers[1] = layer("fire_core", { hold = true, dur_ms = 400, start_ms = 100 })
	end) == nil, "a hold layer may outlast its beat")
end)

test("every role has a kind it may use, new kinds are in the vocabulary", function()
	for _, k in { "decal", "light", "badge", "text", "screen" } do
		expect(Schema.KINDS[k], "kind " .. k)
	end
	for _, r in
		{ "FLASH", "CORE", "GLOW", "TRAIL", "SPARKS", "SMOKE-DUST", "RING", "DECAL", "BADGE", "LIGHT", "SCREEN" }
	do
		expect(Schema.ROLES[r], "role " .. r)
	end
	local ok = Schema.validate("R05", {
		schema = 2,
		id = "R05",
		name = "X",
		palette = { hot = "#FFFFFF", mid = "#FFFFFF", cool = "#FFFFFF" },
		beats = {
			merge = {
				dur_ms = 400,
				layers = {
					layer("m_decal", { role = "DECAL", kind = "decal", mesh = "Fx_Ring" }),
					layer("m_light", { role = "LIGHT", kind = "light", mesh = NONE }),
					layer("m_badge", { role = "BADGE", kind = "badge", mesh = NONE }),
					layer("m_screen", { role = "SCREEN", kind = "screen", mesh = NONE }),
				},
			},
		},
	})
	expect(ok == nil, tostring(ok))
end)

test("resolveBeat maps Dice.Play phases to beats", function()
	local p = profile()
	local name, beat = Logic.resolveBeat(p, "impact", {})
	expectEq(name, "hit.normal", "normal hit")
	expect(beat == p.beats.hit.normal, "normal beat")
	name, beat = Logic.resolveBeat(p, "impact", { heavy = true })
	expectEq(name, "hit.heavy", "heavy hit")
	name, beat = Logic.resolveBeat(p, "impact", { boss = true })
	expectEq(name, "hit.boss", "boss falls back to normal when missing")
	expect(beat == p.beats.hit.normal, "boss fallback beat")
	expect(select(2, Logic.resolveBeat(p, "proc", { abilityIndex = 1 })) == p.beats.ability[1], "ability 1")
	expect(select(2, Logic.resolveBeat(p, "proc", { abilityIndex = 2 })) == nil, "no ability 2")
	expect(select(2, Logic.resolveBeat(p, "status", { statusStage = "start" })) == p.beats.status.start, "status start")
	expect(select(2, Logic.resolveBeat(p, "status", { statusStage = "loop" })) == nil, "no status loop")
	expect(select(2, Logic.resolveBeat(p, "launch", nil)) == p.beats.fire, "launch is fire")
	expect(select(2, Logic.resolveBeat(p, "merge", nil)) == nil, "no merge beat")
	expect(select(2, Logic.resolveBeat(p, "bogus", nil)) == nil, "unknown phase")
end)

test("Dice.Play keeps the old flight for a schema-2 profile (travel not adapted yet)", function()
	local saved = Dice.profiles.R05
	Dice.profiles.R05 = profile() :: any
	local handled = Dice.Play("R05", "travel", {})
	Dice.profiles.R05 = saved
	expect(handled == false, "travel falls through")
end)
