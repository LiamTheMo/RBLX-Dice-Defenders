--!strict
-- Client playback of boss ability events (the Enemies batch A records, see Match bossEvent).
-- A "windup" record starts the boss's body clip (BossClips) and the Windup hook, a "cast" record fires Cast + Impact.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lib = require(ReplicatedStorage.Shared.BossAbilityLib)
local BossFx = require(script.Parent.Effects.BossFx)
local BossClips = require(script.Parent.BossClips)
local MatchClock = require(script.Parent.MatchClock)

local SLIDE = 0.35 -- seconds a boss dash takes on screen

local BossAbilityPlayer = {}

-- Config handed to the hooks: the ability's first op; timing from the windup record.
local function configFor(record): { [string]: any }
	local lib = Lib.Abilities[record.Ability]
	local cfg: { [string]: any } = if lib then table.clone(lib.Ops[1]) else {}
	local info = if type(record.Info) == "table" then record.Info else {}
	cfg.CastAt = info.Lead or (lib and lib.CastAt) or 1
	cfg.ClipSeconds = info.Clip or (lib and lib.ClipSeconds) or 1.8
	if lib then
		cfg.Id, cfg.Name, cfg.Color, cfg.Marks = lib.Id, lib.Name, lib.Color, lib.Marks
	end
	return cfg
end

-- One A record for the enemy entry `e` (EnemyView's table: part, rig, variant, seat, playerCount).
function BossAbilityPlayer.On(e, record)
	if e.variant == nil or e.rig == nil or type(record.At) ~= "number" then
		return
	end
	-- a "cast" record carries no timing: reuse the windup's config
	local cfg = if record.Phase == "cast"
			and e.ability
			and e.ability.cfg.Id == record.Ability
		then e.ability.cfg
		else configFor(record)
	local info: BossFx.Info = {
		Id = record.Id,
		Ability = record.Ability,
		Phase = record.Phase,
		CastAt = record.At,
		Target = record.Target,
		Info = record.Info,
		Config = cfg,
		Seat = record.Info and record.Info.Seat or e.seat, -- the raid boss strikes both boards
		Arena = e.playerCount,
		Position = e.part.Position,
	}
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
	if not cancelled then
		-- Clips use presentation seconds. Record timestamps use match seconds,
		-- including accelerated rooms and any lead already spent in transit.
		local remaining = math.clamp(record.At - MatchClock.Now(), 0, cfg.CastAt) / MatchClock.Mult()
		BossClips.OnPhase(model, record.Ability, record.Phase, remaining)
	end
	if record.Phase == "windup" then
		e.ability = { cfg = cfg }
		BossFx.Call("Generic", "Windup", model, e.rig, info)
	elseif record.Phase == "cast" then
		if e.ability and record.Info and record.Info.From then
			e.ability.slide = { From = record.Info.From, Distance = record.Info.Distance, at = record.At }
		end
		BossFx.Call("Generic", "Cast", model, e.rig, info)
		BossFx.Call("Generic", "Impact", model, e.rig, info)
	end
end

-- A breakable-object record (A, Phase "object"): Effects/BossObjectFx. Never needs the boss entry.
function BossAbilityPlayer.Object(record)
	if type(record.Info) == "table" then
		require(script.Parent.Effects.BossObjectFx).On(record)
	end
end

-- Where the model stands on the route while the server says `dist`: after a dash the server has already moved the boss, the model
-- covers the ground in SLIDE seconds.
function BossAbilityPlayer.Root(e, serverNow: number, dist: number): number
	local slide = if e.ability then e.ability.slide else nil
	if slide then
		return dist - (slide.Distance - slide.From) * (1 - math.clamp((serverNow - slide.at) / SLIDE, 0, 1)) ^ 2
	end
	return dist
end

function BossAbilityPlayer.Remove(e)
	e.ability = nil
end

function BossAbilityPlayer.Clear()
	BossFx.Clear()
	require(script.Parent.Effects.BossObjectFx).Clear()
end

return BossAbilityPlayer
