--!strict
-- Client playback of boss ability events (the Enemies batch A records, see Match bossEvent).
-- A "windup" record starts the ability clip (clip start = cast time - Bosses.Ability.CastAt) and the Windup hook, a "cast"
-- record fires Cast + Impact, a "telegraph" record fires Telegraph. The clip is baked data in BossAbilityData/<Variant>
-- (tools/gen_boss_ability.py, same layout as BossWalkData plus Fps); a variant without a data module plays no animation
-- but keeps its VFX hooks. Pose returns an override EnemyRig.Step blends over the walk pose, blending in and out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bosses = require(ReplicatedStorage.Shared.Bosses)
local Lib = require(ReplicatedStorage.Shared.BossAbilityLib)
local Frost = require(script.Parent.Effects.FrostState)
local BossWalk = require(script.Parent.BossWalk)
local BossFx = require(script.Parent.Effects.BossFx)
local BossClips = require(script.Parent.BossClips)
local MatchClock = require(script.Parent.MatchClock)

local SLIDE = 0.35 -- seconds the Highway Hag's dash takes on screen

local BossAbilityPlayer = {}

export type Data = {
	Fps: number?,
	Frames: number,
	Joints: { [string]: { number } },
	root_dy: { number }?,
	root_forward: { number }?,
	root_pitch: { number }?,
}
export type Override = { poses: { [string]: CFrame }, weight: number }

BossAbilityPlayer.BlendIn = 0.12 -- seconds from the walk pose into the clip
BossAbilityPlayer.BlendOut = 0.25 -- seconds from the last clip pose back to the walk

local cache: { [string]: Data | false } = {}

-- The baked clip of a variant, or nil when its module is missing or broken.
function BossAbilityPlayer.Data(variant: string): Data?
	local hit = cache[variant]
	if hit == nil then
		hit = false
		local ok, data = pcall(function()
			local folder = script.Parent:FindFirstChild("BossAbilityData")
			local module = if folder then folder:FindFirstChild(variant) else nil
			return if module and module:IsA("ModuleScript") then require(module) else nil
		end)
		if ok and type(data) == "table" and data.Frames and data.Joints then
			hit = data :: Data
		end
		cache[variant] = hit
	end
	return if hit then hit :: Data else nil
end

-- Blend weight of the clip over the walk pose `t` seconds into the ability: ramps in over BlendIn, holds 1 until the clip
-- ends, ramps out over BlendOut; nil before the start and after the blend-out.
function BossAbilityPlayer.Weight(clipSeconds: number, t: number): number?
	if t < 0 or t > clipSeconds + BossAbilityPlayer.BlendOut then
		return nil
	end
	if t > clipSeconds then
		return 1 - (t - clipSeconds) / BossAbilityPlayer.BlendOut
	end
	return math.min(1, t / BossAbilityPlayer.BlendIn)
end

-- Override for EnemyRig.Step at `t` seconds into the ability, or nil (no data, finished or not started).
function BossAbilityPlayer.Sample(data: Data?, clipSeconds: number, t: number): Override?
	local weight = BossAbilityPlayer.Weight(clipSeconds, t)
	if data == nil or weight == nil then
		return nil
	end
	return { poses = BossWalk.PoseClip(data, t * (data.Fps or 30)), weight = weight }
end

-- The hook set (BossFx key) that plays an ability: the library's Fx (a legacy boss key = its hand-made VFX, or "Generic"). A legacy
-- set only fits the boss it was made for, so on another boss it falls back to the generic placeholder.
local function fxKeyOf(record, variant: string): string
	local lib = Lib.Abilities[record.Ability]
	local fx = if lib then lib.Fx else variant
	return if fx ~= "Generic" and fx ~= variant then "Generic" else fx
end

-- Config handed to the hooks: the legacy flat numbers for a legacy set, else the ability's first op; timing from the windup record.
local function configFor(record, fx: string): { [string]: any }
	local lib = Lib.Abilities[record.Ability]
	local legacy = Bosses.Ability[fx]
	local cfg: { [string]: any } = table.clone(
		if legacy and legacy.Id == record.Ability then legacy else (if lib then lib.Ops[1] else {})
	)
	local info = if type(record.Info) == "table" then record.Info else {}
	cfg.CastAt = info.Lead or (lib and lib.CastAt) or cfg.CastAt or 1
	cfg.ClipSeconds = info.Clip or (lib and lib.ClipSeconds) or cfg.ClipSeconds or 1.8
	if lib then
		cfg.Id, cfg.Name, cfg.Color, cfg.Marks = lib.Id, lib.Name, lib.Color, lib.Marks
	end
	return cfg
end

local function infoOf(e, record, cfg): BossFx.Info
	return {
		Id = record.Id,
		Ability = record.Ability,
		Phase = record.Phase,
		CastAt = record.At,
		Target = record.Target,
		Info = record.Info,
		Config = cfg,
		Seat = e.seat,
		Arena = e.playerCount,
		Position = e.part.Position,
		Lab = e.bossLab,
		Distance = e.ability and e.ability.distance,
		Landing = e.ability and e.ability.landing,
	}
end

