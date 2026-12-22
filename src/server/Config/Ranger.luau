-- Ranger mode (docs/EVO_MATERIALS.md): a harder replay of every Story map with 3 levels. A Ranger run is Solo, wave 30, at about twice the
-- enemy HP of the regular stages, pays Story-style Gold / Gems / XP (x RewardMul) and rolls the die RELICS (Config/EvoMats.Relic) that
-- name this world and level, one independent roll each per clear. Level 1 opens once every Story stage of the map is cleared (and, past
-- World 1, the previous map's last Ranger level; event World 4 excepted), level n after level n - 1. Clear flags live in profile.StagesCleared as "W<world>R<level>". Every number is *tune*.
local Ranger = {}

Ranger.Levels = 3
Ranger.Stage = 6 -- the Story stage whose pay formula, clear wave and boss cadence a Ranger run borrows (wave 30 in every world)
Ranger.HpMul = table.freeze({ 4, 5, 6 }) -- enemy HP over the Story's stage-1 enemies (the hardest regular stage is 5, 2.5 in World 1)
Ranger.RewardMul = table.freeze({ 1.5, 2, 2.5 }) -- on the Stage 6 pay of the run
Ranger.FirstTraitCrystals = table.freeze({ 3, 4, 5 }) -- the first clear of a level also pays these

function Ranger.Flag(world: number, level: number): string
	return `W{world}R{level}`
end

return table.freeze(Ranger)
