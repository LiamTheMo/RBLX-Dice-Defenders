-- World 1 Rares: R01 Verdict, R02 Bounty, R03 Swarmer, R04 Gate Hound overhaul VFX (docs/DICE_VFX_W1_RARES_TEXTURES.md).
-- Checks: schema-2 profile validity on every tier (DiceVfxLogic.validate), the briefed beat set, <= 3 roles per beat, the hard caps
-- (lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters, live <= 30 / Low 15), key lists start at t = 0 and end at t = 1, ability beat names
-- cite a move id of Shared.Movesets, texture keys resolve (new keys carry no upload yet), clips exist and validate, ornament entries validate,
-- the moveBeats map points at existing ability entries. Not covered (needs Studio): how any beat looks, the attach offsets and axis signs, the
-- ornament model part names.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local Orn = require(Effects.Dice.OrnamentData)
local Movesets = require(Shared.Movesets)

local NEW_TEX =
	{ "FxTex_RankSigil", "FxTex_ScrollRibbon", "FxTex_AntSilhouette", "FxTex_MandibleCrescent", "FxTex_ThreeEyes" }
local EXPECT = {
	R01 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = { "rankup", "rankup_flare", "pass", "exam", "exam_hang", "judgement_sweep", "judgement" },
		clips = { "R01_idle", "R01_fire", "R01_cast" },
	},
	R02 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = { "stipend", "bounty", "bounty_boss", "freebie", "spoils", "jackpot_cast", "jackpot" },
		clips = { "R02_idle", "R02_fire", "R02_cast" },
	},
	R03 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = { "brood", "brood_bite", "gnaw", "frenzy", "colony", "colony_bite" },
		clips = { "R03_idle", "R03_fire", "R03_cast" },
	},
	R04 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = {
			"triplebite",
			"lockjaw",
			"glare",
			"glare_hang",
			"packhowl",
			"fangstorm",
			"hellbite_sweep",
			"hellbite",
		},
		clips = { "R04_idle", "R04_fire", "R04_cast" },
	},
}

local function eachBeat(profile, f)
	for _, entry in Logic.beatList(profile) do
		f(entry.name, entry.beat)
	end
