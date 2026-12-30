--!strict
-- What a raid boss asks of the boards (server Rules/RaidPlay, snapshot.Fight.Play): the pips a drum wants over its cell, the row a law wants
-- empty, the two rods and the current that runs through the dice between them, the lights on dice, the two pans, the column the bull runs at,
-- the lamps and the rows the water will take, the linked stars, the animals and the cells they jump to, the gate. RaidFx calls Sync and Clear.

local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic) :: any
local Fx = require(script.Parent.FxLib)
local Clock = require(script.Parent.Parent.MatchClock) :: any
local Motion = require(script.Parent.Dice.PropMotion) :: any

local RaidTaskFx = {}

local GOLD, GREEN, CYAN = Color3.fromRGB(255, 196, 60), Color3.fromRGB(70, 235, 120), Color3.fromRGB(64, 228, 245)
local LIME, BLUE, RED = Color3.fromRGB(176, 255, 70), Color3.fromRGB(70, 150, 255), Color3.fromRGB(255, 70, 50)
local JADE, TAR, SILVER = Color3.fromRGB(70, 214, 170), Color3.fromRGB(16, 40, 38), Color3.fromRGB(205, 232, 236)
local CLAY, SAND = Color3.fromRGB(196, 104, 74), Color3.fromRGB(243, 210, 172)
local ROSE, TEAL = Color3.fromRGB(255, 40, 112), Color3.fromRGB(0, 206, 196)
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

-- The clay animals of the task Herd outlive the redraws: id -> where each one comes from, stands and looks.
local herd: { [string]: any } = {}
local herdScene: any = nil
-- So do Ereshka's gates: owner and number -> its cell, where it stands, since when it is up, shut (over a die) and gone.
local gates: { [string]: any } = {}
local gateScene: any = nil
local HOP, LAND = 0.42, 3.4 -- seconds of a jump, top of a die over its cell

