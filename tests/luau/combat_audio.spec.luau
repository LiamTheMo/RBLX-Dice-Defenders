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
	expectEq(count, 92)
end)

test("All move and boss variants start on their cast or visual layer", function()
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
					if cue.preferred and Assets[cue.preferred] and Assets[cue.preferred].id == Assets.SigS05.id then
						expectEq(cue.onset, 0, key)
						expectEq(cue.accent, nil, key)
					else
						expect(starts[cue.onset] or not next(starts), key .. " onset")
						expect(starts[cue.accentAt] or not next(starts), key .. " accent onset")
					end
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
	local signature = Cues.Dice("S04", "ability", {}, { moveId = "crimsonvow" })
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

test("Each Legendary, Mythic and Secret ultimate has its own opening sound", function()
	local count = 0
	for id, def in Movesets.Dice do
		if not string.match(id, "^[LMS]") then
			continue
		end
		local lead
		for _, move in def.moves do
			if move.on == "Tap" then
				lead = move.id
			end
		end
		local opens = 0
		for _, step in Moves.MAP[id][lead] do
			local cue = Cues.Dice(id, "ability", {}, { moveId = lead, markerDelayMs = step.ms })
			expectEq(cue.priority, 3, id)
			expectEq(cue.preferredPitch, 1, id)
			local own = Assets[cue.preferred] or Assets["Mix/" .. id .. "." .. lead] -- the newer dice have no separate opening
			expect(own, id .. " " .. cue.preferred)
			if (step.ms or 0) > 0 then
				expectEq(cue.preferred, if id == "L08" then "ArbiterSlam" else "Hit" .. cue.voice, id)
				expectEq(cue.accent, nil, id)
			else
				expect(cue.preferred and own, id .. " has a recording of its own")
				opens += 1
			end
		end
		expect(opens >= 1, id .. " has no opening cue")
		count += 1
	end
	expectEq(count, 38)
end)

test("The dice bank starts at the real cast for every live move, with no repeated opening", function()
	local bank = Assets.SigS05.id
	local last = 0
	for _, row in
		{
			{ "S05", "queen", "SigS05Queen", 2.2 },
			{ "S05", "purelove", "SigS05", 1.8 },
			{ "M07", "heavenfall", "SigM07", 2.1 },
			{ "M08", "spiral", "SigM08", 2.5 },
			{ "L09", "sentence", "SigL09", 2.2 },
			{ "L10", "collapse", "SigL10", 2.6 },
			{ "L11", "freezeframe", "SigL11", 2.4 },
			{ "M05", "finale", "SigM05", 2.2 },
			{ "M06", "harvest", "SigM06", 2.7 },
			{ "S05", "claw", "S05Claw", 0.6 },
			{ "S05", "borrow", "S05Borrow", 0.8 },
			{ "S05", "vowfield", "S05VowField", 1.4 },
			{ "M07", "nullify", "M07Nullify", 1.3 },
			{ "M07", "behead", "M07Behead", 0.5 },
			{ "M08", "absorb", "M08Absorb", 0.6 },
			{ "M08", "tide", "M08Tide", 1.5 },
			{ "M08", "possess", "M08Possess", 1.4 },
			{ "L09", "verdict", "L09Verdict", 0.7 },
			{ "L09", "confiscate", "L09Cage", 1.4 },
			{ "L10", "starfall", "L10Starfall", 1 },
			{ "L11", "still", "L11Still", 0.7 },
		}
	do
		local id, move, name, duration = table.unpack(row)
		local asset = Assets[name]
		expectEq(asset.id, bank, name)
		expectNear(asset.start - last, 0.2, 0.0001, name)
		expectNear(asset.finish - asset.start, duration, 0.0001, name)
		last = asset.finish
		local openings = 0
		for _, step in Moves.MAP[id][move] or {} do -- a region of a removed move stays in the bank, unused
			local beat = { layers = { { start_ms = 115 } } }
			local cue = Cues.Dice(id, "ability", beat, { moveId = move, markerDelayMs = step.ms })
			if (step.ms or 0) == 0 then
				openings += 1
				expectEq(cue.preferred, name, move)
				expectEq(cue.onset, 0, name)
				expectEq(cue.preferredPitch, 1, name)
				expectEq(cue.accent, nil, name)
				expectEq(cue.group, nil, name)
				expectEq(cue.priority, if string.sub(name, 1, 3) == "Sig" then 3 else 2, name)
			else
				expectEq(cue.preferred, "Hit" .. cue.voice, name)
				expectEq(cue.onset, 115, name)
			end
		end
		expectEq(openings, if Moves.MAP[id][move] then 1 else 0, name)
	end
	expect(Cues.Dice("L11", "ability", {}, { moveId = "jumpcut" }).preferred ~= "SigL11")
	local absorb = Cues.Dice("M08", "proc", {}, { moveId = "absorb" })
	expect(absorb.gain < 0.03 and absorb.gap >= 0.55)
end)

test("All four Shibuya dice use their own cast, proc and zone sounds", function()
	local last = 0
	for _, row in
		{
			{ "S06", "skyfall", "SigS06", 2.7 },
			{ "M09", "closing", "SigM09", 2.1 },
			{ "L12", "absolute", "SigL12", 2 },
			{ "L13", "swallow", "SigL13", 2.2 },
			{ "S06", "vents", "S06Vents", 1.2 },
			{ "S06", "beetles", "S06Beetles", 0.7 },
			{ "S06", "eruption", "S06Eruption", 1.3 },
			{ "S06", "crater", "S06Crater", 1.5 },
			{ "M09", "measure", "M09Mark", 0.4 },
			{ "M09", "ratio", "M09Ratio", 0.6 },
			{ "M09", "collapse", "M09Collapse", 1.2 },
			{ "M09", "grid", "M09Grid", 1.2 },
			{ "L12", "rocket", "L12Rocket", 0.7 },
			{ "L12", "cannon", "L12Cannon", 1.2 },
			{ "L12", "strings", "L12Strings", 0.9 },
			{ "L12", "spare", "L12Spare", 0.9 },
			{ "L13", "gnaw", "L13Gnaw", 0.4 },
			{ "L13", "shoal", "L13Shoal", 0.8 },
			{ "L13", "riptide", "L13Riptide", 1.3 },
			{ "L13", "lagoon", "L13Lagoon", 1.4 },
		}
	do
		local id, move, name, length = table.unpack(row)
		local asset = Assets[name]
		expectEq(asset.id, Assets.SigS06.id, name)
		expectNear(asset.start - last, 0.2, 0.0001, name)
		expectNear(asset.finish - asset.start, length, 0.0001, name)
		last = asset.finish
		for _, step in Moves.MAP[id][move] or {} do
			local cue = Cues.Dice(id, "ability", {}, { moveId = move, markerDelayMs = step.ms })
			if (step.ms or 0) == 0 then
				expectEq(cue.preferred, name, move)
				expectEq(cue.onset, 0, move)
				expectEq(cue.accent, nil, move)
			else
				expect(cue.preferred ~= name and cue.accent == nil, move)
			end
		end
	end
end)

test("True Mohido and the six older moves use their dedicated recordings", function()
	local expected = {
		S07 = {
			unravel = "SigS07",
			stitch = "S07Stitch",
			fist = "S07Fist",
			crown = "S07Crown",
			masterpiece = "S07Masterpiece",
			spools = "S07Spools",
		},
		L04 = { whistle = "L04Whistle" },
		M01 = { wail = "M01Wail" },
		L01 = { apex = "L01Devour" },
		R16 = { forfeit = "R16Forfeit" },
		E11 = { reshape = "E11Reshape" },
		E10 = { litter = "E10Litter" },
	}
	for id, moves in expected do
		for move, name in moves do
			for _, step in Moves.MAP[id][move] or {} do
				local cue = Cues.Dice(id, "ability", {}, { moveId = move, markerDelayMs = step.ms })
				if (step.ms or 0) == 0 then
					expectEq(cue.preferred, name)
					expectEq(cue.onset, 0)
					expectEq(Assets[name].id, Assets.SigS07.id)
				else
					expect(cue.preferred ~= name)
				end
			end
		end
	end
	expectEq(Cues.Dice("S07", "merge", {}, {}).preferred, "S07Sew")
	expectEq(Cues.Dice("S07", "summon", {}, {}).preferred, nil)
end)

test("Culling warnings, objects and pip penalties use the raid champion's bank", function()
	for _, model in { "HighRoller", "GrandMagistrate", "StormSovereign" } do
		local bank = Assets["BossSpawn" .. model].id
		for _, prefix in { "BossSpawn", "BossDeath", "BossContact", "BossBlock", "BossBreak", "Rise", "LongRise" } do
			expectEq(Assets[prefix .. model].id, bank, prefix .. model)
		end
		expectEq(Assets[model .. "Phase2"].id, bank)
		for _, phase in BossKits.Kits[model].Phases do
			for _, move in phase.Abilities do
				local lead = Bosses.Abilities[move].CastAt
				local name, pitch = Cues.Rise("Generic", "Generic", lead / 2, move)
				local rise = Assets[name]
				expectEq(rise.id, bank, move)
				expectNear((rise.finish - rise.start) / pitch, lead / 2, 0.001, move)
				expectEq(Assets["Cast" .. move].id, bank, move)
				expectEq(Cues.BossObject({ Ability = move, Info = { Op = "hit" } }), "BossBlock", move)
				expectEq(Cues.BossObject({ Ability = move, Info = { Op = "spawn" } }), nil, move)
			end
		end
	end
	expectEq(Cues.Rise("Generic", "Generic", 1.5, "IronDock"), "RiseIronDock")
	for _, ability in { "VerdictSeal", "ChargeMarks" } do
		local record = { Ability = ability, Info = { Op = "strike", Cells = { 1 } } }
		expectEq(Cues.BossPenalty(record), ability .. "Due")
		record.Info.Cells = {}
		expectEq(Cues.BossPenalty(record), nil)
	end
end)

test("Mahuragu shares one routine learning cue and separates the two Verdict beats", function()
	local function move(name, delay)
		return Cues.Dice("L08", "ability", {}, { moveId = name, markerDelayMs = delay })
	end
	for _, name in { "learnG", "chip" } do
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

test("Mahuragu's brief attacks use an independent rate gate under a crowded board", function()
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
	expectEq(Cues.Rise("CursedKing", "Generic", 4, "GrandFinale"), "LongRiseCrimsonAcrobat")
	expectEq(Cues.BossTheme("CursedKing", "Generic", "GrandFinale"), "Wind")
	expectEq(Cues.Rise("BlizzardShaman", "Generic", 4, "LotusCannon"), "LongRiseBriarSentinel")
	expectEq(Cues.BossTheme("IceDragon", "Generic", "TrueForm"), "Shadow")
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
	expectEq(count, 53)
end)

test("Every move of every die has its own recording, loud enough for its job", function()
	local Movesets = require(game:GetService("ReplicatedStorage").Shared.Movesets)
	for id, def in Movesets.Dice do
		for _, move in def.moves do
			local name = id .. "." .. move.id
			local region = Assets["Mix/" .. name]
			if move.on ~= "Passive" then -- always on: nothing to play
				expect(region, name)
				expect(region.finish - region.start > 0.05 and region.gain >= 0.02, name)
				if move.on == "Tap" or move.on == "Merged" then
					expect(region.gain >= 0.1, name .. ": a big moment")
				end
			end
		end
	end
end)
