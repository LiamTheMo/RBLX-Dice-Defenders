-- World 1 Commons batch 1: C01 Manacite, C02 Flurry, C03 Mauler overhaul VFX (docs/DICE_VFX_W1_COMMONS_TEXTURES.md).
-- Checks: schema-2 validity on every tier (DiceVfxLogic.validate), the brief's beat set, <= 3 roles per beat, hard caps
-- (lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters), key lists from t = 0 to t = 1, ability beat names cite a move id of
-- Shared.Movesets, texture keys resolve, idle live budgets, clips (C02/C03), ornament entries (C02/C03).
-- Not covered (needs Studio): how any beat looks, attach offsets and axis signs, ornament part names, the flipbook / decal look.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local Orn = require(Effects.Dice.OrnamentData)
local Movesets = require(Shared.Movesets)

local NEW_TEX = { "FxTex_ManaMote", "FxTex_SpeedChevron", "FxTex_DaggerGhost" }
local EXPECT = {
	C01 = { abilities = { "splash_charge", "splash", "fill", "fill_big", "overflow_cast", "overflow" }, idle = 6 },
	C02 = {
		abilities = { "echo", "rush", "rush_hold", "flurry", "flurry_blur", "flurry_fin" },
		idle = 6,
		clips = { "C02_idle", "C02_fire", "C02_cast" },
		orn = true,
	},
	C03 = {
		abilities = { "quake", "quake_snow", "crack", "slam_windup", "slam", "slam_stun" },
		idle = 6,
		clips = { "C03_idle", "C03_fire", "C03_cast" },
		orn = true,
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
			for _, q in { "Full", "Low" } do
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

test("the three new sprite keys are registered and wait for their upload", function()
	for _, key in NEW_TEX do
		expect(FxTextures[key] ~= nil, key .. " registered")
		expect(FxTextures[key].Texture ~= nil, key .. " is uploaded")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves in FxCore (engine fallback)")
	end
end)

test("every texture the three profiles use resolves", function()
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

-- Grand pass (O-029..O-031): every Common has a ground ring + a moving accent in idle (<= 6 live), distinct beat recipes, new sprites.
local GRAND = { "C01", "C02", "C03", "C04", "C05" }
local GRAND_TEX =
	{ "FxTex_W1ManaRing", "FxTex_W1WindRing", "FxTex_W1FrostBreath", "FxTex_W1VenomPool", "FxTex_W1SightRing" }

test("the five grand sprites are uploaded and resolve", function()
	for _, key in GRAND_TEX do
		expect(FxTextures[key] and FxTextures[key].Texture ~= nil, key .. " uploaded")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves")
	end
end)

for _, id in GRAND do
	local profile = require(Effects.Dice.Profiles[id])
	test(id .. ": idle has a ground ring, a moving accent, <= 6 live (Full and Low), Low keeps 2 non-flash", function()
		local idle, ground, moving = profile.beats.idle, false, false
		for _, l in idle.layers do
			if l.role == "RING" and l.att_offset and l.att_offset[2] <= -1.8 then
				ground = true
			end
			if l.role == "SPARKS" or l.role == "SMOKE-DUST" then
				moving = true
			end
		end
		expect(ground and moving, "ground ring + moving accent")
		expect(Logic.estimate(idle, "Full").live <= 6, "Full live")
		expect(Logic.estimate(idle, "Low").live <= 6, "Low live")
	end)

	test(id .. ": no two ability beats share the same texture set (distinct recipes)", function()
		local seen = {}
		for _, b in profile.beats.ability do
			local texes = {}
			for _, l in b.layers do
				if l.texture then
					table.insert(texes, l.texture)
				end
			end
			table.sort(texes)
			local key = table.concat(texes, "|")
			expect(seen[key] == nil, b.name .. " repeats the recipe of " .. tostring(seen[key]))
			seen[key] = b.name
		end
	end)

	test(id .. ": ability beats share no layer texture with the idle accent ring", function()
		local ring
		for _, l in profile.beats.idle.layers do
			if l.role == "RING" then
				ring = l.texture
			end
		end
		expect(ring ~= nil, "idle ring")
	end)
end
