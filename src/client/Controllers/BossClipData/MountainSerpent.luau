-- Procedural cast poses for this imported skeleton.
local clips = {}
local function pose(angle)
 local q = math.sin(angle / 2)
 local w = math.cos(angle / 2)
 return {0, 0, 0, 0, 0, 0, 1, 0, 0, 0, q, 0, 0, w, 0, 0, 0, 0, 0, 0, 1}
end
local function add(name, right, left, chest)
 local id = "MountainSerpent_" .. name
 clips[id] = { Name = id, Fps = 1, Frames = 3, Duration = 2, Loop = false, Hold = true, Events = { {t = 1, name = "impact"} }, Joints = { Upper_R = pose(right), Upper_L = pose(left), Chest = pose(chest) } }
end
add("FrostFans", 0.9, -0.9, 0.1)
add("FrozenLotus", 1.2, -1.2, 0.2)
add("RimeNeedles", 0.8, -0.3, 0)
add("WinterMirror", 0.5, -0.5, -0.15)
add("PaleGarden", 1.3, -1.3, 0.3)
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
local featured = clips["MountainSerpent_FrostFans"]
featured.Fps, featured.Frames = 2, 5
featured.Joints = {
	Upper_R = keyframes("z", { 0, 0.65, -1.35, -0.8, 0 }),
	Lower_R = keyframes("x", { 0, -0.8, -0.45, 0.25, 0 }),
	Hand_R = keyframes("y", { 0, -0.4, 0.6, 0.1, 0 }),
	Upper_L = keyframes("z", { 0, -0.65, 1.35, 0.8, 0 }),
	Lower_L = keyframes("x", { 0, -0.8, -0.45, 0.25, 0 }),
	Hand_L = keyframes("y", { 0, 0.4, -0.6, -0.1, 0 }),
	Chest = keyframes("y", { 0, 0.2, -0.2, 0, 0 }),
}
do
 local cast = clips["MountainSerpent_FrozenLotus"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("z", { 0, 0.5, -1.5, -1, 0 }),
	Upper_L = keyframes("z", { 0, -0.5, 1.5, 1, 0 }),
	Lower_R = keyframes("x", { 0, -1, -0.2, 0.2, 0 }),
	Lower_L = keyframes("x", { 0, -1, -0.2, 0.2, 0 }),
	Chest = keyframes("x", { 0, 0.2, -0.25, -0.1, 0 }),
 }
end
do
 local cast = clips["MountainSerpent_RimeNeedles"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("x", { 0, -1, -1.5, 0.5, 0 }),
	Lower_R = keyframes("x", { 0, -1, 0.5, 0.2, 0 }),
	Upper_L = keyframes("z", { 0, 0.4, 0.8, 0.3, 0 }),
	Hand_R = keyframes("y", { 0, -0.5, 0.5, 0.1, 0 }),
	Chest = keyframes("y", { 0, -0.3, 0.4, 0.1, 0 }),
 }
end
do
 local cast = clips["MountainSerpent_WinterMirror"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("z", { 0, -0.5, 0.5, 0.3, 0 }),
	Upper_L = keyframes("z", { 0, 0.5, -0.5, -0.3, 0 }),
	Lower_R = keyframes("x", { 0, -1, -1.4, -0.8, 0 }),
	Lower_L = keyframes("x", { 0, -1, -1.4, -0.8, 0 }),
	Chest = keyframes("x", { 0, 0.1, 0.2, 0.1, 0 }),
 }
end
do
 local cast = clips["MountainSerpent_PaleGarden"]
 cast.Fps, cast.Frames = 2, 5
 cast.Joints = {
	Upper_R = keyframes("z", { 0, 0.4, -1.5, -1.2, 0 }),
	Upper_L = keyframes("z", { 0, -0.4, 1.5, 1.2, 0 }),
	Lower_R = keyframes("x", { 0, -0.7, -0.3, 0.1, 0 }),
	Lower_L = keyframes("x", { 0, -0.7, -0.3, 0.1, 0 }),
	Chest = keyframes("y", { 0, -0.25, 0.4, 0, 0 }),
	Pelvis = keyframes("y", { 0, -0.1, 0.2, 0, 0 }),
 }
end
return { Boss = "MountainSerpent", Clips = clips }
