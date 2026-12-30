--!strict
-- Pure rules of the boss cast-clip system (BossClips): clip validation, blend weight, frame lookup, event windows, speed fit.
-- No Instances or services, so it runs headless (tests/luau/bossclips.spec.luau). Format and workflow: docs/BOSS_CLIPS.md.

local BossClipLogic = {}

export type Event = { t: number, name: string, feel: string?, scale: number? }
export type Clip = {
	Name: string,
	Fps: number,
	Frames: number,
	KeyTimes: { number }?, -- optional authored time per pose, including first and last
	Duration: number, -- seconds, (Frames - 1) / Fps
	Loop: boolean,
	Hold: boolean, -- the boss stops walking (walk frozen at rest) while the clip plays
	Events: { Event },
	Joints: { [string]: { number } }, -- bone -> px py pz qx qy qz qw per frame (BossWalkData format: Bone.Transform)
}

BossClipLogic.BLEND_IN = 0.12 -- seconds, walk pose -> clip
BossClipLogic.BLEND_OUT = 0.25 -- seconds, clip -> walk pose
BossClipLogic.SPEED_MIN = 0.5
BossClipLogic.SPEED_MAX = 2

-- The boss key (data file / model name) of a clip named `<Boss>_<Ability>`, or nil.
function BossClipLogic.BossOf(clipName: string): string?
	return string.match(clipName, "^([%a%d]+)_.+$")
end

-- nil when the clip is playable, else why not.
function BossClipLogic.Validate(clip: any): string?
	if type(clip) ~= "table" then
		return "not a table"
	end
	if type(clip.Name) ~= "string" or BossClipLogic.BossOf(clip.Name) == nil then
		return "Name must be <Boss>_<Ability>"
	end
	if type(clip.Fps) ~= "number" or clip.Fps <= 0 then
		return "bad Fps"
	end
	if type(clip.Frames) ~= "number" or clip.Frames < 2 or clip.Frames % 1 ~= 0 then
		return "Frames must be an integer >= 2"
	end
	if type(clip.Duration) ~= "number" or math.abs(clip.Duration - (clip.Frames - 1) / clip.Fps) > 0.02 then
		return "Duration must be (Frames - 1) / Fps"
	end
	if type(clip.Joints) ~= "table" or next(clip.Joints) == nil then
		return "no Joints"
	end
	if clip.KeyTimes then
		local keys = clip.KeyTimes
		if #keys ~= clip.Frames or keys[1] ~= 0 or keys[#keys] ~= clip.Duration then
			return "key times must span the clip"
		end
		for i = 2, #keys do
			if keys[i] <= keys[i - 1] then
				return "key times must increase"
			end
		end
	end
	for bone, list in clip.Joints do
		if type(list) ~= "table" or #list ~= clip.Frames * 7 then
			return "bone " .. tostring(bone) .. " needs Frames * 7 numbers"
		end
	end
	local last = -1
	for _, ev in clip.Events or {} do
		if
			type(ev.name) ~= "string"
			or type(ev.t) ~= "number"
			or ev.t < last
			or ev.t < 0
			or ev.t > clip.Duration + 1e-3
		then
			return "events must be { t, name } sorted within the clip"
		end
		last = ev.t
	end
	return nil
end

-- Blend weight `t` seconds into a clip (0 = walk pose, 1 = clip), nil when over. The clip ends at `duration` (math.huge for a
-- loop) or at `stopAt` (a Stop request), then blends out over `blendOut`.
function BossClipLogic.Weight(t: number, duration: number, blendIn: number, blendOut: number, stopAt: number?): number?
	local ends = math.min(duration, stopAt or math.huge)
	if t < 0 or t > ends + blendOut then
		return nil
	end
	local w = if blendIn > 0 then math.min(1, t / blendIn) else 1
	if t > ends then
		w = math.min(w, 1 - (t - ends) / math.max(blendOut, 1e-6))
	end
	return w
end

