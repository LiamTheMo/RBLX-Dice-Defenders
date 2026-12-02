--!strict
-- Persistent Hammer Lock overlays (Cursed King): one small group per locked die, driven by the board snapshot (the die's
-- L flag), so it appears with the lock, survives a late join and disappears with the unlock or the match. A group is a
-- violet shell around the die, a wide ring on the pad, two crossed chain bars and a padlock plate above it (5 parts, 3 on the
-- Low tier); at most 6 dice per boss, so <= 30 parts per lane (BossFxData.Budget.CursedKing.Locks). One shared loop pulses every group; an unlock
-- releases the group with a small shard burst. Clear() leaves nothing behind (match end, arena rebuild).

local BossFxData = require(script.Parent.BossFxData)
local Fx = require(script.Parent.FxLib)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local LockFx = {}

type Group = {
	owner: string,
	cell: number,
	pos: Vector3,
	ring: MeshPart?,
	shell: BasePart?,
	plain: { BasePart },
	phase: number,
}

local VIOLET = BossFxData.Palette.CursedKing.Violet
local STONE = BossFxData.Palette.CursedKing.Stone
local LIGHT = BossFxData.Palette.CursedKing.Light
-- offsets from the cell position: the die (4 studs) stands on the pad 0.6 below it, so its centre is 1.4 above and its top 3.4
local CAGE_Y, DIE_Y, TOP_Y = -0.45, 1.4, 3.8 -- ring on the pad, die centre, chains over the die top

local groups: { [string]: Group } = {}
local folder: Folder? = nil
local loop: Fx.Handle? = nil
local clock = 0

local function root(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "LockFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

local function reduced(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function block(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): BasePart
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Size, part.CFrame = material, color, size, cf
	part.Parent = root()
	return part
end

local function build(owner: string, cell: number, pos: Vector3): Group
	local group: Group = { owner = owner, cell = cell, pos = pos, plain = {}, phase = cell * 0.7 }
	group.ring = Fx.Part("Fx_Ring", {
		Parent = root(),
		Color = VIOLET,
		Material = Enum.Material.Neon,
		Size = Vector3.new(5.6, 0.25, 5.6),
		CFrame = CFrame.new(pos + Vector3.new(0, CAGE_Y, 0)),
		Transparency = 0.3,
	})
	local shell =
		block(Vector3.new(4.5, 4.5, 4.5), CFrame.new(pos + Vector3.new(0, DIE_Y, 0)), VIOLET, Enum.Material.Neon)
	shell.Transparency = 0.7
	group.shell = shell
	if Fx.Tier(reduced()) ~= "Low" then
		for _, turn in { math.rad(45), math.rad(-45) } do
			local cf = CFrame.new(pos + Vector3.new(0, TOP_Y, 0)) * CFrame.Angles(0, turn, 0)
			table.insert(group.plain, block(Vector3.new(0.4, 0.4, 5.2), cf, STONE, Enum.Material.Metal))
		end
	end
	local plate =
		block(Vector3.new(1.5, 0.5, 1.2), CFrame.new(pos + Vector3.new(0, TOP_Y + 0.4, 0)), LIGHT, Enum.Material.Neon)
	table.insert(group.plain, plate)
	return group
end

local function release(group: Group)
	Fx.Release(group.ring)
	group.ring = nil
	if group.shell then
		group.shell:Destroy()
		group.shell = nil
	end
	for _, part in group.plain do
		part:Destroy()
	end
	table.clear(group.plain)
end

-- Four shards fly off the unlocked die and fade (plain parts, destroyed at the end).
local function shatter(pos: Vector3)
	if reduced() or Fx.Live() >= Fx.GLOBAL_CAP then
		return
	end
	local shards: { BasePart } = {}
	for k = 1, 4 do
		shards[k] =
			block(Vector3.new(0.3, 0.3, 0.9), CFrame.new(pos + Vector3.new(0, TOP_Y, 0)), LIGHT, Enum.Material.Neon)
	end
	local t = 0
	local handle = Fx.Run(function(dt: number)
		t += dt
		local u = math.min(t / 0.35, 1)
		for k, shard in shards do
			local a = (k / 4) * 2 * math.pi
			local out = 3.2 * u
			shard.CFrame = CFrame.new(
				pos + Vector3.new(math.cos(a) * out, TOP_Y + 1.5 * u - 3 * u * u, math.sin(a) * out)
			) * CFrame.Angles(u * 6, a, u * 4)
			shard.Transparency = u
		end
		return u >= 1
	end, function()
		for _, shard in shards do
			shard:Destroy()
		end
	end)
	if handle == nil then
		for _, shard in shards do
			shard:Destroy()
		end
	end
end

local function remove(key: string, burst: boolean)
	local group = groups[key]
	if group == nil then
		return
	end
	groups[key] = nil
	release(group)
	if burst then
		shatter(group.pos)
	end
end

local function ensureLoop()
	if loop and not loop.isDone() then
		return
	end
	loop = Fx.Run(function(dt: number)
		clock += dt
		local still = reduced()
		for _, group in groups do
			local pulse = if still then 0.5 else 0.5 + 0.5 * math.sin(clock * 3 + group.phase)
			if group.ring then
				group.ring.Transparency = 0.35 - 0.25 * pulse
				group.ring.Size = Vector3.new(5.6 + 0.4 * pulse, 0.25, 5.6 + 0.4 * pulse)
			end
			if group.shell then
				group.shell.Transparency = 0.8 - 0.14 * pulse
			end
		end
		return next(groups) == nil
	end)
end

-- owner: "own" or "ally" board; cells: the locked cells of that board; positionOf: world position of a pad.
function LockFx.Sync(owner: string, cells: { [number]: boolean }, positionOf: (number) -> Vector3)
	for key, group in groups do
		if group.owner == owner and not cells[group.cell] then
			remove(key, true)
		end
	end
	for cell in cells do
		local key = owner .. ":" .. cell
		if groups[key] == nil then
			groups[key] = build(owner, cell, positionOf(cell))
		end
	end
	if next(groups) ~= nil then
		ensureLoop()
	end
end

-- Match end / arena rebuild: every overlay goes, no burst.
function LockFx.Clear()
	for key in groups do
		remove(key, false)
	end
	if loop then
		loop.cancel()
		loop = nil
	end
end

return LockFx