local function animals()
	local kit =
		require(script.Parent.Boss.BossFxKit)("RaidHerd", { pale = PAPER, main = LIME, deep = JADE, rock = CLAY })
	local up = Vector3.yAxis
	herdScene = kit.scene(math.huge, function(s)
		local made = {}
		local function new()
			local put = s:prop("EnkGazelle")
			local rim = Instance.new("Highlight") -- brown clay on a golden die was hard to see
			rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 1, LIME, 0
			rim.Adornee, rim.Parent = s.parts[#s.parts], s.parts[#s.parts]
			table.insert(s.hosts, rim)
			local marks = {}
			for clear, color in { [true] = GREEN, [false] = ROSE } do
				marks[clear] = { path = s:ribbon(nil, color), ring = s:sprite("RingThick", color) }
			end
			return put, marks, s:ribbon("SoftGlow", SAND)
		end
		return function()
			local now, still = os.clock(), SettingsLogic.get("reducedMotion") == true
			for id, beast in herd do
				made[id] = made[id] or { new() }
				local put, marks, trail = unpack(made[id])
				local u = math.clamp((now - beast.at) / HOP, 0, 1)
				local gone = if beast.caught then math.clamp((now - beast.at - HOP) / 0.5, 0, 1) else 0
				local pos = beast.from:Lerp(beast.to, u) + up * (6 * 4 * u * (1 - u) - 6 * gone ^ 2)
				local way = if u < 1 then beast.to - beast.from else beast.look - beast.to
				way = Vector3.new(way.X, 0, way.Z)
				local left = beast.hop - Clock.Now()
				local crouch = if u < 1 or still then 0 else math.clamp(1 - left / 0.6, 0, 1) -- before it jumps on
				put(CFrame.lookAt(pos, pos + (if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis)), {
					s = 0.95 * (1 - 0.7 * gone),
					sy = 1 - 0.3 * crouch,
					yaw = gone * 5,
					y = if still then 0 else 0.3 * math.abs(math.sin(now * 5)) * (1 - crouch),
					lean = if u < 1 then 0.45 * math.cos(math.pi * u) else -0.12 * crouch,
				}, 1 - gone ^ 3)
				trail(
					beast.from:Lerp(beast.to, math.max(u - 0.5, 0)) + up * 2,
					pos + up * 2,
					1,
					0.3,
					2.4,
					if u < 1 then 0.6 else 0
				)
				for clear, mark in marks do -- the way it will take, and a ring that closes until it does
					local shown = if beast.caught or u < 1 or clear ~= beast.clear then 0 else 1
					mark.path(pos + up * 4, beast.look + up * (if clear then 0.6 else LAND + 0.4), 1.2, 0.5, 1.5, shown)
					mark.ring(
						CFrame.new(beast.look + up * (if clear then 0.4 else LAND + 0.5)),
						6.5 + 6 * math.clamp(left / beast.every, 0, 1),
						shown
					)
				end
			end
		end
	end)
end

-- A gate waits open behind its cell; over a die that pays it comes forward and shuts. When the task ends they all swing open and sink.
local function gateway()
	local kit = require(script.Parent.Boss.BossFxKit)(
		"RaidGates",
		{ pale = SILVER, main = CYAN, deep = BLUE, rock = Color3.fromRGB(87, 83, 106) }
	)
	local up, mine = Vector3.yAxis, gates
	gateScene = kit.scene(math.huge, function(s)
		local made = {}
		return function()
			local now = os.clock()
			for id, gate in mine do
				local parts = made[id]
				if parts == nil then
					parts = { s:prop("QobDoorR"), s:prop("QobDoorL"), s:prop("QobRing") }
					made[id] = parts
				end
				local risen = Motion.back(math.clamp((now - gate.born) / 0.35, 0, 1))
				local shut = if gate.shutAt then math.clamp((now - gate.shutAt) / 0.28, 0, 1) ^ 2 else 0
				local gone = if gate.goneAt then math.clamp((now - gate.goneAt - 0.15) / 0.45, 0, 1) else 0
				if gate.goneAt then
					shut *= 1 - math.clamp((now - gate.goneAt) / 0.2, 0, 1)
				end
				if shut == 1 and not gate.slammed then
					gate.slammed = true
					kit.wave(gate.pos + up * 0.2, "RingThin", CYAN, 13, 0.35)
					kit.play({ kit.embers(12, 18, 0.9), kit.dust(4, 3) }, gate.pos + up * 2)
				end
				local k = 0.44 - 0.04 * shut
				local foot = gate.pos
					+ Vector3.zAxis * (2.7 * shut - 2.9 * (1 - shut))
					- up * (6 * (1 - risen) + 6 * gone ^ 2)
				for side, leaf in { [1] = parts[1], [-1] = parts[2] } do
					leaf(kit.view(foot), { s = k, x = -side * 6.1 * k, yaw = side * 1.15 * (1 - shut) }, 1 - gone ^ 3)
				end
				parts[3]( -- pale fire stands round a die she keeps
					CFrame.new(gate.pos + up * 0.2),
					{
						s = 0.38 * math.max(shut, 0.01),
						yaw = if SettingsLogic.get("reducedMotion") == true then 0 else now * 0.8,
					},
					shut
				)
			end
		end
	end)
end

-- Sends home what the task `kind` does not need.
local function away(kind: string?)
	if herdScene and kind ~= "Herd" then
		herdScene:finish(0.25)
		herdScene, herd = nil, {}
	end
	if gateScene and kind ~= "Gates" then
		for _, gate in gates do
			gate.goneAt = gate.goneAt or os.clock()
		end
		gateScene:finish(0.6)
		gateScene, gates = nil, {}
	end
end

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

-- A small tag at `pos`, `high` studs high and `wide` times as wide. It never stands over a die: those of a cell sit on its front edge.
local function sign(pos: Vector3, fill: Color3, rim: Color3, high: number, wide: number): Frame
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency =
		true, false, false, false, 1
	anchor.Size, anchor.Position = Vector3.one, pos
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Name = "Drum"
	gui.AlwaysOnTop, gui.LightInfluence = true, 0
	gui.Size = UDim2.fromScale(high * wide, high)
	gui.Parent = anchor
	local tile = Instance.new("Frame")
	tile.Size, tile.Position = UDim2.fromScale(0.94, 0.88), UDim2.fromScale(0.03, 0.06)
	tile.BackgroundColor3, tile.BorderSizePixel = fill, 0
	tile.Parent = gui
	Instance.new("UICorner", tile).CornerRadius = UDim.new(0.3, 0)
	local line = Instance.new("UIStroke")
	line.Color, line.Thickness = rim, 2
	line.Parent = tile
	return tile
end

local EDGE = Vector3.new(0, 0.7, 2.7) -- from a cell to the tag on its front edge

-- The face a drum shows, on the front edge of its cell.
local function face(pos: Vector3, pip: number, lit: boolean)
	local tile = sign(pos + EDGE, if lit then GREEN else PAPER, if lit then PAPER else GOLD, 2.5, 1)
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

-- Words at a place: "9/12", "2+ pips".
local function counter(pos: Vector3, words: string, color: Color3, high: number?)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size, label.Position = UDim2.fromScale(0.9, 0.84), UDim2.fromScale(0.05, 0.08)
	label.Font, label.TextScaled = Enum.Font.FredokaOne, true
	label.TextColor3, label.Text = color:Lerp(PAPER, 0.6), words
	label.Parent = sign(pos, INK, color, high or 1.5, math.max(1.5, 0.6 + 0.36 * #words))
end

-- In front of the foremost of these cells, outside the board when they reach its front row.
local function before(cells: { number }, at: (number) -> Vector3): Vector3
	local x, z, y = 0, -math.huge, 0
	for _, cell in cells do
		local pos = at(cell)
		x, y, z = x + pos.X / #cells, pos.Y, math.max(z, pos.Z)
	end
	return Vector3.new(x, y, z) + EDGE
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

-- A lit die: a frame and a wisp of light at each corner. One that was put out is gone.
function BUILD.Auras(play: any, at: (number) -> Vector3)
	for _, light in play.Lights do
		if not light.Out then
			local pos = at(light.Cell)
			frame(pos, LIME, 0.35)
			for x = -1, 1, 2 do
				for z = -1, 1, 2 do
					local foot = pos + Vector3.new(x * 2.5, 1.4, z * 2.5)
					block(LIME, Vector3.new(0.28, 3.4, 0.28), CFrame.new(foot), 0.15, 0.5)
					block(
						PAPER,
						Vector3.one * 0.7,
						CFrame.new(foot + Vector3.yAxis * 2.1) * CFrame.Angles(0.6, 0.8, 0),
						0,
						0.3
					)
				end
			end
		end
	end
end

function BUILD.Scales(play: any, at: (number) -> Vector3)
	for pan, cells in play.Pans do
		local lit = play.Have[pan] >= play.Need
		for _, cell in cells do
			frame(at(cell), if lit then GREEN elseif pan == 1 then GOLD else BLUE, if lit then 0.5 else 0.7)
		end
		counter(
			before(cells, at),
			`{play.Have[pan]}/{play.Need}`,
			if lit then GREEN elseif pan == 1 then GOLD else BLUE,
			2
		)
	end
end

function BUILD.Charge(play: any, at: (number) -> Vector3)
	local lit = play.Have >= play.Need
	for _, cell in play.Cells do
		frame(at(cell), if lit then GREEN else RED, 0.5)
	end
	counter(before(play.Cells, at), `{play.Have}/{play.Need}`, if lit then GREEN else RED, 2)
end

-- The row of every lamp is where the water will stand; a lamp that a strong clean die holds keeps its row dry.
function BUILD.Flood(play: any, at: (number) -> Vector3)
	for _, lamp in play.Lamps do
		local first = (lamp.Cell - 1) // COLS * COLS
		local a, b = at(first + 1), at(first + COLS)
		local color = if lamp.Lit then GOLD else TAR
		local along = CFrame.lookAt((a + b) / 2 + Vector3.yAxis * FLOOR, b + Vector3.yAxis * FLOOR)
		block(color, Vector3.new(SIDE, 0.1, (b - a).Magnitude + SIDE), along, if lamp.Lit then 0.8 else 0.25, 0.1)
		local pos = at(lamp.Cell)
		frame(pos, if lamp.Lit then GOLD else JADE, if lamp.Lit then 0.4 else 0.6)
		counter(pos + EDGE, if lamp.Lit then "SAFE" else `{play.Need}+ pips`, if lamp.Lit then GREEN else JADE)
		for x = -1, 1, 2 do
			local post = pos + Vector3.new(x * 2.7, 1.6, -2.7)
			block(INK, Vector3.new(0.4, 4.4, 0.4), CFrame.new(post), 0, 0)
			block(
				if lamp.Lit then GOLD else JADE,
				Vector3.new(1, 1.2, 1),
				CFrame.new(post + Vector3.yAxis * 2.7),
				0,
				0.35
			)
		end
	end
end

-- Two stars that want the same: a band of light from die to die, and over its middle what stands under them now.
function BUILD.Twins(play: any, at: (number) -> Vector3)
	for i, pair in play.Twins do
		local color = if pair.Lit then GREEN else ({ ROSE, GOLD, TEAL, BLUE })[i]
		local a, b = at(pair.A), at(pair.B)
		for _, pos in { a, b } do
			frame(pos, color, if pair.Lit then 0.4 else 0.6)
			local heart = CFrame.new(pos + Vector3.new(0, TOP + 1.6, -1.6)) * CFrame.Angles(-0.7, 0, 0)
			for ray = 0, 3 do -- eight rays: four long, four short
				local long = if ray % 2 == 0 then 3.4 else 2
				local turned = heart * CFrame.Angles(0, 0, ray * math.pi / 4)
				block(INK, Vector3.new(1.15, long + 0.7, 0.3), turned * CFrame.new(0, 0, -0.4), 0, 0) -- its rim: dice and effects behind it are bright
				block(color, Vector3.new(0.6, long, 0.4), turned, 0, 0.12)
			end
			block(PAPER, Vector3.one, heart * CFrame.new(0, 0, 0.2) * CFrame.Angles(0, 0, math.pi / 4), 0, 0.1)
		end
		local lift = Vector3.yAxis * (TOP + 1.6)
		local band = CFrame.lookAt((a + b) / 2 + lift - Vector3.yAxis * 0.5, b + lift - Vector3.yAxis * 0.5)
		block(INK, Vector3.new(1.3, 0.15, (b - a).Magnitude), band * CFrame.new(0, -0.2, 0), 0, 0)
		block(color, Vector3.new(0.7, 0.2, (b - a).Magnitude), band, 0, 0.2)
		counter((a + b) / 2 + lift, table.concat(pair.Pips, if pair.Lit then " = " else " | "), color, 2)
	end
end

function BUILD.Gates(play: any, at: (number) -> Vector3, owner: string)
	local id, now = owner .. play.N, os.clock()
	gates[id] = gates[id] or { owner = owner, n = play.N, cell = play.Cell, pos = at(play.Cell), born = now }
	for _, gate in gates do
		if gate.owner == owner and not gate.goneAt then
			if table.find(play.Held, gate.cell) then
				gate.shutAt = gate.shutAt or now
			elseif gate.n < play.N then -- nobody paid it
				gate.goneAt = now
			end
		end
	end
	if not play.Paid then
		frame(at(play.Cell), CYAN, 0.45)
		counter(at(play.Cell) + EDGE, `{play.Need}+ pips`, CYAN)
	end
	if gateScene == nil then
		gateway()
	end
end

-- The cell every animal jumps to and what it wants there: no die.
function BUILD.Herd(play: any, at: (number) -> Vector3, owner: string)
	local every = math.max(play.Hop - Clock.Now(), 0.5)
	for i, own in play.Herd do
		local id = owner .. i
		local foot = at(own.Cell) + Vector3.yAxis * (if own.High then LAND else 0.2)
		local beast = herd[id]
		if beast == nil then
			beast = { from = foot + Vector3.yAxis * 14, to = foot, at = os.clock(), cell = own.Cell, every = every }
			herd[id] = beast
		elseif beast.cell ~= own.Cell then
			beast.from, beast.to, beast.at, beast.cell = beast.to, foot, os.clock(), own.Cell
			beast.every = every
		else
			beast.to = foot
		end
		beast.caught, beast.clear, beast.hop, beast.look =
			own.Lit, own.Clear, play.Hop, if own.Next then at(own.Next) else foot
		if own.Next then
			local goal = at(own.Next)
			local color = if own.Clear then GREEN else ROSE
			frame(goal, color, if own.Clear then 0.35 else 0.55)
			counter(goal + EDGE, if own.Clear then "TRAP!" else "MOVE", color)
		end
	end
	if herdScene == nil and next(herd) then
		animals()
	end
end

local function key(play: any): string
	local parts = { play.Kind }
	for _, want in play.Wants or {} do
		table.insert(parts, `{want.Cell}/{want.Pip}/{want.Lit}`)
	end
	for _, light in play.Lights or play.Lamps or {} do
		table.insert(parts, `{light.Cell}/{light.Out or light.Lit}`)
	end
	for _, pair in play.Twins or {} do
		table.insert(parts, `{pair.A}/{pair.B}/{pair.Pips[1]}/{pair.Pips[2]}/{pair.Lit}`)
	end
	for _, beast in play.Herd or {} do
		table.insert(parts, `{beast.Cell}/{beast.Next}/{beast.Lit}/{beast.Clear}/{beast.High}`)
	end
	for _, cells in play.Pans or {} do
		table.insert(parts, table.concat(cells, ","))
	end
	table.insert(parts, `{play.Cell}/{play.Need}/{play.Paid}/{play.N}`)
	table.insert(parts, if type(play.Have) == "table" then table.concat(play.Have, ",") else tostring(play.Have))
	for _, list in { play.Cells or {}, play.Rods or {}, play.Links or {}, play.Held or {} } do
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
	away(play and play.Kind)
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
			end, owner)
		end
	end
	if #glows > 0 and (loop == nil or loop.isDone()) then
		loop = Fx.Run(step)
	end
end

function RaidTaskFx.Clear()
	away()
	empty()
end

return RaidTaskFx
