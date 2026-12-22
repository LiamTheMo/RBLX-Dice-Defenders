-- Check every routed beat against the live sound palette. Optional rows can
-- be printed by the ledger exporter through the same pure data functions.
local Shared = game:GetService("ReplicatedStorage").Shared
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Moves = require(Effects.Dice.DiceMoves)
local Cues = require(Effects.CombatAudioCueData)
local Assets = require(Effects.CombatAudioAssets)
local Bosses = require(Shared.BossAbilityLib)
local BossKits = require(Shared.BossKits)
local Worlds = require(Shared.Worlds)
local Movesets = require(Shared.Movesets)

test("Every die has attack, impact, summon and merge cues, with no ambient spam", function()
	local count = 0
	for id in Movesets.Dice do
		local beats = require(Effects.Dice.Profiles[id]).beats
		for _, phase in { "fire", "hit", "summon", "merge" } do
			local cue = Cues.Dice(id, phase, if phase == "hit" then beats.hit.normal else beats[phase], {})
			expect(cue and Assets[cue.voice], id .. "." .. phase)
			if Assets.FireBlade and cue.preferred then
				expect(Assets[cue.preferred], cue.preferred)
			end
		end
		for _, phase in { "idle", "flight", "status" } do
			expectEq(Cues.Dice(id, phase, beats[phase], {}), nil)
		end
		count += 1
	end
	expectEq(count, 66)
end)

test("All move and boss variant beats resolve to approved stems on visual layer starts", function()
	for id, events in Moves.MAP do
		local beats = require(Effects.Dice.Profiles[id]).beats.ability
		for name, steps in events do
			for _, step in steps do
				for _, idx in { step.idx, step.boss } do
					local beat = beats[idx]
					local cue = Cues.Dice(id, "ability", beat, {
						moveId = name,
						abilityIndex = idx,
						markerDelayMs = step.ms,
						castOrigin = step.at == "die",
					})
					local key = id .. "." .. name
					expect(Assets[cue.voice] ~= nil, key .. " stem")
					expect(not cue.accent or Assets[cue.accent] ~= nil, key .. " accent")
					local starts = {}
					for _, layer in beat.layers do
						starts[layer.start_ms or 0] = true
					end
					expect(starts[cue.onset] or not next(starts), key .. " onset")
					expect(starts[cue.accentAt] or not next(starts), key .. " accent onset")
					expect(cue.onset <= cue.accentAt, key .. " order")
					expect(cue.gain <= 0.32, key .. " headroom")
				end
			end
		end
	end
end)

test("Dice mix reserves clear headroom for routine attacks, procs and rare signatures", function()
	local priorAttack = 0
	for _, id in { "C01", "R01", "E01", "L01", "M01", "S01" } do
		local attack = Cues.Dice(id, "fire", {}, {})
		local hit = Cues.Dice(id, "hit", {}, {})
		local summon = Cues.Dice(id, "summon", {}, {})
		expect(attack.gain > priorAttack and attack.gain <= 0.045, id .. " attack")
		expect(hit.gain <= 0.04, id .. " hit")
		expect(summon.gain <= 0.1, id .. " summon")
		priorAttack = attack.gain
	end
	local typical = Cues.Dice("S04", "ability", {}, { moveId = "unknown" })
	local signature = Cues.Dice("S04", "ability", {}, { moveId = Movesets.Dice.S04.capstone.moves[1].id })
	expect(typical.gain <= 0.075)
	expect(signature.gain > typical.gain and signature.gain <= 0.15)
end)

test("Every boss cast and impact follows its library timing", function()
	for id, def in Bosses.Abilities do
		local cue, castAt, clip = Cues.Boss(id)
		expect(cue and Assets[cue.cast] and Assets[cue.impact], id)
		expectEq(castAt, def.CastAt, id .. " cast")
		expectEq(clip, def.ClipSeconds, id .. " duration")
	end
end)

