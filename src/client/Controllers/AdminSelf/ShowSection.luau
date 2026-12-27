-- Admin panel "Watch an animation" card: plays the trait, raid drop, unlock, level-up and evolution shows locally. No remote, grants nothing.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local PipTiers = require(Shared:WaitForChild("PipTiers"))
local TraitDefs = require(Shared:WaitForChild("TraitDefs"))
local UnlockDefs = require(Shared:WaitForChild("UnlockDefs"))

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
	ui.note(box, "Secret drops", 2)
	local raids = ui.row(box, 40, 3)
	for i, id in { "S04", "S05", "S06", "S07" } do
		local b = ui.button(raids, string.upper(Display.Dice[id].Name), UDim2.new(1 / 4, -4, 1, 0), C.ACCENT)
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
				return Show.Play(id)
			end)
		end)
	end
	ui.note(box, "Unlocks and level-ups", 4)
	local shows = {}
	local function unlocks(text: string, ids: { string })
		table.insert(shows, {
			text,
			function(opts)
				require(script.Parent.Parent.UnlockFx).Show(ids, opts)
			end,
		})
	end
	for _, u in UnlockDefs.List do
		if not u.Quiet then
			unlocks(u.Name, { u.Id })
		end
	end
	unlocks("CO-OP + TRAITS", { "UCoop", "UTraits" }) -- a first win pays Trait Crystals too
	unlocks("RIFT DUNGEON", { "URanger", "UChallenges", "UInfinite" })
	for _, level in { 2, 5, 10 } do
		table.insert(shows, {
			`LEVEL {level}`,
			function(opts)
				require(script.Parent.Parent.LevelUpFx).Show(level - 1, level, opts)
			end,
		})
	end
	local unlockRow
	for i, s in shows do
		if i % 4 == 1 then
			unlockRow = ui.row(box, 40, 5 + i // 4)
		end
		local b = ui.button(unlockRow, s[1], UDim2.new(1 / 4, -4, 1, 0), C.ACCENT)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			play(function()
				local open = true
				s[2]({
					reduced = SettingsLogic.get("reducedMotion") == true,
					stop = function()
						return false
					end,
					onDone = function()
						open = false
					end,
					onGo = function() end, -- the button is there, but leads nowhere from here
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
