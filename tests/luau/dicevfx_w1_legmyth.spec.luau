-- World 1 Legendary and Mythic: L02 Warchant, M01 Dreadwing overhaul VFX (docs/DICE_VFX_W1_LEGMYTH_TEXTURES.md).
-- Checks: schema-2 validity on every tier (DiceVfxLogic.validate), the brief's beat set, <= 3 roles per beat, hard caps
-- (lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters), key lists from t = 0 to t = 1, ability beat names cite a move id of
-- Shared.Movesets, texture keys resolve, idle live budgets, clips, ornament entries (Legendary / Mythic size and tris caps).
-- Not covered (needs Studio): how any beat looks, attach offsets and axis signs, ornament part names, the inward sphere shape radius, the decal look.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local Orn = require(Effects.Dice.OrnamentData)
local Movesets = require(Shared.Movesets)

local NEW_TEX = {
	"FxTex_GravitySpoke",
	"FxTex_DreadMark",
	"FxTex_FlameStream",
	"FxTex_FlameCrown",
	"FxTex_DreadSpikeRing",
	"FxTex_WarChantRing",
	"FxTex_HellPillar",
}
local EXPECT = {
	L02 = {
		abilities = {
			"crush",
			"chant",
			"pyre",
			"pyre_loop",
			"collapse",
			"collapse_blast",
			"collapse_orb",
			"collapse_hellfire",
			"blast",
		},
		loops = { pyre_loop = true },
		idle = 20,
		clips = { "L02_idle", "L02_fire", "L02_cast" },
	},
	M01 = {
		abilities = {
			"breath",
			"contagion",
			"contagion_mark",
			"terror",
			"terror_loop",
			"wyrm",
			"roar",
			"roar_crown",
			"roar_mark",
			"roar_mark_boss",
			"roar_howl",
		},
		loops = { terror_loop = true },
		idle = 28,
		clips = { "M01_idle", "M01_fire", "M01_cast" },
	},
}
for _, want in EXPECT do
	want.orn = true
end

local function eachBeat(profile, f)
	for _, entry in Logic.beatList(profile) do
		f(entry.name, entry.beat)
	end
end

-- Ruling O-029 (docs/DICE_OVERHAUL_STATE.md): Legendary / Mythic / Secret ULTIMATE (Tap / pip-7) beats may use 4 roles.
local ULTIMATE = {
	["L02:ability[5]"] = true, -- collapse (Tap capstone: gravity well)
	["L02:ability[6]"] = true, -- collapse_blast
	["L02:ability[8]"] = true, -- collapse_hellfire
	["M01:ability[7]"] = true, -- roar (capstone)
	["M01:ability[8]"] = true, -- roar_crown
	["M01:ability[11]"] = true, -- roar_howl
}
local function roles(beat)
	local set, n = {}, 0
	for _, l in beat.layers do
		if not set[l.role] then
			set[l.role] = true
			n += 1
		end
	end
	return n
end

