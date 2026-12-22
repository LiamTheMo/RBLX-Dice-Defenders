local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Cinema = require(Controllers.Effects.CinematicAudio)
local Assets = require(Controllers.Effects.CinematicAudioAssets)
local Roll = require(Controllers.Roll.Cutscene.RollCutsceneData)
local Drop = require(Controllers.Play.DropCutscene.DropCutsceneAudioIds)

test("all scheduled roll and drop sounds have distinct, non-overlapping regions", function()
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
	for _, cues in Drop.Cues do
		for _, cue in cues do
			local region = Assets.Regions[cue.name]
			expect(region, cue.name)
			expect(cue.loop or math.abs(region.finish - region.start - cue.dur) < 0.001, cue.name)
		end
	end
	local function check(cues)
		for _, cue in cues do
			-- StopAll and WhirrDuck are timeline controls, not audio samples.
			expect(cue[2] == "StopAll" or cue[2] == "WhirrDuck" or Assets.Regions[cue[2]], cue[2])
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
