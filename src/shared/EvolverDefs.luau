-- The Evolver NPC (lobby): names and placement, shared by the server (Services/TraitNpcService builds / finds it) and the client
-- (TraitNpc draws the hologram and ring, Lobby opens the Evolve menu). Place a Model named Name in the place to replace the
-- placeholder rig: it keeps the prompt, ring and hologram. Spot = XZ of the plaza spot read from the game place 2026-12-15
-- (Ground06, y 8.16): 24 studs south of the Trait NPC (-56.5, -34), clear of the Crafting stand (z -44..-24), the Rolling Station
-- ring (centre 0,-0.7; radius 25), the Merchant (72,-35) and the Rewards / Leaderboard NPCs (z 46 / 54).
local EvolverDefs = {
	Name = "EvolverNpc",
	Prompt = "EvolvePrompt", -- the ProximityPrompt's name on the HumanoidRootPart
	Spot = Vector3.new(-56.5, 0, -10),
	Title = "EVOLVE",
	Subtitle = "Evolve your best dice",
}
return table.freeze(EvolverDefs)
