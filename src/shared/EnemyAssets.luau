--!strict
-- Uploaded enemy models (group 33284082, Model assets, Approved): one skinned MeshPart with Bones and a SurfaceAppearance (King Ant: plus a wings MeshPart)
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
export type Entry = { AssetId: number, Texture: number, Variant: string, Tris: number, Cycle: number, Wings: Wings? }

EnemyAssets.Models = table.freeze({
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
	-- KingAnt: body mesh + a separate translucent wings MeshPart (the wings joined into one opaque atlas rendered black in game);
	-- tools/enemies/w1/split_kingant.py. Tris = body 3786 + wings 368.
	KingAnt = table.freeze({
		AssetId = 137643890858936,
		Texture = 72741194641709, -- brightened map (hue-kept gain, eyes/cracks untouched); owner PNG upload was 91064606827465,
		Variant = "W1B1",
		Tris = 4154,
		Cycle = 1.5,
		Wings = table.freeze({ AssetId = 86180237132791, Texture = 110737495709968, Transparency = 0.3 }),
	}),
	MageOrc = table.freeze({
		AssetId = 86622263742624,
		Texture = 105803514657745, -- brightened map (hue-kept gain, eyes/cracks untouched); owner PNG upload was 128130703184593,
		Variant = "W1B2",
		Tris = 5552,
		Cycle = 1.5,
	}),
	CrimsonKnight = table.freeze({
		AssetId = 80286772210025,
		Texture = 128784662897994, -- gamma-lifted map (luma ~75, no red clipping); prior hue-gain map 97362348506657 clipped red to flat; owner PNG 74853703776076,
		Variant = "W1B3",
		Tris = 4318,
		Cycle = 1.5,
	}),
}) :: { [string]: Entry }

return EnemyAssets
