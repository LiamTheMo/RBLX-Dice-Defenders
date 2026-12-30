-- Guidebook walkthroughs: every Guide quest has steps, and View picks "open the menu" vs the step itself.

local Guide = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Guide
local Logic = require(Guide.WalkthroughLogic)
local Quests = require(game:GetService("ServerScriptService").Server.Config.Quests)

test("every Guidebook quest has at least one step with text", function()
	local n = 0
	for _, q in Quests.List do
		if q.Guide then
			n += 1
			local steps = Logic.Steps(q.Id)
			expect(steps ~= nil and #steps > 0, "no steps for " .. q.Id)
			for i, s in steps or {} do
				expect(type(s.Text) == "string" and s.Text ~= "", `{q.Id} step {i} has no text`)
			end
		end
	end
	expect(n > 0, "no guide quests found")
	expect(#Logic.Ids() == n, "a walkthrough exists for a quest that is not a guide step")
end)

test("View asks to open the menu first, then shows the step", function()
	local steps = Logic.Steps("S1")
	local shut = Logic.View(steps, 1, function()
		return false
	end)
	expect(shut.Kind == "Open" and shut.Menu == "Roll" and shut.Hud == nil, "shut menu")
	local open = Logic.View(steps, 1, function(m)
		return m == "Roll"
	end)
	expect(open.Kind == "Step" and open.Target == "Roll10" and open.Total == 1, "open menu")
	expect(Logic.View(steps, 2, function()
		return true
	end).Kind == "Done", "past the end")
end)

test("roll guide opens with the station and chooses an available roll", function()
	local steps = Logic.Steps("S1")
	expectEq(#steps, 1, "opening Roll moves directly to the button")
	local target, text = Logic.RollTarget(true, true)
	expect(target == "Roll10" and text == "Press the big ROLL button.", "prefer the big roll")
	target, text = Logic.RollTarget(false, true)
	expect(target == "Roll1" and text == "Press ROLL 1.", "fallback when it is unaffordable")
	target, text = Logic.RollTarget(false, false)
	expect(target == nil, "no disabled button highlighted")
	expect(type(steps[1].None) == "string", "the card explains why instead")
end)

test("a shut menu names its lobby button and the label shown on it", function()
	local v = Logic.View(Logic.Steps("G5"), 1, function()
		return false
	end)
	expect(v.Hud == "Roll" and v.Text == "Press Items.", "Items button is the Roll HUD cell")
end)

test("the same words serve phones and PC, and stay short", function()
	for _, id in { "Tour", "Reward", table.unpack(Logic.Ids()) } do
		for i, s in Logic.Steps(id) do
			for _, line in { s.Text, s.OpenText or "", s.None or "" } do
				local low = string.lower(line)
				expect(
					not string.find(low, "%f[%a]tap%f[%A]") and not string.find(low, "click", 1, true),
					`{id} {i}: {line}`
				)
				expect(#line <= 60, `{id} {i} is too long: {line}`)
			end
		end
	end
end)

test("after a run the Guidebook leads only to a waiting reward, never to a step in progress", function()
	local QuestLogic = require(Guide.Parent.QuestLog.QuestLogic)
	local function row(id, progress, claimed, chapter)
		return {
			Id = id,
			Name = id,
			Desc = "",
			Progress = progress,
			Goal = 1,
			Claimed = claimed,
			Section = "Guide",
			Chapter = chapter,
		}
	end
	local reward = QuestLogic.guideReward
	expectEq(
		reward({ row("G11", 1, true), row("G3", 1, false), row("G5", 0, false) }),
		"G3",
		"a finished step's reward"
	)
	expectEq(reward({ row("G3", 1, true), row("G5", 0, false) }), nil, "a step in progress is not forced")
	expectEq(reward({ row("G3", 1, true), row("G12", 1, false, 2) }), nil, "chapter II never interrupts")
	expectEq(reward(nil), nil, "no Meta yet")
	expect(#Logic.Steps("Reward") == 1, "the Reward walkthrough exists")
end)

test("a step with no menu shows at once", function()
	local v = Logic.View(Logic.Steps("G8"), 1, function()
		return false
	end)
	expect(v.Kind == "Step" and v.Target == nil, "NPC step")
end)

test("targets: every button a guide or first-match step points at is still built by the client", function()
	local Onboarding = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.OnboardingSteps)
	local built = {}
	for path, source in __sources do
		if
			string.find(path, "/Client/Controllers/", 1, true)
			and not string.find(path, "Walkthrough", 1, true)
			and not string.find(path, "OnboardingSteps", 1, true)
		then
			table.insert(built, source)
		end
	end
	local all = table.concat(built, "\n")
	local PREFIX = { Roll1 = "Roll", Tab_Dice = "Tab_" } -- named by joining a prefix and an id
	local function check(owner: string, target: string?)
		if target then
			local name = PREFIX[target] or target
			expect(string.find(all, `"{name}"`, 1, true) ~= nil, `{owner} points at {target}`)
		end
	end
	for _, step in Onboarding.Steps do
		check("first match " .. step.Id, step.Target)
	end
	local ids = Logic.Ids()
	table.insert(ids, "Tour")
	table.insert(ids, "Reward")
	for _, id in ids do
		for _, step in Logic.Steps(id) do
			check(id, step.Target)
		end
	end
end)
