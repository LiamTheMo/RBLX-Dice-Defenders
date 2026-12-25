--!strict
-- What a champion of The Culling asks of the boards (server Rules/RaidPlay, snapshot.Fight.Play): the pips a drum wants over its cell, the
-- row a law wants empty, the two rods and the current that runs through the dice between them. RaidFx calls Sync and Clear.

local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic) :: any
local Fx = require(script.Parent.FxLib)

local RaidTaskFx = {}

local GOLD, GREEN, CYAN = Color3.fromRGB(255, 196, 60), Color3.fromRGB(70, 235, 120), Color3.fromRGB(64, 228, 245)
local INK, PAPER = Color3.fromRGB(14, 16, 30), Color3.fromRGB(250, 246, 236)
local FLOOR, SIDE, TOP = -0.4, 5.7, 4.2 -- plate height, cell width, height over the dice (studs from the cell position)
local COLS = 5
local PIPS = { -- where the pips of a face sit, as on the dice
	{ { 0, 0 } },
	{ { -1, -1 }, { 1, 1 } },
	{ { -1, -1 }, { 0, 0 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } },
	{ { -1, -1 }, { 1, -1 }, { -1, 0 }, { 0, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } },
}

type Glow = { part: BasePart, base: number, swing: number, jump: CFrame? }

local folder: Folder? = nil
local glows: { Glow } = {}
local shown = ""
local loop: Fx.Handle? = nil

local function block(color: Color3, size: Vector3, at: CFrame, base: number, swing: number, jump: boolean?)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Transparency = Enum.Material.Neon, color, base
	part.Size, part.CFrame = size, at
	part.Parent = folder
	table.insert(glows, { part = part, base = base, swing = swing, jump = if jump then at else nil })
end

local function frame(pos: Vector3, color: Color3, plate: number)
	local at, half = pos + Vector3.yAxis * FLOOR, SIDE / 2
	block(color, Vector3.new(SIDE, 0.12, SIDE), CFrame.new(at), plate, 0.1)
	for side = -1, 1, 2 do
		block(color, Vector3.new(SIDE, 0.35, 0.35), CFrame.new(at + Vector3.zAxis * half * side), 0.05, 0.25)
		block(color, Vector3.new(0.35, 0.35, SIDE), CFrame.new(at + Vector3.xAxis * half * side), 0.05, 0.25)
	end
end

-- The face a drum shows, standing over its cell.
local function face(pos: Vector3, pip: number, lit: boolean)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency =
		true, false, false, false, 1
	anchor.Size, anchor.Position = Vector3.one, pos + Vector3.yAxis * TOP
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Name = "Drum"
	gui.AlwaysOnTop, gui.LightInfluence = true, 0
	gui.Size = UDim2.fromScale(4.4, 4.4)
	gui.Parent = anchor
	local tile = Instance.new("Frame")
	tile.Size, tile.Position = UDim2.fromScale(0.88, 0.88), UDim2.fromScale(0.06, 0.06)
	tile.BackgroundColor3 = if lit then GREEN else PAPER
	tile.BorderSizePixel = 0
	tile.Parent = gui
	Instance.new("UICorner", tile).CornerRadius = UDim.new(0.22, 0)
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Thickness = if lit then PAPER else GOLD, 3
	rim.Parent = tile
	for _, spot in PIPS[math.clamp(pip, 1, 7)] do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5 + 0.27 * spot[1], 0.5 + 0.27 * spot[2])
		dot.Size = UDim2.fromScale(0.2, 0.2)
		dot.BackgroundColor3, dot.BorderSizePixel = INK, 0
		dot.Parent = tile
		Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
	end
end

-- A jagged current from a to b; it jumps to its mirror image several times a second.
local function arc(a: Vector3, b: Vector3)
	local along = b - a
	local across = along:Cross(Vector3.yAxis).Unit
	local last = a
	for i = 1, 4 do
		local at = if i == 4 then b else a + along * (i / 4) + across * (if i % 2 == 0 then 0.55 else -0.55)
		block(CYAN, Vector3.new(0.32, 0.32, (at - last).Magnitude), CFrame.lookAt((last + at) / 2, at), 0, 0.35, true)
		last = at
	end