-- One A record for the enemy entry `e` (EnemyView's table: part, rig, variant, seat, playerCount).
function BossAbilityPlayer.On(e, record)
	local variant = e.variant
	if variant == nil or e.rig == nil or type(record.At) ~= "number" then
		return
	end
	local fx = fxKeyOf(record, variant)
	-- a "cast" record carries no timing: reuse the windup's config
	local cfg = if record.Phase == "cast"
			and e.ability
			and e.ability.cfg
			and e.ability.cfg.Id == record.Ability
		then e.ability.cfg
		else configFor(record, fx)
	if BossFx.IsFrost(fx) then
		if not Frost.accept(e.lastCastAt, e.hasCast, record.At, record.Phase) then
			return
		end
		local incoming = if type(record.Info) == "table" then record.Info else {}
		local same = record.At == e.lastCastAt
		local previous = if same then e.ability else nil
		local startAt = record.At - cfg.CastAt
		local dist = if previous
			then previous.distance
			elseif e.dist then e.dist
			else math.max(0, e.speed * (startAt - e.spawnAt))
		e.lastCastAt, e.hasCast, e.bossId = record.At, record.Phase == "cast", record.Id
		local landing = if previous then previous.landing else dist
		if fx == "IceDragon" then
			-- A batched speed update can already place the enemy at its destination.
			if type(incoming.From) == "number" then
				dist = incoming.From
			end
			if not same or incoming.NoJump or incoming.LandDistance ~= nil or incoming.Distance ~= nil then
				landing = Frost.landing(dist, incoming)
			end
			if not landing or (same and not previous) then
				BossAbilityPlayer.Remove(e)
				return
			end
		end
		e.ability = previous
			or { startAt = startAt, data = BossAbilityPlayer.Data(variant), cfg = cfg, distance = dist }
		e.ability.distance = dist
		e.ability.landing = landing
		local info = infoOf(e, record, cfg)
		local hook = if e.hasCast then "Cast" else "Windup"
		BossFx.Call(fx, hook, e.rig.model, e.rig, info)
		if e.hasCast then
			BossFx.Call(fx, "Impact", e.rig.model, e.rig, info)
		end
		return
	end
	local info = infoOf(e, record, cfg)
	local model = e.rig.model
	local cancelled = record.Info and record.Info.Cancelled
	-- If the object-break packet was missed, stop the old windup as well. A
	-- stagger is a different clip and continues uninterrupted.
	if cancelled and record.Phase == "cast" then
		local clipName = model.Name .. "_" .. record.Ability
		if BossClips.IsPlaying(model, clipName) then
			BossClips.Stop(model, 90)
		end
		e.ability = nil
	end
	-- A shattered channel has already staggered the boss. Don't replay its strike
	-- from the impact frame when the server later confirms cancellation.
	-- Clips use presentation seconds. Record timestamps use match seconds,
	-- including accelerated rooms and any lead already spent in transit.
	local remaining = math.clamp(record.At - MatchClock.Now(), 0, cfg.CastAt) / MatchClock.Mult()
	local custom = not cancelled and BossClips.OnPhase(model, record.Ability, record.Phase, remaining)
	if record.Phase == "windup" then
		e.ability = {
			startAt = record.At - cfg.CastAt,
			data = if custom then nil else BossAbilityPlayer.Data(variant),
			cfg = cfg,
		}
		BossFx.Call(fx, "Windup", model, e.rig, info)
	elseif record.Phase == "cast" then
		if record.Ability == "HighwayDash" and e.ability and record.Info and record.Info.From then
			e.ability.slide = { From = record.Info.From, Distance = record.Info.Distance, at = record.At }
		end
		BossFx.Call(fx, "Cast", model, e.rig, info)
		BossFx.Call(fx, "Impact", model, e.rig, info)
	end
end

-- A breakable-object record (A, Phase "object"): placeholder visuals in Effects/BossObjectFx. Never needs the boss entry.
function BossAbilityPlayer.Object(record)
	if type(record.Info) == "table" then
		require(script.Parent.Effects.BossObjectFx).On(record)
	end
end

function BossAbilityPlayer.Root(e, serverNow: number, dist: number): (number, number)
	local a = e.ability
	local slide = if a then a.slide else nil
	if slide then -- the server has already moved her: the model covers the ground in SLIDE seconds
		return dist - (slide.Distance - slide.From) * (1 - math.clamp((serverNow - slide.at) / SLIDE, 0, 1)) ^ 2, 0
	end
	if e.variant ~= "IceDragon" or not a or not a.landing or not e.hasCast then
		return dist, 0
	end
	local t = serverNow - a.startAt
	if t > a.cfg.ClipSeconds then
		return dist, 0
	end
	return Frost.root(a.data, t, a.distance, a.landing)
end

-- Nose-up degrees of the baked root_pitch track at `serverNow`, scaled by the clip blend weight; 0 when absent.
function BossAbilityPlayer.Pitch(e, serverNow: number): number
	local a = e.ability
	local track = if a and a.data then a.data.root_pitch else nil
	local weight = if a and track then BossAbilityPlayer.Weight(a.cfg.ClipSeconds, serverNow - a.startAt) else nil
	if not track or not weight then
		return 0
	end
	local frame = math.clamp((serverNow - a.startAt) * (a.data.Fps or 30), 0, #track - 1)
	local i = math.floor(frame)
	local lo = track[i + 1]
	return (lo + ((track[i + 2] or lo) - lo) * (frame - i)) * weight
end

function BossAbilityPlayer.Remove(e)
	if e.bossId then
		BossFx.Remove(e.bossId)
	end
	e.ability = nil
end

BossAbilityPlayer.Update = BossFx.Update
function BossAbilityPlayer.Clear()
	BossFx.Clear()
	require(script.Parent.Effects.BossObjectFx).Clear()
end

-- Per frame: the pose override of the running ability on `e` (clears it when done), or nil.
function BossAbilityPlayer.Pose(e, serverNow: number): Override?
	local ability = e.ability
	if ability == nil then
		return nil
	end
	local t = serverNow - ability.startAt
	if t > ability.cfg.ClipSeconds + BossAbilityPlayer.BlendOut then
		e.ability = nil
		return nil
	end
	return BossAbilityPlayer.Sample(ability.data, ability.cfg.ClipSeconds, t)
end

return BossAbilityPlayer
