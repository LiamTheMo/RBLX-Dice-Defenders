--!strict
-- Plays the non-ability BossClips clips of a boss from the events EnemyView already sees: Entrance (spawn), Phase2 / Phase3
-- (health thresholds), Stagger / ParryBreak (a breakable object breaks), ParryRecoil (a parry reflect), the Hold loops while
-- the matching object / barrier stands, and Death (kill; the slump freezes until the model is removed). The cast clips
-- themselves stay with BossAbilityPlayer -> BossClips.OnPhase. A hold is resumed every frame (Step) once whatever replaced it
-- has ended, so a cast clip never loses the pose for good. Client presentation only. Docs: docs/BOSS_CLIPS.md.

local BossClips = require(script.Parent.BossClips)
local BossClipLogic = require(script.Parent.BossClipLogic)
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local BossFxRegistry = require(script.Parent.Effects.Boss.BossFxRegistry)
local MatchClock = require(script.Parent.MatchClock)

local Director = {}

local ENTRANCE_WINDOW = 3 -- seconds after the server spawn in which a boss still plays its entrance (not for a late join)
local DEATH_HOLD = 0.5 -- seconds the final slump stays visible after the death clip

type State = { phase: number, hold: string?, holdUntil: number, dead: boolean }
local states: { [any]: State } = setmetatable({}, { __mode = "k" }) :: any

local function modelOf(e: any): Model?
	return if e and e.kind == "Boss" and e.rig then e.rig.model else nil
end

local function name(model: Model, suffix: string): string
	return `{model.Name}_{suffix}`
end

local function play(e: any, suffix: string, opts: BossClips.Opts?): boolean
	local model = modelOf(e)
	return model ~= nil and BossClips.Play(model, name(model, suffix), opts)
end

local function setHold(e: any, def: { Clip: string, Secs: number })
	local model, st = modelOf(e), states[e]
	if model and st and not st.dead and BossClips.Has(name(model, def.Clip)) then
		st.hold, st.holdUntil = def.Clip, os.clock() + def.Secs
	end
end

local function clearHold(e: any, only: string?)
	local model, st = modelOf(e), states[e]
	if model == nil or st == nil or st.hold == nil or (only and st.hold ~= only) then
		return
	end
	if BossClips.IsPlaying(model, name(model, st.hold)) then
		BossClips.Stop(model)
	end
	st.hold = nil
end

function Director.Spawned(e: any)
	if modelOf(e) == nil then
		return
	end
	local phase = BossClipLogic.PhaseOf(e.hp, e.maxHp, if e.standsSince then e.variant else nil)
	states[e] = { phase = phase, hold = nil, holdUntil = 0, dead = false }
	if MatchClock.Now() - (e.standsSince or e.spawnAt) < ENTRANCE_WINDOW then
		play(e, "Entrance")
	end
end

-- e.hp changed: crossing into phase 2 / 3 plays its clip once.
function Director.Hp(e: any)
	local st = states[e]
	if st == nil or st.dead or type(e.hp) ~= "number" or type(e.maxHp) ~= "number" then
		return
	end
	local phase = BossClipLogic.PhaseOf(e.hp, e.maxHp, if e.standsSince then e.variant else nil)
	if phase > st.phase then
		st.phase = phase
		local hook = `Phase{phase}`
		if e.hp > 0 and play(e, hook) then
			if e.standsSince and e.variant == "HexEmperor" then
				Feedback.Play("PhaseUp", "sfxVolume")
			else
				BossFxRegistry.Sound(e.variant, hook, e, modelOf(e))
			end
		end
	end
end

-- A boss ability record (EnemyView, before BossAbilityPlayer.On): the barrier has no object, so its hold starts with the cast.
function Director.Cast(e: any, record: any)
	if record.Ability == "HexBarrier" and record.Phase == "cast" then
		setHold(e, BossClipLogic.BARRIER)
	end
end

-- A breakable boss object record (Phase = "object", Info.Op spawn / hit / break / expire).
function Director.Object(record: any, enemies: any)
	local e, info = enemies[record.Id], record.Info
	if e == nil or states[e] == nil or type(info) ~= "table" then
		return
	end
	local hold = BossClipLogic.Holds[info.Kind]
	if info.Op == "spawn" and hold then
		setHold(e, hold)
	elseif info.Op == "break" then
		if hold then
			clearHold(e, hold.Clip)
		end
		if not states[e].dead then
			play(e, if info.Kind == "ParrySword" then "ParryBreak" else "Stagger")
		end
	elseif info.Op == "expire" and hold then
		clearHold(e, hold.Clip)
	end
end

-- A boss state record: a parry reflect recoils, the stance ending drops its hold, a spent barrier drops its hold.
function Director.State(record: any, enemies: any)
	local e, info = enemies[record.Id], record.Info
	if e == nil or states[e] == nil or type(info) ~= "table" then
		return
	end
	if info.Op == "open" then -- he reels: broken by taps (server Match.Tap), or the raid boss after his last slash (Rules/RaidFight)
		setHold(e, { Clip = "Stagger", Secs = (tonumber(info.Seconds) or 0) / MatchClock.Mult() })
	elseif record.Ability == "ParryStance" then
		if info.Op == "reflect" and not states[e].dead then
			play(e, "ParryRecoil")
		elseif info.Op == "ward_end" then
			clearHold(e, BossClipLogic.Holds.ParrySword.Clip)
		end
	elseif record.Ability == "GlacialArmor" and type(info.Shield) == "number" and info.Shield <= 0 then
		clearHold(e, BossClipLogic.BARRIER.Clip)
	end
end

-- Kill: the death clip plays once and its last frame holds (Freeze). Returns the seconds the model must stay (clip + a beat),
-- nil when the boss has no death clip (EnemyView removes it as before).
function Director.Killed(e: any): number?
	local st, model = states[e], modelOf(e)
	if st == nil or model == nil or st.dead then
		return nil
	end
	st.dead, st.hold = true, nil
	local clip = BossClips.Get(name(model, "Death"))
	if clip == nil then
		return nil
	end
	BossClips.Play(model, clip.Name, { BlendOut = 0, Freeze = true })
	return clip.Duration + DEATH_HOLD
end

-- Every frame: resume a hold the moment nothing else is playing; give up an expired one.
function Director.Step(e: any)
	local st, model = states[e], modelOf(e)
	if st == nil or model == nil or st.hold == nil then
		return
	end
	if os.clock() > st.holdUntil then
		clearHold(e)
	elseif not BossClips.IsPlaying(model) then
		BossClips.Play(model, name(model, st.hold))
	end
end

function Director.Removed(e: any)
	states[e] = nil
end

return Director