end

local BUILD = {}

function BUILD.Reels(play: any, at: (number) -> Vector3)
	for _, want in play.Wants do
		frame(at(want.Cell), if want.Lit then GREEN else GOLD, if want.Lit then 0.45 else 0.65)
		face(at(want.Cell), want.Pip, want.Lit)
	end
end

function BUILD.Laws(play: any, at: (number) -> Vector3)
	for _, cell in play.Cells or {} do
		frame(at(cell), GOLD, 0.6)
	end
end

function BUILD.Circuit(play: any, at: (number) -> Vector3)
	local linked = {}
	for _, cell in play.Links do
		linked[cell] = true
	end
	for i, cell in play.Rods do
		local pos = at(cell)
		local out = pos + (at(if i == 1 then 1 else COLS) - at(3)).Unit * 5
		frame(pos, CYAN, if linked[cell] then 0.45 else 0.7)
		block(CYAN, Vector3.new(0.9, 9, 0.9), CFrame.new(out + Vector3.yAxis * 4), 0.05, 0.3)
		block(GOLD, Vector3.new(1.7, 0.7, 1.7), CFrame.new(out + Vector3.yAxis * 8.6), 0, 0)
		block(GOLD, Vector3.new(2, 0.9, 2), CFrame.new(out), 0, 0)
		if linked[cell] then
			arc(out + Vector3.yAxis * 6, pos + Vector3.yAxis * TOP)
		end
	end
	for cell in linked do
		for _, near in { if cell % COLS ~= 0 then cell + 1 else 0, cell + COLS } do
			if linked[near] then
				arc(at(cell) + Vector3.yAxis * TOP, at(near) + Vector3.yAxis * TOP)
			end
		end
	end
end

local function key(play: any): string
	local parts = { play.Kind }
	for _, want in play.Wants or {} do
		table.insert(parts, `{want.Cell}/{want.Pip}/{want.Lit}`)
	end
	for _, list in { play.Cells or {}, play.Rods or {}, play.Links or {} } do
		table.insert(parts, table.concat(list, ","))
	end
	return table.concat(parts, " ")
end

local function step(): boolean
	local still, now = SettingsLogic.get("reducedMotion") == true, os.clock()
	for i, glow in glows do
		if not still then
			glow.part.Transparency = glow.base + glow.swing * (0.5 + 0.5 * math.sin(now * 5 + i))
			if glow.jump and (now * 9 + i // 4) % 2 < 1 then
				glow.part.CFrame = glow.jump * CFrame.new(0, 0.5, 0)
			elseif glow.jump then
				glow.part.CFrame = glow.jump
			end
		end
	end
	return #glows == 0
end

local function empty()
	table.clear(glows)
	shown = ""
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- fight = snapshot.Fight or nil; owners = the boards ("own", "ally"); positionOf(owner, cell) = a cell's place.
function RaidTaskFx.Sync(fight: any, owners: { string }, positionOf: (string, number) -> Vector3)
	local play = fight and fight.Play
	local names = {}
	for _, owner in owners do
		local side = play and (if owner == "own" then play else play.Ally)
		table.insert(names, if side then key(side) else "")
	end
	local now = table.concat(names, "|")
	if play == nil then
		empty()
		return
	elseif now == shown then
		return
	end
	empty()
	shown = now
	local made = Instance.new("Folder")
	made.Name = "RaidTaskFx"
	made.Parent = workspace
	folder = made
	for _, owner in owners do
		local side = if owner == "own" then play else play.Ally
		if side then
			BUILD[side.Kind](side, function(cell: number): Vector3
				return positionOf(owner, cell)
			end)
		end
	end
	if #glows > 0 and (loop == nil or loop.isDone()) then
		loop = Fx.Run(step)
	end
end

function RaidTaskFx.Clear()
	empty()
end

return RaidTaskFx
