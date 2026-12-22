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

test("the table is ordered summon, merge, hearts, speed, cast; every step has a Text", function()
	local ids = {}
	for _, step in OnboardingSteps.Steps do
		table.insert(ids, step.Id)
		expect(type(step.Text) == "string", step.Id .. " has text")
	end
	expectEq(table.concat(ids, ","), "Summon,Merge,Hearts,Speed,Cast", "order")
end)

test("steps run in order as the match snapshot moves on", function()
	local state = {}
	expectEq(id(OnboardingSteps.Pick(snap(), state, 0)), "Summon", "first summon")
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 1 }), state, 0)), "Summon", "one summon is not enough")
	local two = { { T = "C01", P = 1 }, false, { T = "C02", P = 1 } }
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 2, Board = two }), state, 0)), nil, "no match yet: nothing shown")
	two[4] = { T = "C02", P = 2 }
	expectEq(
		id(OnboardingSteps.Pick(snap({ Summons = 3, Board = two }), state, 0)),
		nil,
		"same die, other pip: no match"
	)
	two[5] = { T = "C01", P = 1 }
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 4, Board = two }), state, 0)), "Merge", "a pair: merge it")
	expectEq(id(OnboardingSteps.Pick(snap({ Summons = 3, Merges = 1 }), state, 0)), nil, "hearts wait for wave 1")
	expectEq(
		id(OnboardingSteps.Pick(snap({ Summons = 3, Merges = 1, Wave = 1 }), state, 10)),
		nil,
		"hearts wait 4 s into the wave"
	)
	expectEq(
		id(OnboardingSteps.Pick(snap({ Merges = 1, Wave = 1, Speed = { Mine = false } }), state, 14.5)),
		"Hearts",
		"hearts window"
	)
	expectEq(
		id(OnboardingSteps.Pick(snap({ Merges = 1, Wave = 1, Speed = { Mine = false } }), state, 20)),
		"Speed",
		"then speed"
	)
	local step, finished = OnboardingSteps.Pick(snap({ Merges = 1, Wave = 2, Speed = { Mine = true } }), state, 21)
	expect(step == nil and not finished, "cast waits until a die can cast")
end)

test("cast shows when a die can cast, and finishes the sequence once it was cast", function()
	local state = { done = { Summon = true, Merge = true, Hearts = true, Speed = true } }
	local ready = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 7, CdLeft = 0 } } })
	expectEq(id(OnboardingSteps.Pick(ready, state, 0)), "Cast", "ready star")
	local cooling = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 7, CdLeft = 5 } } })
	local step, finished = OnboardingSteps.Pick(cooling, state, 1)
	expect(step == nil and finished, "cast happened: finished")
	local notYet = snap({ Moves = { { Tap = true, TapPip = 7, Pip = 3, CdLeft = 0 } } })
	expectEq(
		id(OnboardingSteps.Pick(notYet, { done = { Summon = true, Merge = true, Hearts = true, Speed = true } }, 0)),
		nil,
		"pip too low"
	)
end)

test("the match ending after the required steps finishes it without the cast", function()
	local state = { sawPlaying = true, done = { Summon = true, Merge = true, Hearts = true, Speed = true } }
	local _, finished = OnboardingSteps.Pick(snap({ Phase = "Ended" }), state, 0)
	expect(finished, "finished at the end of the match")
	local early = { sawPlaying = true, done = { Summon = true } }
	local _, notYet = OnboardingSteps.Pick(snap({ Phase = "Ended" }), early, 0)
	expect(not notYet, "an early exit keeps the steps for the next match")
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
	local sent = { sent = true }
	expect(
		select(2, OnboardingSteps.Pick(snap(), sent, 0)) == false and id(OnboardingSteps.Pick(snap(), sent, 0)) == nil,
		"after the send, quiet"
	)
end)
