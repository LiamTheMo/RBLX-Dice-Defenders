local controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local events = {}
local pulse
__defineModule(controllers.Effects.GameFeedbackAudio.__path, function()
	return {
		Play = function(key, setting)
			expectEq(setting, "sfxVolume", key)
			table.insert(events, key)
		end,
		PlayShow = function(owner, key)
			if key ~= "ClashPulse" then -- the ride of a travelling raid
				table.insert(events, key)
				return true
			end
			expectEq(pulse, nil)
			pulse = owner
			return true
		end,
		StopShow = function(owner)
			if owner ~= pulse then
				table.insert(events, "stop")
				return
			end
			pulse = nil
		end,
	}
end)
local audio = require(controllers.Effects.RaidAudio)
local assets = require(controllers.Effects.GameFeedbackAudioAssets)
local function check(expected)
	expectEq(table.concat(events, ","), expected)
	table.clear(events)
end

test("Task sounds follow progress and catch the last match or law when the board clears", function()
	local function sync(play, played)
		local fight = { Play = play, Played = played }
		audio.Sync(fight)
		audio.Sync(fight)
	end
	sync(nil)
	sync({ Kind = "Reels", Wants = { { Lit = false } } })
	sync({ Kind = "Reels", Wants = { { Lit = true } } })
	sync(nil, { n = 1, won = 1 })
	sync({ Kind = "Laws", N = 1 })
	sync({ Kind = "Laws", N = 2, Verdict = "Guilty" })
	sync(nil, { n = 2, won = 0.5, verdict = "Kept" })
	sync({ Kind = "Circuit", Links = { 1 } })
	sync({ Kind = "Circuit", Links = { 1, 2 } })
	sync({ Kind = "Circuit", Links = { 1 } })
	sync(nil, { n = 3, won = 0 })
	check("TaskReels,DrumLit,DrumLit,TaskLaws,LawBroken,TaskLaws,LawKept,TaskCircuit,CircuitLink")
	audio.Sync(nil)
end)

test("A travelling raid sounds once per change: ride, road, turn, cards and water", function()
	local function sync(travel)
		local fight = { Travel = travel, EndsAt = 1000 }
		audio.Sync(fight)
		audio.Sync(fight)
	end
	sync({ Kind = "Wagon", Turns = 0 })
	sync({ Kind = "Wagon", Turns = 0, Next = { Road = 2 } })
	sync({ Kind = "Wagon", Turns = 1 })
	check("RoadWarn,BoardTurn")
	sync({ Kind = "Wagon", Turns = 1, RideUntil = 105.5, Ride = 5.5, Offer = {} })
	audio.Tick(100, 1)
	audio.Tick(104.9, 1)
	audio.Tick(105, 1)
	sync({ Kind = "Wagon", Turns = 1, Rules = { "x" } })
	check("RideStart,RideLoop,RuleOffer,stop,RideStop,stop,CardTaken")
	audio.Sync(nil)
	sync({ Kind = "Barge", Water = 0.3 })
	sync({ Kind = "Barge", Water = 0.35 })
	sync({ Kind = "Barge", Water = 0.3 })
	sync({ Kind = "Barge", Water = 0.5, Sunk = 1 })
	sync({ Kind = "Barge", Water = 0.5, Sunk = 1, RideUntil = 205.5, Ride = 5.5 })
	audio.Tick(201, 1) -- 1.56 s into the ride: the slap comes 2.1 s later, as she lands
	audio.Tick(201.7, 1)
	audio.Tick(202, 1)
	check("WaterRise,WaterBailed,BoardFull,GateOpens,BargeDown")
	audio.Sync(nil)
	check("stop")
end)

test("The herd and the ring of gates have answers of their own", function()
	local function sync(play)
		audio.Sync({ Play = play })
	end
	sync({ Kind = "Herd", Herd = { { Cell = 1 }, { Cell = 4 } } })
	table.clear(events)
	sync({ Kind = "Herd", Herd = { { Cell = 2 }, { Cell = 5 } } })
	sync({ Kind = "Herd", Herd = { { Cell = 2, Lit = true }, { Cell = 5 } } })
	audio.Sync(nil)
	sync({ Kind = "Gates", N = 1 })
	table.clear(events)
	sync({ Kind = "Gates", N = 2, Verdict = "Kept" })
	sync({ Kind = "Gates", N = 3, Verdict = "Guilty" })
	audio.Sync(nil)
	check("RingShut,TaskGates,RingWrong,TaskGates")
end)

