-- Secret identity VFX (S01 Abductor, S02 Ruinshrine, S03 Revenant, S04 Sanguine; docs/DICE_IDENTITY_VFX_BUILD_SECRET.md).
-- Checks: schema + caps (DiceVfxLogic.validate), idle silhouette signature unique among all L / M / S dice, ladder metrics (emitters, live budget,
-- pool, flare), every moveset move has a route and a distinct beat, Tap beat counts, loop beats held, textures registered.
-- Not covered (needs Studio): how anything looks, att_offset signs, the sprite upload ids (pending), pool sizes on the board.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local Moves = require(Effects.Dice.DiceMoves)
local Quality = require(Effects.Dice.Quality)
local FxTextures = require(Effects.FxTextures)
local Movesets = require(Shared.Movesets)

local DICE = { "S01", "S02", "S03", "S04" }
local TAP = { S01 = "abduct", S02 = "shrine", S03 = "muster", S04 = "crimsonvow" }
local NO_BEAT = { hull = true, dominion = true, vigil = true, second = true } -- passives and a self buff: no beat by design
local NEW_TEX = {
	"UfoSaucer",
	"TractorCone",
	"DroneDot",
	"SaucerShadow",
	"ScanSweep",
	"ShrineGate",
	"CutLines",
	"FingerTalisman",
	"SoldierEyes",
}

local function idleSig(id)
	local set, list = {}, {}
	for _, l in require(Effects.Dice.Profiles[id]).beats.idle.layers do
		if l.texture and not set[l.texture] then
			set[l.texture] = true
			table.insert(list, l.texture)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

test("new sprites are registered (upload ids may be pending: nil id falls back to the glow)", function()
	for _, k in NEW_TEX do
		expect(FxTextures["FxTex_" .. k] ~= nil, k .. " registered")
	end
end)

for _, id in DICE do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": validates on every tier and is under the role ceiling", function()
		expectEq(Logic.validate(id, profile), nil)
		expect(Logic.ROLE_CAP_DICE[id] == true, "listed in ROLE_CAP_DICE")
	end)

	test(id .. ": ladder (<= 6 emitters, live <= 36, pool, flare every 8 s, Low keeps 2)", function()
		local idle = profile.beats.idle
		local pools = 0
		for _, l in idle.layers do
			if l.pool then
				pools += 1
			end
		end
		expect(#idle.layers <= 6, "emitters " .. #idle.layers)
		expect(pools >= 1, "a ground light pool")
		expect(idle.flare and idle.flare.every == 8, "flare every 8 s")
		for _, q in Quality.TIERS do
			local e = Logic.estimate(idle, q :: any, false, true)
			expect(e.live <= (if q == "Low" then 18 else 36), id .. " idle live " .. e.live .. " on " .. q)
		end
		expect(Logic.estimate(idle, "Full" :: any, false, true).live >= 15, "a Secret idle is not thin")
		expectEq(Logic.checkFlare(id, profile), nil)
	end)

	test(id .. ": idle silhouette set differs from every other L / M / S dice", function()
		local mine = idleSig(id)
		for _, other in
			{
				"L01",
				"L02",
				"L03",
				"L04",
				"L05",
				"L06",
				"L07",
				"L08",
				"M01",
				"M02",
				"M03",
				"M04",
				"S01",
				"S02",
				"S03",
				"S04",
			}
		do
			if other ~= id then
				expect(idleSig(other) ~= mine, id .. " idle sprite set equals " .. other)
			end
		end
		local ring = false
		for _, l in profile.beats.idle.layers do
			if l.texture == "FxTex_RingThin" or l.texture == "FxTex_RingThick" then
				ring = true
			end
		end
		expect(not ring, "no plain ring decal in the idle")
	end)

	test(id .. ": every moveset move has a route and a beat; every beat is distinct", function()
		local def = Movesets.Dice[id]
		local list = {}
		for _, m in def.moves do
			table.insert(list, m)
		end
		for _, m in def.capstone.moves do
			table.insert(list, m)
		end
		for _, m in list do
			if not NO_BEAT[m.id] and m.on ~= nil and not (id == "S03" and (m.id == "dominion")) then
				local steps = Moves.steps(id, m.id)
				expect(steps ~= nil and #steps >= 1, id .. "." .. m.id .. " has a route")
			end
		end
		local seen = {}
		for i, b in profile.beats.ability do
			local parts = {}
			for _, l in b.layers do
				table.insert(parts, l.role .. ":" .. tostring(l.texture or l.kind))
			end
			table.sort(parts)
			local sig = table.concat(parts, "|")
			expect(seen[sig] == nil, id .. " beat " .. b.name .. " repeats the layers of " .. tostring(seen[sig]))
			seen[sig] = b.name
			expect(profile.beats.ability[i].name ~= nil)
		end
	end)

	test(id .. ": the Tap is four beats and one Feel accent", function()
		local steps = Moves.steps(id, TAP[id]) or {}
		expectEq(#steps, 4, "Tap beats")
		local feel = 0
		for _, s in steps do
			if s.feel then
				feel += 1
			end
		end
		expectEq(feel, 1, "one Feel accent")
	end)

	test(id .. ": hard caps (lifetime <= 2 s, rate <= 100, burst <= 40) and merge / summon stings", function()
		for _, entry in Logic.beatList(profile) do
			for _, l in entry.beat.layers do
				if l.kind == "emitter" then
					expect(
						(l.lifetime or 1) <= 2 and (l.rate or 0) <= 100 and (l.count or 0) <= 40,
						entry.name .. "/" .. l.id
					)
				end
			end
		end
		expect(profile.beats.merge ~= nil and profile.beats.summon ~= nil, "stings")
	end)
end

test("S01 beam_zone is a loop beat held 4 s by the move; no other loop beat is unmapped", function()
	local loops = Moves.loops("S01")
	local zone
	for i, b in require(Effects.Dice.Profiles.S01).beats.ability do
		if b.name == "beam_zone" then
			zone = i
		end
	end
	expect(zone ~= nil and loops[zone] == true, "beam_zone held")
	for _, id in DICE do
		for idx, b in require(Effects.Dice.Profiles[id]).beats.ability do
			expect(not b.loop or Moves.loops(id)[idx] == true, id .. " loop beat " .. b.name .. " is held by a move")
		end
	end
end)
