-- King Ant VFX data (Effects/Boss/KingAntFxData): every ability has all its beats, every emitter set respects the EmitterLayers caps,
-- no unknown texture keys, every sprite resolves to an uploaded id (this pass uploads none), every pooled mesh key exists, the Feel
-- calls stay inside Feel's caps, the pure maths (pop, wobble, phases, hover, arcs, cracks) behave, and the registry routes the kit.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Data = require(Effects.Boss.KingAntFxData)
local Registry = require(Effects.Boss.BossFxRegistry)
local FxCore = require(Effects.FxCore)
local FxTextures = require(Effects.FxTextures)
local FxMeshes = require(Effects.FxMeshes)
local EmitterLayers = require(Effects.EmitterLayers)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local Kits = require(game:GetService("ReplicatedStorage").Shared.BossKits)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

local BEATS = { "Telegraph", "Windup", "Strike", "Impact", "Aftermath" }
local FEEL_NAMES = {
	Shake = true,
	HitStop = true,
	Punch = true,
	Flash = true,
	Vignette = true,
	Crack = true,
	Debris = true,
	Dust = true,
	Play = true,
	Slowmo = true,
}
local PRESETS = {
	SlamLight = true,
	SlamHeavy = true,
	PhaseChange = true,
	ParryFreeze = true,
	RushImpact = true,
	MeteorImpact = true,
	BossDeath = true,
	Roar = true,
}

test("the ability list is exactly the HiveSovereign kit", function()
	local listed, kit = {}, {}
	for _, id in Data.Abilities do
		listed[id] = true
		expect(Lib.Abilities[id] ~= nil, id .. " exists in BossAbilityLib")
		expectEq(Lib.Abilities[id].Theme, "Hive", id .. " is a Hive ability")
	end
	for _, phase in Kits.Kits.HiveSovereign.Phases do
		for _, id in phase.Abilities do
			kit[id] = true
			expect(listed[id], id .. " has King Ant VFX")
		end
	end
	for id in listed do
		expect(kit[id], id .. " is in the kit")
	end
end)

test("every ability has telegraph, windup, strike, impact and aftermath beats timed like the library", function()
	for _, id in Data.Abilities do
		local b = Data.Beats[id]
		expect(b ~= nil, id .. " beats")
		for _, name in BEATS do
			expect(type(b[name]) == "table", id .. " " .. name)
			expect(
				type(b[name].What) == "string" and #b[name].What > 10,
				id .. " " .. name .. " says what it looks like"
			)
		end
		expectEq(b.Cast, Lib.Abilities[id].CastAt, id .. " cast time matches CastAt")
		expectEq(b.Clip, Lib.Abilities[id].ClipSeconds, id .. " clip matches ClipSeconds")
		expect(b.Telegraph.To <= b.Cast + 1e-6, id .. " telegraph ends at the cast frame")
		expect(b.Strike.From >= b.Cast - 1e-6, id .. " strike opens at the cast frame")
		expect(b.Impact.At >= b.Cast, id .. " impact lands at or after the cast")
	end
end)

