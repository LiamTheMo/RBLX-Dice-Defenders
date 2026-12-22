-- World 1 Secrets: S03 Revenant, S04 Sanguine overhaul VFX (docs/DICE_VFX_W1_SECRETS_TEXTURES.md).
-- Checks: schema-2 validity on every tier (DiceVfxLogic.validate), the brief's beat set, <= 3 roles per beat, hard caps
-- (lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters), key lists from t = 0 to t = 1, ability beat names cite a move id of
-- Shared.Movesets, texture keys resolve, idle live budgets, clips, ornament entries, hang beats loop, bounded silhouette sizes.
-- Not covered (needs Studio): how any beat looks, attach offsets and axis signs, ornament part names, the flipbook / decal look,
-- the crescent / blade sprite orientation under VelocityParallel.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local Orn = require(Effects.Dice.OrnamentData)
local Movesets = require(Shared.Movesets)

local NEW_TEX = {
	"FxTex_ShadowHand",
	"FxTex_OathBlade",
	"FxTex_CrossSwords",
	"FxTex_BladeRose",
	"FxTex_BloodBead",
	"FxTex_CounterX",
	"FxTex_BladeFan",
	"FxTex_DuelBrackets",
	"FxTex_SpinBlade",
	"FxTex_ShadowSoldier",
	"FxTex_SoulWisp",
	"FxTex_ShackleCuff",
	"FxTex_FearEye",
	"FxTex_ReaperSkull",
	"FxTex_SoulSpiral",
}
local EXPECT = {
	S03 = {
		abilities = {
			"drain",
			"rise",
			"reckon",
			"cower",
			"seize",
			"chainbolt",
			"chainbolt_hit",
			"muster",
			"muster_domain",
			"march",
			"muster_army",
			"muster_seize",
		},
		hang = { "muster_domain" },
		idle = 36,
		clips = { "S03_idle", "S03_fire", "S03_cast" },
	},
	S04 = {
		abilities = {
			"slash",
			"bladeoath",
			"flyingblade",
			"oathedge",
			"challenge",
			"challenge_hold",
			"retort",
			"bladestorm",
			"crimsonvow",
			"crimsonvow_strike",
			"crimsonvow_sigil",
			"crimsonvow_after",
			"second",
		},
		hang = { "challenge_hold" },
		idle = 36,
		clips = { "S04_idle", "S04_fire", "S04_cast" },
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
-- Grand secrets (2026-12-17): the whole Tap is a spectacle (<= 5 roles, <= 6 layers, live <= 60 Full / 30 Low), every other beat keeps 3 roles / 30 / 15.
local ULTIMATE =
	{ -- keyed like eachBeat names: S04 crimsonvow_sigil / crimsonvow / crimsonvow_strike, S03 muster / muster_army / muster_seize
		["S04:ability[9]"] = true,
		["S04:ability[10]"] = true,
		["S04:ability[11]"] = true,
		["S04:ability[12]"] = true,
		["S03:ability[8]"] = true,
		["S03:ability[11]"] = true,
		["S03:ability[12]"] = true,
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
				local cap = (if q == "Low" then 15 else 30) * (if ULTIMATE[id .. ":" .. name] then 2 else 1)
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

test("hang beats loop for 2 s and every other ability beat is a one-shot of <= 1 s", function()
	for id, want in EXPECT do
		local hang = {}
		for _, n in want.hang do
			hang[n] = true
		end
		for _, b in require(Effects.Dice.Profiles[id]).beats.ability do
			if hang[b.name] then
				expectEq(b.loop, true, id .. " " .. b.name .. " loops")
				expectEq(b.dur_ms, 2000, id .. " " .. b.name .. " length")
			else
				expect(not b.loop and b.dur_ms <= 1000, id .. " " .. b.name .. " one-shot")
			end
		end
	end
end)

-- One silhouette layer by default. Revenant's two sentries, grasp and army
-- have explicit limits so these exceptions do not relax other moves.
local SIL = {
	FxTex_ShadowHand = 1.0,
	FxTex_CrossSwords = 1.0,
	FxTex_ShadowSoldier = 2.2,
	FxTex_ReaperSkull = 3.6,
	FxTex_FearEye = 3.2,
	FxTex_ShackleCuff = 2.8,
}
local REVENANT_LIMITS = {
	idle = { idle_court = 3.5, idle_guard = 3.5 },
	["hit.boss"] = { hit_skull_boss = 2.8 * 1.7 },
	["ability[5]"] = { sz_hand = 5, sz_cuff = 2.8 },
	["ability[11]"] = { ar_host = 3.4 },
}
test("silhouette sprites stay within their authored size and count limits", function()
	for id in EXPECT do
		eachBeat(require(Effects.Dice.Profiles[id]), function(name, beat)
			local limits = if id == "S03" then REVENANT_LIMITS[name] else nil
			local n = 0
			local seen = {}
			for _, l in beat.layers do
				local cap = SIL[l.texture]
				if cap then
					n += 1
					seen[l.id] = true
					cap = if limits and limits[l.id] then limits[l.id] else cap
					expect(l.size_studs[1] <= cap, id .. " " .. name .. ": sprite over " .. cap .. " studs")
					local crowd = id == "S03" and name == "ability[11]" and l.id == "ar_host"
					expect(
						(l.count or 0) <= (if crowd then 9 else 1) and (l.rate or 0) <= 2,
						id .. " " .. name .. ": too many silhouettes"
					)
				end
			end
			if limits then
				local expected = 0
				for key in limits do
					expected += 1
					expect(seen[key], id .. " " .. name .. ": missing " .. key)
				end
				expectEq(n, expected, name .. " silhouette count")
			else
				expect(n <= 1, id .. " " .. name .. ": more than one silhouette sprite")
			end
		end)
	end
end)

-- Every move reads differently: no two ability beats of a die share a layer recipe (role:texture set), and the first beat of each move
-- owns a texture no other move of the die uses. Multiple stages of a single
-- move can share the same signature, such as Crimson Vow's closing and opening rose.
local function recipe(beat)
	local set = {}
	for _, l in beat.layers do
		table.insert(set, l.role .. ":" .. tostring(l.texture))
	end
	table.sort(set)
	return table.concat(set, ",")
end
test("every ability beat has its own recipe and every move its own signature texture", function()
	for id in EXPECT do
		local profile = require(Effects.Dice.Profiles[id])
		local seen, owner = {}, {}
		for _, b in profile.beats.ability do
			local r = recipe(b)
			expect(seen[r] == nil, id .. " " .. b.name .. " shares its recipe with " .. tostring(seen[r]))
			seen[r] = b.name
		end
		for move, list in profile.moveBeats do
			for _, index in list do
				for _, l in profile.beats.ability[index].layers do
					if l.texture then
						owner[l.texture] = owner[l.texture] or {}
						owner[l.texture][move] = true
					end
				end
			end
		end
		for move, list in profile.moveBeats do
			local primary = list[1]
			local unique = false
			for _, l in profile.beats.ability[primary].layers do
				local users = 0
				for _ in owner[l.texture] or {} do
					users += 1
				end
				if l.texture and users == 1 then
					unique = true
				end
			end
			expect(unique, id .. " " .. move .. ": no signature texture of its own")
		end
	end
end)

test("the Tap of each Secret is a multi-beat spectacle and every moveBeat is routed by DiceMoves", function()
	local Moves = require(Effects.Dice.DiceMoves)
	expectEq(#Moves.MAP.S04.crimsonvow, 4, "S04 Tap beats")
	expectEq(#Moves.MAP.S03.muster, 4, "S03 Tap beats")
	local feel = {}
	for id, moves in Moves.MAP do
		if id == "S03" or id == "S04" then
			for _, steps in moves do
				for _, st in steps do
					if st.feel then
						table.insert(feel, id .. ":" .. st.feel)
					end
				end
			end
		end
	end
	table.sort(feel)
	expectEq(table.concat(feel, ","), "S03:S03muster,S04:S04vow", "one Feel accent per Tap")
	for id in EXPECT do
		local profile = require(Effects.Dice.Profiles[id])
		for move, list in profile.moveBeats do
			local routed = {}
			for _, st in Moves.MAP[id][move] do
				routed[st.idx] = true
			end
			for _, i in list do
				expect(routed[i], id .. " " .. move .. ": beat " .. i .. " is not routed")
			end
		end
	end
end)
