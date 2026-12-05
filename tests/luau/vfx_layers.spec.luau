-- Dice VFX layer kinds and flight (pure parts): clip generator output (fixture), decal / light / badge / screen curve
-- sampling and refusals, Low filtering by role order (W-039), per-effect cap + scene cap refusal, clip tracks, flight beat.
-- Not covered (needs Studio): LayerFx pooled Instances, FxAnimPlayer on real parts, the screen tint on a camera.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxLogic = require(Effects.Dice.LayerFxLogic)
local A = require(Effects.Dice.FxAnimLogic)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local Quality = require(Effects.Dice.Quality)
local Fixture = require(game:GetService("ServerStorage").TestSupport.vfx_clip_data.R99)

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
	}
	for k, v in over or {} do
		l[k] = v
	end
	return l
end

local function profile(id, layers, extra)
	local beat = { dur_ms = 500, layers = layers }
	for k, v in extra or {} do
		beat[k] = v
	end
	return {
		schema = 2,
		id = id,
		name = "T",
		palette = { hot = "#FFFFFF", mid = "#FFFFFF", cool = "#FFFFFF" },
		beats = { hit = { normal = beat } },
	}
end

local function noMesh(l)
	l.mesh = nil
	return l
end

local decal = noMesh(
	layer("mark", { role = "DECAL", kind = "decal", texture = "glow", size_studs = { 4, 1, 3 }, anchor = "ground" })
)
local light = noMesh(
	layer(
		"lamp",
		{ role = "LIGHT", kind = "light", size_studs = { 12, 3, 1 }, curves = { size = "linear", alpha = "pulse" } }
	)
)
local badge = noMesh(layer("tag", { role = "BADGE", kind = "badge", text = "+75", anchor = "enemy" }))
local screen = noMesh(layer("tint", {
	role = "SCREEN",
	kind = "screen",
	size_studs = { 0.2, 2, 1 },
	curves = { size = "pulse", alpha = "pulse" },
}))