-- The clip data of a boss that shares another one's skeleton: every clip of `data` under the name of `boss`, abilities renamed by `moves`.
function BossClipLogic.Kin(data: any, boss: string, moves: { [string]: string }): any
	local clips = {}
	for name, clip in data.Clips do
		local suffix = string.sub(name, #data.Boss + 2)
		local own = table.clone(clip)
		own.Name = `{boss}_{moves[suffix] or suffix}`
		clips[own.Name] = own
	end
	return { Boss = boss, Clips = clips }
end

-- Float frame index for clip time `t` (a loop wraps, a one-shot clamps to the last frame).
function BossClipLogic.Frame(clip: Clip, t: number): number
	local keys = clip.KeyTimes
	if keys then
		local at = if clip.Loop then t % clip.Duration else math.clamp(t, 0, clip.Duration)
		for i = 2, #keys do
			if at <= keys[i] then
				local u = (at - keys[i - 1]) / (keys[i] - keys[i - 1])
				return (i - 2) + u * u * (3 - 2 * u)
			end
		end
	end
	local f = t * clip.Fps
	if clip.Loop then
		return f % (clip.Frames - 1)
	end
	return math.clamp(f, 0, clip.Frames - 1)
end

-- Events with from < t <= to (clip seconds), in order; a loop fires each cycle's events. `from` just below 0 includes t = 0.
function BossClipLogic.Due(clip: Clip, from: number, to: number): { Event }
	local out: { Event } = {}
	if to <= from or #clip.Events == 0 then
		return out
	end
	local d = clip.Duration
	local c0 = if clip.Loop then math.floor(math.max(from, 0) / d) else 0
	local c1 = if clip.Loop then math.floor(to / d) else 0
	for cycle = c0, c1 do
		for _, ev in clip.Events do
			local at = ev.t + cycle * d
			if at > from and at <= to then
				table.insert(out, ev)
			end
		end
	end
	return out
end

-- Playback speed that lands the clip's first event `eventName` after `target` seconds (so a clip's impact meets the server
-- cast time), clamped to 0.5x..2x; 1 when the clip has no such event or no target.
function BossClipLogic.SpeedFor(clip: Clip, eventName: string, target: number?): number
	if target == nil or target <= 0 then
		return 1
	end
	for _, ev in clip.Events do
		if ev.name == eventName and ev.t > 0 then
			return math.clamp(ev.t / target, BossClipLogic.SPEED_MIN, BossClipLogic.SPEED_MAX)
		end
	end
	return 1
end

function BossClipLogic.EventTime(clip: Clip, eventName: string): number?
	for _, ev in clip.Events do
		if ev.name == eventName then
			return ev.t
		end
	end
	return nil
end

-- Boss phase 1..3 from health (the kit thresholds in Shared/BossKits: 0 / 0.34 / 0.67 of the health lost).
-- Raid bosses whose fight (Config/Raids) turns at other shares of their health than the kits' 0.34 and 0.67.
local TURNS = {
	HighRoller = { 0.5 },
	GrandMagistrate = { 0.5 },
	CedarKeeper = { 0.5 },
	ScorpionGuard = { 0.5 },
	BlackFerryman = { 0.5 },
}
local KIT_TURNS = { 0.34, 0.67 }

function BossClipLogic.PhaseOf(hp: number, maxHp: number, variant: string?): number
	local lost = if maxHp > 0 then 1 - hp / maxHp else 0
	local phase = 1
	for _, from in variant and TURNS[variant] or KIT_TURNS do
		if lost >= from - 1e-9 then
			phase += 1
		end
	end
	return phase
end

-- Breakable object kind -> the hold clip suffix played while it stands and the seconds after which the hold gives up (the
-- object's own lifetime + slack; a lost expire record can never pin the boss in a pose).
BossClipLogic.Holds = table.freeze({
	Chrysalis = table.freeze({ Clip = "ChrysalisHold", Secs = 12 }),
	RitualTotem = table.freeze({ Clip = "ChantHold", Secs = 10 }),
	ParrySword = table.freeze({ Clip = "ParryHold", Secs = 8 }),
})
BossClipLogic.BARRIER = table.freeze({ Clip = "BarrierHold", Secs = 25 }) -- HexBarrier: ends with the dome (shield 0)

return BossClipLogic
