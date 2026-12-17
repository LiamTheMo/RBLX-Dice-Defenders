-- MageOrcFxData: every Mage Orc ability has telegraph / cast / impact beats and known replay steps, every kit dump is complete and
-- texture-swapped, every replay plan obeys the EmitterLayers caps, texture / mesh keys resolve, the curves behave, the registry routes.

local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Effects = Client.Effects
local Data = require(Effects.Boss.MageOrcFxData)
local Registry = require(Effects.Boss.BossFxRegistry)
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local FxTextures = require(Effects.FxTextures)
local EmitterLayers = require(Effects.EmitterLayers)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)

-- Emitter counts read from the kit place on 2026-12-16 (a dump that lost one would fail here).
local KIT_EMITTERS = {
	Gravity = 28,
	TargetCircle = 39,
	Circle = 8,
	MeteorSpawn = 9,
	Meteor = 9,
	MeteorExp = 2,
	SasukeCurseAura = 7,
	SummoningFree = 5,
	ShieldBreak01 = 3,
	Shield01 = 2,
	ForceField01 = 2,
	TechSphere = 6,
	Spawn = 5,
	SpawnVFX = 8,
	DeathEffect = 8,
	DarkHole = 0,
}
local KIT_BEAMS = { Circle = 8, Meteor = 8, MeteorSpawn = 4, TechSphere = 4 }

