--!strict
-- Uploaded enemy models (group 33284082, Model assets, Approved): one skinned MeshPart with Bones and a SurfaceAppearance (Scout Ant: plus a wings MeshPart)
-- colour map each (Blender -> FBX, tools/enemies/w1). EnemyModelService loads them into ReplicatedStorage.EnemyModels under
-- the template name below; the walk is baked in Controllers/BossWalkData/<name> and played on the Bones by EnemyRig.
-- Texture = the owner's colour-map PNG (Assets/Models/Enemies/_v2/<ID>/<ID>_Color.png) uploaded directly as an Image asset (group 33284082,
-- named EnemyTex_<Name>) and set as the MeshPart's TextureID. NOT the Image the FBX importer extracts: that one is stored about 1.6-1.8x
-- brighter than the PNG (verified pixel by pixel with an EditableImage), which made the enemies look washed-out bright purple.
-- A look whose template is missing (not loaded yet, or the load failed) keeps the role's old model (EnemyRig.resolve).
-- Source files: Assets/Models/Enemies/_v2/<ID>/optimized/ (not in git), ids and tris recorded in docs/ENEMY_W1_CHECK.md.
-- Cycle = seconds one walk loop lasts in game (EnemyRig distance-phase); the stride is speed x cycle (tools/enemies/w1/gen_walk_luau.py).

local EnemyAssets = {}

export type Wings = { AssetId: number, Texture: number, Transparency: number }
-- Wings (optional): a second skinned MeshPart on the same bones (own mesh + own texture with its alpha), translucent via Transparency.
-- Glow (optional): a second skinned MeshPart on the same bones in plain Neon (eyes, wrist fire); no texture.
export type Glow = { AssetId: number, Color: Color3 }
export type Entry = {
	AssetId: number,
	Texture: number,
	Variant: string,
	Tris: number,
	Cycle: number,
	Wings: Wings?,
	Glow: Glow?,
}

EnemyAssets.Models = table.freeze({
	HighwayHag = table.freeze({
		AssetId = 133069511430502,
		Texture = 107529500949264,
		Variant = "W3B1",
		Tris = 2520,
		Cycle = 1.6,
		Glow = table.freeze({ AssetId = 74302652945327, Color = Color3.fromRGB(255, 170, 50) }),
	}),
	TongueFiend = table.freeze({ AssetId = 101341764960265, Texture = 125347491581330, Variant = "W2N1", Tris = 0, Cycle = 1.333333 }),
	PalmGaze = table.freeze({ AssetId = 98446963674697, Texture = 76511235270278, Variant = "W2N2", Tris = 2734, Cycle = 1.333333 }),
	MirrorFiend = table.freeze({ AssetId = 79579544415968, Texture = 138951081444663, Variant = "W2N3", Tris = 2296, Cycle = 1.333333 }),
	SilkCrawler = table.freeze({ AssetId = 74012091413652, Texture = 105290166490687, Variant = "W2F1", Tris = 2248, Cycle = 1.333333 }),
	Nightwing = table.freeze({ AssetId = 121509044052007, Texture = 111830406865340, Variant = "W2F2", Tris = 2348, Cycle = 1.333333 }),
	MillepedeDemon = table.freeze({ AssetId = 98767983869761, Texture = 74951111842580, Variant = "W2F3", Tris = 1826, Cycle = 1.333333 }),
	PorcelainMaw = table.freeze({ AssetId = 82648559587920, Texture = 122397885590413, Variant = "W2E1", Tris = 0, Cycle = 1.333333 }),
	OrbWeaver = table.freeze({ AssetId = 122468054263169, Texture = 110354144174728, Variant = "W2E2", Tris = 0, Cycle = 1.333333 }),
	SilkRevenant = table.freeze({ AssetId = 99331277938958, Texture = 112254863141390, Variant = "W2E3", Tris = 0, Cycle = 1.333333 }),
	CrescentLord = table.freeze({ AssetId = 115270394976457, Texture = 135226903725481, Variant = "W2B1", Tris = 0, Cycle = 1.333333 }),
	DrumbeatFiend = table.freeze({ AssetId = 101010466794888, Texture = 90974970669432, Variant = "W2B2", Tris = 0, Cycle = 1.333333 }),
	MountainSerpent = table.freeze({ AssetId = 131322868206702, Texture = 136726719203871, Variant = "W2B3", Tris = 0, Cycle = 1.333333 }),
	Ant = table.freeze({
		AssetId = 86957775141446,
		Texture = 125199106560041,
		Variant = "W1N1",
		Tris = 2512,
		Cycle = 0.8,
	}),
	Orc = table.freeze({
		AssetId = 121095255501165,
		Texture = 117614256809254,
		Variant = "W1N2",
		Tris = 6814,
		Cycle = 1.066667,
	}),
	Knight = table.freeze({
		AssetId = 72073114789118,
		Texture = 131013063148843,
		Variant = "W1N3",
		Tris = 3536,
		Cycle = 1.066667,
	}),
	ScoutAnt = table.freeze({
		AssetId = 112018575788762,
		Texture = 82819495035468,
		Variant = "W1F1",
		Tris = 2636,
		Cycle = 0.666667,
		Wings = table.freeze({ AssetId = 135035461470778, Texture = 92362783317406, Transparency = 0.3 }),
	}),
	Goblin = table.freeze({
		AssetId = 90952805121230,
		Texture = 85407007549081,
		Variant = "W1F2",
		Tris = 3428,
		Cycle = 0.842105,
	}),
	Mage = table.freeze({
		AssetId = 109233048748545,
		Texture = 136791905595034,
		Variant = "W1F3",
		Tris = 4162,
		Cycle = 0.8,
	}),
	QueenAnt = table.freeze({
		AssetId = 107082023805659,
		Texture = 106858553127454,
		Variant = "W1E1",
		Tris = 2688,
		Cycle = 1,
	}),
	HighOrc = table.freeze({
		AssetId = 109754805218814,
		Texture = 95051255865842,
		Variant = "W1E2",
		Tris = 6576,
		Cycle = 1.185185,
	}),
	HeavyKnight = table.freeze({
		AssetId = 93206433698321,
		Texture = 123036420887768,
		Variant = "W1E3",
		Tris = 4208,
		Cycle = 1.28,
	}),
	FlowerCurse = table.freeze({
		AssetId = 75245383883713,
		Texture = 138924480059964,
		Variant = "W4B1",
		Tris = 9090,
		Cycle = 1,
	}),
	KingAnt = table.freeze({
		AssetId = 107144362657098,
		Texture = 114672538386257,
		Variant = "W1B1",
		Tris = 4604,
		Cycle = 1.5,
	}),
	MageOrc = table.freeze({
		AssetId = 111238870592380,
		Texture = 125599017873958,
		Variant = "W1B2",
		Tris = 6060,
		Cycle = 1.5,
	}),
	CrimsonKnight = table.freeze({
		AssetId = 117822052606302,
		Texture = 109334849970550,
		Variant = "W1B3",
		Tris = 4392,
		Cycle = 1.5,
	}),
}) :: { [string]: Entry }

return EnemyAssets
