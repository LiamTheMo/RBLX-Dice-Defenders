--!strict
-- Pure routing decisions of the generic schema-2 dice router (DiceWiring calls these; no Instances, no services).
--   isV2        profile.schema == 2 (old dice never enter the router)
--   hitScale    (boss, heavy) of a hit: Kind "Boss" -> boss, Kind "Brute" -> heavy, C08 server Hv -> heavy (W-105)
--   statusPlan  one server `*Until` stamp -> "start" (first sight) | "extend" (stamp moved later) | nil (nothing to do)
--   handles     does a schema-2 profile draw the old cue named `cue` (old cue modules then defer)

local DiceRouter = {}

-- Server record fields holding an end-of-status stamp (server clock seconds, src\server read-only).
DiceRouter.STAMPS = table.freeze({ "SlowUntil", "FrozenUntil", "PoisonUntil", "BurnUntil", "Rt" })
DiceRouter.TAIL_S = 0.35 -- the stop beat may run this long past the stamp (W-049)
local EXTEND_EPS = 0.05

function DiceRouter.isV2(profile: any): boolean
	return type(profile) == "table" and profile.schema == 2
end

function DiceRouter.hitScale(kind: string?, id: string, hv: any, crit: any?): (boolean, boolean)
	local boss = kind == "Boss"
	local heavy = not boss
		and (kind == "Brute" or (id == "C08" and hv ~= nil and hv ~= false) or (crit ~= nil and crit ~= false))
	return boss, heavy
end

function DiceRouter.statusPlan(oldEndsAt: number?, untilT: number?, now: number): string?
	if untilT == nil or untilT <= now then
		return nil
	end
	if oldEndsAt == nil then
		return "start"
	end
	return if untilT > oldEndsAt + EXTEND_EPS then "extend" else nil
end

local CUE_BEAT = { launch = "fire", proc = "ability" }

function DiceRouter.handles(profile: any, cue: string): boolean
	local beats = profile.beats
	return type(beats) == "table" and beats[CUE_BEAT[cue] or cue] ~= nil
end

return DiceRouter
