-- The tense moments of a match, pure part (TenseMoments draws them; tense.spec covers this): the DANGER state while an enemy is close to
-- the base, the CLOSE CALL when the player gets out of it, and the Co-op Duo Merge call. Text is a few words, "press" words only.

local Movesets = require(game:GetService("ReplicatedStorage").Shared.Movesets)

local TenseLogic = {}

TenseLogic.ENTER, TenseLogic.LEAVE, TenseLogic.LAST = 0.72, 0.62, 0.87 -- share of the road the front enemy has walked
local MIN_DANGER, CALL_GAP = 1, 12 -- seconds in danger before a CLOSE CALL counts, and between two of them

-- state = a persistent table ({}). input = { Now, Front (0..1), Lives, Pair, Ult, Mate (the partner just merged),
-- Calm (a Story stage: no danger calls) }.
-- Returns { Level = 0 | 1 | 2, Text?, Tone? = "Danger" | "Duo", Guide (light the mergeable pair), Event? = "Danger" | "Close" }.
function TenseLogic.Step(state: any, input: any)
	local event
	if state.since then
		if input.Lives < state.lives then
			state.hit = true
		end
		if input.Front < TenseLogic.LEAVE then
			local held = input.Now - state.since >= MIN_DANGER
			if held and not state.hit and input.Now - (state.calledAt or -math.huge) >= CALL_GAP then
				event, state.calledAt = "Close", input.Now
			end
			state.since = nil
		end
	elseif input.Front >= TenseLogic.ENTER and not input.Calm then
		state.since, state.hit, event = input.Now, false, "Danger"
	end
	state.lives = input.Lives
	local level = if not state.since then 0 elseif input.Front >= TenseLogic.LAST then 2 else 1
	local text, tone
	if input.Mate and input.Pair then
		text, tone = "MERGE NOW FOR A DUO MERGE!", "Duo"
	elseif level > 0 then
		text, tone = "DANGER!", "Danger"
	end
	return {
		Level = level,
		Text = text,
		Tone = tone,
		Guide = text ~= nil and input.Pair == true and not (tone == "Danger" and input.Ult),
		Event = event,
	}
end

-- The pairs on a board: "L09L10" -> { cell, cell } (ids in order, so both dice of a pair name the same one).
function TenseLogic.BondPairs(board: { [number]: any }): { [string]: { number } }
	local cells, pairs = {}, {}
	for cell, entry in board do
		if entry then -- the State sends an empty cell as false
			cells[entry.T] = math.min(cells[entry.T] or cell, cell)
		end
	end
	for id, cell in cells do
		local bond = Movesets.Dice[id] and Movesets.Dice[id].bond
		local other = bond and bond.when and bond.when.With
		if other and cells[other] then
			pairs[if id < other then id .. other else other .. id] = { cell, cells[other] }
		end
	end
	return pairs
end

return TenseLogic
