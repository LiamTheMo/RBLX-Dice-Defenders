-- Admin panel "Watch an animation" card: plays the trait and evolution shows locally. No remote, grants nothing.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PipTiers = require(Shared:WaitForChild("PipTiers"))
local TraitDefs = require(Shared:WaitForChild("TraitDefs"))

local ShowSection = {}

function ShowSection.Build(parent, order, ui)
	local C = ui.C
	local box = ui.card(parent, order, "Watch an animation")
	local playing = false
	local function play(run: () -> ())
		if not playing then
			playing = true
			task.spawn(function()
				pcall(run)
				playing = false
			end)
		end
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
				require(script.Parent.Parent.Trait.TraitCutscene).Play(pool[at])
			end)
		end)
	end
	ui.note(box, "Evolution: tap a die", 2)
	local fill = ui.cells(box, 3, 208)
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
				require(script.Parent.Parent.Evolve.EvolveShow).Play({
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
