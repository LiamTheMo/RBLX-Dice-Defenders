--!strict
-- The one place effects change the match or lobby field of view. Each effect owns a key and sets its own offset in degrees;
-- the camera shows the resting value plus the sum. Effects that saved and restored the FOV themselves could save it while
-- another one was mid-zoom, so the camera crept in for good.
-- Anything that sets camera.FieldOfView directly (CameraController, cutscenes) sets a new resting value.

local FovOffset = {}

local offsets: { [string]: number } = {}
local base: number? = nil -- the resting value; nil while no offset is applied
local last = 0 -- what we wrote, as the camera reads it back

-- The resting value, without any running effect.
function FovOffset.Base(camera: Camera): number
	return if base and math.abs(camera.FieldOfView - last) <= 1e-3 then base else camera.FieldOfView
end

-- `delta` in degrees; nil ends this effect's offset.
function FovOffset.Set(camera: Camera, key: string, delta: number?)
	if delta == nil and offsets[key] == nil then
		return
	end
	local rest = FovOffset.Base(camera)
	offsets[key] = delta
	local total = 0
	for _, d in offsets do
		total += d
	end
	base = if next(offsets) then rest else nil
	camera.FieldOfView = math.clamp(rest + total, 5, 120)
	last = camera.FieldOfView
end

return FovOffset