local function ascending(keys, where)
	expectEq(keys[1][1], 0, where .. ": first key at t = 0")
	expectEq(keys[#keys][1], 1, where .. ": last key at t = 1")
end

for id, want in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": validates on every tier (schema, textures, caps, Low rules)", function()
		expectEq(Logic.validate(id, profile), nil)
	end)

	test(id .. ": has the briefed beats in the declared order", function()
		for _, name in { "idle", "fire", "flight", "merge", "summon" } do
			expect(profile.beats[name] ~= nil, "beat " .. name)
		end
		expect(profile.beats.hit and profile.beats.hit.heavy and profile.beats.hit.boss, "hit variants")
		for i, name in want.abilities do
			expectEq(profile.beats.ability[i].name, name, "ability[" .. i .. "]")
		end
		expectEq(#profile.beats.ability, #want.abilities)
	end)

	test(id .. ": <= 3 roles per beat, <= 6 emitters, emitter caps and key lists", function()
		eachBeat(profile, function(name, beat)
			expect(
				roles(beat) <= Logic.roleCap(id, ULTIMATE[id .. ":" .. name]),
				name .. ": " .. roles(beat) .. " roles"
			)
			local emitters = 0
			for _, l in beat.layers do
				if l.kind == "emitter" then
					emitters += 1
					expect((l.lifetime or 1) <= 2, name .. "/" .. l.id .. ": lifetime <= 2 s")
					expect((l.rate or 0) <= 100, name .. "/" .. l.id .. ": rate <= 100")
					expect((l.count or 0) <= 40, name .. "/" .. l.id .. ": burst <= 40")
				end
				for _, f in { "alpha_keys", "size_keys" } do
					if l[f] then
						ascending(l[f], name .. "/" .. l.id .. "." .. f)
					end
				end
			end
			expect(emitters <= FxCore.EMITTERS_PER_EFFECT, name .. ": emitters")
			expect(beat.dur_ms <= 4000, name .. ": beat length")
			for _, q in { "Full", "Low" } do
				if name == "idle" then -- idle has its own per-rarity cap (O-031), tested below
					break
				end
				local cap = if q == "Low" then 15 else 30
				expect(Logic.estimate(beat, q).live <= cap, name .. ": live over " .. cap .. " on " .. q)
			end
		end)
	end)

	test(id .. ": idle live budget <= " .. want.idle, function()
		expect(Logic.estimate(profile.beats.idle, "Full").live <= want.idle, "idle live")
	end)

	test(id .. ": ability beat names cite a move id of the moveset", function()
		local def = Movesets.Dice[id]
		local ids = {}
		for _, m in def.moves do
			ids[m.id] = true
		end
		if def.capstone then
			for _, m in def.capstone.moves do
				ids[m.id] = true
			end
		end
		for _, b in profile.beats.ability do
			local base = b.name
			while not ids[base] and base:find("_", 1, true) do
				base = base:match("^(.*)_[^_]*$")
			end
			expect(ids[base], b.name .. " does not cite a " .. id .. " move id")
		end
		for move, list in profile.moveBeats do
			expect(ids[move], "moveBeats names unknown move " .. move)
			for _, i in list do
				expect(profile.beats.ability[i] ~= nil, move .. ": index " .. i)
			end
		end
	end)

	if want.clips then
		test(id .. ": clips idle / fire / cast validate and carry die + orn tracks", function()
			local clips = require(Effects.Dice.ClipData[id])
			for _, key in want.clips do
				expect(clips[key] ~= nil, "clip " .. key)
				expectEq(FxAnimLogic.validate(clips[key]), nil, key)
				expect(clips[key].Tracks.die and clips[key].Tracks.orn, key .. ": die and orn tracks")
			end
			expectEq(clips[id .. "_idle"].Loop, true, "idle loops")
			expect(clips[id .. "_fire"].Duration <= 0.4 and clips[id .. "_cast"].Duration <= 0.6, "durations")
		end)
	end

	test(id .. ": ornament entry " .. (if want.orn then "validates" else "absent (no floating object)"), function()
		local spec = Orn.get(id)
		if want.orn then
			expect(spec ~= nil, "DATA." .. id)
			expectEq(#Orn.validate(id, spec), 0, table.concat(Orn.validate(id, spec), "; "))
			expectEq(spec.model, id .. "_orn")
		else
			expectEq(spec, nil)
		end
	end)
end

test("the new sprite keys are registered and wait for their upload", function()
	for _, key in NEW_TEX do
		expect(FxTextures[key] ~= nil, key .. " registered")
		expect(FxTextures[key].Texture ~= nil, key .. " is uploaded")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves in FxCore (engine fallback)")
	end
end)

test("every texture the four profiles use resolves", function()
	for id in EXPECT do
		eachBeat(require(Effects.Dice.Profiles[id]), function(name, beat)
			for _, l in beat.layers do
				if l.texture then
					expect(FxCore.EMITTER_TEXTURES[l.texture] ~= nil, id .. " " .. name .. ": " .. l.texture)
				end
			end
		end)
	end
end)

for id, want in EXPECT do
	test(id .. ": hang beats are 2 s loops, every other ability beat is <= 2 s", function()
		for _, b in require(Effects.Dice.Profiles[id]).beats.ability do
			if want.loops[b.name] then
				expect(b.loop == true and b.dur_ms == 2000, b.name .. " is a 2 s loop beat")
			else
				expect(not b.loop and b.dur_ms <= 2000, b.name .. " is a one-shot <= 2 s")
			end
		end
	end)

	test(id .. ": ornament uses the Legendary+ size and tris caps (real asset is over the Epic cap)", function()
		local spec = Orn.get(id)
		expect(spec.size > Orn.MAX_SIZE and spec.size <= Orn.MAX_SIZE_BIG, "size between the Epic and Legendary+ caps")
		expect(spec.tris ~= nil and spec.tris <= Orn.MAX_TRIS_BIG, "tris within the 800 budget")
	end)
end

-- Per-ability identity (owner rule 2026-12-17: every ability its own visual, ultimates a multi-beat spectacle).
local DiceMoves = require(Effects.Dice.DiceMoves)
local UltFeel = require(Effects.Dice.UltFeel)
local SHARED_OK = { -- deliberate variants of another beat (loop / boss / second half of a chain)
	terror_loop = true,
	pyre_loop = true,
	roar_mark_boss = true,
	collapse_orb = true,
}
local ULT_MOVES = { M01 = "roar", L02 = "collapse" }

local function textureSet(beat)
	local set, list = {}, {}
	for _, l in beat.layers do
		if l.texture and not set[l.texture] then
			set[l.texture] = true
			table.insert(list, l.texture)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

for id in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])
	test(id .. ": every ability beat has its own texture recipe and no layer id is recycled", function()
		local seen, ids = {}, {}
		for _, b in profile.beats.ability do
			local sig = textureSet(b)
			if not SHARED_OK[b.name] then
				expect(seen[sig] == nil, b.name .. " repeats the texture recipe of " .. tostring(seen[sig]))
				seen[sig] = b.name
			end
			for _, l in b.layers do
				expect(ids[l.id] == nil, l.id .. " recycled between " .. tostring(ids[l.id]) .. " and " .. b.name)
				ids[l.id] = b.name
			end
		end
	end)

	test(id .. ": every beat index of moveBeats is routed by DiceMoves.MAP", function()
		local routed = {}
		for move, steps in DiceMoves.MAP[id] do
			for _, step in steps do
				routed[step.idx] = true
				if step.boss then
					routed[step.boss] = true
				end
			end
			expect(profile.moveBeats[move] ~= nil, "MAP move " .. move .. " has moveBeats")
		end
		for move, list in profile.moveBeats do
			for _, i in list do
				expect(routed[i] ~= nil, move .. ": beat " .. i .. " unrouted")
			end
		end
	end)

	test(id .. ": hit normal / heavy / boss differ in layer recipe", function()
		local h = profile.beats.hit
		expect(#h.heavy.layers > #h.normal.layers, "heavy adds a layer")
		expect(#h.boss.layers > #h.heavy.layers, "boss adds another")
	end)
end

test("the ultimates of M01 and L02 route a Feel accent with a restrained recipe", function()
	for id, move in ULT_MOVES do
		local name = nil
		for _, step in DiceMoves.MAP[id][move] do
			name = name or step.feel
		end
		expect(name ~= nil, id .. "." .. move .. " has a feel step")
		local r = UltFeel.recipe(name)
		expect(r ~= nil and r.trauma <= 0.35 and math.abs(r.punch) <= 3, name .. " recipe within the restrained caps")
	end
end)
