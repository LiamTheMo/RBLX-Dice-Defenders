local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Cinema = require(Controllers.Effects.CinematicAudio)
local Assets = require(Controllers.Effects.CinematicAudioAssets)
local Roll = require(Controllers.Roll.Cutscene.RollCutsceneData)

test("all scheduled roll sounds have distinct, non-overlapping regions", function()
	local banks = {}
	for name, region in Assets.Regions do
		expect(region.id > 0 and region.start >= 0 and region.finish > region.start, name)
		banks[region.id] = banks[region.id] or {}
		table.insert(banks[region.id], region)
	end
	for _, regions in banks do
		table.sort(regions, function(a, b)
			return a.start < b.start
		end)
		for i = 2, #regions do
			expect(regions[i - 1].finish <= regions[i].start)
		end
	end
	local function check(cues)
		for _, cue in cues do
			-- StopAll is a timeline control.
			expect(cue[2] == "StopAll" or Assets.Regions[cue[2]], cue[2])
		end
	end
	for rarity, spec in Roll.Rarities do
		expect(Assets.RollTracks[rarity] and Assets.RollTracks[rarity] ~= Assets.FallbackRollTracks[rarity], rarity)
		check(spec.cues)
	end
	check(Roll.Reduced.cues)
	check(Roll.Reduced.Secret.cues)
	expect(Assets.Regions.Whoosh)
end)

test("shrine scores and station cues have distinct assets and exact short regions", function()
	local lengths = { Common = 2.2, Rare = 3.1, Epic = 4.2, Legendary = 5.8, Mythic = 7.2, Secret = 12 }
	local seen = { [Assets.StationLoop] = true }
	expect(Assets.StationLoop > 0)
	for rarity, length in lengths do
		local id = Assets.RollTracks[rarity]
		expect(id > 0 and not seen[id], rarity)
		seen[id] = true
		expectEq(Roll.Rarities[rarity].total, length)
	end
	local durations = {
		ShrineTwinkle1 = 0.4,
		ShrineTwinkle2 = 0.4,
		ShrineTwinkle3 = 0.4,
		Chime = 0.4,
		QMark = 0.2,
		Confirm = 0.3,
		Windup = 0.8,
		Whoosh = 0.25,
	}
	for name, length in durations do
		local region = Assets.Regions[name]
		expect(region and not seen[region.id], name)
		expect(math.abs(region.finish - region.start - length) < 0.000001, name)
	end
end)

test("late audio seeks within its own region, skips expired notes and wraps beds", function()
	local region = { start = 12, finish = 14 }
	expectEq(Cinema.Position(region, 90, 0.25, false), 12.25)
	expectEq(Cinema.Position(region, 90, 2, false), nil)
	expectEq(Cinema.Position(region, 90, 6.5, true), 12.5)
	expectEq(Cinema.Position(region, 11, 1, true), nil)
	expectEq(Cinema.Position(nil, 3, 1, false), 1)
	expectEq(Cinema.Position(nil, 3, 4, false), nil)
end)

test("a ready take discards its alternative and abort releases both pending players", function()
	local function player(ready)
		return {
			IsReady = ready,
			Destroy = function(self)
				self.removed = true
			end,
		}
	end
	for _, primaryReady in { true, false } do
		local primary, fallback = player(primaryReady), player(true)
		local source = { player = primary, fallback = fallback, region = {} }
		expect(Cinema.Ready(source))
		expectEq(source.player, if primaryReady then primary else fallback)
		expectEq(source.region ~= nil, primaryReady)
		expectEq(source.fallback, nil)
		expect((if primaryReady then fallback else primary).removed)
		expect(not source.player.removed)
	end
	local primary, fallback = player(false), player(false)
	local source = { player = primary, fallback = fallback }
	expect(not Cinema.Ready(source))
	Cinema.Discard(source)
	expect(primary.removed and fallback.removed)
end)

test("Rolls keep the original scores the owner chose", function()
	local original = {
		Common = 73919184956697,
		Rare = 91955075211193,
		Epic = 77880916398426,
		Legendary = 104215499813117,
		Mythic = 124205372251541,
		Secret = 93847320471264,
	}
	for rarity, id in original do
		expectEq(Assets.RollTracks[rarity], id)
	end
	expectEq(Assets.Regions.Windup.id, 80793567232454)
	expectEq(Assets.Regions.ShrineTwinkle1.id, 80793567232454)
end)