test("clip generator fixture: dense module validates, flat arrays, events", function()
	local clip = Fixture["R99_hit"]
	expect(A.validate(clip) == nil, "fixture clip is a valid dense clip")
	expectEq(clip.Frames, 3, "frames")
	expectEq(#clip.Tracks.spike.Pos, 9, "pos 3 per frame")
	expectEq(#clip.Tracks.spike.Rot, 12, "rot 4 per frame")
	expectEq(#clip.Tracks.flash.Alpha, 3, "held track keeps only alpha")
	expectEq(clip.Events.impact, 1, "event frame")
	expectNear(A.sample(clip, "spike", 1 / 30).py, 1.5, 1e-9, "frame 1 pos")
	expectNear(A.sample(clip, "flash", 0.5 / 30).alpha, 0.75, 1e-9, "alpha lerp")
end)

test("badge pop and fade, light and screen curves sample the named curves", function()
	local o0, s0 = FxLogic.visual(badge, 0)
	local o1, s1 = FxLogic.visual(badge, 1)
	expectNear(o0, 1, 1e-9, "decay fade starts opaque")
	expectNear(o1, 0, 1e-9, "and ends clear")
	expectNear(s0, 0, 1e-9, "pop starts at zero scale")
	expectNear(s1, 1, 1e-9, "backOut settles at full scale")
	expectNear(FxLogic.lightBrightness(light, 0.5), 3, 1e-6, "pulse peaks at size_studs[2]")
	expectNear(FxLogic.lightBrightness(light, 0), 0, 1e-6, "pulse starts dark")
	expectNear(FxLogic.screenTint(screen, 0.5), 0.2, 1e-6, "tint peak = size_studs[1]")
	expectNear(FxLogic.screenNudge(screen, 0.5), 2, 1e-6, "nudge peak = size_studs[2] degrees")
end)

test("clipSpeed puts the clip impact event on the server hit time", function()
	expectNear(FxLogic.clipSpeed(Fixture["R99_hit"], 0.5), (1 / 30) / 0.5, 1e-9, "impact at frame 1")
	expectEq(FxLogic.clipSpeed({ Fps = 30 }, 0.5), 1, "no impact event: real time")
end)

test("screen: refused for Common and Rare, capped tint and nudge; badge text and anchor checked", function()
	expect(Logic.validate("E01", profile("E01", { layer("a"), screen })) == nil, "Epic screen ok")
	expect(Logic.validate("R01", profile("R01", { layer("a"), screen })) ~= nil, "Rare refused")
	expect(Logic.validate("C01", profile("C01", { screen })) ~= nil, "Common refused")
	local hot = table.clone(screen)
	hot.size_studs = { 0.3, 2, 1 }
	expect(Logic.validate("E01", profile("E01", { hot })) ~= nil, "tint over 0.25 refused")
	hot.size_studs = { 0.2, 4, 1 }
	expect(Logic.validate("E01", profile("E01", { hot })) ~= nil, "nudge over 3 degrees refused")
	local long = table.clone(badge)
	long.text = "this is far too long"
	expect(Logic.validate("R01", profile("R01", { long })) ~= nil, "long badge text refused")
	local odd = table.clone(decal)
	odd.anchor = "sky"
	expect(Logic.validate("R01", profile("R01", { odd })) ~= nil, "unknown anchor refused")
end)

test("screen layers are dropped on Low and Reduced", function()
	local layers = { layer("a"), screen }
	expectEq(#Quality.select(layers, "Full"), 2, "Full keeps it")
	expectEq(#Quality.select(layers, "Low"), 1, "Low drops it")
	expectEq(#Quality.select(layers, "Reduced"), 1, "Reduced drops it")
	expectEq(#Quality.select(layers, "Full", true), 1, "reduced flag drops it")
end)

test("Low keeps FLASH + the strongest roles: CORE and TRAIL before GLOW, LIGHT, SMOKE-DUST", function()
	local layers = {
		layer("glow", { role = "GLOW" }),
		noMesh(layer("smoke", { role = "SMOKE-DUST", kind = "emitter", texture = "smoke", count = 3 })),
		layer("flash", { role = "FLASH" }),
		noMesh(layer("trail", { role = "TRAIL", kind = "trail" })),
		layer("core", { role = "CORE" }),
		light,
	}
	local ids = {}
	for _, l in Quality.select(layers, "Low") do
		table.insert(ids, l.id)
	end
	expectEq(table.concat(ids, ","), "flash,trail,core", "declaration order: flash + trail + core")
end)

test("toPhase builds decal / light / badge / screen layers that Layers and Loop accept", function()
	local beat = { dur_ms = 500, layers = { decal, light, badge, screen } }
	local phase, skipped = Logic.toPhase(beat, "Full", false)
	expectEq(skipped, 0, "nothing skipped")
	expectEq(#phase.timeline, 4, "four entries")
	for id, l in phase.layers do
		expect(Layers.validate(l) == nil, id .. " passes Layers.validate: " .. tostring(Layers.validate(l)))
	end
	expect(Loop.validate(phase :: any) == nil, "Loop.validate: " .. tostring(Loop.validate(phase :: any)))
	expectEq(phase.layers.tag.text, "+75", "badge text carried")
	expectEq(phase.layers.tag.anchor, "enemy", "anchor carried")
	expectEq(phase.layers.mark.aspect, 0.75, "decal aspect = z / x")
	local lowPhase = Logic.toPhase(beat, "Low", false)
	expectEq(#lowPhase.timeline, 2, "Low keeps the 2 strongest roles: badge and decal; light and screen go")
end)

test("kind caps: more than 3 decals or 1 badge refused", function()
	local d = {}
	for i = 1, 4 do
		local c = table.clone(decal)
		c.id = "mark" .. i
		table.insert(d, c)
	end
	expect(Logic.validate("L01", profile("L01", d)) ~= nil, "4 decals refused")
	local b2 = table.clone(badge)
	b2.id = "tag2"
	expect(Logic.validate("L01", profile("L01", { badge, b2 })) ~= nil, "2 badges refused")
end)

test("clip layers: clipTracks collects them, toPhase leaves them to FxAnimPlayer", function()
	local spike = layer("hit_spike", { clip_track = "spike", mesh = "Fx_Star4", anchor = "enemy" })
	local flash = layer("hit_flash", { role = "FLASH", mesh = "Fx_Star4", clip_track = "flash" })
	local beat = { dur_ms = 500, clip = "R99_hit", layers = { spike, flash, layer("ring", { role = "RING" }) } }
	local tracks = Logic.clipTracks(beat, "Full", false)
	expectEq(tracks.spike.mesh, "Fx_Star4", "mesh key")
	expectEq(tracks.spike.anchor, "enemy", "anchor")
	expectEq(tracks.flash.anchor, "die", "default anchor")
	local phase, skipped = Logic.toPhase(beat, "Full", false)
	expectEq(#phase.timeline, 1, "only the free ring is a Loop layer")
	expectEq(skipped, 0, "clip layers are not skipped layers")
	expect(Logic.validate("R01", profile("R01", { spike, flash }, { clip = "R99_hit" })) == nil, "profile validates")
end)

test("flight beat -> travel: core, trail and shed emitters, accepted by Layers.validateTravel", function()
	local beat = {
		dur_ms = 500,
		layers = {
			layer("core"),
			noMesh(layer("trail", { role = "TRAIL", kind = "trail", size_studs = { 0.4, 1, 1 }, lifetime = 0.25 })),
			noMesh(
				layer(
					"shed",
					{ role = "SPARKS", kind = "emitter", tier = "full", texture = "sparkles", count = 0, rate = 12 }
				)
			),
		},
	}
	local travel = Logic.toTravel(beat, "Full", false)
	local err = if travel then Layers.validateTravel(travel) else "no travel"
	expect(travel ~= nil and err == nil, "valid travel: " .. tostring(err))
	expectEq(travel.trail.lifetime, 0.25, "trail lifetime")
	expectEq(#travel.emitters, 1, "one shed emitter")
	local low = Logic.toTravel(beat, "Low", false)
	expect(low.emitters == nil, "Low drops the full-tier shed")
	expect(Logic.toTravel({ dur_ms = 500, layers = { screen } }, "Full", false) == nil, "nothing flyable: nil")
end)

test("scene budget: live particles per die <= tier cap x 1.5, claims free at their end", function()
	local b = Logic.newBudget()
	expect(b.claim("d1", "C", "Full", 30, 0, 1), "first claim (cap 45)")
	expect(not b.claim("d1", "C", "Full", 20, 0.5, 1.5), "50 live > 45 refused")
	expect(b.claim("d2", "C", "Full", 30, 0.5, 1.5), "another die has its own budget")
	expect(b.claim("d1", "C", "Full", 20, 1.1, 2), "after the first claim ended it fits")
	expect(not b.claim("d3", "C", "Low", 23, 0, 1), "Low cap 22 (15 x 1.5)")
	expect(b.claim("d3", "C", "Low", 22, 0, 1), "exactly the cap passes")
end)

test("dropEmitters keeps the non-particle layers", function()
	local sparks =
		noMesh(layer("sp", { role = "SPARKS", kind = "emitter", tier = "low", texture = "sparkles", count = 5 }))
	local phase = Logic.toPhase({ dur_ms = 500, layers = { layer("core"), sparks } }, "Full", false)
	expectEq(#phase.timeline, 2, "both before")
	expectEq(#Logic.dropEmitters(phase).timeline, 1, "emitter dropped")
end)

test("the documented schema-2 example (every layer kind) validates and plays out on every tier", function()
	local fullScreen = table.clone(screen) -- screens are never kept on Low, so tier "full" keeps the Low budget honest
	fullScreen.tier = "full"
	local P = profile(
		"E01",
		{
			layer("hit_core", { role = "FLASH", mesh = "Fx_Star4", clip_track = "flash", anchor = "enemy" }),
			decal,
			badge,
			fullScreen,
		},
		{ clip = "E01_hit" }
	)
	P.beats.fire = { dur_ms = 300, layers = { layer("fire_core"), light } }
	P.beats.flight = {
		dur_ms = 400,
		layers = {
			layer("fly_core"),
			noMesh(layer("fly_trail", { role = "TRAIL", kind = "trail", size_studs = { 0.4, 1, 1 }, lifetime = 0.25 })),
			noMesh(
				layer(
					"fly_shed",
					{
						role = "SPARKS",
						kind = "emitter",
						tier = "full",
						texture = "sparkles",
						count = 0,
						rate = 12,
						lifetime = 0.4,
					}
				)
			),
		},
	}
	P.beats.ability = {
		{
			name = "chain",
			dur_ms = 400,
			layers = {
				noMesh(layer("arc", { role = "TRAIL", kind = "beam", size_studs = { 0.3, 1, 1 } })),
				noMesh(
					layer(
						"arc_sparks",
						{
							role = "SPARKS",
							kind = "emitter",
							tier = "full",
							texture = "sparkles",
							count = 8,
							lifetime = 0.5,
						}
					)
				),
			},
		},
	}
	local err = Logic.validate("E01", P)
	expect(err == nil, tostring(err))
	for _, q in Quality.TIERS do
		for _, entry in Logic.beatList(P) do
			if entry.name ~= "flight" then
				local phase = Logic.toPhase(entry.beat, q)
				expect(#phase.timeline == 0 or Loop.validate(phase :: any) == nil, entry.name .. " on " .. q)
			end
		end
	end
end)
