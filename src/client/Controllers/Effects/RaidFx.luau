--!strict
-- The raid boss fight on the boards (server Rules/RaidFight, snapshot.Fight): the cells his next slash will hit, and the closing ring of a
-- domain clash. A marked cell shows a red frame and a red plate that grows to fill it; it is full the moment the slash lands. The slash
-- itself is his Severing Line (Boss/HexEmperorFx). Clear() leaves nothing behind.

local MatchClock = require(script.Parent.Parent.MatchClock) :: any
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic) :: any
local Fx = require(script.Parent.FxLib)
local RaidAudio = require(script.Parent.RaidAudio)
local RaidTaskFx = require(script.Parent.RaidTaskFx)

local RaidFx = {}

type Mark = { from: number, at: number, plate: BasePart, frame: { BasePart }, pos: Vector3 }

local RED = Color3.fromRGB(255, 34, 58)
local FLOOR = -0.6 -- pad top under the cell position
local SIDE = 5.7

local marks: { [string]: Mark } = {}
local ring: { part: BasePart?, pos: Vector3, from: number, at: number }? = nil
local folder: Folder? = nil
local loop: Fx.Handle? = nil
local clock = 0

local function block(size: Vector3, at: Vector3, transparency: number): BasePart
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "RaidFx"
		f.Parent = workspace
		folder = f
	end
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Transparency = Enum.Material.Neon, RED, transparency
	part.Size, part.Position = size, at
	part.Parent = f
	return part
end

local function drop(key: string)
	local mark = marks[key]
	marks[key] = nil
	mark.plate:Destroy()
	for _, bar in mark.frame do
		bar:Destroy()
	end
end

local function dropRing()
	if ring then
		Fx.Release(ring.part :: any)
		ring = nil
	end
end

local function step(dt: number): boolean
	clock += dt
	local now, still = MatchClock.Now(), SettingsLogic.get("reducedMotion") == true
	for _, mark in marks do
		local u = math.clamp((now - mark.from) / math.max(mark.at - mark.from, 0.1), 0, 1)
		local side = SIDE * math.max(u, 0.05)
		mark.plate.Size = Vector3.new(side, 0.12, side)
		local pulse = if still then 0.5 else 0.5 + 0.5 * math.sin(clock * (6 + 10 * u))
		mark.plate.Transparency = 0.6 - 0.25 * u
		for _, bar in mark.frame do
			bar.Transparency = 0.35 - 0.35 * pulse
		end
	end
	local r = ring
	if r and r.part then
		local left = math.clamp((r.at - now) / math.max(r.at - r.from, 0.1), 0, 1)
		local side = 34 + 26 * left
		r.part.Size = Vector3.new(side, 0.4, side)
		r.part.Transparency = if still then 0.3 else 0.3 + 0.2 * math.sin(clock * 6)
	end
	return next(marks) == nil and ring == nil
end

-- fight = snapshot.Fight or nil; owners = the boards ("own", "ally"); positionOf(owner, cell) = a cell's place.
function RaidFx.Sync(fight: any, owners: { string }, positionOf: (string, number) -> Vector3)
	RaidAudio.Sync(fight)
	RaidTaskFx.Sync(fight, owners, positionOf)
	local live = {}
	for _, cut in fight and fight.Cuts or {} do
		for _, owner in owners do
			for _, cell in cut.Cells do
				local key = `{owner}:{cut.Id}:{cell}`
				live[key] = true
				if marks[key] == nil then
					local pos = positionOf(owner, cell) + Vector3.yAxis * (FLOOR + 0.2)
					local frame, half = {}, SIDE / 2
					for side = -1, 1, 2 do
						table.insert(frame, block(Vector3.new(SIDE, 0.3, 0.3), pos + Vector3.zAxis * half * side, 0.2))
						table.insert(frame, block(Vector3.new(0.3, 0.3, SIDE), pos + Vector3.xAxis * half * side, 0.2))
					end
					marks[key] = {
						from = MatchClock.Now(),
						at = cut.At,
						plate = block(Vector3.new(0.3, 0.12, 0.3), pos, 0.6),
						frame = frame,
						pos = pos,
					}
				end
			end
		end
	end
	for key in marks do
		if not live[key] then
			drop(key)
		end
	end
	local clash = fight and fight.Clash
	if clash and ring == nil then
		local middle = Vector3.zero
		for _, owner in owners do
			middle += positionOf(owner, 8) / #owners
		end
		ring = {
			pos = middle,
			from = MatchClock.Now(),
			at = clash.At,
			part = Fx.Part("Fx_Ring", {
				Parent = workspace,
				Color = RED,
				Material = Enum.Material.Neon,
				Size = Vector3.new(60, 0.4, 60),
				CFrame = CFrame.new(middle + Vector3.yAxis * (FLOOR + 0.3)),
				Transparency = 0.3,
			}),
		}
	elseif not clash then
		dropRing()
	end
	if (next(marks) ~= nil or ring ~= nil) and (loop == nil or loop.isDone()) then
		loop = Fx.Run(step)
	end
end

function RaidFx.Clear()
	RaidAudio.Sync(nil)
	RaidTaskFx.Clear()
	for key in marks do
		drop(key)
	end
	dropRing()
	if loop then
		loop.cancel()
		loop = nil
	end
end

return RaidFx
