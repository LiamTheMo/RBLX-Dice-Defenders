-- Schema-2 emitter fields: every key a layer may carry is validated and reaches the emitter layer (pure logic).
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)

local function passProfile(extra)
	local layer = {
		id = "chip",
		role = "SPARKS",
		kind = "emitter",
		tier = "low",
		texture = "FxTex_SoftGlow",
		start_ms = 0,
		dur_ms = 300,
		curves = { size = "linear", alpha = "linear" },
		colors = { "#FFFFFF" },
		size_studs = { 1, 1, 1 },
		count = 4,
	}
	for k, v in extra do
		layer[k] = v
	end
	return {
		schema = 2,
		id = "C01",
		name = "t",
		palette = { hot = "#FFFFFF", mid = "#888888", cool = "#000000" },
		beats = { idle = { dur_ms = 400, layers = { layer } } },
	}
end

test("passthrough: valid fields validate and reach the emitter layer", function()
	local p = passProfile({ squash = 0.45, rot = { 0, 90 }, rot_speed = { 90, 220 }, orient = "VelocityParallel" })
	expectEq(Logic.validate("C01", p), nil)
	local phase = Logic.toPhase(p.beats.idle, "Full", false, {})
	local l = phase.layers.chip
	expectEq(l.squash, 0.45)
	expectEq(l.rotation[2], 90)
	expectEq(l.rotSpeed[1], 90)
	expectEq(l.orientation, "VelocityParallel")
end)

test("passthrough: omitted fields stay nil", function()
	local phase = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {})
	local l = phase.layers.chip
	expectEq(l.squash, nil)
	expectEq(l.rotation, nil)
	expectEq(l.rotSpeed, nil)
	expectEq(l.orientation, nil)
end)

