-- LEG_B Legendary identity VFX: L05 Gigabot, L06 Phantom, L07 Sealcube, L08 Arbiter (docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Checks per die: schema-2 validity on every tier, the beat set, roles <= 3 per beat (4 on the ultimate beats), emitter caps, idle ladder
-- (3 to 4 layers, live <= 20, one steady element, no pool / flare, Low keeps 2), an idle texture set no other L / M / S die shares, every
-- ability beat with its own texture recipe, DiceMoves.MAP routing, ultimate beat count and length, merge / summon stings, pip recipes,
-- texture keys resolve. Not covered (needs Studio): how any beat looks, offsets, the real upload ids (pending: see PENDING).
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local IdleRegistry = require(Effects.Dice.IdleRegistry)
local DiceMoves = require(Effects.Dice.DiceMoves)
local UltFeel = require(Effects.Dice.UltFeel)
local PipTier = require(Effects.Dice.W1PipTier)
local Recipes = require(Effects.Dice.W1PipRecipes)
local Movesets = require(Shared.Movesets)

local NEW_TEX = { "RadarSweep", "GearPair", "GhostCube", "CubeWire", "SealTag", "GridLattice", "SpokeWheel" }
local EXPECT = {
	L05 = {
		abilities = {
			"stomp",
			"tremor",
			"roar",
			"aftershock",
			"muster",
			"missiles",
			"rampage_fist",
			"rampage_slam",
			"rampage_mark",
		},
		ult = { "rampage_fist", "rampage_slam", "rampage_mark" },
		ultMove = "rampage",
		idleTex = { "CurlSmoke1", "Dust", "RadarSweep", "Sparkle4" },
	},
	L06 = {
		abilities = { "echo", "slip", "strike", "pact", "twin", "outofbody_hollow", "outofbody_orbit" },
		ult = { "outofbody_hollow", "outofbody_orbit" },
		ultMove = "outofbody",
		idleTex = { "GhostCube", "ManaMote", "SoftGlow", "SoulWisp" },
	},
	L07 = {
		abilities = { "seal", "lattice", "panic", "realm_drop", "realm_close" },
		ult = { "realm_drop", "realm_close" },
		ultMove = "realm",
		idleTex = { "CrystalShard", "CubeWire", "SealTag", "SoftGlow" },
	},
	L08 = {
		abilities = {
			"learng",
			"learnb",
			"learnk",
			"turn",
			"chip",
			"prime",
			"reckon",
			"halo",
			"verdict_rise",
			"verdict_slam",
		},
		ult = { "verdict_rise", "verdict_slam" },
		ultMove = "verdict",
		idleTex = { "HardGlow", "SoftGlow", "SpokeWheel", "Star4" },
	},
}
local ULT_BEATS = {}
for id, want in EXPECT do
	for _, n in want.ult do
		ULT_BEATS[id .. ":" .. n] = true
	end
end
local OTHERS = { "L01", "L02", "L03", "L04", "M01", "M02", "M03", "M04", "S01", "S02", "S03", "S04" }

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

local function texSet(beat)
	local set, list = {}, {}
	for _, l in beat.layers do
		if l.texture and not set[l.texture] then
			set[l.texture] = true
			table.insert(list, (l.texture:gsub("^FxTex_", "")))
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

local function eachBeat(profile, f)
	for _, e in Logic.beatList(profile) do
		f(e.name, e.beat)
	end
end

local function abilityByName(profile, name)
	for i, b in profile.beats.ability do
		if b.name == name then
			return b, i
		end
	end
	return nil, 0
end

for id, want in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": validates on every tier and is a real schema-2 profile (not a copy)", function()
		expectEq(Logic.validate(id, profile), nil)
		expectEq(profile.id, id)
		expect(Logic.ROLE_CAP_DICE[id] == true, "in ROLE_CAP_DICE")
		expect(profile.moveBeats ~= nil, "moveBeats")
	end)

	test(id .. ": briefed beats in the declared order, hit variants escalate", function()
		for _, name in { "idle", "fire", "flight", "merge", "summon" } do
			expect(profile.beats[name] ~= nil, "beat " .. name)
		end
		for i, name in want.abilities do
			expectEq(profile.beats.ability[i].name, name, "ability[" .. i .. "]")
		end
		expectEq(#profile.beats.ability, #want.abilities)
		local h = profile.beats.hit
		expect(#h.heavy.layers > #h.normal.layers and #h.boss.layers > #h.heavy.layers, "hit heavy / boss add layers")
	end)

	test(id .. ": roles per beat, emitter caps, key lists, beat length", function()
		eachBeat(profile, function(name, beat)
			expect(
				roles(beat) <= Logic.roleCap(id, ULT_BEATS[id .. ":" .. tostring(beat.name)]),
				name .. ": " .. roles(beat) .. " roles"
			)
			expect(#beat.layers <= 6, name .. ": layers")
			for _, l in beat.layers do
				if l.kind == "emitter" then
					expect((l.lifetime or 1) <= 2, name .. "/" .. l.id .. ": lifetime <= 2 s")
					expect((l.rate or 0) <= 100, name .. "/" .. l.id .. ": rate <= 100")
					expect((l.count or 0) <= 40, name .. "/" .. l.id .. ": burst <= 40")
				end
				for _, f in { "alpha_keys", "size_keys" } do
					if l[f] then
						expectEq(l[f][1][1], 0, name .. "/" .. l.id .. "." .. f .. " first key")
						expectEq(l[f][#l[f]][1], 1, name .. "/" .. l.id .. "." .. f .. " last key")
					end
				end
			end
			if name ~= "idle" then
				expect(beat.dur_ms <= 2000, name .. ": <= 2 s")
				expect(Logic.estimate(beat, "Full").live <= 30, name .. ": live")
				expect(Logic.estimate(beat, "Low").live <= 15, name .. ": live on Low")
			end
		end)
	end)

	test(
		id .. ": Legendary idle ladder (3-4 layers, live <= 20, one steady element, no pool / flare, Low keeps 2)",
		function()
			local idle = profile.beats.idle
			expect(#idle.layers >= 3 and #idle.layers <= 4, "idle layers " .. #idle.layers)
			expect(Logic.estimate(idle, "Full", false, true).live <= Logic.IDLE_LIVE_CAPS.L, "idle live")
			expect(idle.flare == nil, "Legendary has no flare")
			local steadyCore, lowKept = 0, 0
			for _, l in idle.layers do
				expect(l.pool == nil and l.hold == true, l.id .. ": no pool, held")
				if l.role == "CORE" and IdleRegistry.isSteady(l) then
					steadyCore += 1
				end
				if l.tier ~= "full" then
					lowKept += 1
				end
				expect(
					l.texture ~= "FxTex_KA_RuneRing" and l.texture ~= "FxTex_CK_Chevron",
					l.id .. ": not the ring + chevron idle"
				)
			end
			expect(steadyCore >= 1, "a steady CORE silhouette element")
			expectEq(lowKept, 2, "two layers kept on Low")
			expectEq(texSet(idle), table.concat(want.idleTex, ","), "idle texture signature")
		end
	)

	test(id .. ": idle texture signature is unique among all Legendary / Mythic / Secret dice", function()
		local mine = texSet(profile.beats.idle)
		for _, other in OTHERS do
			local p = require(Effects.Dice.Profiles[other])
			expect(texSet(p.beats.idle) ~= mine, id .. " idle shares its texture set with " .. other)
		end
		for other in EXPECT do
			if other ~= id then
				expect(texSet(require(Effects.Dice.Profiles[other]).beats.idle) ~= mine, "shares with " .. other)
			end
		end
	end)

	test(id .. ": every ability beat has its own texture recipe and no layer id is recycled", function()
		local seen, ids = {}, {}
		for _, b in profile.beats.ability do
			local sig = texSet(b)
			expect(seen[sig] == nil, b.name .. " repeats the recipe of " .. tostring(seen[sig]))
			seen[sig] = b.name
			expect(not b.loop and b.dur_ms <= 2000, b.name .. ": one-shot <= 2 s")
			for _, l in b.layers do
				expect(ids[l.id] == nil, l.id .. " recycled")
				ids[l.id] = true
			end
		end
	end)

	test(id .. ": moveBeats name moves of the moveset and DiceMoves.MAP routes every beat", function()
		local def = Movesets.Dice[id]
		local moves = {}
		for _, m in def.moves do
			moves[m.id:lower()] = true
		end
		for _, m in def.capstone.moves do
			moves[m.id:lower()] = true
		end
		local routed = {}
		for move, steps in DiceMoves.MAP[id] do
			expect(profile.moveBeats[move] ~= nil, "MAP move " .. move .. " has moveBeats")
			for _, s in steps do
				routed[s.idx] = true
			end
		end
		for move, list in profile.moveBeats do
			expect(moves[move:lower()], "unknown move " .. move)
			for _, i in list do
				expect(profile.beats.ability[i] ~= nil and routed[i], move .. ": beat " .. i .. " unrouted")
			end
		end
		for _, b in profile.beats.ability do
			local base = b.name
			while not moves[base] and base:find("_", 1, true) do
				base = base:match("^(.*)_[^_]*$")
			end
			expect(moves[base], b.name .. " cites no move")
		end
	end)

	test(
		id .. ": ultimate " .. want.ultMove .. " is " .. #want.ult .. "+ beats, <= 1.2 s, with a restrained Feel accent",
		function()
			local steps = DiceMoves.MAP[id][want.ultMove]
			local feel, last = nil, 0
			for _, s in steps do
				feel = feel or s.feel
				local b = profile.beats.ability[s.idx]
				last = math.max(last, (s.ms or 0) + b.dur_ms)
			end
			expect(last <= 1200, "ultimate length " .. last)
			expect(#steps >= 2, "multi-beat")
			for _, n in want.ult do
				expect(select(1, abilityByName(profile, n)) ~= nil, n)
			end
			local r = UltFeel.recipe(feel)
			expect(r ~= nil and r.trauma <= 0.26 and math.abs(r.punch) <= 2, "feel recipe")
		end
	)

	test(id .. ": pip recipes cover fire, flight, hit and every ability, textures resolve", function()
		expect(PipTier.has(id), "pip accent")
		local keys = { fire = true, flight = true, hit = true }
		for _, b in profile.beats.ability do
			keys[b.name] = true
		end
		for k in keys do
			expect(Recipes.get(id, k) ~= nil, "recipe " .. k)
		end
		for k in Recipes.DATA[id] do
			expect(keys[k], "stale recipe " .. k)
		end
		eachBeat(profile, function(name, beat)
			for _, l in beat.layers do
				if l.texture then
					expect(FxCore.EMITTER_TEXTURES[l.texture] ~= nil, name .. ": " .. l.texture)
				end
			end
		end)
	end)
end

test("the new sprites are registered and resolve (upload ids pending until the Open Cloud grant returns)", function()
	for _, key in NEW_TEX do
		expect(FxTextures["FxTex_" .. key] ~= nil, key .. " registered")
		expect(FxCore.EMITTER_TEXTURES["FxTex_" .. key] ~= nil, key .. " resolves (fallback until uploaded)")
	end
end)

test("the four dice route their move markers without a v3 model asset", function()
	local O = require(Shared.DiceOverhaul)
	for id in EXPECT do
		expect(O.Routes(id), id .. " routed")
	end
end)
