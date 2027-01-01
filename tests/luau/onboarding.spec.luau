-- First-match onboarding steps (client OnboardingSteps): the order, the once-only flag, skip, and never in a Duel.

local OnboardingSteps =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.OnboardingSteps)

local function snap(extra)
	local s = { Phase = "Playing", Mode = "Solo", Onboarded = false, Summons = 0, Merges = 0, Wave = 0 }
	for k, v in extra or {} do
		s[k] = v
	end
	return s
end

local function id(step)
	return if step then step.Id else nil
end

test("the table is ordered summon, match, merge, again, hearts, speed, cast; every step has a Text", function()
	local ids = {}
	for _, step in OnboardingSteps.Steps do
		table.insert(ids, step.Id)
		expect(type(step.Text) == "string", step.Id .. " has text")
	end
	expectEq(table.concat(ids, ","), "Summon,Match,Merge,Again,Hearts,Speed,Cast", "order")
end)

test("steps run in order as the match snapshot moves on", function()
	local state = {}
	expectEq(id(OnboardingSteps.Pick(snap(), state, 0)), "Summon", "first summon")
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 1 }), state, 0)), "Summon", "one summon is not enough")
	local two = { { T = "C01", P = 1 }, false, { T = "C02", P = 1 } }
	expectEq(
		id(OnboardingSteps.Pick(snap({ Summons = 2, Board = two }), state, 0)),
		"Match",
		"no match yet: keep summoning"
	)
	two[4] = { T = "C02", P = 2 }
	expectEq(
		id(OnboardingSteps.Pick(snap({ Summons = 3, Board = two }), state, 0)),
		"Match",
		"same die, other pip: no match"
	)
	two[5] = { T = "C01", P = 1 }
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 4, Board = two }), state, 0)), "Merge", "a pair: merge it")
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 3, Merges = 1 }), state, 0)), nil, "the rest waits for wave 1")
	expectEq(
		id(OnboardingSteps.Pick(snap({ Summons = 3, Merges = 1, Wave = 1 }), state, 10)),
		"Again",
		"the first merge: do it again"
	)
	expectEq(
		id(OnboardingSteps.Pick(snap({ Merges = 1, Wave = 1, Speed = { Mine = 1 } }), state, 14.5)),
		"Hearts",
		"hearts window"
	)
	expectEq(
		id(OnboardingSteps.Pick(snap({ Merges = 1, Wave = 1, Speed = { Mine = 1 } }), state, 20)),
		"Speed",
		"then speed"
	)
	local step = OnboardingSteps.Pick(snap({ Merges = 1, Wave = 2, Speed = { Mine = 2 } }), state, 21)
	expect(step == nil and not state.over, "cast waits until a die can cast")
end)

test("cast shows when a die can cast, and finishes the sequence once it was cast", function()
	local state = { done = { Summon = true, Match = true, Merge = true, Again = true, Hearts = true, Speed = true } }
	local ready = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 7, CdLeft = 0 } } })
	expectEq(id(OnboardingSteps.Pick(ready, state, 0)), "Cast", "ready star")
	local cooling = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 7, CdLeft = 5 } } })
	local step, finished = OnboardingSteps.Pick(cooling, state, 1)
	expect(step == nil and finished, "cast happened: finished")
	local notYet = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 3, CdLeft = 0 } } })
	expectEq(
		id(
			OnboardingSteps.Pick(
				notYet,
				{ done = { Summon = true, Match = true, Merge = true, Again = true, Hearts = true, Speed = true } },
				0
			)
		),
		nil,
		"pip too low"
	)
end)

test("saved at the first merge, so a rejoin never repeats it; the rest of that run still gets its steps", function()
	local state = { sawPlaying = true, done = { Summon = true, Match = true } }
	local _, early = OnboardingSteps.Pick(snap({ Summons = 3 }), state, 0)
	expect(not early, "nothing learned yet")
	local merged = snap({ Summons = 3, Merges = 1, Wave = 1 })
	local _, save = OnboardingSteps.Pick(merged, state, 10)
	expect(save, "the first merge saves")
	state.sent, merged.Onboarded = true, true
	local step, again = OnboardingSteps.Pick(merged, state, 15)
	expectEq(id(step), "Hearts", "the run goes on with its steps")
	expect(not again, "sent once")
	expectEq(id(OnboardingSteps.Pick(merged, {}, 15)), nil, "a rejoin shows nothing")
end)

test("the first run ending saves it, whatever was done; leaving before a merge does not", function()
	local state = { sawPlaying = true, done = { Summon = true } }
	local _, save = OnboardingSteps.Pick(snap({ Phase = "Ended" }), state, 0)
	expect(save, "the first run is over")
	state.sent = true
	expectEq(id(OnboardingSteps.Pick(snap(), state, 0)), nil, "the second run shows nothing")
	local _, left = OnboardingSteps.Pick(snap({ Phase = "Lobby" }), { sawPlaying = true, done = { Summon = true } }, 0)
	expect(not left, "left before learning to merge: the next run teaches it")
	local _, lobby = OnboardingSteps.Pick(snap({ Phase = "Lobby" }), {}, 0)
	expect(not lobby, "never finishes before a match was played")
end)

