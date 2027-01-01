-- Placeholder visuals of the breakable boss objects (Rules/BossPrims; A records with Phase "object"). One neon part per object, shaped by
-- Kind, coloured by its ability (Shared/BossAbilityLib Color), with the shared HitCounter ("Hits n/m", hits still needed). Purely visual:
-- the server decides hits, breaks and expiry. Art is missing on purpose: replace `shapeOf` with real meshes per Kind later; the beat
-- keys (info.Mk, e.g. "B.FrostSeal.break") are what the VFX pass should hang its effects on. Removed on break / expire / Clear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local Lib = require(ReplicatedStorage.Shared.BossAbilityLib)
local BossFxData = require(script.Parent.BossFxData)
local BossFxRegistry = require(script.Parent.Boss.BossFxRegistry)
local HitCounter = require(script.Parent.HitCounter)
local FxCore = require(script.Parent.FxCore)
local MatchClock = require(script.Parent.Parent.MatchClock)

local ObjectFx = {}

local live: { [number]: { part: Part, gen: number } } = {}
local gen = 0 -- bumps on Clear so a late task.delay of a cleared match does nothing

-- Kind -> shape and size (studs); any other Kind is a ball.
local SHAPES = {
	IceCrystal = { Enum.PartType.Block, Vector3.new(1.4, 3.2, 1.4) },
	Banner = { Enum.PartType.Cylinder, Vector3.new(4, 1.2, 1.2) },
	DrumSkin = { Enum.PartType.Cylinder, Vector3.new(0.8, 3, 3) },
	ParrySword = { Enum.PartType.Block, Vector3.new(0.5, 4.2, 1.2) },
	BarrierTalisman = { Enum.PartType.Block, Vector3.new(0.4, 3.4, 2.2) },
}

local function worldPos(info): Vector3?
	local arena, seat = info.Arena, info.Seat
	if info.Dist then
		return Layout.PositionAt(info.Dist, seat, arena)
	elseif info.Cell then
		return Layout.CellPosition(info.Cell, seat, arena)
	end
	return BossFxData.Socket(arena, seat, info.Socket)
end

local function remove(id: number)
	local entry = live[id]
	if entry then
		live[id] = nil
		HitCounter.Set("obj" .. id, nil, nil, nil)
		entry.part:Destroy()
	end
end

function ObjectFx.On(record)
	if FxCore.switchedOff("FxNoBoss") then
		if record.Info then
			BossFxRegistry.Sound(record.Info.Kind, "Object", record)
		end
		return
	end
	local info = record.Info
	if BossFxRegistry.Object(record) then
		return -- a boss kit module draws (and counts) this kind itself
	end
	local id = info.ObjectId
	if type(id) ~= "number" then
		return
	end
	if info.Op == "spawn" then
		remove(id)
		local pos = worldPos(info)
		local lib = Lib.Abilities[record.Ability]
		if pos == nil then
			return
		end
		local shape = SHAPES[info.Kind] or { Enum.PartType.Ball, Vector3.new(2.6, 2.6, 2.6) }
		local part = Instance.new("Part")
		part.Name = "BossObject_" .. tostring(info.Kind)
		part.Shape, part.Size = shape[1], shape[2]
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material, part.Transparency = Enum.Material.Neon, 0.15
		part.Color = Color3.fromHex(if lib then lib.Color else "#FFFFFF")
		part.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		part.Parent = workspace
		live[id] = { part = part, gen = gen }
		HitCounter.Set("obj" .. id, part.CFrame + Vector3.new(0, 2.5, 0), info.Hits, info.MaxHits)
		local life = info.ExpireAt - MatchClock.Now() -- safety: gone shortly after the server's expiry even if the record is lost
		local mine = gen
		task.delay(math.clamp(life, 1, 40) / math.max(MatchClock.Mult(), 1) + 1, function()
			if mine == gen then
				remove(id)
			end
		end)
	elseif info.Op == "hit" then
		local entry = live[id]
		if entry then
			HitCounter.Set("obj" .. id, entry.part.CFrame + Vector3.new(0, 2.5, 0), info.Hits, info.MaxHits)
		end
	else -- break / expire
		remove(id)
	end
end

function ObjectFx.Clear()
	gen += 1
	for id in table.clone(live) do
		remove(id)
	end
end

return ObjectFx