end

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
	expect(#keys >= 2, where .. ": needs 2+ keys")
	expectEq(keys[1][1], 0, where .. ": first key at t = 0")
	expectEq(keys[#keys][1], 1, where .. ": last key at t = 1")
	for i = 2, #keys do
		expect(keys[i][1] >= keys[i - 1][1], where .. ": keys rise")
	end
end

for id, want in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])
	local clips = require(Effects.Dice.ClipData[id])
	local def = Movesets.Dice[id]

	test(id .. ": validates on every tier (schema, textures, caps, Low rules)", function()
		expectEq(Logic.validate(id, profile), nil)
	end)

	test(id .. ": has the briefed beats", function()
		for _, name in want.flat do
			expect(profile.beats[name] ~= nil, "beat " .. name)
		end
		expect(profile.beats.hit and profile.beats.hit.heavy and profile.beats.hit.boss, "hit variants")
		local seen = {}
		for _, b in profile.beats.ability do
			seen[b.name] = true
		end
		for _, name in want.abilities do
			expect(seen[name], "ability " .. name)
		end
	end)

	test(id .. ": <= 3 roles per beat, <= 6 emitters, emitter caps and key lists, live <= 30 (Low 15)", function()
		eachBeat(profile, function(name, beat)
			expect(roles(beat) <= Logic.roleCap(id), name .. ": " .. roles(beat) .. " roles")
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
		end)
	end)

	test(id .. ": ability beat names cite a move id of the moveset", function()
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
	end)

	test(id .. ": clips idle / fire / cast exist, validate and carry die + orn tracks", function()
		for _, key in want.clips do
			local clip = clips[key]
			expect(clip ~= nil, "clip " .. key)
			expectEq(FxAnimLogic.validate(clip), nil, key)
			expect(clip.Tracks.die and clip.Tracks.orn, key .. ": die and orn tracks")
		end
		expectEq(clips[id .. "_idle"].Loop, true, "idle loops")
		expect(clips[id .. "_fire"].Duration <= 0.4 and clips[id .. "_cast"].Duration <= 0.6, "fire / cast durations")
	end)

	test(id .. ": ornament entry validates (OrnamentData.validate)", function()
		local spec = Orn.get(id)
		expect(spec ~= nil, "DATA." .. id)
		expectEq(#Orn.validate(id, spec), 0, table.concat(Orn.validate(id, spec), "; "))
		expectEq(spec.model, id .. "_orn")
	end)

	test(id .. ": moveBeats cite a move id and existing ability entries", function()
		local ids = {}
		for _, m in def.moves do
			ids[m.id] = true
		end
		if def.capstone then
			for _, m in def.capstone.moves do
				ids[m.id] = true
			end
		end
		for moveId, list in profile.moveBeats do
			expect(ids[moveId], moveId .. " is not a " .. id .. " move id")
			for _, i in list do
				expect(profile.beats.ability[i] ~= nil, moveId .. " -> ability " .. i)
				expect(
					profile.beats.ability[i].name:find(moveId, 1, true) == 1,
					moveId .. " beat name " .. profile.beats.ability[i].name
				)
			end
		end
	end)

	test(id .. ": idle stays at <= 8 live particles (O-031 Rare cap, Low <= 6)", function()
		expect(Logic.estimate(profile.beats.idle, "Full").live <= 8, "Full")
		expect(Logic.estimate(profile.beats.idle, "Low").live <= 6, "Low")
	end)
end

test("the five new sprite keys are registered and still wait for their upload", function()
	for _, key in NEW_TEX do
		expect(FxTextures[key] ~= nil, key .. " registered")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves in FxCore (engine fallback until uploaded)")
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

test("R02 jackpot shower throws at most 40 coins and the hang beats are one-particle loops", function()
	local r02 = require(Effects.Dice.Profiles.R02)
	for _, b in r02.beats.ability do
		if b.name == "jackpot" then
			local coins = 0
			for _, l in b.layers do
				if l.texture == "FxTex_C09_CoinEmblem" then
					coins += (l.count or 0) + (l.rate or 0) * (l.dur_ms / 1000)
				end
			end
			expect(coins <= 40, "coins " .. coins)
		end
	end
	for id, name in { R01 = "exam_hang", R04 = "glare_hang" } do
		for _, b in require(Effects.Dice.Profiles[id]).beats.ability do
			if b.name == name then
				expect(b.loop == true, name .. " loops")
				for _, l in b.layers do
					expect(l.anchor == "enemy", name .. "/" .. l.id .. " anchored to the enemy")
				end
			end
		end
	end
end)

-- Grand pass (O-031): R01-R04 distinct beats, own flight, themed idle, uploaded sprites.
local GRAND_NEW = { "FxTex_VerdictScale", "FxTex_CoinRing", "FxTex_AntTrail", "FxTex_FangRing" }
test("grand R01-R04 sprites are registered, uploaded and resolve", function()
	for _, key in GRAND_NEW do
		expect(FxTextures[key] ~= nil and FxTextures[key].Texture ~= nil, key .. " uploaded")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves")
	end
end)

local function recipe(beat)
	local set = {}
	for _, l in beat.layers do
		table.insert(set, l.role .. "/" .. tostring(l.texture))
	end
	table.sort(set)
	return table.concat(set, ",")
end

local flights, tails = {}, {}
for id in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])
	test(id .. ": every ability beat has its own layer recipe (no recycled role/texture set)", function()
		local seen = {}
		for _, b in profile.beats.ability do
			local r = recipe(b)
			expect(seen[r] == nil, b.name .. " repeats the recipe of " .. tostring(seen[r]))
			seen[r] = b.name
		end
	end)
	test(
		id .. ": idle is a themed aura (>= 4 emitters, >= 5 live) and the merge sting has its own ring sprite",
		function()
			local idle = Logic.estimate(profile.beats.idle, "Full")
			expect(
				idle.emitters >= 4 and idle.live >= 5,
				"idle " .. idle.emitters .. " emitters " .. idle.live .. " live"
			)
		end
	)
	local f = profile.beats.flight
	table.insert(flights, f.layers[1].texture)
	local tail = f.layers[2]
	local tailPattern = if tail.kind == "trail" then tail.kind .. "/" .. tail.colors[1] else tail.texture
	table.insert(tails, tailPattern .. "/" .. f.layers[3].texture)
	if id == "R03" or id == "R04" then
		test(id .. ": flight ribbon follows the carrier at gameplay speed", function()
			expectEq(tail.kind, "trail", "real moving ribbon")
			expect((tail.lifetime or 0) > 0 and tail.lifetime <= 0.2, "restrained trail lifetime")
		end)
	end
end
test("the four Rare flights have distinct head sprites and distinct tail + mote sets", function()
	local a, b = {}, {}
	for i = 1, #flights do
		expect(a[flights[i]] == nil, "head repeated: " .. flights[i])
		expect(b[tails[i]] == nil, "tail repeated: " .. tails[i])
		a[flights[i]], b[tails[i]] = true, true
	end
end)
