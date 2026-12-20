-- Procedural cast poses for this imported skeleton.
local clips = {}
local function pose(angle)
 local q = math.sin(angle / 2)
 local w = math.cos(angle / 2)
 return {0, 0, 0, 0, 0, 0, 1, 0, 0, 0, q, 0, 0, w, 0, 0, 0, 0, 0, 0, 1}
end
local function add(name, right, left, chest)
 local id = "CrescentLord_" .. name
 clips[id] = { Name = id, Fps = 1, Frames = 3, Duration = 2, Loop = false, Hold = true, Events = { {t = 1, name = "impact"} }, Joints = { Upper_R = pose(right), Upper_L = pose(left), Chest = pose(chest) } }
end
add("TwinReap", 1.1, -1.1, 0.2)
add("VenomBloom", 0.7, -0.7, 0.1)
add("ReapingGuard", -0.8, 0.8, 0)
add("CrimsonGyre", 1.4, -1.4, 0.5)
return { Boss = "CrescentLord", Clips = clips }
