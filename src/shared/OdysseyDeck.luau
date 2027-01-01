-- The deck of an ODYSSEY run (owner, 2026-12-30). The event lends every player the same five dice, so a new player can win its first stage on day
-- one; no other die may come along, except the dice of the event itself: an equipped one keeps its slot in place of a loaner. The server builds
-- the run from it (Rules/Raids.Fighter), the Odyssey page shows it.
local OdysseyDeck = {}

-- *tune* Level 3 of these five clears stage 1 of both journeys (bots, docs/BALANCING.md).
OdysseyDeck.Level = 3 -- of a loaner, and the least an event die fights at
OdysseyDeck.Loaners = table.freeze({ "L08", "L05", "L03", "E11", "E01" }) -- the strongest first: an event die takes the place of the weakest
OdysseyDeck.Event = table.freeze({
	C21 = true,
	C22 = true,
	R17 = true,
	R18 = true,
	E13 = true,
	E14 = true,
	L14 = true,
	L15 = true,
	M10 = true,
	M11 = true,
	S08 = true,
	S09 = true,
	S10 = true,
	S11 = true,
	S12 = true,
})

-- The five dice a player with this equipped deck fights with, slot by slot: { Id, Loan = true for a borrowed one }.
function OdysseyDeck.Fill(deck: { string }?): { { Id: string, Loan: boolean } }
	local out, loans = {}, 0
	for slot = 1, #OdysseyDeck.Loaners do
		local id = if deck then deck[slot] else nil
		if id == nil or not OdysseyDeck.Event[id] then
			loans += 1
			id = OdysseyDeck.Loaners[loans]
			out[slot] = { Id = id, Loan = true }
		else
			out[slot] = { Id = id, Loan = false }
		end
	end
	return out
end

return table.freeze(OdysseyDeck)
