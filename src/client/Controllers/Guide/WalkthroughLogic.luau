-- Guidebook walkthroughs: the on-screen steps that play when a Guide row is clicked. Pure data + rules (no Roblox UI).
-- A step: { Text, Open = lobby menu that must be open, Hud = its lobby button (nil: opened another way), Label = the
-- button's name on screen (default Open), OpenText = what to say while it is shut (default "Open the <Label> menu."),
-- Walk = "Roll" | "Trait": arrows on the ground lead to that lobby spot while the player has not arrived (shown when the step has no target, or its menu is shut).
-- Target = GuideTarget attribute or Name of the thing to press }.
-- Open: while that menu is shut the card says how to open it and points at Hud (if it has one).
-- Target: it is outlined with the rest of the screen dimmed, and pressing it advances; with no target (or none on screen)
-- the card has a NEXT button instead.

local WalkthroughLogic = {}

local STEPS = {
	Tour = { -- first join: a look around the Guidebook, ending with a tap on the first step (which plays that step's own guide)
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "The Guidebook lists what to do. Finish a step, claim its reward.",
			Target = "GuideList",
		},
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "Here are the rewards you earn for finishing it all.",
			Target = "GuideRewards",
		},
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "Tap your first step to be shown how, one step at a time!",
			Target = "GuideNow",
		},
	},
	G3 = { -- Start a Game
		{ Open = "Play", Hud = "Play", Text = "Pick a world, then press SOLO.", Target = "Start" },
	},
	G2 = { -- Daily Reward
		{ Open = "Daily", Hud = "Daily", Text = "Press CLAIM to take today's reward.", Target = "Claim" },
	},
	S1 = { -- Roll for Dice (the Roll menu is a walk-up station, not a lobby button)
		{ Walk = "Roll", Text = "Walk up to the Roll station in the lobby and press E." },
		{
			Open = "Roll",
			Walk = "Roll",
			OpenText = "Walk up to the Roll station and press E to open it.",
			Text = "Press ROLL to get a new die.",
			Target = "Roll1",
		},
	},
	G5 = { -- Use a Tablet (the lobby's Items button opens the Bag on its Items tab)
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Tap a Tablet.", Target = "GuideTablet" },
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Press USE, then pick a die.", Target = "Use" },
	},
	G6 = { -- Upgrade a Die (the lobby's Dice button opens the Bag on its Dice tab)
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Tap one of your dice.", Target = "GuideDie" },
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press UPGRADE.", Target = "Upgrade" },
	},
	G7 = { -- Play a 1v1 Match
		{ Open = "Play", Hud = "Play", Text = "Open the 1v1 tab.", Target = "Tab2" },
		{ Open = "Play", Hud = "Play", Text = "Press FIND MATCH and play the duel to the end.", Target = "FindMatch" },
	},
	G8 = { -- Reroll a Trait
		{ Walk = "Trait", Text = "Walk to the Trait NPC in the lobby and press E near them." },
		{
			Open = "Trait",
			Walk = "Trait",
			OpenText = "Walk to the Trait NPC and press E to open it.",
			Text = "Pick a die, then press REROLL.",
			Target = "Reroll",
		},
	},
	G9 = { -- Claim a Quest
		{ Open = "Quests", Hud = "Quests", Text = "Tap a finished quest.", Target = "GuideQuestDone" },
		{ Open = "Quests", Hud = "Quests", Text = "Press CLAIM.", Target = "GuideClaim" },
	},
	G10 = { -- Redeem the code
		{
			Open = "Codes",
			Hud = "Codes",
			Text = "The code RELEASE is typed in for you. Press NEXT.",
			Target = "Box",
			Fill = "RELEASE",
		},
		{ Open = "Codes", Hud = "Codes", Text = "Press REDEEM.", Target = "Redeem" },
	},
}

function WalkthroughLogic.Steps(id: string)
	return STEPS[id]
end

function WalkthroughLogic.Ids()
	local out = {}
	for id in STEPS do
		if id ~= "Tour" then -- the quest steps only
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- What the card shows for step `idx`: { Kind = "Done" } past the end; { Kind = "Open", Menu, Hud, Text } while the step's
-- menu is shut; else { Kind = "Step", Text, Target, Index, Total }. `isOpen(menu)` answers whether a menu window is open.
function WalkthroughLogic.View(steps, idx: number, isOpen: (string) -> boolean)
	local step = steps[idx]
	if not step then
		return { Kind = "Done" }
	end
	if step.Open and not isOpen(step.Open) then
		return {
			Kind = "Open",
			Menu = step.Open,
			Hud = step.Hud,
			Text = step.OpenText or `Open the {step.Label or step.Open} menu.`,
			Index = idx,
			Total = #steps,
		}
	end
	return { Kind = "Step", Text = step.Text, Target = step.Target, Fill = step.Fill, Index = idx, Total = #steps }
end

return WalkthroughLogic
