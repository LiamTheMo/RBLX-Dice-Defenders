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
	RiftScarab = table.freeze({
		AssetId = 78792832322008,
		Texture = 87054786788184,
		Variant = "W1N1",
		Tris = 3028,
		Cycle = 1.0,
	}),
	GateWraith = table.freeze({
		AssetId = 126406508612218,
		Texture = 78044592457936,
		Variant = "W1N2",
		Tris = 3500,
		Cycle = 1.2,
	}),
	StoneImp = table.freeze({
		AssetId = 122882167082135,
		Texture = 95127923805706,
		Variant = "W1N3",
		Tris = 3500,
		Cycle = 1.0,
	}),
	RiftHound = table.freeze({
		AssetId = 118163151534848,
		Texture = 94085570262687,
		Variant = "W1F1",
		Tris = 3200,
		Cycle = 0.6,
	}),
	ShardBat = table.freeze({
		AssetId = 103180391627707,
		Texture = 99240906540077,
		Variant = "W1F2",
		Tris = 3000,
		Cycle = 0.5,
	}),
	RiftOgre = table.freeze({
		AssetId = 122796000317028,
		Texture = 95554129789977,
		Variant = "W1E1",
		Tris = 5500,
		Cycle = 1.3,
	}),
	GateKnight = table.freeze({
		AssetId = 90534970469910,
		Texture = 105227353902053,
		Variant = "W1E2",
		Tris = 5500,
		Cycle = 1.3,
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
