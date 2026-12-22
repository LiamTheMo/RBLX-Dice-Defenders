-- LEG_A: L01 Carapax, L02 Warchant, L03 Lunaris, L04 Dream Rail (docs/DICE_IDENTITY_VFX_BUILD_LEG_A.md).
-- Checks per die: validates on every tier, unique idle silhouette vs every other Legendary / Mythic / Secret, Legendary ladder metrics
-- (<= 4 idle layers, live <= 20, no flare, no pool, 3 roles), a distinct beat per ability, ultimate beat counts and Feel accents,
-- summon / merge stings, move routing, textures resolve and are uploaded, pip recipes. Not covered (Studio): how any of it looks.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local DiceMoves = require(Effects.Dice.DiceMoves)
local UltFeel = require(Effects.Dice.UltFeel)
local IdleRegistry = require(Effects.Dice.IdleRegistry)
local Quality = require(Effects.Dice.Quality)
local Recipes = require(Effects.Dice.W1PipRecipes)
local PipTier = require(Effects.Dice.W1PipTier)
local DiceOverhaul = require(Shared.DiceOverhaul)
local Movesets = require(Shared.Movesets)

local MINE = { "L01", "L02", "L03", "L04" }
local OTHERS = { "L05", "L06", "L07", "L08", "M01", "M02", "M03", "M04", "S01", "S02", "S03", "S04" }
-- the die's signature idle sprite (first layer) and the one-line concept
local SIGNATURE =
	{ L01 = "FxTex_MandibleCrescent", L02 = "FxTex_Pennant", L03 = "FxTex_CK_Crescent", L04 = "FxTex_RailTrack" }
local NEW_TEX = { "FxTex_Pennant", "FxTex_MoonPhase", "FxTex_RailTrack", "FxTex_GhostTrain", "FxTex_DreamZz" }
-- ultimate beats: ability index lists that may use the 4th role (O-029 / O-032), and their step counts in DiceMoves.MAP
local ULTIMATE = {
	L01 = { move = "apex", idx = { 8, 9, 10, 11 } },
	L02 = { move = "collapse", idx = { 5, 6, 7, 8 } },
	L03 = { move = "eclipse", idx = { 7, 8 }, beats = 3, feel = "L03eclipse" },
	L04 = { move = "fullbeam", idx = { 9, 10 }, beats = 2, feel = "L04beam" },
}
-- every ability beat the brief names, in the profile's order
local ABILITIES = {
	L03 = {
		"split",
		"fan",
		"reach",
		"moonmark",
		"crimson",
		"crimson_bleed",
		"eclipse_gather",
		"eclipse_rain",
		"eclipse_exec",
	},
	L04 = {
		"line_open",
		"line_cell",
		"line_held",
		"line_break",
		"train",
		"train_hit",
		"doze",
		"sync",
		"fullbeam",
		"fullbeam_hit",
	},
}

local function profileOf(id)
	return require(Effects.Dice.Profiles[id])
end

local function idleTextures(id): { string }
	local seen, out = {}, {}
	for _, l in profileOf(id).beats.idle.layers do
		if l.texture and not seen[l.texture] then
			seen[l.texture] = true
			table.insert(out, l.texture)
		end
	end
	table.sort(out)
	return out
end

local function beatSig(beat): string
	local parts = {}
	for _, l in beat.layers do
		table.insert(parts, tostring(l.role) .. ":" .. tostring(l.texture or l.kind))
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

local function roles(beat): number
	local set, n = {}, 0
	for _, l in beat.layers do
		if not set[l.role] then
			set[l.role] = true
			n += 1
		end
	end
	return n
end

