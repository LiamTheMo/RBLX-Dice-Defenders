--!strict
-- Unified dice effects registry (stage P framework; proposal_luau section 1). Profiles are migrated one die at
-- a time; until a die has Profiles/<ID> the OLD systems (RarityStyles / NewDiceStyles) keep drawing it.
--   Dice.Lookup(id) -> "new", profile | "old", RarityStyles style | nil
--   Dice.Play(id, phaseName, ctx) -> handled, cancel?   (handled=false: the caller uses the old path)
-- Profile shape: { id, name, pre/launch/impact/proc/status/merge = Phase?, travel = projectile description? }, Phase as in
-- Loop.luau, travel as in Layers.validateTravel. Dice.Play(id, "travel", ctx) flies it; without `travel` it returns
-- false and the caller keeps the old Projectiles flight. Validated at load, so a bad profile fails the first client run and the headless spec, not mid-match.
-- Extra phases: EXTRA_PHASES below or profile.phases. Emitter cap: <= Layers.MAX_EMITTERS (6) emitter entries and
-- <= Layers.MAX_SIMPLE (6) other entries per phase, enforced by Loop.validate and Loop.run alike.
-- Add a die: create Profiles/<ID>.luau (regex ^[CRELMS]%d%d$) and one line in PROFILES below.

local Layers = require(script.Layers)
local Loop = require(script.Loop)
local DiceVfxLogic = require(script.DiceVfxLogic)
local Quality = require(script.Quality)
local LayerFxLogic = require(script.LayerFxLogic)

export type Profile = {
	id: string,
	name: string,
	pre: Loop.Phase?,
	launch: Loop.Phase?,
	impact: Loop.Phase?,
	proc: Loop.Phase?,
	status: Loop.Phase?,
	merge: Loop.Phase?,
	travel: any?,
	phases: { string }?, -- extra phase names this profile declares (besides EXTRA_PHASES)
	holdS: number?, -- hold window (seconds, <= EmitterLayers.HOLD_MAX_S) for this profile's hold layers; default HOLD_S
}

local Dice = {}

local PROFILES: { [string]: Profile } = {
	C01 = require(script.Profiles.C01),
	C02 = require(script.Profiles.C02),
	C03 = require(script.Profiles.C03),
	C04 = require(script.Profiles.C04),
	C05 = require(script.Profiles.C05),
	C06 = require(script.Profiles.C06),
	C07 = require(script.Profiles.C07),
	C08 = require(script.Profiles.C08),
	C09 = require(script.Profiles.C09),
	C10 = require(script.Profiles.C10),
	C11 = require(script.Profiles.C11),
	C12 = require(script.Profiles.C12),
	C13 = require(script.Profiles.C13),
	C14 = require(script.Profiles.C14),
	C15 = require(script.Profiles.C15),
	C16 = require(script.Profiles.C16),
	C17 = require(script.Profiles.C17),
	C18 = require(script.Profiles.C18),
	C19 = require(script.Profiles.C19),
	C20 = require(script.Profiles.C20),
	R01 = require(script.Profiles.R01),
	R02 = require(script.Profiles.R02),
	R03 = require(script.Profiles.R03),
	R04 = require(script.Profiles.R04),
	R05 = require(script.Profiles.R05),
	R06 = require(script.Profiles.R06),
	R07 = require(script.Profiles.R07),
	R08 = require(script.Profiles.R08),
	R09 = require(script.Profiles.R09),
	R10 = require(script.Profiles.R10),
	R11 = require(script.Profiles.R11),
	R12 = require(script.Profiles.R12),
	R13 = require(script.Profiles.R13),
	R14 = require(script.Profiles.R14),
	R15 = require(script.Profiles.R15),
	R16 = require(script.Profiles.R16),
	E01 = require(script.Profiles.E01),
	E02 = require(script.Profiles.E02),
	E03 = require(script.Profiles.E03),
	E04 = require(script.Profiles.E04),
	E05 = require(script.Profiles.E05),
	E06 = require(script.Profiles.E06),
	E07 = require(script.Profiles.E07),
	E08 = require(script.Profiles.E08),
	E09 = require(script.Profiles.E09),
	E10 = require(script.Profiles.E10),
	E11 = require(script.Profiles.E11),
	E12 = require(script.Profiles.E12),
	L01 = require(script.Profiles.L01),
	L02 = require(script.Profiles.L02),
	L03 = require(script.Profiles.L03),
	L04 = require(script.Profiles.L04),
	L05 = require(script.Profiles.L05),
	L06 = require(script.Profiles.L06),
	L07 = require(script.Profiles.L07),
	L08 = require(script.Profiles.L08),
	M01 = require(script.Profiles.M01),
	M02 = require(script.Profiles.M02),
	M03 = require(script.Profiles.M03),
	M04 = require(script.Profiles.M04),
	S01 = require(script.Profiles.S01),
	S02 = require(script.Profiles.S02),
	S03 = require(script.Profiles.S03),
	S04 = require(script.Profiles.S04),
}