test("Same-named moves distinguish ally support from an offensive proc", function()
	local context = { moveId = "stitch" }
	local mend = Cues.Dice("C19", "ability", {}, context)
	local kill = Cues.Dice("E11", "ability", {}, context)
	expectEq(mend.voice, "Chime")
	expectEq(kill.voice, "Toxin")
	expect(mend.priority > kill.priority)
end)

test("Each high-rarity capstone opens once, including automatic triggers", function()
	local count = 0
	for id, def in Movesets.Dice do
		if not string.match(id, "^[LMS]") then
			continue
		end
		local lead = def.capstone.moves[1].id
		local opens = 0
		for _, step in Moves.MAP[id][lead] do
			local cue = Cues.Dice(id, "ability", {}, { moveId = lead, markerDelayMs = step.ms })
			expectEq(cue.priority, 3, id)
			expectEq(cue.preferredPitch, 1, id)
			if Assets.SigL01 then
				expect(Assets[cue.preferred], cue.preferred)
			end
			if (step.ms or 0) > 0 then
				expectEq(cue.preferred, if id == "L08" then "ArbiterSlam" else "Hit" .. cue.voice, id)
				expectEq(cue.accent, nil, id)
			else
				expectEq(cue.preferred, "Sig" .. (({ M05 = "M02", M06 = "M01" })[id] or id), id)
				opens += 1
			end
		end
		expect(opens >= 1, id .. " has no opening cue")
		count += 1
	end
	expectEq(count, 18)
end)

test("Arbiter shares one routine learning cue and separates the two Verdict beats", function()
	local function move(name, delay)
		return Cues.Dice("L08", "ability", {}, { moveId = name, markerDelayMs = delay })
	end
	for _, name in { "learnG", "learnB", "learnK", "chip" } do
		local cue = move(name)
		expectEq(cue.key, "L08:wheel")
		expect(cue.gap >= 0.6 and cue.gain >= 0.04 and cue.gain <= 0.05 and not cue.accent)
	end
	expectEq(Cues.Dice("L08", "impact", {}, { boss = true }).preferred, "ArbiterHeavy")
	expectEq(Cues.Dice("L08", "launch", {}, {}).preferred, "ArbiterFire")
	expect(move("halo").gain <= 0.075 and move("turn").gain <= 0.07)
	expectEq(move("verdict").preferred, "SigL08")
	expectEq(move("verdict", 500).preferred, "ArbiterSlam")
	expect(move("verdict").key ~= move("verdict", 500).key)
	for name in Moves.MAP.L08 do
		expect(Assets[move(name).preferred], name)
	end
end)

test("Arbiter's brief attacks use an independent rate gate under a crowded board", function()
	local fire = Cues.Dice("L08", "launch", {}, {})
	local hit = Cues.Dice("L08", "impact", {}, {})
	local heavy = Cues.Dice("L08", "impact", {}, { boss = true })
	for _, cue in { fire, hit, heavy } do
		expectEq(cue.priority, 2)
		expectEq(cue.group, "L08:attack")
		expect(cue.gap >= 0.3 and cue.gain >= 0.05 and cue.gain <= 0.075 and not cue.accent)
	end
	expectEq(Cues.Dice("L01", "launch", {}, {}).group, "launch")
	expectEq(Cues.Dice("L01", "impact", {}, {}).group, "impact")
	expectEq(Cues.Dice("L08", "ability", {}, { moveId = "learnG" }).group, "ability")
	expect(Cues.Dice("S04", "ability", {}, { moveId = "unknown" }).priority == 2)
end)

test("Audio bank regions have positive lengths and never overlap", function()
	local banks = {}
	for name, asset in Assets do
		if type(asset) == "number" then
			expect(asset > 0, name)
			continue
		end
		expect(type(asset.id) == "number" and asset.id > 0, name)
		expect(asset.start >= 0 and asset.finish > asset.start, name)
		banks[asset.id] = banks[asset.id] or {}
		table.insert(banks[asset.id], asset)
	end
	for id, regions in banks do
		table.sort(regions, function(a, b)
			return a.start < b.start
		end)
		for i = 2, #regions do
			local last, region = regions[i - 1], regions[i]
			local borrowed = last.start == region.start and last.finish == region.finish -- one recording under two names
			expect(borrowed or last.finish <= region.start, tostring(id))
		end
	end
end)

