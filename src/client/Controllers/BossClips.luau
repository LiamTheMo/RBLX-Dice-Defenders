--!strict
-- Boss cast / pose clips baked from Blender actions named `<Boss>_<Ability>` (tools/enemies/w1/gen_clip_luau.py) into
-- BossClipData/<Boss>.luau, in the BossWalkData joint format. Play layers a clip over the walk pose through the same
-- override EnemyRig.Step already takes (EnemyView asks Pose per frame), blending in / out; a Hold clip also freezes the walk.
-- Time runs on Effects/Feel's pausable clock, so hit stop freezes a clip and slow-mo slows it. Clip events (Blender markers
-- `name[:Preset[:scale]]`) call opts.OnEvent and, when they carry a Feel preset, play it at the boss's feet. Client only;
-- the server never sees a clip. Auto-registers: a new BossClipData/<Boss>.luau needs no code. Docs: docs/BOSS_CLIPS.md.

local Layout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Layout"))

local BossClipLogic = require(script.Parent.BossClipLogic)
local Stage = require(script.Parent.BossStageClips)
local BossWalk = require(script.Parent.BossWalk)
local Feel = require(script.Parent.Effects.Feel)

export type Clip = BossClipLogic.Clip
export type Override = { poses: { [string]: CFrame }, weight: number }
export type Opts = {
	Speed: number?, -- playback multiplier (default 1)
	Offset: number?, -- start this many clip seconds in (events before it are skipped)
	BlendIn: number?, -- ms (default 120)
	BlendOut: number?, -- ms (default 250)
	At: (CFrame | (() -> CFrame))?, -- ground point for events' Feel presets (default: under the boss)
	Feel: boolean?, -- false: ignore the clip's own `feel` event presets (default true)
	Freeze: boolean?, -- true: the last frame holds after the clip's end until Stop / Clear / the model goes (a death slump)
	OnEvent: ((name: string, t: number, event: BossClipLogic.Event) -> ())?,
	OnEnd: ((interrupted: boolean) -> ())?,
}

local BossClips = {}

type Active = {
	clip: Clip,
	start: number, -- Feel.Now() at clip time 0 (shifted by Offset)
	speed: number,
	blendIn: number,
	blendOut: number,
	last: number, -- clip seconds already scanned for events
	stopAt: number?,
	opts: Opts,
}

local cache: { [string]: { [string]: Clip } | false } = {}
local active: { [Instance]: Active } = setmetatable({}, { __mode = "k" }) :: any

-- Data -----------------------------------------------------------------------------------------------------------

-- { [clipName] = Clip } of a boss (its BossClipData module), {} when there is none or it is broken. Invalid clips are
-- skipped with one warning each.
function BossClips.ClipsOf(boss: string): { [string]: Clip }
	local hit = cache[boss]
	if hit == nil then
		hit = false
		local ok, data = pcall(function()
			local folder = script.Parent:FindFirstChild("BossClipData")
			local newRig = boss == "KingAnt" or boss == "MageOrc" or boss == "CrimsonKnight"
			local module = if folder then folder:FindFirstChild(if newRig then boss .. "New" else boss) else nil
			return Stage.For(boss, if module and module:IsA("ModuleScript") then require(module) else nil)
		end)
		if not ok then
			warn(`BossClips: {boss} failed to load: {data}`)
		end
		if ok and type(data) == "table" and type(data.Clips) == "table" then
			local clips: { [string]: Clip } = {}
			for name, clip in data.Clips do
				local why = BossClipLogic.Validate(clip)
				if why == nil and clip.Name == name and BossClipLogic.BossOf(name) == boss then
					clip.Loop, clip.Hold, clip.Events = clip.Loop == true, clip.Hold ~= false, clip.Events or {}
					clips[name] = clip
				else
					warn(`BossClips: {boss}/{name} skipped: {why or "name does not match its key / boss"}`)
				end
			end
			hit = clips
		end
		cache[boss] = hit
	end
	return if hit then hit :: { [string]: Clip } else {}
end

function BossClips.Get(clipName: string): Clip?
	local boss = BossClipLogic.BossOf(clipName)
	return if boss then BossClips.ClipsOf(boss)[clipName] else nil
end

function BossClips.Has(clipName: string): boolean
	return BossClips.Get(clipName) ~= nil
end

-- Bone names any clip of `boss` drives (EnemyRig drives them even when the walk never moves them).
function BossClips.Joints(boss: string): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, clip in BossClips.ClipsOf(boss) do
		for bone in clip.Joints do
			set[bone] = true
		end
	end
	return set
end

-- Playback ---------------------------------------------------------------------------------------------------------

local function ground(model: Model): CFrame
	local p = model:GetPivot().Position
	return CFrame.new(p.X, Layout.Y + 0.15, p.Z)
end

local function fire(model: Model, a: Active, ev: BossClipLogic.Event)
	local o = a.opts
	if ev.feel and o.Feel ~= false and Feel.Preset[ev.feel] then
		local at = o.At
		Feel.Play(ev.feel, if type(at) == "function" then at() elseif at then at else ground(model), ev.scale)
	end
	if o.OnEvent then
		task.spawn(o.OnEvent, ev.name, ev.t, ev) -- a callback error never stalls the rig step
	end
