-- Procedural cast poses for this imported skeleton.
local clips = {}
local function pose(angle)
 local q = math.sin(angle / 2)
 local w = math.cos(angle / 2)
 return {0, 0, 0, 0, 0, 0, 1, 0, 0, 0, q, 0, 0, w, 0, 0, 0, 0, 0, 0, 1}
end
local function add(name, right, left, chest)
 local id = "DrumbeatFiend_" .. name
 clips[id] = { Name = id, Fps = 1, Frames = 3, Duration = 2, Loop = false, Hold = true, Events = { {t = 1, name = "impact"} }, Joints = { Upper_R = pose(right), Upper_L = pose(left), Chest = pose(chest) } }
end
add("MeridianCompass", 0.7, -0.7, 0.2)
add("PulseStep", 1.0, -0.4, -0.2)
add("SkyHammer", 1.5, 1.2, 0.25)
add("FaultlineKick", 0.4, -0.4, 0.45)
-- Five-key cast with anticipation, strike and recovery on the imported bones.
local function keyframes(axis, angles)
 local out = {}
 for _, angle in angles do
  local q = math.sin(angle / 2)
  local w = math.cos(angle / 2)
  table.insert(out, 0); table.insert(out, 0); table.insert(out, 0)
  table.insert(out, if axis == "x" then q else 0)
  table.insert(out, if axis == "y" then q else 0)
  table.insert(out, if axis == "z" then q else 0)
  table.insert(out, w)
 end
 return out
end
local featured = clips["DrumbeatFiend_SkyHammer"]
featured.Fps, featured.Frames = 2, 5
featured.Joints = {
	Upper_R = keyframes("x", { 0, -1.8, -0.5, 1.2, 0 }),
	Lower_R = keyframes("x", { 0, -1.1, -1.4, 0.7, 0 }),
	Upper_L = keyframes("x", { 0, -1.8, -0.5, 1.2, 0 }),
	Lower_L = keyframes("x", { 0, -1.1, -1.4, 0.7, 0 }),
	Chest = keyframes("x", { 0, -0.25, -0.35, 0.5, 0 }),
	Thigh_L = keyframes("x", { 0, 0.2, 0.3, -0.2, 0 }),
	Thigh_R = keyframes("x", { 0, 0.2, 0.3, -0.2, 0 }),
}
do
 local cast = clips["DrumbeatFiend_MeridianCompass"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("z", { 0, -0.3, -1.2, -0.8, 0 }),
	Upper_L = keyframes("z", { 0, 0.3, 1.2, 0.8, 0 }),
	Lower_R = keyframes("x", { 0, -1, -0.5, -0.2, 0 }),
	Lower_L = keyframes("x", { 0, -1, -0.5, -0.2, 0 }),
	Chest = keyframes("y", { 0, 0.2, -0.2, 0, 0 }),
 }
end
do
 local cast = clips["DrumbeatFiend_PulseStep"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("x", { 0, 0.5, -1.6, -0.8, 0 }),
	Upper_L = keyframes("x", { 0, -0.7, 0.8, 0.2, 0 }),
	Chest = keyframes("x", { 0, 0.25, 0.55, 0.2, 0 }),
	Thigh_L = keyframes("x", { 0, -0.45, 0.65, 0.2, 0 }),
	Thigh_R = keyframes("x", { 0, 0.45, -0.65, -0.2, 0 }),
 }
end
do
 local cast = clips["DrumbeatFiend_FaultlineKick"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("z", { 0, -0.4, -0.7, -0.3, 0 }),
	Upper_L = keyframes("z", { 0, 0.4, 1, 0.3, 0 }),
	Chest = keyframes("y", { 0, -0.25, 0.65, 0.2, 0 }),
	Thigh_R = keyframes("x", { 0, 0.4, -1.6, -0.8, 0 }),
	Shin_R = keyframes("x", { 0, -1.2, 0.5, 0.2, 0 }),
	Thigh_L = keyframes("x", { 0, 0.2, 0.3, 0.1, 0 }),
 }
end
return { Boss = "DrumbeatFiend", Clips = clips }
