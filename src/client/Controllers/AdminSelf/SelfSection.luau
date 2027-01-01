-- Admin panel GIVE tab: pick a group, tap a cell and that many go to (or come from) the target picked at the top of the panel.
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)

local SelfSection = {}

-- ui = AdminKit + the panel's Send(action, kind, id, quantity, what) and Say(text, bad).
function SelfSection.Build(parent, order, ui)
	local C = ui.C
	local box = ui.card(parent, order, "Give items")
	local group, take, search = "Evolution", false, ""
	local groupRow = ui.make("Frame", box, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		BackgroundTransparency = 1,
	})
	local amount = ui.amount(box, 2, "10")
	local toolRow = ui.row(box, 38, 3)
	local mode = ui.button(toolRow, "", UDim2.new(0.3, -6, 1, 0))
	local find = ui.field(toolRow, "Search", UDim2.new(0.3, -4, 1, 0))
	local all = ui.button(toolRow, "ALL EVOLUTION ITEMS", UDim2.new(0.4, -4, 1, 0), C.ACCENT)
	mode.LayoutOrder, find.LayoutOrder, all.LayoutOrder = 1, 2, 3
	all.TextSize = 15
	local fill = ui.cells(box, 4)
	local titles = ui.make("Frame", box, { -- a title has no picture: its name in its own colour
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 5,
		BackgroundTransparency = 1,
	})
	ui.make("UIGridLayout", titles, {
		CellSize = UDim2.new(1 / 3, -5, 0, 38),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local function send(action: string, kind: string, id: string, name: string)
		local n = if kind == "Cosmetics"
				or kind == "Passes"
				or kind == "OdysseyPass"
				or kind == "Shiny"
				or kind == "Titles"
			then 1
			else amount()
		if not n then
			ui.Say("Enter a whole amount from 1 to 1,000,000,000.", true)
			return
		end
		ui.Send(action, kind, id, n, `{if action == "Take" then "took" else "gave"} {n} {name}`)
	end
	local function draw()
		for _, c in titles:GetChildren() do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		if group == "Titles" then
			fill({}, function() end)
			for i, def in TitleDefs.List do
				if def.id ~= "OWNER" and string.find(string.lower(def.text), string.lower(search), 1, true) then
					local b = ui.button(titles, def.text, UDim2.new())
					b.Name, b.LayoutOrder, b.TextColor3 = def.id, i, def.color
					b.Activated:Connect(function()
						send(if take then "Take" else "Give", "Titles", def.id, `title {def.text}`)
					end)
				end
			end
			return
		end
		local list = if group == "Currency"
			then table.clone(ui.Currency)
			elseif group == "Passes" then ui.Passes
			else ui.catalog(group, search)
		if list == nil then
			ui.Say("The catalog is still loading.")
			return
		end
		if group == "Currency" then
			table.insert(
				list,
				{ Key = "MP", Kind = "MP", Id = "", Name = "Match MP", Chip = { Kind = "Item", Id = "MP" } }
			)
		end
		fill(list, function(e)
			send(if take then "Take" else "Give", e.Kind, e.Id, e.Name)
		end)
	end
	local pick = ui.chips(groupRow, 1, {
		{ "Evolution", "Evolution" },
		{ "Items", "Items" },
		{ "Dice", "Dice" },
		{ "Shiny", "Shiny dice" },
		{ "Currency", "Currency" },
		{ "Cosmetics", "Looks" },
		{ "Passes", "Gamepasses" },
		{ "Titles", "Titles" },
	}, function(key)
		group = key
		draw()
	end, 3)
	local function paintMode()
		mode.Text = if take then "TAKING" else "GIVING"
		mode.BackgroundColor3 = if take then C.DANGER else C.ACCENT
	end
	mode.Activated:Connect(function()
		take = not take
		paintMode()
	end)
	paintMode()
	find:GetPropertyChangedSignal("Text"):Connect(function()
		search = find.Text
		draw()
	end)
	all.Activated:Connect(function()
		send("Evolution", "Items", "EVOLUTION", "of every evolution item")
	end)
	return function()
		pick(group)
	end
end

return SelfSection