test("Basic attacks stay brief and heavy hits inherit the die material", function()
	local shot = Cues.Dice("S03", "launch", {}, {})
	expectEq(shot.preferred, "FireShadow")
	expectEq(Cues.Dice("C02", "fire", {}, {}).preferred, "FireBlade")
	expect(shot.preferredPitch > 0.8 and shot.pitch >= 1)
	expectEq(Cues.Dice("S03", "impact", {}, {}).preferred, "HitStrike")
	expectEq(Cues.Dice("S03", "impact", {}, { heavy = true }).preferred, "HitShadow")
	expectEq(Cues.Dice("S03", "impact", {}, { impactOnly = true }).preferred, "HitShadow")
end)

test("Boss telegraphs peak at the remaining lead and casts use the ability identity", function()
	local short, speed = Cues.Rise("KingAnt", "Generic", 0.7)
	expectEq(short, "RiseKingAnt")
	expectEq(speed, 2)
	local long, slow = Cues.Rise("MageOrc", "Generic", 3.5)
	expectEq(long, "LongRiseMageOrc")
	expectEq(slow, 1)
	for id in Bosses.Abilities do
		local cue = Cues.Boss(id)
		expectEq(cue.preferredCast, "Cast" .. id)
		expectEq(cue.preferredImpact, "Hit" .. cue.impact)
	end
end)

test("Assigned kits keep their world audio when the renderer uses a legacy rig", function()
	expectEq(Cues.Rise("CursedKing", "Generic", 4, "SpiralCharge"), "LongRiseMothershipCore")
	expectEq(Cues.BossTheme("CursedKing", "Generic", "SpiralCharge"), "Machine")
	expectEq(Cues.Rise("BlizzardShaman", "Generic", 4, "Eruption"), "LongRiseFourHandSovereign")
	expectEq(Cues.BossTheme("IceDragon", "Generic", "Bloom"), "Stone")
	expectEq(Cues.Rise("KingAnt", "Generic", 1, "PortalSummon"), "RiseKingAnt")
	expectEq(Cues.BossTheme("GoblinKing", "Generic", "PortalSummon"), "Toxin")
	local models, abilities = {}, {}
	for world, info in Worlds.Info do
		for _, look in info.ByRole.Boss do
			local kit = BossKits.KitOf(world, look.Ability)
			for _, prefix in { "BossSpawn", "BossDeath" } do
				local region = Cues.BossRegion(prefix, look.Ability, { look = look.Id })
				expectEq(region, prefix .. look.Model)
				expect(Assets[region], region)
			end
			for _, phase in BossKits.Kits[kit].Phases do
				for _, id in phase.Abilities do
					expect(Assets["Cast" .. id], id)
					for _, prefix in { "BossContact", "BossBlock", "BossBreak" } do
						local region = Cues.BossRegion(prefix, look.Ability, { Ability = id })
						expectEq(region, prefix .. look.Model, id)
						expect(Assets[region], region)
					end
					local lead = BossKits.Ability(kit, id).CastAt
					local rise = Cues.Rise(look.Ability, "Generic", lead, id)
					expectEq(rise, (if lead > 2 then "LongRise" else "Rise") .. look.Model, id)
					if Assets.RiseKingAnt then
						expect(Assets[rise], rise)
						for _, speed in { 1, 2 } do
							local name, pitch = Cues.Rise(look.Ability, "Generic", lead / speed, id)
							local region = Assets[name]
							expect(pitch >= 0.5 and pitch <= 3, id)
							expect(math.abs((region.finish - region.start) / pitch - lead / speed) < 0.001, id)
						end
					end
					models[look.Model] = true
					abilities[id] = true
				end
			end
		end
	end
	local count = 0
	for _ in models do
		count += 1
	end
	expectEq(count, 12)
	count = 0
	for _ in abilities do
		count += 1
	end
	expectEq(count, 51)
end)
