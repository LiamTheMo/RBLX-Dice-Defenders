-- Guidebook walkthroughs: the on-screen steps that play when a Guide row is clicked. Pure data + rules (no Roblox UI).
-- A step: { Text, Open = lobby menu that must be open, Hud = its lobby button (nil: opened another way), Label = the
-- button's name on screen (default Open), OpenText = what to say while it is shut (default "Open the <Label> menu."),
-- Walk = "Roll" | "Trait": arrows on the ground lead to that lobby spot while the player has not arrived (shown when the step has no target, or its menu is shut).
-- Target = GuideTarget attribute or Name of the thing to press, Until = menu name (the step ends by itself when that menu opens),
-- Gone = true (the step ends by itself when its target, once shown, goes away) }.
-- Open: while that menu is shut the card says how to open it and points at Hud (if it has one).
-- Target: it is outlined with the rest of the screen dimmed, and pressing it advances; with no target (or none on screen)
-- the card has a NEXT button instead.

local WalkthroughLogic = {}

local STEPS = {
	Tour = { -- first join: a look around the Guidebook, ending with a tap on the first step (which plays that step's own guide)
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "Complete steps for rewards.",
			Target = "GuideList",
		},
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "Finish the guide for these rewards.",
			Target = "GuideRewards",
		},
		{
			Open = "Guide",
			Hud = "Guide",
			Text = "Tap the first step.",
			Target = "GuideNow",
		},
	},
	G3 = { -- Start a Game
		{ Open = "Play", Hud = "Play", Text = "Pick STORY.", Target = "GuideStory" }, -- the Play menu opens on the mode select
		{ Open = "Play", Hud = "Play", Text = "Press SOLO.", Target = "GuideSolo" },
	},
	G2 = { -- Daily Reward
		{ Open = "Daily", Hud = "Daily", Text = "Press CLAIM.", Target = "Claim" },
	},
	S1 = { -- Roll for Dice (the Roll menu is a walk-up station, not a lobby button)
		{
			Open = "Roll",
			Walk = "Roll",
			OpenText = "Walk to the Roll station: follow the red arrows to the light beam.",
			Text = "Press ROLL MAX.",
			Target = "RollMax",
		},
	},
	G11 = { -- Equip five dice
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Select your best die first.", Target = "GuideEquipDie" },
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press EQUIP.", Target = "Equip" },
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Tap an equipped die to replace it.",
			Target = "GuideSwapGrid",
		},
	},
	G5 = { -- Use a Shard (the lobby's Items button opens the Bag on its Items tab)
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Select a shard.", Target = "GuideTablet" },
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Press USE.", Target = "Use" },
		-- the shard popup: the dice area is outlined, then (once a die is picked) CONFIRM (Walkthrough switches the target)
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Pick a die to copy.", Target = "GuideTabletPick" },
	},
	G6 = { -- Upgrade a Die (the lobby's Dice button opens the Bag on its Dice tab)
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Select a die to upgrade.", Target = "GuideDie" },
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press UPGRADE.", Target = "Upgrade" },
	},
	G8 = { -- Reroll a Trait
		{ Walk = "Trait", Text = "Go to Trait Reroll.", Until = "Trait" }, -- moves on by itself once the menu opens
		{
			Open = "Trait",
			Walk = "Trait",
			OpenText = "Open Trait Reroll.",
			Text = "Tap here to pick a die.",
			Target = "SelectDice",
		},
		{ Open = "Trait", Text = "Choose a die.", Target = "GuideTraitGrid", Gone = true }, -- moves on once the picker closes
		{ Open = "Trait", Text = "Press REROLL.", Target = "Reroll" },
	},
	G9 = { -- Claim a Quest
		{ Open = "Quests", Hud = "Quests", Text = "Select a completed quest.", Target = "GuideQuestDone" },
		{ Open = "Quests", Hud = "Quests", Text = "Press CLAIM.", Target = "GuideClaim" },
	},
	-- Guidebook II
	G12 = { -- Summon dice in runs
		{ Open = "Play", Hud = "Play", Text = "Pick STORY.", Target = "GuideStory" }, -- the Play menu opens on the mode select
		{ Open = "Play", Hud = "Play", Text = "Press SOLO.", Target = "GuideSolo" },
		{ Text = "Press SUMMON in the run to place dice." },
	},
	G13 = { -- Merge dice
		{ Text = "Drag a die onto a matching die to merge them." },
	},
	G14 = { -- Reach pip 5
		{ Text = "Keep merging matching dice: each merge adds a pip." },
	},
	G15 = { -- Clear World 1, Stage 1
		{ Open = "Play", Hud = "Play", Text = "Pick STORY.", Target = "GuideStory" },
		{ Open = "Play", Hud = "Play", Text = "Pick World 1, Stage 1, then press SOLO and play it to the end.", Target = "GuideSolo" },
	},
	G16 = { -- Level a die to 3
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Select a die to upgrade.", Target = "GuideDie" },
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press UPGRADE until it is level 3.", Target = "Upgrade" },
	},
	G17 = { -- Claim a Dice quest
		{ Open = "Quests", Hud = "Quests", Text = "Open the Dice tab and claim a finished quest." },
	},
	G10 = { -- Redeem the code
		{
			Open = "Codes",
			Hud = "Codes",
			Text = "Use code RELEASE.",
			Target = "Box",
			Fill = "RELEASE",
		},
		{ Open = "Codes", Hud = "Codes", Text = "Press REDEEM.", Target = "Redeem" },
	},
}

function WalkthroughLogic.Steps(id: string)
	return STEPS[id]
end

-- Prefer the largest available roll without directing players to a disabled button.
function WalkthroughLogic.RollTarget(maxEnabled: boolean, singleEnabled: boolean): (string?, string)
	if maxEnabled then
		return "RollMax", "Press ROLL MAX."
	end
	if singleEnabled then
		return "Roll1", "Press ROLL 1."
	end
	return nil, "Rolling is unavailable."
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
			Text = step.OpenText or `Open {step.Label or step.Open}.`,
			Index = idx,
			Total = #steps,
		}
	end
	return { Kind = "Step", Text = step.Text, Target = step.Target, Fill = step.Fill, Index = idx, Total = #steps }
end

return WalkthroughLogic
