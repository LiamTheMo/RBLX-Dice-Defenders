-- Admin panel "Roll Animation" section: local calls into the cutscene debug API. No remote, grants nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cut = script.Parent
local RollCutscene = require(Cut.RollCutscene)
local Data = require(Cut.RollCutsceneData)
local Logic = require(Cut.RollAdminLogic)

local RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local SPEEDS = { 1, 0.5, 0.25 }
local H = 44 -- touch-size rows

local RollAdminSection = {}

-- ui = { make, button, stack, row, colors = { INK, MUTED, SURFACE, ACCENT } } from AdminPanel; parent = its content list.
function RollAdminSection.Build(parent, order, ui)
	local make, button, C = ui.make, ui.button, ui.colors
	local box = make("Frame", parent, {
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		BackgroundTransparency = 1,
	})
	ui.stack(box)
	make("TextLabel", box, {
		Size = UDim2.new(1, -8, 0, 26),
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Text = "Roll Animation",
		TextColor3 = C.INK,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 17,
		Font = Enum.Font.GothamBold,
	})
	local grid =
		make("Frame", box, { Size = UDim2.new(1, -6, 0, H * 2 + 5), LayoutOrder = 2, BackgroundTransparency = 1 })
	make("UIGridLayout", grid, {
		CellSize = UDim2.new(1 / 3, -4, 0, H),
		CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local state = { rarity = "Common", die = 0, ids = {}, speed = 1, shot = 0, reduced = false, loop = false }
	local rarityButtons = {}
	local playing = false
	local rowIndex = 2
	local function nextRow()
		rowIndex += 1
		return ui.row(box, H, rowIndex)
	end
	local function half(parentRow, text)
		return button(parentRow, text, UDim2.new(0.5, -3, 1, 0))
	end

	local dieRow = nextRow()
	local dieBtn = half(dieRow, "")
	local shotBtn = half(dieRow, "")
	local optRow = nextRow()
	local speedBtn = half(optRow, "")
	local reducedBtn = half(optRow, "")
	local actRow = nextRow()
	local play = button(actRow, "Play", UDim2.new(0.4, -4, 1, 0), C.ACCENT)
	local stop = button(actRow, "Stop", UDim2.new(0.3, -4, 1, 0))
	local loopBtn = button(actRow, "", UDim2.new(0.3, -4, 1, 0))

	local function shotCount()
		return #Data.Rarities[state.rarity].camera
	end
	local function refresh()
		for name, b in rarityButtons do
			b.BackgroundColor3 = if name == state.rarity then C.ACCENT else C.SURFACE
		end
		dieBtn.Text = "Die: " .. (state.ids[state.die] or "none")
		shotBtn.Text = if state.shot == 0 then "Start: 0" else ("Start: shot " .. state.shot)
		speedBtn.Text = ("Speed %sx"):format(tostring(state.speed))
		reducedBtn.Text = "Reduced: " .. (if state.reduced then "on" else "off")
		loopBtn.Text = "Loop: " .. (if state.loop then "on" else "off")
		loopBtn.BackgroundColor3 = if state.loop then C.ACCENT else C.SURFACE
	end

	local function start()
		if playing then
			RollCutscene.Stop()
		end
		playing = true
		RollCutscene.Play(state.rarity, {
			id = state.ids[state.die],
			shot = Logic.Shot(state.shot, shotCount()),
			speed = state.speed,
			reduced = state.reduced,
			onDone = function(aborted)
				playing = false
				if state.loop and not aborted then
					task.defer(start)
				end
			end,
		})
	end

	for i, name in RARITIES do
		local b = button(grid, name, UDim2.new())
		b.LayoutOrder = i
		rarityButtons[name] = b
		b.Activated:Connect(function()
			state.rarity = name
			state.shot = Logic.Shot(state.shot, shotCount()) or 0
			refresh()
		end)
	end
	dieBtn.Activated:Connect(function()
		local models = ReplicatedStorage:FindFirstChild("DiceModels")
		local names = {}
		for _, child in models and models:GetChildren() or {} do
			table.insert(names, child.Name)
		end
		state.ids = Logic.DieIds(names)
		state.die = Logic.Cycle(state.die, #state.ids, 1)
		refresh()
	end)
	shotBtn.Activated:Connect(function()
		state.shot = Logic.Cycle(state.shot + 1, shotCount() + 1, 1) - 1
		refresh()
	end)
	speedBtn.Activated:Connect(function()
		local i = table.find(SPEEDS, state.speed) or 1
		state.speed = SPEEDS[Logic.Cycle(i, #SPEEDS, 1)]
		refresh()
	end)
	reducedBtn.Activated:Connect(function()
		state.reduced = not state.reduced
		refresh()
	end)
	loopBtn.Activated:Connect(function()
		state.loop = not state.loop
		refresh()
	end)
	play.Activated:Connect(start)
	stop.Activated:Connect(function()
		state.loop = false
		playing = false
		RollCutscene.Stop()
		refresh()
	end)
	refresh()
	return box
end

return RollAdminSection
