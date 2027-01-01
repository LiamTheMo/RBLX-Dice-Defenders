--!strict
-- Shared hit-beat builder of the World 1 Epic / Legendary profiles E01-E03, L01 (pure data, no Instances). The layer
-- boilerplate itself is W1CommonsBuild; this only fills the impact trio (flash, chips, one more role) so each profile
-- states its colours and sprites once.
local B = require(script.Parent.W1CommonsBuild)
local em = B.em

local W1EpicsBuild = {}

export type HitCfg = {
	flash: string?, -- sprite of the 0.2 s flash (nil: no flash layer)
	chip: string, -- sprite of the chips
	chipNeon: boolean?, -- chips glow (fire / light chips; kit Sparkle / Hit specs are LightEmission 0.9-1)
	hot: { string },
	ramp: { string },
	third: ((sfx: string, k: number) -> { [string]: any })?, -- the third role (default: one RingThin ring, 3 studs)
}

-- Impact 0.4 s: flash + chips + third role. k grows with the enemy, chips is the chip count.
function W1EpicsBuild.hit(p: string, sfx: string, k: number, chips: number, c: HitCfg): { [string]: any }
	local layers: { { [string]: any } } = {}
	if c.flash then
		table.insert(
			layers,
			em(p .. "_hit_flash" .. sfx, "FLASH", c.flash, "low", 0, 200, 2.4 * k, c.hot, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.2 * k,
				neon = true,
			})
		)
	end
	table.insert(
		layers,
		em(p .. "_hit_chips" .. sfx, "SPARKS", c.chip, "full", 0, 350, 0.35, c.ramp, "snap", "linearOut", {
			count = chips,
			lifetime = 0.3,
			speed = 16, -- kit burst sparks (Pull Hit, Slash Example specs) pop fast and stop on drag 12-13: 2x speed, drag 5, same reach
			drag = 5,
			spread = 180,
			squash = 0.4,
			rot = { 0, 90 },
			rot_speed = { 90, 260 },
			neon = c.chipNeon == true,
		})
	)
	table.insert(
		layers,
		if c.third
			then c.third(sfx, k)
			else em(
				p .. "_hit_ring" .. sfx,
				"RING",
				"RingThin",
				"low",
				0,
				350,
				3 * k,
				c.ramp,
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.35,
					size_start = 0.8 * k,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}
			)
	)
	return { dur_ms = 400, layers = layers }
end

return W1EpicsBuild
