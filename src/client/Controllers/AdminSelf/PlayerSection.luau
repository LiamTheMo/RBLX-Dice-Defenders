-- Admin panel PLAYER tab: the target's dice (level, evolution, trait, revoke), progress, passes and the profile reset.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PipTiers = require(Shared:WaitForChild("PipTiers"))
local TraitDefs = require(Shared:WaitForChild("TraitDefs"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local TraitVisual = require(script.Parent.Parent.TraitVisual)

local PlayerSection = {}

local function half(ui, line, text, colour, order)
	local b = ui.button(line, text, UDim2.new(0.5, -3, 1, 0), colour)
	b.LayoutOrder = order
	return b
end

function PlayerSection.Build(parent, order, ui)
	local C = ui.C

	-- Progress
	local progress = ui.card(parent, order, "Progress")
	local row1, row2 = ui.row(progress, 40, 1), ui.row(progress, 40, 2)
	ui.armed(half(ui, row1, "UNLOCK ALL STAGES", C.ACCENT, 1), function()
		ui.Send("Stages", "All", "STAGES", 0, "every stage and Ranger level cleared")
	end)
	ui.button(row2, "GO TO PLAYER", UDim2.fromScale(1, 1)).Activated:Connect(function()
		local target = Players:GetPlayerByUserId(ui.Target())
		local to = target and target.Character
		local me = Players.LocalPlayer.Character
		if to and me and to ~= me then
			me:PivotTo(to:GetPivot() * CFrame.new(0, 0, 5))
			ui.Say("Moved next to them.")
		else
			ui.Say("Pick another player in this server.", true)
		end
	end)
	ui.armed(half(ui, row1, "GRANT ALL DICE", C.ACCENT, 2), function()
		ui.Send("Unlock", "All", "UNLOCK", 0, "granted every die at max level and every pass")
	end)
	local worlds = {}
	for i, w in Worlds.Info do
		worlds[i] = { tostring(i), w.Name }
	end
	ui.note(progress, "Next run is played in", 4)
	ui.chips(progress, 5, worlds, function(world)
		ui.Send("World", "World", world, 0, `next run is in {worlds[tonumber(world)][2]}`)
	end)
	ui.note(progress, "Game passes (free grant)", 6)
	for i, pass in { { "Vip", "VIP" }, { "AutoRoll", "AUTO ROLL" }, { "DisplayAll", "DISPLAY ALL" } } do
		local line = ui.row(progress, 36, 6 + i)
		half(ui, line, "GIVE " .. pass[2], C.ACCENT, 1).Activated:Connect(function()
			ui.Send("Give", "Passes", pass[1], 1, `gave {pass[2]}`)
		end)
		half(ui, line, "REMOVE " .. pass[2], C.SURFACE, 2).Activated:Connect(function()
			ui.Send("Take", "Passes", pass[1], 1, `removed {pass[2]}`)
		end)
	end

	-- One die
	local card = ui.card(parent, order + 1, "Edit a die")
	local find = ui.field(card, "Search dice", UDim2.new(1, 0, 0, 36))
	find.LayoutOrder = 1
	local fill, mark = ui.cells(card, 2, 208)
	local name = ui.note(card, "Tap a die to edit it.", 3)
	local die = nil
	local function send(action: string, kind: string, quantity: number, what: string)
		if die then
			ui.Send(action, kind, die.Id, quantity, `{die.Name}: {what}`)
		else
			ui.Say("Tap a die first.", true)
		end
	end
	local levelRow = ui.row(card, 38, 4)
	local level = ui.field(levelRow, "Level", UDim2.new(0.3, -4, 1, 0), "1")
	local setLevel = ui.button(levelRow, "SET LEVEL", UDim2.new(0.35, -4, 1, 0), C.ACCENT)
	local revoke = ui.button(levelRow, "REVOKE DIE", UDim2.new(0.35, -4, 1, 0), C.DANGER)
	level.LayoutOrder, setLevel.LayoutOrder, revoke.LayoutOrder = 1, 2, 3
	setLevel.Activated:Connect(function()
		local n = tonumber(string.match(level.Text, "^%s*(%d+)%s*$") or "")
		if n then
			send("Level", "Dice", n, `level {n}`)
		else
			ui.Say("Enter a whole level.", true)
		end
	end)
	ui.armed(revoke, function()
		send("Revoke", "Dice", 1, "removed")
	end)
	local evoRow = ui.row(card, 38, 5)
	for stage = 0, 2 do
		local b =
			ui.button(evoRow, if stage == 0 then "NO EVOLUTION" else `EVOLUTION {stage}`, UDim2.new(1 / 3, -4, 1, 0))
		b.LayoutOrder, b.TextSize = stage, 15
		b.Activated:Connect(function()
			local max = if die == nil or not PipTiers.EvoRarities[die.Rarity]
				then 0
				elseif PipTiers.SecondEvo[die.Id] then 2
				else 1
			if die and stage > max then
				ui.Say(`{die.Name} has {max} evolution stages.`, true)
			else
				send("Evo", "Dice", stage, if stage == 0 then "evolution removed" else `evolution {stage}`)
			end
		end)
	end
	ui.note(card, "Set its trait", 6)
	local traits = ui.make("Frame", card, { Size = UDim2.fromScale(1, 0), LayoutOrder = 7, BackgroundTransparency = 1 })
	ui.make("UIGridLayout", traits, {
		CellSize = UDim2.new(1 / 3, -4, 0, 34),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	traits.Size = UDim2.new(1, 0, 0, math.ceil((#TraitDefs.List + 1) / 3) * 40)
	local ranked = table.clone(TraitDefs.List)
	table.sort(ranked, function(a, b)
		local ra, rb = table.find(TraitDefs.Rarities, a.Rarity), table.find(TraitDefs.Rarities, b.Rarity)
		return if ra ~= rb then ra > rb else a.Name < b.Name
	end)
	local function trait(i: number, id: string, text: string, rarity: string?)
		local b = ui.button(traits, text, UDim2.new())
		b.LayoutOrder, b.TextSize = i, 15
		if rarity then
			local pad = ui.make("UIPadding", b, { PaddingLeft = UDim.new(0, 30) })
			pad.PaddingRight = UDim.new(0, 4)
			b.BackgroundColor3 = TraitVisual.Colors[rarity][1]:Lerp(Color3.new(0, 0, 0), 0.35)
			TraitVisual.Set(TraitVisual.Create(b, UDim2.new(0, -27, 0.5, -12), UDim2.fromOffset(24, 24), 5), id)
		end
		b.Activated:Connect(function()
			send("Trait", id, 0, if id == "" then "trait removed" else `trait {text}`)
		end)
	end
	trait(0, "", "NO TRAIT")
	for i, t in ranked do
		trait(i, t.Id, t.Name, t.Rarity)
	end

	-- Reset
	local danger = ui.card(parent, order + 2, "Danger zone")
	ui.note(danger, "Resetting wipes the target's progress and inventory. Game passes stay.", 1)
	local resetRow = ui.row(danger, 40, 2)
	local typed = ui.field(resetRow, "Type RESET", UDim2.new(0.5, -3, 1, 0))
	local reset = half(ui, resetRow, "RESET PROFILE", C.DANGER, 2)
	typed.LayoutOrder = 1
	reset.Activated:Connect(function()
		if typed.Text == "RESET" then
			typed.Text = ""
			ui.Send("Reset", "", "RESET", 0, "profile reset")
		else
			ui.Say("Type RESET in the box first.", true)
		end
	end)

	local function draw()
		local list = ui.catalog("Dice", find.Text)
		if list then
			fill(list, function(e)
				die = e
				mark(e.Key)
				ui.say(name, `Editing {e.Name} ({e.Rarity})`)
			end)
			mark(die and die.Key)
		end
	end
	find:GetPropertyChangedSignal("Text"):Connect(draw)
	return draw, function() -- a new target: a half-typed reset must not carry over
		typed.Text = ""
	end
end

return PlayerSection