end

local function finish(model: Model, a: Active, interrupted: boolean)
	if active[model] == a then
		active[model] = nil
	end
	if a.opts.OnEnd then
		task.spawn(a.opts.OnEnd, interrupted)
	end
end

-- Start clip `clipName` on a boss model (EnemyRig's rig.model). A running clip on the same model is replaced (its OnEnd gets
-- interrupted = true). Returns false when the clip does not exist.
function BossClips.Play(model: Model, clipName: string, opts: Opts?): boolean
	local clip = BossClips.Get(clipName)
	if clip == nil or model == nil then
		return false
	end
	local o: Opts = opts or {}
	local old = active[model]
	if old then
		finish(model, old, true)
	end
	local speed = math.clamp(o.Speed or 1, BossClipLogic.SPEED_MIN, BossClipLogic.SPEED_MAX)
	local offset = math.clamp(o.Offset or 0, 0, clip.Duration)
	active[model] = {
		clip = clip,
		start = Feel.Now() - offset / speed,
		speed = speed,
		blendIn = (o.BlendIn or BossClipLogic.BLEND_IN * 1000) / 1000,
		blendOut = (o.BlendOut or BossClipLogic.BLEND_OUT * 1000) / 1000,
		last = if offset > 0 then offset - 1e-6 else -1e-6, -- t = 0 events fire; a late start fires its own t = Offset event
		opts = o,
	}
	return true
end

-- Ask the clip on `model` to end now: it blends out over `blendOutMs` (default the clip's own). No-op when none runs.
function BossClips.Stop(model: Model, blendOutMs: number?)
	local a = active[model]
	if a == nil then
		return
	end
	if a.stopAt == nil then
		a.stopAt = math.min(
			(Feel.Now() - a.start) * a.speed,
			if a.clip.Loop or a.opts.Freeze then math.huge else a.clip.Duration
		)
	end
	if blendOutMs then
		a.blendOut = blendOutMs / 1000
	end
end

function BossClips.IsPlaying(model: Model, clipName: string?): boolean
	local a = active[model]
	return a ~= nil and (clipName == nil or a.clip.Name == clipName)
end

-- True while a Hold clip runs on `model` (EnemyView freezes the walk).
function BossClips.Holding(model: Model): boolean
	local a = active[model]
	return a ~= nil and a.clip.Hold
end

-- Per frame (EnemyView): the pose override of the clip on `model`, or nil. Delivers due events, ends the clip when done.
function BossClips.Pose(model: Model): Override?
	local a = active[model]
	if a == nil then
		return nil
	end
	local t = (Feel.Now() - a.start) * a.speed
	local clip = a.clip
	for _, ev in BossClipLogic.Due(clip, a.last, t) do
		fire(model, a, ev)
	end
	a.last = t
	local weight = BossClipLogic.Weight(
		t,
		if clip.Loop or a.opts.Freeze then math.huge else clip.Duration,
		a.blendIn,
		a.blendOut,
		a.stopAt
	)
	if weight == nil then
		finish(model, a, a.stopAt ~= nil)
		return nil
	end
	return { poses = BossWalk.PoseClip(clip, BossClipLogic.Frame(clip, t)), weight = weight }
end

-- Ability hook (BossAbilityPlayer.On): a clip named `<model name>_<ability id>` plays with the ability. At the windup record
-- it starts, sped up / slowed down (0.5x..2x) so its `impact` event meets `castAt` seconds later; a cast record with no clip
-- running starts it at its `impact` event (late join). Returns true when a clip handles this ability.
function BossClips.OnPhase(model: Model, abilityId: string, phase: string, castAt: number?, opts: Opts?): boolean
	local name = `{model.Name}_{abilityId}`
	local clip = BossClips.Get(name)
	if clip == nil then
		return false
	end
	if phase == "windup" then
		local o: Opts = if opts then table.clone(opts) else {}
		o.Speed = o.Speed or BossClipLogic.SpeedFor(clip, "impact", castAt)
		local impact = BossClipLogic.EventTime(clip, "impact")
		if impact and castAt and not o.Offset then
			-- If the speed cap cannot cover the remaining lead, skip only the
			-- elapsed anticipation, keeping the strike on the server beat.
			o.Offset = math.max(0, impact - castAt * (o.Speed or 1))
		end
		BossClips.Play(model, name, o)
	elseif phase == "cast" and not BossClips.IsPlaying(model, name) then
		local o: Opts = if opts then table.clone(opts) else {}
		o.Offset = o.Offset or BossClipLogic.EventTime(clip, "impact") or 0
		BossClips.Play(model, name, o)
	end
	return true
end

-- Drop every running clip without callbacks' interrupted flag mattering (match end); data caches stay.
function BossClips.Clear()
	for model, a in active do
		finish(model, a, true)
	end
end

return BossClips
