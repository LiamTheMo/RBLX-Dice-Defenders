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
return { Boss = "MountainSerpent", Clips = clips }
