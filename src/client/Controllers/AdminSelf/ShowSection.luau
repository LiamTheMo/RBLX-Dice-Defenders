-- Admin panel "Watch an animation" card: plays the trait, raid drop, level-up and evolution shows locally. No remote, grants nothing.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local PipTiers = require(Shared:WaitForChild("PipTiers"))
local TraitDefs = require(Shared:WaitForChild("TraitDefs"))

local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local ShowSection = {}

function ShowSection.Build(parent, order, ui)
	local C = ui.C
	local box = ui.card(parent, order, "Watch an animation")
	local playing = false
	local function play(run: () -> ())
		if playing then
			return
		end
		playing = true
		ui.Say("Loading the animation…")
		task.spawn(function()
			local ok, played = pcall(run)
			playing = false
			if ok and played ~= false then
				ui.Say("Animation done. It gave nothing.")
			else
				warn("[ShowSection]", played)
				ui.Say(`The animation did not play: {if ok then "another show is running" else played}`, true)
			end
		end)
	end
	local line = ui.row(box, 40, 1)
	for i, rarity in { "Mythic", "Secret" } do
		local b = ui.button(line, `{string.upper(rarity)} TRAIT`, UDim2.new(0.5, -3, 1, 0), C.ACCENT)
		b.LayoutOrder = i
		local at = 0
		b.Activated:Connect(function()
			local pool = {}
			for _, t in TraitDefs.List do
				if t.Rarity == rarity then
					table.insert(pool, t)
				end
			end
			at = at % #pool + 1 -- each press shows the next trait
			play(function()
				return require(script.Parent.Parent.Trait.TraitCutscene).Play(pool[at])
			end)
		end)
	end
	ui.note(box, "Secret dice", 2)
	local rows = { ui.row(box, 40, 3), ui.row(box, 40, 3), ui.row(box, 40, 3) }
	for i, id in { "S02", "S03", "S04", "S05", "S06", "S07", "S08", "S09", "S10", "S11" } do
		local b =
			ui.button(rows[math.ceil(i / 4)], string.upper(Display.Dice[id].Name), UDim2.new(1 / 4, -4, 1, 0), C.ACCENT)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			play(function()
				local Show = require(script.Parent.Parent.Play.RaidDropShow)
				while time() < Show.READY do
					ui.Say(
						`The stage is ready {Show.READY} s after joining. Starts in {math.ceil(Show.READY - time())} s.`
					)
					task.wait(0.5)
				end
				return Show.Play(id, nil, true)
			end)
		end)
	end
	ui.note(box, "Ashtara's roll (stand on the Odyssey island)", 4)
	local lines = { ui.row(box, 40, 5), ui.row(box, 40, 5) }
	for i, what in { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret", "10 Mythic", "10 Secret" } do
		local b = ui.button(lines[math.ceil(i / 4)], string.upper(what), UDim2.new(1 / 4, -4, 1, 0), C.ACCENT)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			play(function()
				local EventRoll = require(script.Parent.Parent.Roll.Cutscene.EventRoll)
				EventRoll.Warm()
				while not EventRoll.Available() do
					ui.Say("Loading the island. This needs the first 45 s after joining.")
					task.wait(0.5)
				end
				local over = false
				EventRoll.Play(what:gsub("10 ", ""), what:find("10") ~= nil, function()
					over = true
				end)
				repeat
					task.wait(0.2)
				until over
				return true
			end)
		end)
	end
	ui.note(box, "Level-ups", 6)
	local levels = ui.row(box, 40, 7)
	for i, level in { 2, 5, 10 } do
		local b = ui.button(levels, `LEVEL {level}`, UDim2.new(1 / 3, -4, 1, 0), C.ACCENT)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			play(function()
				local open = true
				require(script.Parent.Parent.LevelUpFx).Show(level - 1, level, {
					reduced = SettingsLogic.get("reducedMotion") == true,
					stop = function()
						return false
					end,
					onDone = function()
						open = false
					end,
				})
				while open do
					task.wait()
				end
			end)
		end)
	end
	ui.note(box, "Evolution: tap a die", 20)
	local fill = ui.cells(box, 21, 208)
	return function()
		local list = {}
		for _, e in ui.catalog("Dice") or {} do
			if PipTiers.EvoRarities[e.Rarity] then
				table.insert(list, e)
			end
		end
		fill(list, function(e)
			local max = if PipTiers.SecondEvo[e.Id] then 2 else 1
			play(function()
				return require(script.Parent.Parent.Evolve.EvolveShow).Play({
					Id = e.Id,
					Stage = max,
					Max = max,
					Lines = {
						{ Id = "EssenceViolet" },
						{ Id = "Relic" .. e.Id },
						{ Id = "EssenceViolet" },
						{ Id = "Gold" },
					},
					News = require(script.Parent.Parent.Evolve.EvolveLogic).whatsNew(e.Id, max),
				})
			end)
		end)
	end
end

return ShowSection
