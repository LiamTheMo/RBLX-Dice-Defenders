-- Pure per-boss ability scheduler (data: Shared/BossKits + Shared/BossAbilityLib). No Roblox services, no clock of its own: the caller
-- passes the match clock and the boss's phase progress. Timeline of one cast (castAt is when the effect lands):
--   idle --(castAt - CastAt)-----------> windup (boss stands still)
--   windup --(castAt)------------------> cast event (effect), recover
--   recover --(windup start + ClipSeconds)--> resume (boss walks again), the next ability is picked, next cast = castAt + phase interval
-- CastAt / ClipSeconds belong to the ability being cast (they differ per ability); First / Interval / phases to the kit. The pick is a
-- pure function of (kit, progress, cast number), so a Duel's two lanes (same kit, progress = the clock there) cast the same abilities.
-- Tick returns the events due since the last call, in order; each is { Phase, At, CastAt, Ability, Cfg, Target }; state.casts counts casts.
-- At is the exact time of that phase (not `now`), so the caller can apply it on the right instant after a hitch.
local Kits = require(game:GetService("ReplicatedStorage").Shared.BossKits)

local BossAbilities = {}

export type Event = { Phase: string, At: number, CastAt: number, Ability: string, Cfg: any, Target: any?, Info: any? }

-- variant: the boss variant id; world picks the kit (Kits.Assign); seed makes casts deterministic per boss (Match passes it).
function BossAbilities.New(variant: string, spawnAt: number, seed: number?, world: number?)
	local kitName = Kits.KitOf(world or 1, variant) or Kits.KitOf(2, variant) or Kits.KitOf(3, variant) -- no world given: the first kit that has it
	local kit = if kitName then Kits.Kits[kitName] else nil
	if kit == nil then
		return nil
	end
	local phase, id, interval = Kits.Pick(kitName, 0, 0)
	return {
		variant = variant,
		kitName = kitName,
		kit = kit,
		cfg = Kits.Ability(kitName, id),
		phase = "idle",
		phaseIndex = phase,
		cycle = 1, -- casts picked in the current phase (the first is picked above)
		procced = phase, -- highest phase whose opener has been scheduled: a crossed threshold forces the next one (see Tick)
		interval = interval,
		castAt = spawnAt + kit.First,
		bornAt = spawnAt,
		casts = 0,
		seed = seed or 0,
	}
end

-- True from the windup start to the resume: the boss must not move.
function BossAbilities.Holding(state): boolean
	return state.phase ~= "idle"
end

-- Picks the next ability for `progress` (0 full HP .. 1): restarts the phase's list when the phase changed.
local function pick(state, progress: number)
	local phase = Kits.Pick(state.kitName, progress, 0)
	if phase ~= state.phaseIndex then
		state.phaseIndex, state.cycle = phase, 0
	end
	local _, id, interval = Kits.Pick(state.kitName, progress, state.cycle)
	state.cycle += 1
	state.interval = interval
	state.cfg = Kits.Ability(state.kitName, id)
end

function BossAbilities.Tick(state, now: number, progress: number?): { Event }
	local events = {}
	while true do
		local cfg = state.cfg
		local castAt = state.castAt
		local startAt = castAt - cfg.CastAt
		if state.phase == "idle" then
			-- Phase openers always proc: the moment the HP threshold of a phase is met and nothing is playing, that phase's first
			-- ability starts now (it pre-empts the waiting timed cast; missed phases fire one after another, in order).
			if Kits.Pick(state.kitName, progress or 0, 0) > state.procced then
				state.procced += 1
				local _, id, interval = Kits.Pick(state.kitName, state.kit.Phases[state.procced].From, 0)
				state.phaseIndex, state.cycle, state.interval = state.procced, 1, interval
				cfg = Kits.Ability(state.kitName, id)
				state.cfg = cfg
				castAt = now + cfg.CastAt
				state.castAt, startAt = castAt, now
			end
			if now >= startAt then
				state.phase = "windup"
				table.insert(events, { Phase = "windup", At = startAt, CastAt = castAt, Ability = cfg.Id, Cfg = cfg })
			else
				break
			end
		elseif state.phase == "windup" then
			if now < castAt then
				break
			end
			state.phase = "recover"
			state.casts += 1
			table.insert(events, { Phase = "cast", At = castAt, CastAt = castAt, Ability = cfg.Id, Cfg = cfg })
		else
			local endAt = startAt + cfg.ClipSeconds
			if now < endAt then
				break
			end
			state.phase = "idle"
			table.insert(events, { Phase = "resume", At = endAt, CastAt = castAt, Ability = cfg.Id, Cfg = cfg })
			pick(state, progress or 0)
			-- never start the next windup before this clip has ended
			state.castAt = math.max(castAt + state.interval, endAt + state.cfg.CastAt)
		end
	end
	return events
end

return BossAbilities
