-- World 1 Commons batch 2: C04 Venomfang and C05 Deadeye overhaul VFX (docs/DICE_VFX_W1_COMMONS2_TEXTURES.md).
-- Checks: schema-2 profile validity on every tier (DiceVfxLogic.validate), the brief's beat set, <= 3 roles per beat, the
-- hard caps (lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters, ~150 live), curve-free alpha/size key lists start at
-- t = 0 and end at t = 1, ability beat names cite a move id of Shared.Movesets (id or id_suffix), texture keys resolve (new keys
-- carry no upload yet), clips exist and validate, ornament entries validate. Not covered (needs Studio): how any beat looks, the
-- attach offsets and axis signs, the ornament model part names.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local Orn = require(Effects.Dice.OrnamentData)
local Movesets = require(Shared.Movesets)

local NEW_TEX =
	{ "FxTex_C04_Drop", "FxTex_C04_FangFlash", "FxTex_ArrowStreak", "FxTex_C05_RuneCircle", "FxTex_C05_LensFlare" }
local EXPECT = {
	C04 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = { "rend", "pair", "orbit", "orbit_motes" },
		clips = { "C04_idle", "C04_fire", "C04_cast" },
	},
	C05 = {
		flat = { "idle", "fire", "flight", "merge", "summon" },
		abilities = { "mark", "last", "last_fall", "last_land", "pierce" },
		clips = { "C05_idle", "C05_fire", "C05_cast" },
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

	test(id .. ": <= 3 roles per beat, <= 6 emitters, emitter caps and key lists", function()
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

	test(id .. ": clips idle / fire / cast exist, validate and carry a die track (orn optional)", function()
		for _, key in want.clips do
			local clip = clips[key]
			expect(clip ~= nil, "clip " .. key)
			expectEq(FxAnimLogic.validate(clip), nil, key)
			expect(clip.Tracks.die, key .. ": die track (orn optional, charms removed O-030)")
		end
		expectEq(clips[id .. "_idle"].Loop, true, "idle loops")
		expect(clips[id .. "_fire"].Duration <= 0.4 and clips[id .. "_cast"].Duration <= 0.6, "fire / cast durations")
	end)

	test(id .. ": ornament entry validates (OrnamentData.validate)", function()
		local spec = Orn.get(id)
		if spec == nil then
			return -- charm removed (O-030): no ornament entry
		end
		expectEq(#Orn.validate(id, spec), 0, table.concat(Orn.validate(id, spec), "; "))
		expectEq(spec.model, id .. "_orn")
	end)
end

test("the five new sprite keys are registered and still wait for their upload", function()
	for _, key in NEW_TEX do
		expect(FxTextures[key] ~= nil, key .. " registered")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves in FxCore (engine fallback until uploaded)")
	end
end)

test("every texture the two profiles use resolves", function()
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

test("C04 / C05 idle stay at <= 6 live particles (O-031 Common cap)", function()
	expect(Logic.estimate(require(Effects.Dice.Profiles.C04).beats.idle, "Full").live <= 6, "C04 idle")
	expect(Logic.estimate(require(Effects.Dice.Profiles.C05).beats.idle, "Full").live <= 6, "C05 idle")
end)

test("C04 lane mist (orbit) holds <= 24 particles, Low <= 12", function()
	local beat
	for _, b in require(Effects.Dice.Profiles.C04).beats.ability do
		if b.name == "orbit" then
			beat = b
		end
	end
	expect(Logic.estimate(beat, "Full").live <= 24, "Full")
	expect(Logic.estimate(beat, "Low").live <= 12, "Low")
end)