-- pre = before the shot (marker the caller cancels; hold layers persist until then), proc = boosted hit,
-- status = enemy-anchored mark, merge = dice merge flourish
local PHASES = { "pre", "launch", "impact", "proc", "status", "merge" }

-- Registry-level allowlist of the extra phases profiles play by name (Dice.Play(id, name, ctx)); a profile may also
-- declare more in `profile.phases = {"name", ...}`. Every one present is validated with Loop.validate.
local EXTRA_PHASES = {
	"windup",
	"crit",
	"form",
	"formThin",
	"pulse",
	"fade",
	"free",
	"accent",
	"charge",
	"fan",
	"lock",
	"telegraph",
	"drain",
	"tag",
	"rewind",
	"aura",
	"relink",
	"ripple",
	"unlink",
	"bounce",
	"burnEnd",
	"pierce",
	"warn",
	"impactLite",
	"statusBoss",
} -- stylua: ignore

-- Schema check for one profile: error string or nil.
function Dice.validate(id: string, profile: Profile): string?
	if (profile :: any).schema == 2 then
		return DiceVfxLogic.validate(id, profile) -- schema 2: ProfileSchema + budgets on Full / Low / Reduced
	end
	if profile.id ~= id or not id:match("^[CRELMS]%d%d$") then
		return "id must match the registry key and ^[CRELMS]%d%d$"
	end
	if type(profile.name) ~= "string" then
		return "name missing"
	end
	local any = false
	local names = table.clone(PHASES)
	table.move(EXTRA_PHASES, 1, #EXTRA_PHASES, #names + 1, names)
	local declared = (profile :: any).phases
	if declared ~= nil then
		if type(declared) ~= "table" then
			return "phases must be a list of names"
		end
		for _, name in declared do
			if type(name) ~= "string" or name == "travel" or not name:match("^%a%w*$") then
				return "bad declared phase name " .. tostring(name)
			end
			if (profile :: any)[name] == nil then
				return "declared phase missing: " .. name
			end
			table.insert(names, name)
		end
	end
	local holdS = (profile :: any).holdS
	if holdS ~= nil and not (type(holdS) == "number" and holdS > 0 and holdS <= Layers.HOLD_MAX_S) then
		return "holdS must be within (0, " .. Layers.HOLD_MAX_S .. "] seconds"
	end
	for _, phase in names do
		local p = (profile :: any)[phase]
		if type(p) == "table" then -- an allowlisted name holding a number/function is a profile field, not a phase
			any = true
			local err = Loop.validate(p)
			if err then
				return phase .. ": " .. err
			end
		end
	end
	local travel = (profile :: any).travel
	if travel ~= nil then
		any = true
		local err = Layers.validateTravel(travel)
		if err then
			return "travel: " .. err
		end
	end
	return if any then nil else "no phase or travel"
end

for id, profile in PROFILES do
	local err = Dice.validate(id, profile)
	if err then
		error(("Effects.Dice %s: %s"):format(id, err), 2)
	end
end

Dice.profiles = PROFILES
Dice.Layers = Layers
Dice.Loop = Loop

-- Old style tables, required lazily (avoids a cycle once the old modules call into this one; the headless runner
-- cannot load ProjectileStyles, so the spec swaps these). Commons live in ProjectileStyles.
Dice.legacySources = {
	function(): { [string]: any }
		return (require(script.Parent.RarityStyles) :: any).Styles
	end,
	function(): { [string]: any }
		return require(script.Parent.ProjectileStyles) :: any
	end,
} :: { () -> { [string]: any } }

function Dice.Get(id: string): Profile?
	return PROFILES[id]
end

function Dice.Lookup(id: string): (string?, any)
	local p = PROFILES[id]
	if p then
		return "new", p
	end
	for _, source in Dice.legacySources do
		local old = source()[id]
		if old then
			return "old", old
		end
	end
	return nil, nil
end

local sceneBudget = DiceVfxLogic.newBudget()
local flashLimiter = Quality.newFlashLimiter() -- reduced motion: <= 3 flashes per second across every die

-- ClipData\<ID>.luau (generated by tools\gen_dice_vfx_clips.py) holds { ["<ID>_<beat>"] = dense clip }.
local function clipOf(key: string?): any?
	local id = if key then key:match("^([CRELMS]%d%d)_") else nil
	if not id then
		return nil
	end
	local folder = script:FindFirstChild("ClipData")
	local mod = if folder then folder:FindFirstChild(id) else nil
	return if mod then (require(mod :: ModuleScript) :: any)[key :: string] else nil
end

-- Clip-driven mesh layers of a beat through FxAnimPlayer (pooled MeshParts relative to one anchor). `flightS` (flight beat)
-- retimes the clip so its `impact` event lands on the server hit time and follows the projectile from ctx.from to ctx.to.
local function playClip(beat: DiceVfxLogic.Beat, q: Quality.Tier, reduced: boolean, ctx: any, flightS: number?): any?
	local clip = clipOf(beat.clip)
	local tracks = if clip then DiceVfxLogic.clipTracks(beat, q, reduced) else {}
	if clip == nil or next(tracks) == nil then
		return nil
	end
	local specs, anchor = {}, "die"
	for name, t in tracks do
		specs[name] = {
			mesh = t.mesh,
			size = Vector3.new(t.size[1], t.size[2], t.size[3]),
			color = t.color,
			neon = t.neon,
			trail = t.trail, -- clipTracks already drops trails under reduced motion and thins halos on Low
			halo = t.halo,
		}
		anchor = t.anchor
	end
	local speed = if flightS then LayerFxLogic.clipSpeed(clip, flightS) else 1
	local handle: any = nil
	local function anchorFn(): CFrame
		if flightS and ctx.from and ctx.to then
			local p = math.clamp((if handle then handle.Time() else 0) / (speed * flightS), 0, 1)
			return CFrame.new(ctx.from:Lerp(ctx.to, p))
		end
		local part = if anchor == "enemy" then ctx.enemy elseif anchor == "projectile" then ctx.part else nil
		if part and part.Parent then
			return CFrame.new(part.Position)
		end
		return (if anchor == "ground" then ctx.groundCf else nil) or ctx.cf or CFrame.new()
	end
	handle = (require(script.FxAnimPlayer) :: any).Play(clip, anchorFn, specs, {
		speed = speed,
		dieScale = (ctx.dieSize or Layers.EDGE) / Layers.EDGE,
		parent = ctx.parent,
		paused = reduced and beat.loop == true, -- reduced motion: an ambient loop (orbiting orbs) holds its first pose
	})
	if handle and (ctx.ageMs or 0) > 0 then
		handle.Seek(ctx.ageMs / 1000 * speed) -- a late start catches up (server-stamped hit time)
	end
	return handle
end

-- Schema-2 profile: phaseName (launch / impact / proc / status / merge / idle / summon, or the beat names) picks a beat,
-- ctx.boss / ctx.heavy / ctx.abilityIndex / ctx.statusStage its variant. travel / flight plays the `flight` beat (core,
-- trail, shed emitters through Layers.buildTravel on ctx.flight, plus clip layers); a flipped die without a flight beat
-- returns false so the old projectile flight keeps running. Otherwise handled = true (a flipped die never falls back to old art).
local MESH_WAIT_S = 1 / 30 -- one frame budget a play waits for its mesh templates

local function playV2(profile: any, phaseName: string, ctx: any): (boolean, (() -> ())?)
	local flying = phaseName == "travel" or phaseName == "flight"
	local _, beat = DiceVfxLogic.resolveBeat(profile, phaseName, ctx)
	if beat == nil then
		return false, nil
	end
	local isReady = (Layers.Host() :: any).Ready
	if isReady and not ctx.meshWaited and #DiceVfxLogic.missingMeshes(beat, isReady) > 0 then
		-- Mesh template still loading: wait up to one frame budget, then play (without the meshes if still missing).
		local cancelled = false
		local inner: (() -> ())? = nil
		task.spawn(function()
			DiceVfxLogic.awaitMeshes(beat, isReady, os.clock, task.wait, MESH_WAIT_S)
			if not cancelled then
				local c = table.clone(ctx)
				c.meshWaited = true
				_, inner = playV2(profile, phaseName, c)
			end
		end)
		return true, function()
			cancelled = true
			if inner then
				inner()
			end
		end
	end
	local q, reduced = Quality.current(ctx.reducedMotion)
	if reduced then
		beat = table.clone(beat)
		beat.layers = Quality.limitFlashes(beat.layers, flashLimiter, os.clock())
	end
	local host = Layers.Host()
	local cancelLoop: (() -> ())?
	local clip: any
	if flying then
		local travel = DiceVfxLogic.toTravel(beat, q, reduced)
		cancelLoop = if travel then Loop.runTravel(travel, ctx, host) else nil
		clip = playClip(beat, q, reduced, ctx, ctx.flight)
	else
		local phase = DiceVfxLogic.toPhase(beat, q, reduced)
		local est = DiceVfxLogic.estimate(beat, q, reduced)
		local live = est.live
		if live > 0 then
			local now = os.clock()
			local key = tostring(ctx.dieKey or profile.id)
			if not sceneBudget.claim(key, profile.id:sub(1, 1), q, live, now, now + beat.dur_ms / 1000) then
				phase = DiceVfxLogic.dropEmitters(phase) -- scene cap: the beat plays without its particles
			end
		end
		if est.lights > 0 then -- W-121: <= 8 lights across all dice effects, extra lights skip
			local now = os.clock()
			local keep = sceneBudget.claimLights(est.lights, now, now + beat.dur_ms / 1000)
			if keep < est.lights then
				phase = DiceVfxLogic.dropLights(phase, keep)
			end
		end
		cancelLoop = if #phase.timeline > 0 then Loop.run(phase :: any, ctx, host) else nil
		clip = playClip(beat, q, reduced, ctx, nil)
	end
	if cancelLoop == nil and clip == nil then
		return true, nil
	end
	return true, function()
		if cancelLoop then
			cancelLoop()
		end
		if clip then
			clip.Stop()
		end
	end
end

-- Rapid-fire dice would replay the same launch / impact / proc / ability burst every shot: one die plays each at most once per
-- REPEAT_GAP_S (the hit sound and the damage numbers are not affected). The throttled play counts as handled.
local REPEAT_GAP_S = 0.7
local THROTTLED =
	{ launch = true, impact = true, proc = true, ability = true, crit = true, bounce = true, pierce = true }
local lastPlayed: { [string]: { [string]: number } } = {}

-- Keys are board slots, never shot IDs or timestamps. A replacement starts with fresh timers.
function Dice.Forget(key: string?)
	if key then
		lastPlayed[key] = nil
		sceneBudget.forget(key)
	else
		table.clear(lastPlayed)
		sceneBudget.reset()
	end
end

function Dice.Play(id: string, phaseName: string, ctx: any): (boolean, (() -> ())?)
	ctx = table.clone(ctx)
	if
		not ctx.dieKey
		and type(ctx.cell) == "number"
		and ctx.cell >= 1
		and ctx.cell <= 15
		and ctx.cell % 1 == 0
		and (ctx.seat == 1 or ctx.seat == 2)
	then
		ctx.dieKey = `{ctx.seat}:{ctx.cell}`
	end
	ctx.emitterClass = if phaseName == "idle" then "Ambient" elseif ctx.remote then "Remote" else "Action"
	if THROTTLED[phaseName] then
		local slot = tostring(ctx.dieKey or id)
		local times = lastPlayed[slot] or {}
		lastPlayed[slot] = times
		local key = `{id}:{phaseName}:{ctx.abilityIndex or 0}`
		local now = os.clock()
		if now - (times[key] or -math.huge) < REPEAT_GAP_S then
			return true, nil
		end
		times[key] = now
	end
	local profile = PROFILES[id]
	if profile and (profile :: any).schema == 2 then
		return playV2(profile, phaseName, ctx)
	end
	local phase = if profile then (profile :: any)[phaseName] else nil
	if phase == nil then
		return false, nil
	end
	if phaseName == "travel" then
		return true, Loop.runTravel(phase, ctx, Layers.Host())
	end
	if ctx.holdS == nil and (profile :: any).holdS ~= nil then
		ctx = table.clone(ctx)
		ctx.holdS = (profile :: any).holdS -- the profile's hold window (XS02/XM02 countdowns)
	end
	return true, Loop.run(phase, ctx, Layers.Host())
end

return Dice
