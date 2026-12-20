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
return { Boss = "DrumbeatFiend", Clips = clips }