test("passthrough: invalid values are rejected", function()
	local cases = {
		{ squash = "x" },
		{ squash = 3 },
		{ rot = 5 },
		{ rot = { 90, 0 } },
		{ rot = { 0 } },
		{ rot_speed = { 0, 9999 } },
		{ rot_speed = { "a", 1 } },
		{ orient = "Sideways" },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

test("passthrough2: locked_to_part, size_start, light_emission, shape levers, speed_range", function()
	local p = passProfile({
		locked_to_part = true,
		size_start = 0.5,
		light_emission = 0.4,
		shape = "Disc",
		shape_style = "Surface",
		shape_in_out = "Inward",
		shape_partial = 0.5,
		yaw = 90,
		arc_start = 120,
		speed_range = { 2, 6 },
	})
	expectEq(Logic.validate("C01", p), nil)
	local l = Logic.toPhase(p.beats.idle, "Full", false, {}).layers.chip
	expectEq(l.lockedToPart, true)
	expectEq(l.lightEmission, 0.4)
	expectEq(l.size[1][2], 0.5)
	expectEq(l.shape, "Disc")
	expectEq(l.shapeStyle, "Surface")
	expectEq(l.shapeInOut, "Inward")
	expectEq(l.shapePartial, 0.5)
	expectEq(l.yaw, 90)
	expectEq(l.arcStart, 120)
	expectEq(l.speed[2], 6)
end)

test("passthrough2: flipbook passes through and is validated", function()
	local fb = { layout = "Grid2x2", mode = "Loop", fps = 16 }
	expectEq(Logic.validate("C01", passProfile({ flipbook = fb })), nil)
	expectEq(Logic.toPhase(passProfile({ flipbook = fb }).beats.idle, "Full", false, {}).layers.chip.flipbook, fb)
	expectEq(Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip.flipbook, nil)
	for _, bad in { { layout = "Grid3x3", mode = "Loop", fps = 12 }, { layout = "Grid2x2", mode = "Loop" }, "x" } do
		expect(Logic.validate("C01", passProfile({ flipbook = bad })) ~= nil, "accepted bad flipbook")
	end
end)

test("passthrough2: omitted keep defaults, invalid rejected", function()
	local l = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip
	expectEq(l.lockedToPart, nil)
	expectEq(l.shape, nil)
	expectEq(l.size[1][2], 0)
	expectEq(l.lightEmission, 1)
	local cases = {
		{ locked_to_part = "yes" },
		{ size_start = -1 },
		{ size_start = 41 },
		{ light_emission = 2 },
		{ shape = "Cone" },
		{ shape_style = "x" },
		{ shape_in_out = 1 },
		{ shape_partial = 2 },
		{ yaw = 400 },
		{ arc_start = "a" },
		{ speed_range = { 5, 1 } },
		{ speed_range = { 1 } },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

test("passthrough3: direction, motion, keypoint and carrier keys reach the emitter layer", function()
	local p = passProfile({
		emit_dir = "Front",
		accel = { 0, 5, 0 },
		drag = 2,
		z_offset = 0.5,
		velocity_inherit = 0.5,
		orient = "FacingCameraWorldUp",
		size_keys = { { 0, 0 }, { 0.5, 2 }, { 1, 0 } },
		alpha_keys = { { 0, 1 }, { 1, 0 } },
		squash_keys = { { 0, 0 }, { 1, -0.5 } },
		color_keys = { { 0, "#FF0000" }, { 1, "#0000FF" } },
		att_angles = { 0, 0, -14 },
		att_offset = { 0, 0.3, 0 },
		aim = true,
		upright = true,
	})
	expectEq(Logic.validate("C01", p), nil)
	local l = Logic.toPhase(p.beats.idle, "Full", false, {}).layers.chip
	expectEq(l.emissionDirection, "Front")
	expectEq(l.drag, 2)
	expectEq(l.zOffset, 0.5)
	expectEq(l.velocityInheritance, 0.5)
	expectEq(l.orientation, "FacingCameraWorldUp")
	expectEq(l.size[2][2], 2)
	expectEq(#l.transparency, 2)
	expectEq(l.squash[2][2], -0.5)
	expectEq(#l.color, 2)
	expectEq(l.attAngles[3], -14)
	expectEq(l.attOffset[2], 0.3)
	expectEq(l.aim, true)
	expectEq(l.upright, true)
end)

test("passthrough3: omitted stay nil, invalid rejected", function()
	local l = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip
	for _, f in
		{ "emissionDirection", "accel", "drag", "velocityInheritance", "attAngles", "attOffset", "aim", "upright" }
	do
		expectEq(l[f], nil)
	end
	local cases = {
		{ emit_dir = "Up" },
		{ accel = { 0, 99, 0 } },
		{ accel = { 0, 0 } },
		{ drag = 21 },
		{ z_offset = 6 },
		{ velocity_inherit = 2 },
		{ size_keys = { { 0, 0 } } },
		{ size_keys = { { 0, 0 }, { 0.5, 41 }, { 1, 0 } } },
		{ size_keys = { { 0, 0 }, { 0.6, 1 }, { 0.5, 1 }, { 1, 0 } } },
		{ size_keys = { { 0.1, 0 }, { 1, 1 } } },
		{ alpha_keys = { { 0, 2 }, { 1, 0 } } },
		{ squash_keys = { { 0, -3 }, { 1, 0 } } },
		{ color_keys = { { 0, "red" }, { 1, "#000000" } } },
		{ att_angles = { 0, 0, 200 } },
		{ att_offset = { 0, 7, 0 } },
		{ aim = "yes" },
		{ upright = 1 },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

-- S03 Monarch Jino and S04 Agrys (overhaul profiles): tests/luau/dicevfx_w1_secrets.spec.luau

-- M04 idle (orbs on a figure-8 clip, Low / reduced rules): tests/luau/dicevfx_lms_mythic.spec.luau
local Quality = require(Effects.Dice.Quality)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)

test("pointOf: lookAt accepts parts and bare Vector3 points (crit sweep passed Vector3)", function()
	local v = Vector3.new(1, 2, 3)
	expect(Logic.pointOf(v) == v, "Vector3 passes through")
	expect(Logic.pointOf({ Position = v }) == v, "part reads Position")
end)