test("every ability has telegraph, cast and impact beats, Feel calls and known replay steps", function()
	expectEq(#Data.Abilities, 5, "five abilities")
	for _, id in Data.Abilities do
		local beats = Data.Beats[id]
		expect(beats ~= nil, id .. " has beats")
		for _, beat in { "Telegraph", "Cast", "Impact" } do
			expect(type(beats[beat]) == "string" and #beats[beat] > 10, id .. " " .. beat)
		end
		expect(#beats.Feel > 0, id .. " Feel calls")
		for _, name in beats.Layers do
			expect(Data.Steps[name] ~= nil, id .. " step " .. name)
		end
		expect(Lib.Abilities[id] ~= nil, id .. " exists in BossAbilityLib")
	end
end)

test("object kinds match the library and have feel numbers", function()
	local kinds = {}
	for _, id in Data.Abilities do
		local obj = Lib.Abilities[id].Object
		if obj then
			kinds[obj.Kind] = true
		end
	end
	for _, kind in Data.ObjectKinds do
		expect(kinds[kind], kind .. " is an object of a Mage Orc ability")
		expect(Data.FeelNumbers[kind] ~= nil, kind .. " feel numbers")
	end
end)

test(
	"kit dumps are complete (emitter and beam counts), data only, with our texture keys instead of kit asset ids",
	function()
		for name, count in KIT_EMITTERS do
			local dump = Data.Kit[name]
			expect(dump ~= nil and #dump.Nodes > 0, name .. " dump exists")
			local emitters, beams = 0, 0
			for _, node in dump.Nodes do
				if node.Kind == "Emitter" then
					emitters += 1
				elseif node.Kind == "Beam" then
					beams += 1
				end
				for _, field in { "Texture" } do
					local v = node[field]
					if v ~= nil then
						expect(
							type(v) == "string" and not v:find("rbxassetid") and not v:find("http"),
							name .. " keeps a kit asset id"
						)
						expect(FxCore.EMITTER_TEXTURES[v] ~= nil, name .. " texture key " .. tostring(v))
						expect(FxTextures[v] ~= nil or FxCore.EMITTER_TEXTURES[v] ~= nil, name .. " resolves " .. v)
					end
				end
				if node.Kind == "Emitter" then
					expect(
						node.Look ~= nil and node.Size ~= nil and node.Lifetime ~= nil and node.Orientation ~= nil,
						name .. " emitter fields"
					)
				end
			end
			expectEq(emitters, count, name .. " emitters")
			expectEq(beams, KIT_BEAMS[name] or 0, name .. " beams")
		end
	end
)

test("converter limits match EmitterLayers / FxCore", function()
	expectEq(Data.Limits.Lifetime, FxCore.MAX_LIFETIME, "lifetime")
	expectEq(Data.Limits.Rate, FxCore.MAX_RATE, "rate")
	expectEq(Data.Limits.Burst, FxCore.MAX_BURST, "burst")
	expectEq(Data.Limits.Layers, FxCore.EMITTERS_PER_EFFECT, "layers")
	expectEq(Data.Limits.Live, FxCore.LIVE_PER_EFFECT, "live")
end)

local function plans(name: string, lowTier: boolean)
	local o = Data.StepOptions(name, { k = 1, secs = 1.5, at = 0 }, lowTier)
	return Data.Plan(o.kit, o), o
end

test("every replay step builds a plan that respects the caps, full and low tier", function()
	local n, emitters, clamps =
		0, 0, { rate = 0, burst = 0, life = 0, z = 0, negDrag = 0, flipbook = 0, brightness = 0, capped = 0 }
	for name in Data.Steps do
		n += 1
		for _, lowTier in { false, true } do
			local plan, o = plans(name, lowTier)
			expect(#plan.chunks > 0 or #plan.parts > 0 or #plan.beams > 0, name .. " plays something")
			if o.cap then
				local count = 0
				for _, chunk in plan.chunks do
					count += #chunk.layers
				end
				expect(count <= o.cap, name .. " cap " .. count .. " / " .. o.cap)
			end
			for ci, chunk in plan.chunks do
				local err = FxCore.validateSpec(chunk.layers)
				expect(err == nil, ("%s chunk %d: %s"):format(name, ci, tostring(err)))
				local live = 0
				for li, layer in chunk.layers do
					local e = EmitterLayers.validateExtras(layer)
					-- negative Drag is kept as the kit authored it (Spec34 / Stylized Smoke accelerate); only that rule is waived
					expect(
						e == nil or (e:find("drag") ~= nil and layer.drag < 0),
						("%s chunk %d layer %d: %s"):format(name, ci, li, tostring(e))
					)
					expect(
						FxCore.EMITTER_TEXTURES[layer.texture] ~= nil,
						name .. " texture " .. tostring(layer.texture)
					)
					live += FxCore.layerLive(layer, math.ceil((layer.burst or 0) / 2), math.ceil((layer.rate or 0) / 2))
				end
				expect(live <= FxCore.LIVE_PER_EFFECT, name .. " Low estimate " .. live)
			end
			if not lowTier then
				for _, c in plan.chunks do
					emitters += #c.layers
				end
				for key in clamps do
					clamps[key] += (plan.report :: any)[key]
				end
			end
		end
	end
	expect(n >= 2, "the spark replays remain (" .. n .. ")")
	expect(emitters >= 3 and clamps.capped >= 0, "the spark replays carry emitters (" .. emitters .. ")")
end)

test("recolouring keeps brightness and leaves near-white and black alone; sizes scale with k", function()
	local base = Data.Plan("TargetCircle", Data.StepOptions("HymnShatter", { k = 1, secs = 1 }))
	local color = base.chunks[1].layers[1].color
	expect(color ~= nil, "recoloured")
	local white = Data.Plan("SummoningFree", { k = 1, secs = 1, mode = "loop", color = Data.Palette.Smoke })
	local sawBlack = false
	for _, chunk in white.chunks do
		for _, layer in chunk.layers do
			local c = layer.color
			if type(c) == "table" and c.R ~= nil and c.R == 0 and c.G == 0 and c.B == 0 then
				sawBlack = true
			end
		end
	end
	expect(sawBlack, "the kit's black TraceB stays black")
	local a = Data.Plan("Gravity", { k = 1, secs = 1, mode = "loop", cap = 3 })
	local b = Data.Plan("Gravity", { k = 2, secs = 1, mode = "loop", cap = 3 })
	expectEq(a.k, 1, "k 1")
	expectEq(b.k, 2, "k 2")
	for ci, chunk in a.chunks do
		for li, layer in chunk.layers do
			local acc = layer.accel
			local acc2 = b.chunks[ci].layers[li].accel
			if acc and acc.Y ~= 0 then
				expectEq(acc2.Y, acc.Y * 2, "acceleration scales with k (Play does not)")
			end
		end
	end
end)

test("burst emitters (EmitCount) fire once and loops keep their kit Rate; pulse doubles the marker rate", function()
	local burst = Data.Plan("SummoningFree", { k = 1, mode = "burst" })
	local total = 0
	for _, chunk in burst.chunks do
		for _, layer in chunk.layers do
			expect(layer.rate == nil and layer.burst ~= nil and layer.window == nil, "burst layer")
			expect(layer.burst <= FxCore.MAX_BURST, "burst cap")
			total += 1
		end
	end
	expectEq(total, 2, "Rotating + Center carry EmitCount")
	local loop =
		Data.Plan("MeteorSpawn", { k = 1, secs = 2.5, mode = "loop", cap = 9, pulse = 2, beams = true, beamCap = 4 })
	local sawWave = false
	for _, chunk in loop.chunks do
		for _, layer in chunk.layers do
			if layer.rate == 4 then
				sawWave = true
				expectEq(layer.tween.Rate[2][2], 8, "pulse doubles the rate")
			end
		end
	end
	expect(sawWave, "kit Wave rate 4 kept")
	expectEq(#loop.beams, 4, "four flat wave beams from the kit")
end)

test("no unknown mesh keys, uploaded sprites are listed with ids", function()
	for _, key in Data.Meshes do
		expect(FxMeshes[key] ~= nil, "mesh " .. key)
	end
	for _, up in Data.Uploads do
		expect(FxTextures[up.Key] ~= nil and type(up.Id) == "number", "upload " .. tostring(up.Key))
	end
	for name, dump in Data.Kit do
		for _, node in dump.Nodes do
			if node.Kind == "Part" and node.Mesh ~= "Ball" and node.Mesh ~= "Block" and node.Mesh ~= "Part" then
				expect(FxMeshes[node.Mesh] ~= nil, name .. " mesh " .. tostring(node.Mesh))
			end
		end
	end
end)

test("budgets: boss effects stay inside the live cap and feel numbers stay inside the playbook", function()
	local worst = Data.Budget.Windup + Data.Budget.Cast + Data.Budget.Meteor + Data.Budget.Totem
	expect(worst <= Data.MaxLive, "overlapping budgets " .. worst)
	expect(Data.MaxWardAuras <= 8 and Data.MaxSlowAuras <= 8 and Data.MaxMarkers <= 8, "per-kind caps")
	expect(Data.MaxBossEmitters <= FxCore.EMITTER_POOL_MAX, "boss emitter budget inside the pool")
	expect(Data.MeteorTraumaCap <= 0.9, "meteor volley trauma cap")
	expect(Data.FeelNumbers.HellfireMeteor.FlashAlpha <= 0.35, "flash alpha")
	for name, f in Data.FeelNumbers do
		for key, v in f do
			if
				type(v) == "number"
				and not key:find("HitStop")
				and (key:find("Break") or key:find("Impact") or key:find("Erupt"))
			then
				expect(v <= 0.9, name .. " " .. key .. " trauma")
			end
		end
	end
end)

test("curves: meteor falls to the cell, glyphs light bottom to top, phases follow the kit", function()
	expectEq(Data.MeteorHeight(0, 70), 70, "starts high")
	expectEq(Data.MeteorHeight(1, 70), 0, "lands")
	expect(Data.MeteorHeight(0.5, 70) < 35, "accelerates")
	expectEq(Data.MarkProgress(10, 12.5, 2.5), 0, "fresh")
	expectEq(Data.MarkProgress(12.5, 12.5, 2.5), 1, "struck")
	expectEq(Data.MeteorStagger(3), 0.5, "250 ms apart")
	expectEq(Data.GlyphLit(1, 5, 0), 0, "dark at t0")
	expect(Data.GlyphLit(1, 5, 0.1) > Data.GlyphLit(5, 5, 0.1), "bottom lights first")
	expectEq(Data.GlyphLit(5, 5, 0.5), 1, "all lit at 0.5 s")
	expect(Data.GlyphDark(5, 5, 1, 4) and not Data.GlyphDark(1, 5, 1, 4), "top glyph goes dark first")
	expectEq(Data.PhaseOf(1), 1, "full health")
	expectEq(Data.PhaseOf(0.6), 2, "phase 2")
	expectEq(Data.PhaseOf(0.2), 3, "phase 3")
	expectEq(Data.Parts(8, false, false), 8, "full")
	expectEq(Data.Parts(8, true, false), 4, "low halves")
	expectEq(Data.Parts(8, false, true), 0, "reduced keeps only telegraph rings")
	expect(Data.backOut(0.5) > 0 and Data.expoOut(1) == 1, "ease curves")
end)

test("the registry routes every Mage Orc ability, object kind and the W1B2 look to MageOrcFx", function()
	for _, id in Data.Abilities do
		expectEq(Registry.Abilities[id], "MageOrcFx", id)
	end
	for _, kind in Data.ObjectKinds do
		expectEq(Registry.Objects[kind], "MageOrcFx", kind)
	end
	expectEq(Registry.Bosses[Data.Look], "MageOrcFx", "look")
	expect(Effects.Boss.MageOrcFx ~= nil, "module exists")
end)

local BOARD = 5 * Data.CELL -- the board is 5 cells wide

test("the rebuilt look: own sprites and existing meshes resolve, hero shapes are meshes or sprite rings", function()
	for name, key in Data.TEX do
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, "sprite key " .. name)
		expect(FxTextures[key] ~= nil, "FxTextures line " .. key)
		expect(key:find("^FxTex_MO_") ~= nil, "Mage Orc prefix " .. key)
	end
	local ids = {}
	for _, up in Data.Uploads do
		ids[up.Key] = true
	end
	for _, key in Data.TEX do
		expect(ids[key], "uploaded id listed for " .. key)
	end
	for _, key in
		{ "Fx_Orb", "Fx_Diamond", "W2_DomeShell", "W2_FloorSpikeM", "Fx_E11_ScytheArc", "FxShared_Disc", "Fx_Star8" }
	do
		expect(table.find(Data.Meshes, key) ~= nil and FxMeshes[key] ~= nil, "mesh " .. key)
	end
end)

test(
	"sizes: ground effects never wider than the board, boss effects scale with height and are capped in cells",
	function()
		for name, cells in Data.Cells do
			expect(cells * Data.CELL <= Data.GroundMax, "cell size " .. name)
		end
		expectEq(Data.Cell("Rune"), 1.9 * 6, "rune is 1.9 cells")
		expectEq(Data.Cell("MeteorCore"), 9, "core is 1.5 cells (9 studs)")
		expect(math.abs(Data.Cell("MeteorCell") - 4.2) < 1e-6, "cell meteor is 0.7 cells")
		expect(Data.Cell("Well") < Data.Cell("Rune"), "wells are smaller than the rune")
		for name in Data.BossSizes do
			local big = Data.BossSize(name, 52)
			local small = Data.BossSize(name, 17)
			expect(big <= Data.BossSizes[name][2] * Data.CELL + 1e-6, name .. " capped in cells")
			expect(small <= big + 1e-6, name .. " grows with the boss")
		end
		expect(Data.BossSize("DomeDia", 52) <= 6 * Data.CELL, "dome never wider than 6 cells")
		expect(Data.BossSize("FeetRing", 52) <= 6 * Data.CELL, "hymn ring capped")
		expectEq(Data.BossSize("IdleRing", 12), 15, "idle ring is 1.25 x H: 15 studs for the 12 stud boss")
		expect(Data.BossSize("IdleRing", 52) <= 18, "idle ring capped at 3 cells")
	end
)

test("spark layers are valid EmitterLayers specs with known textures", function()
	for name, layers in Data.Sparks do
		expect(FxCore.validateSpec(layers) == nil, name .. ": " .. tostring(FxCore.validateSpec(layers)))
		for _, layer in layers do
			expect(EmitterLayers.validateExtras(layer) == nil, name .. " extras")
			expect(layer.burst ~= nil and layer.burst <= FxCore.MAX_BURST, name .. " burst")
		end
	end
	expect(Data.Sky.Height == 0.15 and Data.Sky.Alpha <= 0.8, "sky band is the top 15 percent")
end)

test(
	"15 stud boss: every ground effect fits the 30 x 18 board, the dome is 1.3 x the boss, the totem is about half the boss",
	function()
		local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
		local H = Worlds.TargetHeight.Boss
		expectEq(Data.BossHeight, H, "Data.BossHeight follows Worlds.TargetHeight.Boss")
		expect(BOARD == Data.Board.Width and Data.GroundMax <= Data.Board.Width, "ground limit inside the board width")
		for name in Data.BossSizes do
			expect(
				Data.BossSize(name, H) <= Data.GroundMax + 1e-6,
				name .. " inside the board: " .. Data.BossSize(name, H)
			)
			expect(
				Data.BossSize(name, 52) <= Data.GroundMax + 1e-6,
				name .. " inside the board even for a 52 stud boss"
			)
		end
		local dia = Data.BossSize("DomeDia", H)
		expect(dia >= 14 and dia <= 16.2 + 1e-6, "dome 14 to 16 studs wide (capped at 2.7 cells), got " .. dia)
		local dh = dia * Data.DomeAspect
		expect(dh >= 9.5 and dh <= 12, "dome about 10 to 11 studs tall, got " .. dh)
		expect(Data.WebMax <= Data.Board.Depth, "crack web inside the lane depth")
		expect(
			Data.BossSize("Phase3Outer", H) * 1.1 > Data.WebMax,
			"web is clamped, not authored smaller than the ring"
		)
		local totem = (Data.Cell("TotemHeight") + 4.5) * Data.TotemScale
		expect(totem >= H * 0.4 and totem <= H * 0.7, "totem about half the boss height, got " .. totem)
		expect(Data.Cell("RaiderDisc") <= Data.Board.Depth + 2, "raider disc fits the board depth")
		expect(
			Data.Cell("RaiderDisc") <= 3 * Data.CELL and Data.Cells.RaiderBulbMax <= 0.6,
			"raider ring is boss sized, smoke bulbs small"
		)
	end
)