test("Only forward footfalls on the raid Sovereign play the step", function()
	local e = { variant = "StormSovereign", standsSince = 0, speed = 3, rig = { stride = 4 } }
	for _, distance in { 0, 1, 2, 2.1, 3.2, 4 } do
		audio.Walk(e, distance)
	end
	e.speed = -60
	audio.Walk(e, 1)
	e.speed = 0.0001
	audio.Walk(e, 2)
	check("SovereignStep,SovereignStep")
end)

test("Raid and tap feedback uses distinct guarded regions and a dedicated pulse", function()
	local last = {}
	for _, key in
		{
			"ScoreUp",
			"RoundWon",
			"RoundLost",
			"RuleOffer",
			"RulePick",
			"ClockLow",
			"NextChampion",
			"CutWarn",
			"DieStep",
			"CutHit",
			"EmperorOpen",
			"ClashStart",
			"ClashWin",
			"ClashLose",
			"PhaseUp",
			"LastSeconds",
			"PunchSwing",
			"PunchHit",
			"BossBreak",
			"ScoreUp2",
			"ScoreUp3",
			"PunchHit_2",
			"PunchHit_3",
			"PunchHit_4",
		}
	do
		local cue = assets[key]
		expect(cue.id > 0 and cue.start >= 0.2, key)
		expect(not last[cue.id .. ":" .. cue.start], key)
		expect(cue.finish > cue.start and cue.gain > 0, key)
		last[cue.id .. ":" .. cue.start] = true
	end
	expect(assets.ClashPulse.looped and assets.ClashPulse.id ~= assets.ScoreUp.id)
	expect(assets.ClashPulse.generated and not assets.ClashPulse.start and not assets.ClashPulse.finish)
	expectEq(assets.ClashPulse.gain, 0.135)
	for _, key in { "ScoreUp", "ScoreUp2", "ScoreUp3", "DieStep", "CircuitLink" } do
		expect(assets[key].generated, key)
		expect(assets[key].gain >= 0.116, key)
	end
	for _, key in
		{ "TaskReels", "TaskLaws", "TaskCircuit", "DrumLit", "LawKept", "LawBroken", "SovereignStep", "ThrownBack" }
	do
		expect(assets[key].generated, key)
		expect(assets[key].gain >= 0.1, key)
	end
	expect(assets.PunchSwing.gain < assets.PunchHit.gain)
end)

test("Culling cues follow the shared score and confirmed rule picks once", function()
	audio.Sync(nil)
	local function score(round, have, missed, offer, picked, nextAt)
		local fight = {
			Boss = "HighRoller",
			NextAt = nextAt,
			Score = { Round = round, Have = have, Missed = missed, Offer = offer, Rules = picked, At = 42 },
		}
		audio.Sync(fight)
		audio.Sync(fight)
	end
	score(1, 0)
	score(1, 5)
	score(2, 0, nil, {})
	score(2, 0, nil, nil, { "LongClock" })
	score(2, 0, 1, nil, { "LongClock" }, 50)
	check("ScoreUp,RoundWon,RuleOffer,RulePick,RoundLost,NextChampion")
	audio.Tick(32, 1)
	audio.Tick(32.1, 1)
	audio.Tick(33, 1)
	check("ClockLow,ClockLow")
	audio.Sync(nil)
end)

test("Shibuya warnings and clash results ignore repeated snapshots and silent teardown", function()
	local function sync(cuts, clash, won)
		local fight = { Boss = "HexEmperor", EndsAt = 60, Cuts = cuts, Clash = clash, ClashWon = won }
		audio.Sync(fight)
		audio.Sync(fight)
	end
	sync()
	sync({ { Id = 1, Cells = { 2, 3 } } })
	sync({ { Id = 1 }, { Id = 2 } })
	sync(nil, {})
	audio.Tick(40, 1)
	audio.Tick(40.1, 1)
	expect(pulse ~= nil)
	sync(nil, nil, true)
	expectEq(pulse, nil)
	sync(nil, {})
	audio.Tick(50, 1)
	sync(nil, nil, false)
	check("CutWarn,CutWarn,ClashStart,ClashWin,ClashStart,LastSeconds,ClashLose")
	sync(nil, {})
	audio.Tick(51, 1)
	audio.Sync(nil)
	expectEq(pulse, nil)
	check("ClashStart,LastSeconds")
end)

test("Only a damaging cut or a full break bar creates the corresponding impact", function()
	audio.Event({ Ability = "SeveringLine", Info = { CutHit = false } })
	audio.Event({ Ability = "SeveringLine", Info = { CutHit = true } })
	audio.Event({ Ability = "SeveringLine", Info = { Op = "open" } })
	audio.Event({ Ability = "SeveringLine", Info = { Op = "open", Broke = true } })
	audio.Event({ Ability = "Break" })
	check("CutHit,EmperorOpen,BossBreak,EmperorOpen,BossBreak")
end)
