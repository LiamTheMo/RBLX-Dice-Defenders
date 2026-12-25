--!strict
-- Burning board cells of the Shibuya raid (server Rules/Burn): four modelled flames at the corners of the die and a glowing ring on the
-- pad per burning cell, driven by the board snapshot. They grow to full height shortly before the fire takes a pip. A merge on the cell
-- ends it in white steam, a spent fire in dark ash. Same shape as LockFx; Clear() leaves nothing behind.

local Fx = require(script.Parent.FxLib)
local FxMeshes = require(script.Parent.FxMeshes) :: any
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic) :: any
local BurnAudio = require(script.Parent.BurnAudio)

local BurnFx = {}

type Group = {
	owner: string,
	cell: number,
	id: number,
	deadline: number?,
	pos: Vector3,
	ring: MeshPart?,
	flames: { MeshPart },
	hot: boolean,
	size: number,
}

local ORANGE = Color3.fromRGB(255, 96, 20)
local STEAM, ASH = Color3.fromRGB(226, 234, 240), Color3.fromRGB(44, 34, 36)
local FLAME: Vector3 = FxMeshes.VolFire.Size
local FLOOR = -0.6 -- pad top under the cell position
local LOW, HIGH = 0.62, 1.05 -- flame scale: burning, about to hit
local CORNERS = { { -2.3, -2.3 }, { 2.3, -2.3 }, { -2.3, 2.3 }, { 2.3, 2.3 } }

local groups: { [string]: Group } = {}
local folder: Folder? = nil
local loop: Fx.Handle? = nil
local clock = 0
local initialized = false

Fx.Warm({ "VolFire" })

local function root(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "BurnFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

local function release(group: Group)
	Fx.Release(group.ring)
	for _, flame in group.flames do
		Fx.Release(flame)
	end
end

-- Puffs that rise off the cell as its fire ends.
local function puff(pos: Vector3, color: Color3)
	if SettingsLogic.get("reducedMotion") == true or Fx.Live() >= Fx.GLOBAL_CAP then
		return
	end
	local balls: { BasePart } = {}
	for k = 1, 5 do
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
		ball.Material, ball.Color, ball.Transparency = Enum.Material.SmoothPlastic, color, 0.2
		ball.Parent = root()
		balls[k] = ball
	end
	local t = 0
	local function done()
		for _, ball in balls do
			ball:Destroy()
		end
	end
	if
		Fx.Run(function(dt: number)
			t += dt
			local u = math.min(t / 0.7, 1)
			for k, ball in balls do
				local a = k / 5 * 2 * math.pi
				ball.Size = Vector3.one * (0.7 + 1.3 * u)
				ball.CFrame =
					CFrame.new(pos + Vector3.new(math.cos(a) * (2 + u), 0.4 + (3 + k % 2) * u, math.sin(a) * (2 + u)))
				ball.Transparency = 0.2 + 0.8 * u
			end
			return u >= 1
		end, done) == nil
	then
		done()
	end
end

local function step(dt: number): boolean
	clock += dt
	local still = SettingsLogic.get("reducedMotion") == true
	for _, group in groups do
		if #group.flames == 0 then -- the mesh may still have been loading when the fire began
			for k = 1, #CORNERS do
				group.flames[k] = Fx.Part("VolFire", { Parent = root() }) :: MeshPart
			end
		end
		group.size += ((if group.hot then HIGH else LOW) - group.size) * math.min(1, dt * 5)
		for k, flame in group.flames do
			local at, phase = CORNERS[k], group.cell * 1.7 + k * 2.1
			local lick = if still
				then 1
				else 1 + 0.16 * math.sin(clock * 9 + phase) + 0.08 * math.sin(clock * 17 + phase)
			local size = FLAME * Vector3.new(group.size, group.size * lick, group.size)
			flame.Size = size
			flame.CFrame = CFrame.new(group.pos + Vector3.new(at[1], FLOOR + size.Y / 2, at[2]))
				* CFrame.Angles(0, phase + (if still then 0 else 0.25 * math.sin(clock * 4 + phase)), 0)
		end
		if group.ring then
			local pulse = if still
				then 0.5
				else 0.5 + 0.5 * math.sin(clock * (if group.hot then 12 else 4) + group.cell)
			group.ring.Transparency = 0.45 - 0.3 * pulse
		end
	end
	return next(groups) == nil
end

local function syncSeat(
	owner: string,
	list: { any }?,
	ended: { any }?,
	positionOf: (string, number) -> Vector3,
	events: { [string]: boolean }
)
	local now: { [number]: any } = {}
	local results: { [number]: string } = {}
	for _, fire in list or {} do
		now[fire.C] = fire
	end
	for _, receipt in ended or {} do
		results[receipt.Id] = receipt.Result
	end
	for key, group in groups do
		local current = now[group.cell]
		if group.owner == owner and (not current or current.Id ~= group.id) then
			groups[key] = nil
			release(group)
			local result = results[group.id]
			if result == "Douse" or result == "PipLost" then
				events["Burn" .. result] = true
			end
			puff(group.pos, if result == "Douse" then STEAM else ASH)
		end
	end
	for cell, fire in now do
		local key = owner .. ":" .. cell
		local group = groups[key]
		if group == nil then
			local pos = positionOf(owner, cell)
			if initialized then
				events.BurnIgnite = true
			end
			group = {
				owner = owner,
				cell = cell,
				id = fire.Id,
				pos = pos,
				flames = {},
				hot = false,
				size = 0.05,
				ring = Fx.Part("Fx_Ring", {
					Parent = root(),
					Color = ORANGE,
					Material = Enum.Material.Neon,
					Size = Vector3.new(5.8, 0.25, 5.8),
					CFrame = CFrame.new(pos + Vector3.new(0, FLOOR + 0.15, 0)),
					Transparency = 0.4,
				}),
			}
			groups[key] = group
		end
		group.hot = fire.H == true
		group.deadline = fire.At
	end
end

-- Commit both seats together. Repeated snapshots share their live groups.
-- A joining player hears the ongoing fire without replaying an old ignition.
function BurnFx.Sync(snapshot: any, positionOf: (string, number) -> Vector3)
	local events: { [string]: boolean } = {}
	syncSeat("own", snapshot.Burn, snapshot.BurnEnded, positionOf, events)
	syncSeat("ally", snapshot.PartnerBurn, snapshot.PartnerBurnEnded, positionOf, events)
	initialized = true
	BurnAudio.Sync(groups, events)
	if next(groups) ~= nil and (loop == nil or loop.isDone()) then
		loop = Fx.Run(step)
	end
end

-- Match end / arena rebuild: every fire goes, no puff.
function BurnFx.Clear()
	initialized = false
	BurnAudio.Clear()
	for key, group in groups do
		groups[key] = nil
		release(group)
	end
	if loop then
		loop.cancel()
		loop = nil
	end
end

return BurnFx
