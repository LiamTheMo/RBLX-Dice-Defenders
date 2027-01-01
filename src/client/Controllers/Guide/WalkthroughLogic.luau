-- Guidebook walkthroughs: the on-screen steps that play when a Guide row is clicked. Pure data + rules (no Roblox UI).
-- A step: { Text, Open = lobby menu that must be open, Hud = its lobby button (nil: opened another way), Label = the
-- button's name on screen (default Open), OpenText = what to say while it is shut (default "Press <Label>.", the word on that button),
-- Walk = "Roll" | "Trait": arrows on the ground lead to that lobby spot while the player has not arrived (shown when the step has no target, or its menu is shut).
-- Target = GuideTarget attribute or Name of the thing to press, Until = menu name (the step ends by itself when that menu opens),
-- Bright = true (the target is outlined, but nothing is darkened),
-- Gone = true (the step ends by itself when its target, once shown, goes away),
-- Pick = true (something inside the target must be chosen: no NEXT while it shows),
-- Stay = true (pressing the target does not end the step: the quest's goal does) }.
-- Open: while that menu is shut the card says how to open it and points at Hud (if it has one).
-- Target: it is outlined with the rest of the screen dimmed, and pressing it advances; with no target (or none on screen)
-- the card has a NEXT button instead.
-- None: said when the target never shows up (nothing to press yet): the card explains why and its OK button ends the walkthrough.
-- Wording: "Press" / "Select", never "tap" or "click" (the same text serves phones and PC), and only a few words.

local WalkthroughLogic = {}

local NO_UPGRADE = "No die can be upgraded yet. Roll for more copies."

local function PLAY(solo: string) -- Play menu (it opens on the first page, the mode cards) -> STORY -> START
	return {
		{ Open = "Play", Hud = "Play", Text = "Pick STORY.", Target = "GuideStory" },
		{ Open = "Play", Hud = "Play", Text = solo, Target = "GuideSolo" },
	}
end

local STEPS = {
	Reward = { -- after the first run: the first CLAIM, and then the book is the player's own
		{ Open = "Guide", Hud = "Guide", Text = "Claim your reward.", Target = "GuideNow" },
	},
	G3 = { -- Start a Game: STORY stands out alone, then its map and stages stay in full view
		{
			Open = "Play",
			Hud = "Play",
			Text = "Start with STORY. More opens as you play!",
			Target = "GuideStory",
		},
		{
			Open = "Play",
			Hud = "Play",
			Text = "Clear all 6 stages to open the next world. Press START!",
			Target = "GuideSolo",
			Bright = true,
		},
	},
	G18 = PLAY("Press START, then drag matching dice together."), -- Merge Two Dice
	G2 = { -- Daily Reward
		{
			Open = "Daily",
			Hud = "Daily",
			Text = "Press CLAIM.",
			Target = "Claim",
			None = "Already claimed. Come back when the timer ends.",
		},
	},
	S1 = { -- Roll for Dice (the Roll menu is a walk-up station, not a lobby button)
		{
			Open = "Roll",
			Walk = "Roll",
			OpenText = "Follow the red arrows to the Roll station.",
			Text = "Press the big ROLL button.",
			Target = "Roll10",
			None = "Not enough Gems. Play a run to earn more.",
		},
	},
	G11 = { -- Equip five dice
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Select your best die first.",
			Target = "GuideEquipDie",
			None = "Roll for more dice first.",
		},
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press EQUIP.", Target = "Equip" },
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Select a die to replace.",
			Target = "GuideSwapGrid",
			Pick = true,
		},
	},
	G19 = PLAY("Press START and clear Stage 2."), -- the Play menu picks the first uncleared stage by itself
	G5 = { -- Use a Shard (the lobby's Items button opens the Bag on its Items tab)
		{
			Open = "Bag",
			Hud = "Roll",
			Label = "Items",
			Text = "Select a shard.",
			Target = "GuideTablet",
			None = "No shards yet. Play runs to earn some.",
		},
		{ Open = "Bag", Hud = "Roll", Label = "Items", Text = "Press USE.", Target = "Use" },
		-- the shard popup: the dice area is outlined, then (once a die is picked) CONFIRM (Walkthrough switches the target)
		{
			Open = "Bag",
			Hud = "Roll",
			Label = "Items",
			Text = "Pick a die to copy.",
			Target = "GuideTabletPick",
			Pick = true,
		},
	},
	G6 = { -- Upgrade a Die (the lobby's Dice button opens the Bag on its Dice tab)
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Select a die to upgrade.",
			Target = "GuideDie",
			None = NO_UPGRADE,
		},
		{ Open = "Bag", Hud = "Bag", Label = "Dice", Text = "Press UPGRADE.", Target = "Upgrade", None = NO_UPGRADE },
	},
	G8 = { -- Reroll a Trait
		{ Walk = "Trait", Text = "Follow the red arrows to Trait Reroll.", Until = "Trait" }, -- moves on by itself once the menu opens
		{
			Open = "Trait",
			Walk = "Trait",
			OpenText = "Follow the red arrows to Trait Reroll.",
			Text = "Press here to pick a die.",
			Target = "SelectDice",
		},
		{ Open = "Trait", Text = "Choose a die.", Target = "GuideTraitGrid", Gone = true }, -- moves on once the picker closes
		{
			Open = "Trait",
			Text = "Press REROLL.",
			Target = "Reroll",
			None = "Not enough Trait Crystals. Claim quests and Daily rewards.",
		},
	},
	G9 = { -- Claim a Quest
		{
			Open = "Quests",
			Hud = "Quests",
			Text = "Select a finished quest.",
			Target = "GuideQuestDone",
			None = "No quest is finished yet. Play a run first.",
		},
		{ Open = "Quests", Hud = "Quests", Text = "Press CLAIM.", Target = "GuideClaim" },
	},
	-- Guidebook II
	G12 = PLAY("Press START, then SUMMON dice."),
	G13 = PLAY("Press START, then drag matching dice together."),
	G14 = PLAY("Press START. Each merge adds a pip."),
	G15 = PLAY("Press START and clear the stage."), -- the Play menu picks the first uncleared stage by itself
	G16 = { -- Level a die to 3
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Select a die to upgrade.",
			Target = "GuideDie",
			None = NO_UPGRADE,
		},
		{
			Open = "Bag",
			Hud = "Bag",
			Label = "Dice",
			Text = "Press UPGRADE until level 3.",
			Target = "Upgrade",
			Stay = true,
			None = "Out of copies or gold. Roll and play runs for more.",
		},
	},
	G17 = { -- Claim a Dice quest
		{ Open = "Quests", Hud = "Quests", Text = "Press the Dice tab.", Target = "Tab_Dice" },
		{
			Open = "Quests",
			Hud = "Quests",
			Text = "Select a finished quest.",
			Target = "GuideQuestRow",
			None = "No Dice quest is finished yet. Use your dice in runs.",
		},
		{ Open = "Quests", Hud = "Quests", Text = "Press CLAIM.", Target = "GuideClaim" },
	},
	G10 = { -- Redeem the code
		{
			Open = "Codes",
			Hud = "Codes",
			Text = "Use code ODYSSEY.",
			Target = "Box",
			Fill = "ODYSSEY",
		},
		{ Open = "Codes", Hud = "Codes", Text = "Press REDEEM.", Target = "Redeem" },
	},
}

function WalkthroughLogic.Steps(id: string)
	return STEPS[id]
end

-- Prefer the bigger roll without directing players to a disabled button.
function WalkthroughLogic.RollTarget(bigEnabled: boolean, singleEnabled: boolean): (string?, string)
	if bigEnabled then
		return "Roll10", "Press the big ROLL button."
	end
	if singleEnabled then
		return "Roll1", "Press ROLL 1."
	end
	return nil, "Press the big ROLL button." -- nothing can be rolled: the step's None text takes over
end

function WalkthroughLogic.Ids()
	local out = {}
	for id in STEPS do
		if id ~= "Reward" then -- the quest steps only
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
			Text = step.OpenText or `Press {step.Label or step.Open}.`,
			Index = idx,
			Total = #steps,
		}
	end
	return {
		Kind = "Step",
		Text = step.Text,
		Target = step.Target,
		None = step.None,
		Fill = step.Fill,
		Index = idx,
		Total = #steps,
	}
end

return WalkthroughLogic