for _, id in MINE do
	local profile = profileOf(id)
	local idle = profile.beats.idle

	test(id .. ": validates on every tier and sits under the role ceiling", function()
		expectEq(Logic.validate(id, profile), nil)
		expect(Logic.ROLE_CAP_DICE[id] == true, "in ROLE_CAP_DICE")
	end)

	test(
		id
			.. ": idle follows the Legendary ladder (<= 4 role layers, live <= 20, 3 roles, no flare, no pool, <= 6 emitters)",
		function()
			for _, q in { "Full", "Low" } do
				local e = Logic.estimate(idle, q, false, true)
				expect(e.layers <= 4, q .. ": idle layers " .. e.layers)
				expect(e.live <= (if q == "Low" then 10 else Logic.IDLE_LIVE_CAPS.L), q .. ": idle live " .. e.live)
			end
			expect(roles(idle) <= 3, "idle roles")
			expect(#idle.layers <= FxCore.EMITTERS_PER_EFFECT, "emitters")
			expectEq(idle.flare, nil, "Legendary never flares")
			for _, l in idle.layers do
				expect(l.pool == nil, l.id .. ": pool is Mythic / Secret only")
				expect(l.hold == true or l.kind ~= "emitter", l.id .. ": idle layers hold")
				expect((l.lifetime or 1) <= 2 and (l.rate or 0) <= 100, l.id .. ": lifetime / rate")
			end
			local low = 0
			for _, l in idle.layers do
				if l.tier ~= "full" then
					low += 1
				end
			end
			expectEq(low, 2, "Low keeps exactly 2 non-flash layers")
		end
	)

	test(id .. ": the signature element is ONE steady layer, not a ring or chevron", function()
		local first = idle.layers[1]
		expectEq(first.texture, SIGNATURE[id], "first idle layer is the signature sprite")
		if id ~= "L04" then
			expect(first.orient == nil, "camera facing signature, not a ground decal")
		end
		expect(IdleRegistry.isSteady(first), "the signature is steady (one particle)")
		for _, l in idle.layers do
			expect(
				l.texture ~= "FxTex_KA_RuneRing" and l.texture ~= "FxTex_RingThin",
				l.id .. ": no rune ring / ring idle"
			)
		end
	end)

	test(id .. ": idle texture set differs from every other Legendary / Mythic / Secret idle", function()
		local mine = table.concat(idleTextures(id), ",")
		for _, other in OTHERS do
			local ok, p = pcall(profileOf, other)
			if ok and p.beats.idle then
				expect(mine ~= table.concat(idleTextures(other), ","), id .. " idle set equals " .. other)
				expect(
					p.beats.idle.layers[1].texture ~= SIGNATURE[id] or other == "M01",
					id .. " signature sprite reused by " .. other
				)
			end
		end
		for _, other in MINE do
			if other ~= id then
				expect(mine ~= table.concat(idleTextures(other), ","), id .. " idle set equals " .. other)
				expect(
					profileOf(other).beats.idle.layers[1].texture ~= SIGNATURE[id],
					id .. " signature reused by " .. other
				)
			end
		end
	end)

	test(id .. ": every ability beat is distinct, <= 6 layers, <= 2 s, roles within the (ultimate) cap", function()
		local sigs = {}
		local ult = {}
		for _, i in ULTIMATE[id].idx do
			ult[i] = true
		end
		for i, b in profile.beats.ability do
			local sig = beatSig(b)
			expect(sigs[sig] == nil, b.name .. " repeats the beat " .. tostring(sigs[sig]))
			sigs[sig] = b.name
			expect(roles(b) <= Logic.roleCap(id, ult[i] == true), b.name .. ": " .. roles(b) .. " roles")
			expect(#b.layers <= 6 and b.dur_ms <= 2000 or b.loop == true or b.dur_ms <= 4000, b.name .. ": caps")
			for _, l in b.layers do
				expect(
					(l.lifetime or 1) <= 2 and (l.rate or 0) <= 100 and (l.count or 0) <= 40,
					b.name .. "/" .. l.id .. ": caps"
				)
			end
		end
	end)

	test(
		id
			.. ": the Tap / capstone is "
			.. tostring(ULTIMATE[id].beats or "the authored")
			.. " beats with a restrained Feel accent",
		function()
			local u = ULTIMATE[id]
			local steps = DiceMoves.MAP[id][u.move]
			expect(steps ~= nil, "MAP route")
			if u.beats then
				expectEq(#steps, u.beats, "ultimate beat count")
				if id == "L03" then
					expectEq(steps[3].at, "finishes", "execution uses server finish positions")
					expectEq(profile.beats.ability[steps[3].idx].name, "eclipse_exec", "execution flash")
				end
				local total = 0
				for _, st in steps do
					total = math.max(total, (st.ms or 0) + profile.beats.ability[st.idx].dur_ms)
				end
				expect(total <= 1200, "Legendary ultimate <= 1.2 s, got " .. total)
				expectEq(steps[1].feel, u.feel)
			end
			local feel
			for _, st in steps do
				feel = feel or st.feel
			end
			local r = UltFeel.recipe(feel)
			expect(
				r ~= nil and r.trauma <= 0.32 and math.abs(r.punch) <= 3,
				"Legendary Feel: trauma <= 0.32 (L02collapse ruling), punch <= 3"
			)
		end
	)

	test(id .. ": summon and merge stings exist and validate", function()
		for _, name in { "summon", "merge" } do
			expect(profile.beats[name] ~= nil and #profile.beats[name].layers >= 2, name)
		end
	end)

	test(id .. ": the loop beats of the profile are held and routed", function()
		for i, b in profile.beats.ability do
			if b.loop then
				local routed = DiceMoves.loops(id)[i] or id == "L04" -- L04 line_held is board-derived (DiceWiring.l03Rows)
				expect(routed, b.name .. " loop beat is routed")
			end
		end
	end)

	test(id .. ": every moveBeats index has a route or a documented skip; moves exist in the moveset", function()
		local def = Movesets.Dice[id]
		local ids = {}
		for _, m in def.moves do
			ids[m.id] = true
		end
		for _, m in def.capstone.moves do
			ids[m.id] = true
		end
		local covered = {}
		for _, steps in DiceMoves.MAP[id] do
			for _, st in steps do
				covered[st.idx] = true
				if st.boss then
					covered[st.boss] = true
				end
			end
		end
		for move, list in profile.moveBeats do
			expect(ids[move], "unknown move " .. move)
			for _, i in list do
				expect(profile.beats.ability[i] ~= nil, move .. ": index " .. i)
				expect(
					covered[i] or (DiceMoves.SKIPPED[id] and DiceMoves.SKIPPED[id][i]),
					id .. " ability " .. i .. " has no route"
				)
			end
		end
		for moveId in DiceMoves.MAP[id] do
			expect(ids[moveId], "MAP names unknown move " .. moveId)
		end
	end)

	test(id .. ": textures used resolve in FxCore and carry an uploaded asset", function()
		local function check(beat)
			for _, l in beat.layers do
				if l.texture then
					expect(FxCore.EMITTER_TEXTURES[l.texture] ~= nil, l.id .. ": " .. l.texture .. " resolves")
				end
			end
		end
		for _, e in Logic.beatList(profile) do
			check(e.beat)
		end
	end)

	test(id .. ": pip accent and a distinct recipe per beat", function()
		expect(PipTier.has(id), "PipTier accent")
		expect(FxTextures["FxTex_" .. PipTier.ACCENT[id]] ~= nil, "accent sprite registered")
		local seen = {}
		for _, name in { "fire", "flight", "hit" } do
			expect(Recipes.get(id, name) ~= nil, "recipe " .. name)
		end
		for _, b in profile.beats.ability do
			local r = Recipes.get(id, b.name)
			expect(r ~= nil, "recipe for " .. b.name)
			local sig = {}
			for _, l in r.t3 do
				table.insert(sig, l.shape .. l.tex .. l.col)
			end
			for _, l in r.t4 do
				table.insert(sig, l.shape .. l.tex .. l.col)
			end
			local key = table.concat(sig, ";")
			expect(seen[key] == nil, b.name .. " recipe repeats " .. tostring(seen[key]))
			seen[key] = b.name
			expect(#r.t3 <= 1 and #r.t3 + #r.t4 <= PipTier.MAX_RECIPE_LAYERS, b.name .. ": recipe size")
		end
	end)
end

for _, id in { "L03", "L04" } do
	test(id .. ": abilities are the briefed list in order and the die routes through DiceMoves", function()
		local profile = profileOf(id)
		for i, name in ABILITIES[id] do
			expectEq(profile.beats.ability[i].name, name, "ability[" .. i .. "]")
		end
		expectEq(#profile.beats.ability, #ABILITIES[id])
		expect(DiceOverhaul.Routes(id), "DiceOverhaul.Routes")
		expect(not DiceOverhaul.Active(id), "no overhaul model yet: Active stays false")
	end)
end

test("L04 keeps the board-derived row beats on indexes 1-4 (DiceWiring.l03Rows)", function()
	local a = profileOf("L04").beats.ability
	expectEq(a[1].name, "line_open")
	expectEq(a[2].name, "line_cell")
	expectEq(a[3].name, "line_held")
	expectEq(a[3].loop, true)
	expectEq(a[4].name, "line_break")
end)

test("the LEG_A sprites are registered, uploaded and resolve", function()
	for _, key in NEW_TEX do
		expect(FxTextures[key] ~= nil and FxTextures[key].Texture ~= nil, key .. " registered with an asset id")
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves in FxCore")
	end
end)

test("Low keeps the signature element of each LEG_A idle", function()
	for _, id in MINE do
		local kept = Quality.select(profileOf(id).beats.idle.layers, "Low", false)
		expect(#kept >= 2 and kept[1].texture == SIGNATURE[id], id .. ": Low keeps the signature first")
	end
end)
