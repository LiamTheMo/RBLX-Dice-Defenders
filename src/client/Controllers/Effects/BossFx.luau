--!strict
-- Entry point of the boss ability effects. BossAbilityPlayer calls BossFx.Call(hook, model, rig, info) on each A event:
--   Windup     the boss starts the ability animation (the cast frame lands info.CastAt - serverNow seconds from now).
--   Cast       the cast frame.   Impact   the result lands.
-- The effects themselves live in Effects/Boss/<Boss>Fx, routed by BossFxRegistry. Purely visual: the server already decided the result.

local BossFxRegistry = require(script.Parent.Boss.BossFxRegistry)
local HitCounter = require(script.Parent.HitCounter)
local FxCore = require(script.Parent.FxCore)

local BossFx = {}

export type Info = {
	Id: number,
	Ability: string,
	Phase: string,
	CastAt: number,
	Target: any?,
	Info: { [string]: any }?,
	Config: { [string]: any },
	Seat: number,
	Arena: any,
	Position: Vector3,
}

function BossFx.Call(variant: string, hook: string, model: Model, rig: any, info: Info)
	-- A cancelled strike must still reach the audio mixer so it can stop the windup.
	BossFxRegistry.Sound(variant, hook, info, model)
	if not FxCore.switchedOff("FxNoBoss") then
		BossFxRegistry.Ability(hook, model, rig, info)
	end
end

function BossFx.Clear()
	HitCounter.Clear()
	BossFxRegistry.Clear()
end

return BossFx
