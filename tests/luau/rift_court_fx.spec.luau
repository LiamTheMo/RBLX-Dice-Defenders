-- Validate the six actual walk rigs, clips, joint cues and transient budgets.
-- Run the real scheduler against pooled-part stand-ins. Frame projection and
-- the visible silhouette are checked separately on the live board.
local C = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Effects = C.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Kits = require(Shared.BossKits)
local Lib = require(Shared.BossAbilityLib).Abilities
local Art = require(Effects.Boss.RiftCourtArt)
local Core = require(Effects.FxCore)
local Meshes = require(Effects.FxMeshes)
local rigByKit = {
	HiveSovereign = "KingAntNew",
	HexWarlord = "MageOrcNew",
	CrimsonKnight = "CrimsonKnightNew",
	CrescentReaper = "CrescentLord",
	MeridianFist = "DrumbeatFiend",
	LotusOracle = "MountainSerpent",
}
local assigned = {}
for world = 1, 2 do
	for _, name in Kits.Assign[world] do
		for _, phase in Kits.Kits[name].Phases do
			for _, id in phase.Abilities do
				assigned[id] = rigByKit[name]
			end
		end
	end
end

test("W1/W2 authored windups bind to real bones and cast clips", function()
	local count = 0
	for id, rig in assigned do
		count += 1
		local style = Art.Cues[id]
		local joints = require(C.BossWalkData[rig]).Joints
		expect(joints[style.left] and joints[style.right], id .. " missing joint")
		local clips = require(C.BossClipData[rig]).Clips
		expect(clips[rig:gsub("New", "") .. "_" .. id], id .. " missing clip")
		expect(style.delay >= 0 and style.delay < Lib[id].ClipSeconds - Lib[id].CastAt, id .. " accent out of recovery")
	end
	expectEq(count, 29)
	for id in Art.Cues do
		expect(assigned[id], id .. " stale cue")
	end
end)

test("target pad accents deduplicate compound results and reject invalid cells", function()
	local cells = Art.cells({ Cells = { 1, 3, 16, 2.5, 3 }, Also = { { Cells = { 0, 1, 5, 7, 8, 9 } } } }, 15)
	expectEq(table.concat(cells, ","), "1,3,5,7,8")
end)

local scheduler = Core.newScheduler(function()
	return function() end
end, 24)
local parts, trails = 0, 0
local reduced, low = false, false
local frame = {}
local mt = {
	__mul = function()
		return frame
	end,
}
setmetatable(frame, mt)
CFrame = {
	new = function()
		return frame
	end,
	Angles = function()
		return frame
	end,
}
Vector3.yAxis = Vector3.new(0, 1, 0)
workspace = {
	GetAttribute = function()
		return false
	end,
}
local function fake(node, body)
	__defineModule(node.__path, function()
		return body
	end)
end
fake(C.MatchClock, {
	Now = function()
		return 1
	end,
	Mult = function()
		return 2
	end,
})
fake(C.Settings.SettingsLogic, {
	get = function()
		return reduced
	end,
})
fake(Effects.FxLib, {
	Run = scheduler.run,
	Limiter = Core.newLimiter,
	Tier = function()
		return if low then "Low" else "Full"
	end,
	Part = function(key)
		expect(Meshes[key], "unknown asset " .. key)
		parts += 1
		return {}
	end,
	Trail = function()
		trails += 1
		return {}
	end,
	ReleaseTrail = function()
		trails -= 1
	end,
	Release = function()
		parts -= 1
	end,
})
local Court = require(Effects.Boss.RiftCourtFx)
local model = { Parent = workspace }
local rig = { model = model }
local function play(id, hook, cancel)
	Court.Ability(id, hook, model, rig, {
		Id = 19,
		CastAt = 1 + Lib[id].CastAt,
		Position = Vector3.zero,
		Seat = 1,
		Arena = "Solo",
		Info = { Cells = { 1, 2, 3, 4, 5 }, Cancelled = cancel },
	})
end

test("all 29 casts draw and retire at 2x, broken channels do not release", function()
	for id in assigned do
		play(id, "Windup")
		scheduler.step(0.03)
		expect(parts > 0 and parts <= 6, id .. " windup pool budget")
		Court.Cancel(19)
		play(id, "Cast", true)
		scheduler.step(0.01)
		expectEq(parts, 0, id .. " interrupted windup")
		play(id, "Windup")
		scheduler.step(0.03)
		play(id, "Cast")
		scheduler.step(0.12)
		expect(parts > 0 and parts <= 11, id .. " release pool budget")
		scheduler.step(0.6)
		expectEq(parts, 0, id .. " part cleanup")
		expectEq(trails, 0, id .. " trail cleanup")
		expectEq(scheduler.live(), 0, id .. " timer cleanup")
	end
end)

test("all W2 silhouettes clean up after death and after an early removal", function()
	for look in Art.Looks do
		local e = { look = look, rig = rig, part = { Position = Vector3.zero }, spawnAt = 1, hp = 100, maxHp = 100 }
		Court.Spawned(e)
		scheduler.step(0.06)
		expectEq(parts, 8, look .. " entrance")
		scheduler.step(0.5)
		expectEq(parts, 2, look .. " sustained silhouette")
		e.hp = 40
		Court.Hp(e)
		scheduler.step(0.1)
		expectEq(parts, 6, look .. " phase")
		Court.Killed(e)
		Court.Removed(e)
		scheduler.step(0.05)
		expectEq(parts, 6, look .. " detached death")
		scheduler.step(0.6)
		expectEq(parts, 0)
		Court.Spawned(e)
		scheduler.step(0.01)
		Court.Removed(e)
		expectEq(parts, 0)
	end
	Court.Clear()
	expectEq(scheduler.live(), 0)
end)

test("reduced and low quality retain only the existing ability layers", function()
	reduced = true
	play("CrimsonGyre", "Windup")
	reduced, low = false, true
	play("RimeNeedles", "Cast")
	expectEq(scheduler.live(), 0)
end)
