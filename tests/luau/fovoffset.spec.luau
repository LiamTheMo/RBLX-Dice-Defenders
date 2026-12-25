-- FovOffset: overlapping zooms always hand back the same field of view.

local FovOffset = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.FovOffset)

local function near(a: number, b: number, msg: string)
	expect(math.abs(a - b) < 1e-3, `{msg}: {a} is not {b}`)
end

test("a dash that starts and ends inside a boss punch leaves no zoom behind", function()
	local cam: any = { FieldOfView = 44 }
	for _ = 1, 50 do
		FovOffset.Set(cam, "Punch", -3)
		FovOffset.Set(cam, "Step", 4)
		near(cam.FieldOfView, 45, "both add up")
		near(FovOffset.Base(cam), 44, "the resting value is known meanwhile")
		FovOffset.Set(cam, "Punch", nil)
		FovOffset.Set(cam, "Step", 1)
		FovOffset.Set(cam, "Step", nil)
		near(cam.FieldOfView, 44, "back at rest")
	end
end)

test("a new camera view during a zoom becomes the resting value", function()
	local cam: any = { FieldOfView = 44 }
	FovOffset.Set(cam, "Punch", -3)
	cam.FieldOfView = 60 -- CameraController applied another view
	FovOffset.Set(cam, "Punch", -1)
	near(cam.FieldOfView, 59, "on top of the new view")
	FovOffset.Set(cam, "Punch", nil)
	near(cam.FieldOfView, 60, "the new view stays")
	FovOffset.Set(cam, "Punch", nil)
	near(cam.FieldOfView, 60, "ending twice is harmless")
end)
