-- The Evolution shrine's walk-up spot (lobby): names shared by the server (Services/TraitNpcService puts the prompt on the shrine)
-- and the client (TraitNpc draws the hologram and ring, Lobby opens the Evolve menu).
local EvolverDefs = {
	Name = "EvolverNpc",
	Prompt = "EvolvePrompt", -- the ProximityPrompt's name on the HumanoidRootPart
	Title = "EVOLVE",
	Subtitle = "Evolve your best dice",
}
return table.freeze(EvolverDefs)
