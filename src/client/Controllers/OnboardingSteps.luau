-- First-match onboarding, pure part (FirstRunHints draws it; onboarding.spec covers this). One ordered step table, shown once:
-- summon, merge, hearts, speed, then the tap-cast star the first time a die can cast. The server flag profile.Onboarded
-- (snapshot Onboarded) ends it for good; the client sends FinishOnboarding when Pick reports `finished` (all steps done, the match
-- ended after the required steps, or the player skipped). Text is a few words, "press" not
-- "tap" (phones and PC read the same line). Duel never shows a step.
--   Target = Hud object the arrow points at (nil = no object: a card at the hotbar), Timed = { After, For } seconds into wave 1,
--   Gate = fn(snap) -> bool the step may show, Done = fn(snap, state) -> bool, Final = the step ends the sequence but is not required.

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

OnboardingSteps.Steps = table.freeze({
	table.freeze({
		Id = "Summon",
		Target = "Summon",
		Text = "Press SUMMON twice.",
		Done = function(snap)
			return (snap.Summons or 0) >= SUMMONS_TO_TEACH
		end,
	}),
	table.freeze({
		Id = "Merge",
		Text = "Drag a die onto its match to merge.",
		Gate = hasPair, -- the first summons rarely match: say nothing until two dice do
		Done = function(snap)
			return (snap.Merges or 0) >= 1
		end,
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
			return type(snap.Speed) == "table" and snap.Speed.Mine == true
		end,
	}),
	table.freeze({
		Id = "Cast",
		Target = "Cast",
		Text = "Press the star to cast.",
		Final = true,
		Gate = castable,
		Done = function(snap, state)
			if castable(snap) then
				state.castSeen = true
			end
			return state.castSeen == true and not castable(snap) -- it was ready, now it is cooling down: it was cast
		end,
	}),
})

-- state = the client's persistent table ({}); it keeps progress across the matches of one session.
-- Returns (step or nil, finished). `finished` is true once: tell the server (FinishOnboarding), then stop calling.
function OnboardingSteps.Pick(snap: any, state: any, now: number): (any?, boolean)
	if type(snap) ~= "table" or snap.Onboarded ~= false or state.sent then
		return nil, false
	end
	local done = state.done or {}
	state.done = done
	if state.skipped then
		return nil, true
	end
	local playing = snap.Phase == "Playing" and snap.Mode ~= "Duel"
	if not playing then
		state.waveAt = nil
		local required = true
		for _, step in OnboardingSteps.Steps do
			required = required and (done[step.Id] == true or step.Final == true)
		end
		return nil, required and snap.Phase ~= nil and snap.Phase ~= "Loading" and state.sawPlaying == true
	end
	state.sawPlaying = true
	for _, step in OnboardingSteps.Steps do
		if not done[step.Id] then
			local timed = step.Timed
			if timed then -- shown only for a window after wave 1 starts
				if (snap.Wave or 0) < 1 then
					return nil, false
				end
				state.waveAt = state.waveAt or now
				local age = now - state.waveAt
				if age >= timed.After + timed.For or (step.Done ~= nil and step.Done(snap, state)) then
					done[step.Id] = true
					continue
				end
				return if age >= timed.After then step else nil, false
			end
			if step.Done(snap, state) then
				done[step.Id] = true
				continue
			end
			if step.Gate and not step.Gate(snap) then
				return nil, false
			end
			return step, false
		end
	end
	return nil, true -- every step done
end

return OnboardingSteps
