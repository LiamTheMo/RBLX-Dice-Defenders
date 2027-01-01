-- First-match onboarding, pure part (FirstRunHints draws it; onboarding.spec covers this). One ordered step table, shown once:
-- summon, summon until two dice match, merge, do it again, hearts, speed, then the tap-cast star the first time a die can cast. The server flag profile.Onboarded
-- (snapshot Onboarded) keeps it away for good; the client sends FinishOnboarding when Pick reports `save`: at the first merge, the end
-- of the first run or a skip, so leaving the game mid-run does not bring it back. The rest of that run still gets its steps. Text is a few words, "press" not
-- "tap" (phones and PC read the same line). Duel never shows a step. The admin panel can clear the flag: the steps then start over on the
-- next run.
--   Target = Hud object the arrow points at (nil = no object: a card at the hotbar), Timed = { After, For } seconds into wave 1,
--   Gate = fn(snap) -> bool the step may show, Done = fn(snap, state) -> bool.

local OnboardingSteps = {}

local SUMMONS_TO_TEACH = 2

-- A deck die with a tap move that can be cast right now (the server's Moveset.View rows: Tap, TapPip, Pip, CdLeft, Charge, Need).
local function castable(snap: any): boolean
	if type(snap.Moves) ~= "table" then
		return false
	end
	for _, row in snap.Moves do
		if
			type(row) == "table"
			and row.Tap == true
			and (row.Pip or 0) >= (row.TapPip or 1)
			and (row.CdLeft or 0) <= 0
			and (row.Need == nil or (row.Charge or 0) >= row.Need)
		then
			return true
		end
	end
	return false
end

-- Two dice on the board that merge (same die, same pip below the top one, not locked): BoardView's canMerge without the Joker.
local function hasPair(snap: any): boolean
	local seen = {}
	for _, cell in if type(snap.Board) == "table" then snap.Board else {} do
		if type(cell) == "table" and not cell.L and (cell.P or 7) <= 6 then
			local key = `{cell.T}:{cell.P}`
			if seen[key] then
				return true
			end
			seen[key] = true
		end
	end
	return false
end

OnboardingSteps.HasPair, OnboardingSteps.Castable = hasPair, castable -- TenseMoments asks the same two questions

OnboardingSteps.Steps = table.freeze({
	table.freeze({
		Id = "Summon",
		Target = "Summon",
		Text = "Press SUMMON twice.",
		Done = function(snap)
			return (snap.Summons or 0) >= SUMMONS_TO_TEACH
		end,
	}),
	table.freeze({ -- no Target: nothing is darkened while the player waits for MP
		Id = "Match",
		Text = "Keep pressing SUMMON until two dice match.",
		Done = function(snap)
			return hasPair(snap) or (snap.Merges or 0) >= 1
		end,
	}),
	table.freeze({
		Id = "Merge",
		Text = "Drag a die onto its match.",
		Gate = hasPair, -- the first summons rarely match: say nothing until two dice do
		Done = function(snap)
			return (snap.Merges or 0) >= 1
		end,
	}),
	table.freeze({ -- without it many stopped here, with two or three dice, and lost by wave 3
		Id = "Again",
		Target = "Summon",
		Text = "Summon and merge again!",
		Timed = table.freeze({ After = 0, For = 4 }),
	}),
	table.freeze({
		Id = "Hearts",
		Target = "Hearts",
		Text = "Enemies that get through cost hearts.",
		Timed = table.freeze({ After = 4, For = 5 }), -- ends by its timer only
	}),
	table.freeze({
		Id = "Speed",
		Target = "Speed",
		Text = "Press for 2x speed.",
		Timed = table.freeze({ After = 9, For = 6 }), -- a hint, never a lock: summoning stays tappable
		Done = function(snap)
			return type(snap.Speed) == "table" and snap.Speed.Mine >= 2
		end,
	}),
	table.freeze({
		Id = "Cast",
		Target = "Cast",
		Text = "Press the star to cast.",
		Gate = function(snap)
			return snap.CastTaught ~= false and castable(snap) -- a first game with a borrowed die teaches it on the first boss (Hold)
		end,
		Done = function(snap, state)
			if snap.CastTaught then
				return true
			end
			if castable(snap) then
				state.castSeen = true
			end
			return state.castSeen == true and not castable(snap) -- it was ready, now it is cooling down: it was cast
		end,
	}),
})

-- The match stands still on the first boss (snapshot CastHold) until the star of the borrowed die is pressed: everything else is dark.
OnboardingSteps.Hold = table.freeze({ Id = "Hold", Target = "Cast", Text = "Press the star to use its ability!" })

-- state = the client's persistent table ({}); it keeps progress across the matches of one session.
-- Returns (step or nil, save). `save`: tell the server (FinishOnboarding), then set state.sent.
function OnboardingSteps.Pick(snap: any, state: any, now: number): (any?, boolean)
	if type(snap) == "table" and snap.Onboarded == true then
		state.saved = true
	elseif type(snap) == "table" and snap.Onboarded == false and state.saved then -- an admin cleared the flag: start over
		table.clear(state)
		state.wait = snap.Phase == "Playing" and (snap.Summons or 0) > 0 -- mid-run: its old merges would tick the steps off
	end
	if state.wait then
		if type(snap) == "table" and snap.Phase == "Playing" then
			return nil, false
		end
		state.wait = nil
	end
	if type(snap) ~= "table" or type(snap.Onboarded) ~= "boolean" or (snap.Onboarded and not state.sawPlaying) then
		return nil, false
	end
	local unsaved = not snap.Onboarded and not state.sent
	local done = state.done or {}
	state.done = done
	if state.skipped or state.over then
		return nil, unsaved
	end
	local playing = snap.Phase == "Playing" and snap.Mode ~= "Duel"
	if not playing then
		state.waveAt = nil
		state.over = state.sawPlaying == true and (snap.Phase == "Ended" or done.Merge == true)
		return nil, unsaved and state.over
	end
	state.sawPlaying = true
	for _, step in OnboardingSteps.Steps do
		if not done[step.Id] then
			local timed = step.Timed
			if timed then -- shown only for a window after wave 1 starts
				if (snap.Wave or 0) < 1 then
					return nil, unsaved and done.Merge == true
				end
				state.waveAt = state.waveAt or now
				local age = now - state.waveAt
				if age >= timed.After + timed.For or (step.Done ~= nil and step.Done(snap, state)) then
					done[step.Id] = true
					continue
				end
				return if age >= timed.After then step else nil, unsaved and done.Merge == true
			end
			if step.Done(snap, state) then
				done[step.Id] = true
				continue
			end
			local show = step.Gate == nil or step.Gate(snap)
			return if show then step else nil, unsaved and done.Merge == true
		end
	end
	state.over = true -- every step done
	return nil, unsaved
end

-- The first run, two matching dice left lying for a while: the finger shows the drag, without a word, whether or not they closed the
-- steps. `state` is its own table.
local NUDGE_AFTER = 6 -- seconds a pair waits
function OnboardingSteps.Nudge(snap: any, state: any, now: number): boolean
	if
		type(snap) ~= "table"
		or snap.Phase ~= "Playing"
		or snap.Mode == "Duel"
		or snap.RunsPlayed ~= 0
		or not hasPair(snap)
	then
		state.since = nil
		return false
	end
	if state.since == nil or state.merges ~= snap.Merges then
		state.since, state.merges = now, snap.Merges
	end
	return now - state.since >= NUDGE_AFTER
end

-- The first run of a player who merged once and then only watches: SUMMON is affordable, a cell is free and no pair lies there (Nudge shows those).
-- `state` is its own table.
local IDLE_AFTER = 5
OnboardingSteps.Idle = table.freeze({
	Id = "Idle",
	Target = "Summon",
	Text = "Keep pressing SUMMON!", -- short: on a phone a longer card covers the board,
})
function OnboardingSteps.IsIdle(snap: any, state: any, now: number): boolean
	if
		type(snap) ~= "table"
		or snap.Phase ~= "Playing"
		or snap.Mode == "Duel"
		or snap.RunsPlayed ~= 0
		or (snap.Merges or 0) < 1
		or (snap.MP or 0) < (snap.SummonCost or math.huge)
		or type(snap.Board) ~= "table"
		or not table.find(snap.Board, false)
		or hasPair(snap)
	then
		state.since = nil
		return false
	end
	if state.since == nil or state.summons ~= snap.Summons then
		state.since, state.summons = now, snap.Summons
	end
	return now - state.since >= IDLE_AFTER
end

return OnboardingSteps