test("skip finishes at once; an Onboarded profile and a Duel never show a step", function()
	local state = { skipped = true }
	local step, finished = OnboardingSteps.Pick(snap(), state, 0)
	expect(step == nil and finished, "skipped")
	expectEq(id(OnboardingSteps.Pick(snap({ Onboarded = true }), {}, 0)), nil, "already onboarded")
	expect(
		select(2, OnboardingSteps.Pick(snap({ Onboarded = true }), { skipped = true }, 0)) == false,
		"no repeat send"
	)
	expectEq(id(OnboardingSteps.Pick(snap({ Mode = "Duel" }), {}, 0)), nil, "Duel")
	expectEq(id(OnboardingSteps.Pick(nil, {}, 0)), nil, "no snapshot")
	local unknown = snap()
	unknown.Onboarded = nil
	expectEq(id(OnboardingSteps.Pick(unknown, {}, 0)), nil, "an unknown flag shows nothing")
	expect(select(2, OnboardingSteps.Pick(snap(), { skipped = true, sent = true }, 0)) == false, "a skip is sent once")
end)

test("an admin clears the flag: the steps start over on the next run, never inside the running one", function()
	local state = { skipped = true, sent = true }
	OnboardingSteps.Pick(snap({ Phase = "Lobby", Onboarded = true }), state, 0)
	expectEq(id(OnboardingSteps.Pick(snap({ Phase = "Lobby" }), state, 0)), nil, "nothing in the lobby")
	local step, save = OnboardingSteps.Pick(snap(), state, 0)
	expect(id(step) == "Summon" and not save, "the next run starts at the first step")

	state = { saved = true, over = true, sawPlaying = true }
	local mid = snap({ Summons = 5, Merges = 2, Wave = 3 })
	step, save = OnboardingSteps.Pick(mid, state, 0)
	expect(step == nil and not save, "mid-run: waits")
	step, save = OnboardingSteps.Pick(snap({ Phase = "Ended" }), state, 0)
	expect(step == nil and not save, "that run ending does not use it up")
	step, save = OnboardingSteps.Pick(snap(), state, 0)
	expect(id(step) == "Summon" and not save, "the run after it shows them")
	expectEq(
		id(OnboardingSteps.Pick(snap(), { saved = true, over = true }, 0)),
		"Summon",
		"cleared right as a run starts"
	)
end)

test("nudge: a pair left lying for six seconds in the first run, also after a skip, never for a regular", function()
	local pair = { { T = "C01", P = 1 }, { T = "C01", P = 1 } }
	local function run(extra)
		extra.RunsPlayed = extra.RunsPlayed or 0
		extra.Onboarded = true
		return snap(extra)
	end
	local state = {}
	expect(not OnboardingSteps.Nudge(run({ Board = pair, Merges = 2 }), state, 10), "just matched")
	expect(not OnboardingSteps.Nudge(run({ Board = pair, Merges = 2 }), state, 15), "five seconds")
	expect(OnboardingSteps.Nudge(run({ Board = pair, Merges = 2 }), state, 16), "six seconds")
	expect(not OnboardingSteps.Nudge(run({ Board = pair, Merges = 3 }), state, 17), "a merge starts the wait again")
	expect(not OnboardingSteps.Nudge(run({ Board = {}, Merges = 3 }), state, 40), "no pair")
	expect(not OnboardingSteps.Nudge(run({ Board = pair, Merges = 3 }), state, 41), "a new pair waits its own time")
	for _, extra in { { RunsPlayed = 1 }, { Mode = "Duel" }, { Phase = "Ended" } } do
		extra.Board, extra.Merges = pair, 3
		expect(not OnboardingSteps.Nudge(run(extra), { since = 0, merges = 3 }, 99), "not here")
	end
end)

test("idle: a new player who merged once and stops is told to keep summoning, and only when they can", function()
	local function run(extra)
		local s = snap({ RunsPlayed = 0, Merges = 1, Summons = 3, MP = 20, SummonCost = 10 })
		s.Board = { { T = "C01", P = 2 }, false }
		for k, v in extra or {} do
			s[k] = v
		end
		return s
	end
	local state = {}
	expect(not OnboardingSteps.IsIdle(run(), state, 10), "just summoned")
	expect(OnboardingSteps.IsIdle(run(), state, 15), "five seconds of nothing")
	expect(not OnboardingSteps.IsIdle(run({ Summons = 4 }), state, 16), "a summon starts the wait again")
	for name, extra in
		{
			broke = { MP = 5 },
			full = { Board = { { T = "C01", P = 2 } } },
			pair = { Board = { { T = "C01", P = 1 }, { T = "C01", P = 1 }, false } },
			regular = { RunsPlayed = 1 },
			unmerged = { Merges = 0 },
			duel = { Mode = "Duel" },
			ended = { Phase = "Ended" },
		}
	do
		expect(not OnboardingSteps.IsIdle(run(extra), { since = 0, summons = 3 }, 99), name)
	end
end)

test("first roll: only for a player who can pay, may roll here and never did", function()
	local Coach = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Coach)
	local function meta(gems, allowed, rolls)
		return { Gems = gems, RollAllowed = allowed, Quests = { { Id = "S1", Progress = rolls, Goal = 1 } } }
	end
	expect(Coach.firstRoll(meta(500, true, 0)), "a new player")
	expect(not Coach.firstRoll(meta(500, true, 1)), "rolled before")
	expect(not Coach.firstRoll(meta(99, true, 0)), "no Gems")
	expect(not Coach.firstRoll(meta(500, false, 0)), "paid random items are off in their region")
	expect(not Coach.firstRoll({ Gems = 500, RollAllowed = true }), "the quests are not here yet")
end)