test("the kit phases and the table of phases agree with BossKits", function()
	expect(Kits.Kits.HiveSovereign ~= nil, "the HiveSovereign kit exists")
	local count = 0
	for _, phase in Kits.Kits.HiveSovereign.Phases do
		if phase.From > 0 then
			count += 1
			expectEq(Data.PhaseFrom[count], phase.From, "phase " .. (count + 1) .. " opens where the kit says")
		end
	end
	expectEq(count, #Data.PhaseFrom, "two phase thresholds")
end)

test("every layer set respects the emitter caps and uses known textures", function()
	local used = {}
	local sets = 0
	for name, layers in Data.Layers do
		sets += 1
		expect(
			#layers >= 1 and #layers <= FxCore.EMITTERS_PER_EFFECT,
			name .. " has 1.." .. FxCore.EMITTERS_PER_EFFECT .. " layers"
		)
		expectEq(
			FxCore.validateSpec(layers),
			nil,
			name .. " passes FxCore.validateSpec (rate <= 100, burst <= 40, lifetime <= 2, live <= cap)"
		)
		for i, layer in layers do
			expectEq(EmitterLayers.validateExtras(layer), nil, name .. " layer " .. i .. " extras")
			expect(
				FxCore.EMITTER_TEXTURES[layer.texture] ~= nil,
				name .. " " .. i .. " texture " .. tostring(layer.texture)
			)
			expect((layer.drag or 0) >= 0, name .. " no negative drag (use shapeInOut Inward)")
			used[layer.texture] = true
			if layer.shape == "Box" then
				expect(false, name .. " never Box on a Terrain attachment")
			end
			if layer.shapeInOut == "Inward" then
				expect(layer.shapeRadius ~= nil, name .. " inward emitters need shapeRadius")
			end
		end
	end
	expect(sets >= 30, "the King Ant layer sets exist")
	-- sprites: every FxTex key resolves to an uploaded id (no fallback squares); built-in engine keys are fine
	for key in used do
		local info = FxTextures[key]
		if info ~= nil then
			expect(info.Texture ~= nil, key .. " is uploaded (id listed in FxTextures)")
		end
	end
end)

test("the King Ant sprites are listed, uploaded and in FxTextures with the same id", function()
	local n = 0
	for key, id in Data.Uploads do
		n += 1
		expect(string.find(key, "^FxTex_KA_") ~= nil, key .. " uses the KingAnt prefix")
		expect(FxTextures[key] ~= nil, key .. " is in FxTextures")
		expect(FxTextures[key].Texture == "rbxassetid://" .. tostring(id), key .. " id matches")
	end
	expectEq(n, 9, "nine King Ant sprites")
end)

test("every flat shape stays inside the arena cap and is a single hard-edged sprite", function()
	local shapes = 0
	for name, layers in Data.Layers do
		for i, layer in layers do
			if string.find(layer.texture, "^FxTex_KA_") then
				shapes += 1
				local biggest = 0
				if type(layer.size) == "number" then
					biggest = layer.size
				else
					for _, key in layer.size do
						biggest = math.max(biggest, key[2])
					end
				end
				if Data.BossScaled[name] then
					biggest *= Data.Scale(Worlds.TargetHeight.Boss) -- played with the boss scale k
				end
				expect(
					biggest <= Data.ArenaCap + 1e-6,
					name .. " layer " .. i .. " size " .. biggest .. " within the arena cap"
				)
			end
		end
	end
	expect(shapes >= 25, "the flat shapes exist (" .. shapes .. ")")
end)

test("the signature mockup elements are present", function()
	local function uses(set, tex)
		for _, layer in Data.Layers[set] do
			if layer.texture == tex then
				return true
			end
		end
		return false
	end
	expect(
		uses("RoarRing", "FxTex_KA_ThornRing") and uses("RoarRing", "FxTex_KA_CrackNet"),
		"phase 2 thorn ring + hex cracks"
	)
	expect(
		uses("RoarRingRage", "FxTex_KA_ThornRing") and uses("RoarRingRage", "FxTex_KA_CrackNet"),
		"phase 3 thorn ring + green crack network"
	)
	expect(uses("Phase3Hold", "FxTex_KA_CrackNet") and uses("Phase2Hold", "FxTex_KA_ThornRing"), "settled phase floors")
	expect(
		uses("DeathBurst", "FxTex_KA_SpikeFan") and uses("DeathBurst", "FxTex_KA_ThornRing"),
		"death spikes and thorn rings"
	)
	expect(
		uses("Entrance", "FxTex_KA_CrackNet") and uses("Entrance", "FxTex_KA_ThornRing"),
		"entrance hex cracks and thorn ring"
	)
	expect(uses("GooLand", "FxTex_KA_GooSplat") and uses("SacBreak", "FxTex_KA_GooSplat"), "goo splats")
	expect(
		uses("CocoonIdle", "FxTex_KA_WebRing") and uses("CocoonClose", "FxTex_KA_SpikeFan"),
		"silk web ring and spike crown"
	)
	expect(uses("UpArrow", "FxTex_KA_Chevron") and uses("LiftArrows", "FxTex_KA_Chevron"), "updraft chevrons")
	expect(uses("DevourBite", "FxTex_KA_Plus"), "devour plus sparkles")
	expect(
		uses("FrenzyShock", "FxTex_KA_HexDome") and uses("FrenzyShock", "FxTex_KA_CrackNet"),
		"frenzy hex ring and crack web"
	)
	expectEq(Data.Budget.Ghosts, 5, "five afterimages")
	expect(Data.Budget.GhostsLow < Data.Budget.Ghosts, "fewer ghosts on phones")
end)

test("every set also fits the phone and reduced-motion rules", function()
	for name, layers in Data.Layers do
		local fullLive, lowLive = 0, 0
		for _, layer in layers do
			local burst, rate = layer.burst or 0, layer.rate or 0
			fullLive += FxCore.layerLive(layer, burst, rate)
			lowLive += FxCore.layerLive(
				layer,
				FxCore.scaleCount("Low", false, layer, burst),
				FxCore.scaleCount("Low", false, layer, rate)
			)
			expectEq(FxCore.scaleCount("Low", true, { spark = true }, 10), 0, "reduced motion drops spark layers")
		end
		expect(fullLive <= FxCore.LIVE_PER_EFFECT, name .. " live " .. fullLive)
		expect(lowLive <= fullLive, name .. " Low is not heavier than Full")
	end
end)

test("pooled mesh keys named in KingAntFx exist in FxMeshes", function()
	local source = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Effects/Boss/KingAntFx"]
	expect(source ~= nil, "KingAntFx source readable")
	local seen = 0
	for key in string.gmatch(source, '"([%w_]+)"') do
		if string.find(key, "^Fx_") or string.find(key, "^FxShared_") or string.find(key, "^W2_") then
			seen += 1
			expect(FxMeshes[key] ~= nil, "mesh " .. key)
		end
	end
	expect(seen >= 10, "the runtime names its meshes")
end)

test("Feel calls are known, capped and use real presets", function()
	local function check(list, where)
		for _, call in list or {} do
			expect(FEEL_NAMES[call[1]], where .. " feel call " .. tostring(call[1]))
			if call[1] == "Shake" then
				expect(call[2] > 0 and call[2] <= 0.5, where .. " shake " .. call[2] .. " within the per-beat cap")
			elseif call[1] == "HitStop" then
				expect(call[2] >= 1 and call[2] <= 18, where .. " hit stop frames (300 ms cap = 18 frames)")
			elseif call[1] == "Play" then
				expect(PRESETS[call[2]], where .. " preset " .. tostring(call[2]))
			end
		end
	end
	for id, b in Data.Beats do
		for _, name in BEATS do
			check(b[name].Feel, id .. "." .. name)
		end
	end
	for name, m in Data.Moments do
		check(m.Feel, name)
	end
	for name, o in Data.Objects do
		for key, list in o.Feel do
			check(list, name .. "." .. key)
		end
	end
	expect(Data.Moments.Death.Feel[1][2] == "BossDeath", "death plays the BossDeath preset")
	expect(
		Data.Moments.Phase2.Feel[1][2] == "PhaseChange" and Data.Moments.Phase3.Feel[1][2] == "PhaseChange",
		"phases play PhaseChange"
	)
end)

test("objects: hits match the library, part budgets hold, layer sets exist", function()
	for _, id in { "BroodSac", "Chrysalis" } do
		local obj = Lib.Abilities[id].Object
		local def = Data.Objects[obj.Kind]
		expect(def ~= nil, obj.Kind .. " has a look")
		expectEq(def.Hits, obj.Hits, obj.Kind .. " hits")
		expect(Data.Layers[def.Layers] and Data.Layers[def.Break], obj.Kind .. " layer sets")
		expect(Registry.Objects[obj.Kind] == "KingAntFx", obj.Kind .. " routed to KingAntFx")
		-- parts: body + core + decoration + 1..2 floor rings
		local parts = 2
			+ (def.Veins or 0)
			+ (def.Bands or 0)
			+ (def.Seams or 0)
			+ (if obj.Kind == "EggSac" then 8 + 1 else 2 + 7)
		expect(
			parts <= Data.Budget.ObjectParts,
			obj.Kind .. " uses " .. parts .. " pooled parts, budget " .. Data.Budget.ObjectParts
		)
	end
	expect(
		Data.Objects.EggSac.Body.X <= 6 and Data.Objects.EggSac.Body.Y < 8,
		"egg sac is under 1 cell (about 5 studs) wide (mockup 30/15/08)"
	)
	expect(
		Data.Objects.Chrysalis.Body.X <= 6 and Data.Objects.Chrysalis.Body.Y > 7 and Data.Objects.Chrysalis.Body.Y <= 10,
		"chrysalis is about 1 cell wide x 1.5 cells tall (mockup 24/12/18)"
	)
	expect(
		Data.Layers.SacIdle[1].window[2] <= 9.5 and Data.Layers.CocoonIdle[1].window[2] <= 10,
		"idle motes end with the object"
	)
end)

test("the registry routes every ability, object kind and the W1B1 look to KingAntFx", function()
	for _, id in Data.Abilities do
		expectEq(Registry.Abilities[id], "KingAntFx", id)
	end
	expectEq(Registry.Objects.EggSac, "KingAntFx", "EggSac")
	expectEq(Registry.Objects.Chrysalis, "KingAntFx", "Chrysalis")
	expectEq(Registry.Bosses[Data.Look], "KingAntFx", "boss look")
end)

test("boss scale follows the measured height and stays sane", function()
	expectEq(Data.Scale(52), 1, "52 studs = 1")
	expectEq(Data.Scale(104), 2, "2x boss")
	expectEq(Data.Scale(nil), 1, "unknown = 1")
	expectEq(Data.Scale(0), 1, "zero = 1")
	expect(Data.Scale(0.1) >= 0.25 and Data.Scale(9999) <= 3, "clamped")
end)

test("object pop overshoots then settles; wobble speeds up toward the hatch", function()
	local egg = Data.Objects.EggSac.Pop
	expectNear(Data.PopScale(egg, 0), 0.8, 1e-9, "starts at 0.8")
	expectNear(Data.PopScale(egg, egg[4] * 0.6), 1.1, 1e-9, "peaks at 1.1")
	expectNear(Data.PopScale(egg, egg[4]), 1.0, 1e-9, "settles at 1")
	expectNear(Data.PopScale(Data.Objects.Chrysalis.Pop, 0), 0, 1e-9, "the cocoon closes from nothing")
	local hz, deg = Data.Objects.EggSac.WobbleHz, Data.Objects.EggSac.WobbleDeg
	local function crossings(a, b)
		local n, prev = 0, Data.Wobble(a, 9, hz, deg)
		for i = 1, 400 do
			local v = Data.Wobble(a + (b - a) * i / 400, 9, hz, deg)
			if (v >= 0) ~= (prev >= 0) then
				n += 1
			end
			prev = v
		end
		return n
	end
	expect(crossings(7, 9) > crossings(0.2, 2.2), "more swings per second near the hatch")
	local peak = 0
	for i = 0, 900 do
		peak = math.max(peak, math.abs(Data.Wobble(i / 100, 9, hz, deg)))
	end
	expect(peak <= deg + 1e-9 and peak > deg * 0.5, "roll stays within +-8 degrees")
end)

test("phases open at 34% and 67% of the HP lost", function()
	expectEq(Data.PhaseOf(100, 100), 1, "full")
	expectEq(Data.PhaseOf(67, 100), 1, "33% lost")
	expectEq(Data.PhaseOf(66, 100), 2, "34% lost")
	expectEq(Data.PhaseOf(34, 100), 2, "66% lost")
	expectEq(Data.PhaseOf(33, 100), 3, "67% lost")
	expectEq(Data.PhaseOf(0, 100), 3, "dead")
	expectEq(Data.PhaseOf(5, 0), 1, "no max = 1")
end)

test("a lifted enemy rises, bobs, and drops back to the ground", function()
	expectEq(Data.Hover(0, 2.6, 1.5, 0.12), 0, "not started")
	expectEq(Data.Hover(2.6, 2.6, 1.5, 0.12), 0, "landed")
	expect(math.abs(Data.Hover(1.0, 2.6, 1.5, 0.12) - 1.5) < 0.2, "hovers near 1.5 studs")
	expect(Data.Hover(2.55, 2.6, 1.5, 0.12) < Data.Hover(2.4, 2.6, 1.5, 0.12), "the landing drop is monotone")
	for i = 1, 260 do
		local y = Data.Hover(i / 100, 2.6, 1.5, 0.12)
		expect(y >= -0.2 and y <= 2.2, "stays in range at " .. i / 100)
	end
end)

test("pairs, Also cells, cracks, arcs and pulse rate", function()
	local pairs3 = Data.Pairs({ 3, 8, 12, 5, 9 })
	expectEq(#pairs3, 2, "an odd tail is ignored")
	expectEq(pairs3[2][1], 12, "second pair")
	expectEq(#Data.Pairs(nil), 0, "nil")
	local also = { Also = { { Op = "Haste", Seconds = 6 }, { Op = "Swap", Cells = { 1, 2, 3, 4 } } } }
	expectEq(#Data.AlsoCells(also, "Swap"), 4, "swap cells found")
	expectEq(#Data.AlsoCells(also, "Nope"), 0, "missing op")
	expectEq(#Data.AlsoCells(nil, "Swap"), 0, "nil info")
	expectEq(Data.CracksShown(4, 4, 8), 0, "intact: no cracks")
	expectEq(Data.CracksShown(3, 4, 8), 2, "one hit: a quarter of them")
	expectEq(Data.CracksShown(0, 4, 8), 8, "all at the last hit")
	local last = -1
	for _, u in { 0, 0.25, 0.5, 0.75, 1 } do
		local f = Data.ArcAlong(2, 3, u)
		expect(f >= 0.05 and f <= 0.95, "arc stays on the lane")
		expect(f ~= last, "arcs move")
		last = f
	end
	expectEq(Data.PulseHz(0), 2, "2 Hz")
	expectEq(Data.PulseHz(1), 4, "4 Hz")
	expectEq(Data.PulseHz(7), 4, "clamped")
	local meta = getmetatable(Vector3.zero)
	meta.Lerp = function(a, b, t)
		return Vector3.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
	end
	local a, b = Vector3.new(0, 0, 0), Vector3.new(10, 0, 0)
	expectNear(Data.ArcPoint(a, b, 0.5, 2.6).Y, 2.6, 1e-9, "arc peaks at the middle")
	expectEq(Data.ArcPoint(a, b, 0, 2.6).Y, 0, "starts on the ground")
	expectEq(Data.ArcPoint(a, b, 1, 2.6).X, 10, "ends on the partner")
end)

test("the King Ant palette is the owner's (green and lilac life, blood red sting, silk and sand)", function()
	for _, key in
		{
			"Green",
			"Lilac",
			"Blood",
			"Frenzy",
			"Silk",
			"Sand",
			"Gale",
			"Lift",
			"Devour",
			"Eye",
			"Wing",
			"Body",
			"Plate",
		}
	do
		expect(Data.Palette[key] ~= nil, key)
	end
	expectNear(Data.Palette.Green.G, 0xE0 / 255, 1e-6, "acid green #7BE06A")
	expectNear(Data.Palette.Frenzy.R, 1, 1e-6, "frenzy red #FF3040")
end)

-- ===== kit replay: the layer sets are the dumped kit effects, not hand-made look-alikes =====
local ABILITY_SETS = {
	WingGale = { "GaleInhale", "GaleSweep", "GaleRing", "SwapLand", "SilenceHit", "SilenceShatter" },
	BroodSac = { "SacSpitGather", "GooLand", "SacIdle", "SacBreak", "SacHatch" },
	Chrysalis = { "SilkSpiral", "CocoonClose", "CocoonIdle", "CocoonBreak", "RegenAura", "HealTick" },
	Updraft = { "WindRise", "UpArrow", "LiftArrows", "LandShock", "RushTrail" },
	Devour = { "DevourInhale", "DevourBite", "AntPop" },
	HiveFrenzy = { "FrenzyCrouch", "FrenzyBrake", "FrenzyShock", "HasteAura" },
	Moments = {
		"Entrance",
		"Idle",
		"IdleRage",
		"EyeGlow",
		"WingBuzz",
		"RoarRing",
		"RoarRingRage",
		"Phase2Hold",
		"Phase3Hold",
		"DeathBurst",
		"DeathDissolve",
		"CoinGlints",
	},
}

test("every ability and moment replays kit layer sets, each with layers", function()
	for group, names in ABILITY_SETS do
		for _, name in names do
			local set = Data.Layers[name]
			expect(set ~= nil and #set >= 1, group .. " " .. name .. " exists")
		end
	end
	for _, dump in
		{
			"Wind01",
			"Wind01Beams",
			"Wind02",
			"Tornado01",
			"BigCrack01",
			"Crack01",
			"Pull",
			"BloodPunch01",
			"TechSphere",
			"ShieldBreak01",
		}
	do
		local d = Data.KitDumps[dump]
		expect(d ~= nil and #d.Emitters >= 2 and type(d.Kit) == "string", dump .. " dump present")
		for _, em in d.Emitters do
			expect(FxCore.EMITTER_TEXTURES[em.tex] ~= nil, dump .. " " .. em.n .. " texture key " .. tostring(em.tex))
			expect(
				#em.size >= 2 and #em.transp >= 2 and #em.color >= 2,
				dump .. " " .. em.n .. " keeps its size / transparency / colour key points"
			)
		end
	end
end)

test("a replayed layer keeps the kit's keypoints, lifetime and timing (scaled by s only)", function()
	local d = Data.KitDumps.Wind01
	local em = d.Emitters[1] -- Wind2: 11 size keys, life 0.3, speed 15, drag 5, EmitCount 5
	local l = Data.Replay.layer(d, "Wind2", { s = 2 })
	expectEq(#l.size, #em.size, "all 11 size keys kept")
	expectNear(l.size[11][2], em.size[11][2] * 2, 1e-9, "size scaled by s")
	expectEq(l.lifetime, 0.3, "lifetime kept")
	expectEq(l.speed, 30, "speed scaled")
	expectEq(l.drag, 5, "drag kept")
	expectEq(l.burst, 5, "EmitCount is the burst")
	expectEq(l.orientation, "FacingCamera", "orientation kept")
	local ent = Data.Layers.Entrance -- the landing thorn ring opens at the 1.0 s Land beat, after the hex cracks
	expect(ent[4].at > ent[1].at, "entrance beats are ordered (cracks, then the thorn ring)")
	local crack = Data.Replay.layer(Data.KitDumps.Crack01, "Floor1", { s = 1 })
	expectEq(crack.burst, 2, "Crack-01 Floor1 EmitCount 2")
	expectEq(crack.lifetime, 0.4, "Crack-01 Floor1 life 0.4")
	local big = Data.Replay.layer(Data.KitDumps.BigCrack01, "Ash1", { s = 1 })
	expectEq(big.rate, 100, "Big-Crack Ash1 Rate 250 is clamped to 100")
	local noted = false
	for _, n in Data.Replay.Clamps do
		if string.find(n, "Ash1 rate 250", 1, true) then
			noted = true
		end
	end
	expect(noted, "the clamp is recorded")
end)

-- Roblox rejects a Number/ColorSequence unless the first key is t=0, the last t=1 and the times never decrease (FxLib.seqKeys feeds them as written).
local function badKeys(keys: any): string?
	if type(keys) ~= "table" then
		return nil
	end
	if type(keys[1]) ~= "table" or type(keys[1][1]) ~= "number" then
		return nil -- a plain Color3 (not a key list)
	end
	if keys[1][1] ~= 0 then
		return "first key t=" .. tostring(keys[1][1])
	end
	if keys[#keys][1] ~= 1 then
		return "last key t=" .. tostring(keys[#keys][1])
	end
	for i = 2, #keys do
		if keys[i][1] < keys[i - 1][1] then
			return "keys out of order"
		end
	end
	return nil
end

test(
	"every King Ant layer's size / transparency / color sequence is valid for Roblox (t=0 first, t=1 last, ascending)",
	function()
		local checked = 0
		for name, layers in Data.Layers do
			for i, layer in layers do
				for _, field in { "size", "transparency", "color", "squash" } do
					local why = badKeys(layer[field])
					expect(why == nil, name .. "[" .. i .. "]." .. field .. ": " .. tostring(why))
					checked += 1
				end
			end
		end
		expect(checked > 0, "checked something")
	end
)

test("the arena cap fits the 30 x 18 board and the boss scale constant matches the 15-stud boss", function()
	expect(Data.ArenaCap <= 28, "arena cap is inside the board")
	expectNear(
		Data.Scale(Worlds.TargetHeight.Boss),
		15 / 52,
		1e-9,
		"Scale(15) is the KB the flat() boss option divides by"
	)
	for name in Data.BossScaled do
		expect(Data.Layers[name] ~= nil, name .. " is a layer set")
	end
end)
