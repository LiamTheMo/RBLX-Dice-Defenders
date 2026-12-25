--!strict
-- Per enemy variant look of EnemyFx (ambient motes, ground shadow). Keyed by Worlds variant id: another world adds its own rows here
-- and needs no code. Colours are Color3; Rate = motes per second, Life = seconds, Rise = studs/s upwards, Size = studs at model scale 1
-- (the model's ScaleTo scales it), Shadow = { Diameter studs at scale 1, Transparency }. A variant without a row gets no extras.
-- Glow on eyes/cracks is painted in each model's texture (no separate mesh): nothing to switch on here.

export type Fx = {
	Motes: {
		Color: Color3,
		Color2: Color3?,
		Rate: number,
		Life: number,
		Rise: number,
		Size: number,
		Spread: number?, -- studs/s sideways speed
	}?,
	Shadow: { Diameter: number, Transparency: number, Color: Color3? }?,
}

local VIOLET = Color3.fromRGB(150, 90, 255)
local CYAN = Color3.fromRGB(70, 220, 255)
local EMBER = Color3.fromRGB(255, 150, 60)

return table.freeze({
	W1N1 = { -- Rift Ant: low violet motes
		Motes = { Color = VIOLET, Color2 = CYAN, Rate = 3, Life = 1.1, Rise = 2, Size = 0.35 },
		Shadow = { Diameter = 3.4, Transparency = 0.7 },
	},
	W1N2 = { -- Orc: drifting cyan wisps; hovers, so a lighter shadow
		Motes = { Color = CYAN, Color2 = VIOLET, Rate = 5, Life = 1.6, Rise = 1.2, Size = 0.5, Spread = 0.8 },
		Shadow = { Diameter = 3.1, Transparency = 0.85 },
	},
	W1N3 = { -- Rift Knight: rising embers
		Motes = { Color = EMBER, Color2 = VIOLET, Rate = 4, Life = 1.2, Rise = 3, Size = 0.3 },
		Shadow = { Diameter = 3.4, Transparency = 0.7 },
	},
	W1F1 = { -- Scout Ant: cyan motes shed along the run
		Motes = { Color = CYAN, Rate = 4, Life = 0.8, Rise = 0.5, Size = 0.3, Spread = 1 },
		Shadow = { Diameter = 3.7, Transparency = 0.7 },
	},
	W1F2 = { -- Goblin: small shard sparks
		Motes = {
			Color = Color3.fromRGB(200, 170, 255),
			Color2 = CYAN,
			Rate = 6,
			Life = 0.7,
			Rise = -0.5,
			Size = 0.25,
			Spread = 2,
		},
		Shadow = { Diameter = 3.1, Transparency = 0.85 },
	},
	W1E1 = { -- Queen Ant: heavy embers
		Motes = { Color = EMBER, Color2 = VIOLET, Rate = 5, Life = 1.3, Rise = 2.5, Size = 0.45 },
		Shadow = { Diameter = 5.0, Transparency = 0.65 },
	},
	W1E2 = { -- High Orc: cyan motes from the cracks
		Motes = { Color = CYAN, Color2 = VIOLET, Rate = 5, Life = 1.2, Rise = 1.8, Size = 0.4 },
		Shadow = { Diameter = 4.3, Transparency = 0.65 },
	},
	W1F3 = {
		Motes = { Color = VIOLET, Color2 = CYAN, Rate = 4, Life = 1, Rise = 2, Size = 0.3 },
		Shadow = { Diameter = 3.1, Transparency = 0.75 },
	},
	W1E3 = {
		Motes = { Color = EMBER, Rate = 4, Life = 1.2, Rise = 2, Size = 0.4 },
		Shadow = { Diameter = 4.3, Transparency = 0.65 },
	},
	W4B1 = { -- Abyssal Tide: spray
		Motes = {
			Color = Color3.fromHex("#7FE3F2"),
			Color2 = Color3.fromHex("#F28CA0"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7.4, Transparency = 0.6 },
	},
	W4B2 = { -- Briar Sentinel: petals
		Motes = {
			Color = Color3.fromHex("#FF8FB8"),
			Color2 = Color3.fromHex("#FFD66B"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7, Transparency = 0.6 },
	},
	W4B3 = { -- Seam Shifter: soul fire
		Motes = {
			Color = Color3.fromHex("#6FD8FF"),
			Color2 = Color3.fromHex("#B79CF2"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 6.4, Transparency = 0.6 },
	},
	RB1 = { -- Hex Emperor: embers
		Motes = {
			Color = Color3.fromHex("#FF3A4A"),
			Color2 = Color3.fromHex("#FF9A3A"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7, Transparency = 0.6 },
	},
	RB2 = { -- High Roller: green sparks and gold
		Motes = {
			Color = Color3.fromHex("#7CFF5A"),
			Color2 = Color3.fromHex("#FFC02E"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7, Transparency = 0.6 },
	},
	RB3 = { -- Grand Magistrate: gold dust
		Motes = {
			Color = Color3.fromHex("#FFC24A"),
			Color2 = Color3.fromHex("#FFF1CC"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7, Transparency = 0.6 },
	},
	RB4 = { -- Storm Sovereign: cyan sparks and gold
		Motes = {
			Color = Color3.fromHex("#40E4F5"),
			Color2 = Color3.fromHex("#FFC24A"),
			Rate = 6,
			Life = 1.4,
			Rise = 2,
			Size = 0.45,
		},
		Shadow = { Diameter = 7, Transparency = 0.6 },
	},
	R2N1 = { Shadow = { Diameter = 3, Transparency = 0.6 } }, -- Token Runner
	R2E1 = { Shadow = { Diameter = 5, Transparency = 0.6 } }, -- Barrier Warden
	W1B1 = { -- King Ant: acid-green and lilac hive motes (Boss/KingAntFx adds the idle aura, ring and eye glow on top)
		Motes = {
			Color = Color3.fromRGB(123, 224, 106), -- #7BE06A
			Color2 = Color3.fromRGB(183, 140, 255), -- #B78CFF
			Rate = 8,
			Life = 1.4,
			Rise = 2.2,
			Size = 0.5,
			Spread = 0.9,
		},
		Shadow = { Diameter = 8, Transparency = 0.65 },
	},
	W1B2 = { -- Mage Orc: cyan rune sparks and violet motes (the runes and eyes are painted into the texture)
		Motes = { Color = CYAN, Color2 = VIOLET, Rate = 9, Life = 1.5, Rise = 2.3, Size = 0.5, Spread = 0.9 },
		Shadow = { Diameter = 6.6, Transparency = 0.6 },
	},
	W1B3 = { -- Crimson Knight: blood-red motes (the eyes are painted into the texture)
		Motes = {
			Color = Color3.fromRGB(190, 30, 50),
			Color2 = CYAN,
			Rate = 8,
			Life = 1.4,
			Rise = 2.2,
			Size = 0.55,
			Spread = 0.8,
		},
		Shadow = { Diameter = 6.2, Transparency = 0.6 },
	},
}) :: { [string]: Fx }
