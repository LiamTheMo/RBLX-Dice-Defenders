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
local IdleRegistry = require(script.IdleRegistry)
local LayerFxLogic = require(script.LayerFxLogic)
local W1PipTier = require(script.W1PipTier)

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

local function loadProfile(id: string, module: ModuleScript): any
	local ok, result = pcall(require, module)
	if not ok then
		warn(("Effects.Dice %s failed to load: %s"):format(id, tostring(result)))
		return nil
	end
	return result
end

local PROFILES: { [string]: Profile } = {
	C01 = loadProfile("C01", script.Profiles.C01),
	C02 = loadProfile("C02", script.Profiles.C02),
	C03 = loadProfile("C03", script.Profiles.C03),
	C04 = loadProfile("C04", script.Profiles.C04),
	C05 = loadProfile("C05", script.Profiles.C05),
	C06 = loadProfile("C06", script.Profiles.C06),
	C07 = loadProfile("C07", script.Profiles.C07),
	C08 = loadProfile("C08", script.Profiles.C08),
	C09 = loadProfile("C09", script.Profiles.C09),
	C10 = loadProfile("C10", script.Profiles.C10),
	C11 = loadProfile("C11", script.Profiles.C11),
	C12 = loadProfile("C12", script.Profiles.C12),
	C13 = loadProfile("C13", script.Profiles.C13),
	C14 = loadProfile("C14", script.Profiles.C14),
	C15 = loadProfile("C15", script.Profiles.C15),
	C16 = loadProfile("C16", script.Profiles.C16),
	C17 = loadProfile("C17", script.Profiles.C17),
	C18 = loadProfile("C18", script.Profiles.C18),
	C19 = loadProfile("C19", script.Profiles.C19),
	C20 = loadProfile("C20", script.Profiles.C20),
	C21 = loadProfile("C21", script.Profiles.C21),
	C22 = loadProfile("C22", script.Profiles.C22),
	R01 = loadProfile("R01", script.Profiles.R01),
	R02 = loadProfile("R02", script.Profiles.R02),
	R03 = loadProfile("R03", script.Profiles.R03),
	R04 = loadProfile("R04", script.Profiles.R04),
	R05 = loadProfile("R05", script.Profiles.R05),
	R06 = loadProfile("R06", script.Profiles.R06),
	R07 = loadProfile("R07", script.Profiles.R07),
	R08 = loadProfile("R08", script.Profiles.R08),
	R09 = loadProfile("R09", script.Profiles.R09),
	R10 = loadProfile("R10", script.Profiles.R10),
	R11 = loadProfile("R11", script.Profiles.R11),
	R12 = loadProfile("R12", script.Profiles.R12),
	R13 = loadProfile("R13", script.Profiles.R13),
	R14 = loadProfile("R14", script.Profiles.R14),
	R15 = loadProfile("R15", script.Profiles.R15),
	R16 = loadProfile("R16", script.Profiles.R16),
	R17 = loadProfile("R17", script.Profiles.R17),
	R18 = loadProfile("R18", script.Profiles.R18),
	E01 = loadProfile("E01", script.Profiles.E01),
	E02 = loadProfile("E02", script.Profiles.E02),
	E03 = loadProfile("E03", script.Profiles.E03),
	E04 = loadProfile("E04", script.Profiles.E04),
	E05 = loadProfile("E05", script.Profiles.E05),
	E06 = loadProfile("E06", script.Profiles.E06),
	E07 = loadProfile("E07", script.Profiles.E07),
	E08 = loadProfile("E08", script.Profiles.E08),
	E09 = loadProfile("E09", script.Profiles.E09),
	E10 = loadProfile("E10", script.Profiles.E10),
	E11 = loadProfile("E11", script.Profiles.E11),
	E12 = loadProfile("E12", script.Profiles.E12),
	E13 = loadProfile("E13", script.Profiles.E13),
	E14 = loadProfile("E14", script.Profiles.E14),
	L01 = loadProfile("L01", script.Profiles.L01),
	L02 = loadProfile("L02", script.Profiles.L02),
	L03 = loadProfile("L03", script.Profiles.L03),
	L04 = loadProfile("L04", script.Profiles.L04),
	L05 = loadProfile("L05", script.Profiles.L05),
	L06 = loadProfile("L06", script.Profiles.L06),
	L07 = loadProfile("L07", script.Profiles.L07),
	L08 = loadProfile("L08", script.Profiles.L08),
	L09 = loadProfile("L09", script.Profiles.L09),
	L10 = loadProfile("L10", script.Profiles.L10),
	L11 = loadProfile("L11", script.Profiles.L11),
	L12 = loadProfile("L12", script.Profiles.L12),
	L13 = loadProfile("L13", script.Profiles.L13),
	L14 = loadProfile("L14", script.Profiles.L14),
	L15 = loadProfile("L15", script.Profiles.L15),
	M01 = loadProfile("M01", script.Profiles.M01),
	M02 = loadProfile("M02", script.Profiles.M02),
	M03 = loadProfile("M03", script.Profiles.M03),
	M04 = loadProfile("M04", script.Profiles.M04),
	M05 = loadProfile("M05", script.Profiles.M05),
	M06 = loadProfile("M06", script.Profiles.M06),
	M07 = loadProfile("M07", script.Profiles.M07),
	M08 = loadProfile("M08", script.Profiles.M08),
	M09 = loadProfile("M09", script.Profiles.M09),
	M10 = loadProfile("M10", script.Profiles.M10),
	M11 = loadProfile("M11", script.Profiles.M11),
	S01 = loadProfile("S01", script.Profiles.S01),
	S02 = loadProfile("S02", script.Profiles.S02),
	S03 = loadProfile("S03", script.Profiles.S03),
	S04 = loadProfile("S04", script.Profiles.S04),
	S05 = loadProfile("S05", script.Profiles.S05),
	S06 = loadProfile("S06", script.Profiles.S06),
	S07 = loadProfile("S07", script.Profiles.S07),
	S08 = loadProfile("S08", script.Profiles.S08),
	S09 = loadProfile("S09", script.Profiles.S09),
	S10 = loadProfile("S10", script.Profiles.S10),
	S11 = loadProfile("S11", script.Profiles.S11),
	S12 = loadProfile("S12", script.Profiles.S12),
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
	local ok, err = pcall(Dice.validate, id, profile)
	if not ok or err then
		warn(("Effects.Dice %s: %s"):format(id, tostring(err)))
		PROFILES[id] = nil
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
-- Idle ambience of the whole board (15 dice): <= 200 live particles, Low (phone) <= 100 (ruling O-031). An idle beat over the budget plays
-- without its emitters (the glow / mesh layers stay); its claim is released when the hold is cancelled (die sold / merged /
-- refresh) or at Forget(nil).
Dice.IDLE_CAP, Dice.IDLE_CAP_LOW = 200, 100
local idleLive = 0
local flashLimiter = Quality.newFlashLimiter() -- reduced motion: <= 3 flashes per second across every die

-- ClipData\<ID>.luau (generated by tools\gen_dice_vfx_clips.py) holds { ["<ID>_<beat>"] = dense clip }.
local function clipOf(key: string?): any?
	if key and key:sub(4, 9) == "_prop_" then
		return require(script.PropBuild).get(key)
	end
	local id = if key then key:match("^([CRELMS]%d%d)_") else nil
	if not id then
		return nil
	end
	local folder = script:FindFirstChild("ClipData")
	local mod = if folder then folder:FindFirstChild(id) else nil
	return if mod then (require(mod :: ModuleScript) :: any)[key :: string] else nil
end

local function placeOf(at: any): Vector3
	return if typeof(at) == "Instance" then at.Position else at
end

-- Clip-driven mesh layers of a beat through FxAnimPlayer (pooled MeshParts relative to one anchor). `flightS` (flight beat)
-- retimes the clip so its `impact` event lands on the server hit time and follows the projectile from ctx.from to ctx.to.
local function playClip(beat: DiceVfxLogic.Beat, q: Quality.Tier, reduced: boolean, ctx: any, flightS: number?): any?
	if flightS then -- basic shots leave the last slots to abilities on a busy board
		local player = require(script.FxAnimPlayer) :: any
		if player.Active() >= player.MAX_CLIPS - 6 then
			return nil
		end
	end
	local clip = if ctx.anchor and not ctx.follow then nil else clipOf(beat.clip) -- clip meshes are placed once at ctx.cf unless ctx.follow moves them
	local tracks = if clip then DiceVfxLogic.clipTracks(beat, q, reduced) else {}
	if clip == nil or next(tracks) == nil then
		return nil
	end
	if clip.Aim and not flightS and ctx.from and ctx.to then -- an ability beat that flies: from the die to an enemy, in its own time
		ctx, flightS = table.clone(ctx), clip.Duration
		ctx.from, ctx.to = placeOf(ctx.from), placeOf(ctx.to)
	end
	local specs, anchor = {}, "die"
	local anchorFn: (string?) -> CFrame
	for name, t in tracks do
		specs[name] = {
			mesh = t.mesh,
			size = Vector3.new(t.size[1], t.size[2], t.size[3]),
			color = t.color,
			neon = t.neon,
			trail = t.trail, -- clipTracks already drops trails under reduced motion and thins halos on Low
			halo = t.halo,
			anchor = if t.anchor == "ground" -- floor props stay on the floor when the others hang at body height
				then function()
					return anchorFn("ground")
				end
				else nil,
		}
		if t.anchor ~= "ground" then
			anchor = t.anchor
		end
	end
	local speed = if flightS then LayerFxLogic.clipSpeed(clip, flightS) else 1
	local handle: any = nil
	local aim = if clip.Aim
			and ctx.from
			and ctx.to
			and (ctx.to - ctx.from).Magnitude > 0.1
		then CFrame.lookAt(ctx.from, ctx.to).Rotation
		else CFrame.identity
	function anchorFn(own: string?): CFrame
		local anchor = own or anchor
		if flightS and ctx.from and ctx.to then
			local p = math.clamp((if handle then handle.Time() else 0) / (speed * flightS), 0, 1)
			return CFrame.new(ctx.from:Lerp(ctx.to, p)) * aim
		end
		local part = if anchor == "enemy" then ctx.enemy elseif anchor == "projectile" then ctx.part else nil
		if part and part.Parent then
			return CFrame.new(part.Position)
		end
		local moved = if ctx.follow then ctx.follow() else nil -- the die carries its clip layers
		if moved and anchor ~= "ground" then
			return moved
		end
		return (if anchor == "ground" then ctx.groundCf else nil) or moved or ctx.cf or CFrame.new()
	end
	handle = (require(script.FxAnimPlayer) :: any).Play(clip, anchorFn, specs, {
		speed = speed,
		dieScale = (ctx.dieSize or Layers.EDGE) / Layers.EDGE,
		reach = ctx.reach, -- a move down the lane ends at its target
		parent = ctx.parent,
		paused = reduced and beat.loop == true, -- reduced motion: an ambient loop (orbiting orbs) holds its first pose
	})
	if handle and clip.Loop and not ctx.persist then
		-- A looping clip never ends by itself: same safety stop as the hold layers, so a caller that drops the cancel leaves nothing behind.
		task.delay(math.clamp(ctx.holdS or Layers.HOLD_MAX_S, 0.1, Layers.HOLD_MAX_S), handle.Stop)
	end
	if handle and (ctx.ageMs or 0) > 0 then
		handle.Seek(ctx.ageMs / 1000 * speed) -- a late start catches up (server-stamped hit time)
	end
	return handle
end

-- Periodic flare of an idle beat (beat.flare = { every, beat }): a one-shot fired on the die every `every` s, first one after a random delay so a board
-- never flares in sync. Transient: counted in idleLive while it plays, at most IdleRegistry.FLARE_MAX_ACTIVE at once across all dice (a refused
-- flare retries in FLARE_RETRY_S), never under Reduced Motion. Returns the cancel (stops the schedule and any flare still playing).
local flareGate = IdleRegistry.newFlareGate()
local function startFlares(profile: any, beat: DiceVfxLogic.Beat, q: Quality.Tier, ctx: any, host: any): (() -> ())?
	local flare = (beat :: any).flare
	local fb = if flare then DiceVfxLogic.flareBeat(profile, flare) else nil
	if fb == nil then
		return nil
	end
	local phase = DiceVfxLogic.toPhase(fb, q, false)
	if #phase.timeline == 0 then
		return nil
	end
	local live = DiceVfxLogic.estimate(fb, q).live
	local span = fb.dur_ms / 1000 + 1 -- one-shot beat plus its particle tail
	local fctx = table.clone(ctx)
	fctx.persist = nil -- a flare is a one-shot, not a hold
	local alive, active = true, nil :: { stop: () -> () }?
	local function finish()
		if active then
			local a = active
			active = nil
			a.stop()
		end
	end
	local thread = task.spawn(function()
		local wait = IdleRegistry.flareFirstDelay(flare.every, math.random())
		while alive do
			task.wait(wait)
			wait = IdleRegistry.FLARE_RETRY_S
			local cap = if q == "Low" then Dice.IDLE_CAP_LOW else Dice.IDLE_CAP
			local camera = workspace.CurrentCamera
			local visible = false
			if
				camera
				and fctx.anchor
				and fctx.anchor:IsDescendantOf(workspace)
				and not workspace:GetAttribute("FxNoIdle")
			then
				local _, onScreen = camera:WorldToViewportPoint(fctx.anchor.Position)
				local tier, reduced = Quality.current(fctx.reducedMotion)
				visible = onScreen and tier == q and not reduced
			end
			local ticket = if alive
					and active == nil
					and visible
					and idleLive + live <= cap
				then flareGate.acquire(os.clock(), span)
				else nil
			if ticket then
				idleLive += live
				local cancel = Loop.run(phase :: any, fctx, host)
				local done = false
				local function stop()
					if not done then
						done = true
						idleLive = math.max(0, idleLive - live)
						flareGate.release(ticket)
						if cancel then
							cancel()
						end
					end
				end
				active = { stop = stop }
				task.delay(span, function()
					if active and active.stop == stop then
						finish()
					end
				end)
				wait = IdleRegistry.flareNextDelay(flare.every, math.random())
			end
		end
	end)
	return function()
		if not alive then
			return
		end
		alive = false
		task.cancel(thread)
		finish()
	end
end

-- The meshes of an idle, ahead of the hundreds that load in the background. Yields until they are there.
local function loadIdle(beat)
	local host = Layers.Host() :: any
	if host.Ready then
		local missing = DiceVfxLogic.missingMeshes(beat, host.Ready)
		if host.Warm and #missing > 0 then
			host.Warm(missing)
		end
		DiceVfxLogic.awaitMeshes(beat, host.Ready, os.clock, task.wait, 60)
	end
end

-- For a die a menu is about to show: its props are loaded and drawn once out of sight, so they stand round it from the first moment.
local warmedIdle: { [string]: boolean } = {}
function Dice.WarmIdle(id: string)
	local profile: any = PROFILES[id]
	local beat = profile and profile.beats and profile.beats.idle
	if beat and not warmedIdle[id] then
		warmedIdle[id] = true
		task.spawn(function()
			loadIdle(beat)
			for _, layer in beat.layers do
				if layer.kind == "mesh" and Layers.Host().Ready(layer.mesh) then
					Layers.Host().Prime(layer.mesh)
				end
			end
		end)
	end
end

-- Only the modelled props of a die's idle, for a ViewportFrame (which draws no particles): they turn round `follow()` inside `parent`, from the
-- moment their meshes are loaded. Returns the cancel.
function Dice.IdleProps(id: string, follow: () -> CFrame, parent: Instance, dieSize: number): () -> ()
	local profile: any = PROFILES[id]
	local beat = profile and profile.beats and profile.beats.idle
	local handle: any, gone = nil, false
	if beat then
		task.spawn(function()
			loadIdle(beat)
			if not gone then
				local _, reduced = Quality.current()
				handle = playClip(
					beat,
					"Full",
					reduced,
					{ follow = follow, parent = parent, dieSize = dieSize, persist = true }
				)
			end
		end)
	end
	return function()
		gone = true
		if handle then
			handle.Stop()
		end
	end
end

-- Schema-2 profile: phaseName (launch / impact / proc / status / merge / idle / summon, or the beat names) picks a beat,
-- ctx.boss / ctx.heavy / ctx.abilityIndex / ctx.statusStage its variant. travel / flight plays the `flight` beat (core,
-- trail, shed emitters through Layers.buildTravel on ctx.flight, plus clip layers); a flipped die without a flight beat
-- returns false so the old projectile flight keeps running. Otherwise handled = true (a flipped die never falls back to old art).
local MESH_WAIT_S = 1 / 30 -- one frame budget a play waits for its mesh templates
local IDLE_MESH_WAIT_S = 60 -- an idle starts once and lives on: begun without its props (the lobby at join) it would never get them

local function playV2(profile: any, phaseName: string, ctx: any): (boolean, (() -> ())?)
	local flying = phaseName == "travel" or phaseName == "flight"
	local _, beat = DiceVfxLogic.resolveBeat(profile, phaseName, ctx)
	if beat == nil then
		return false, nil
	end
	if type(ctx.tier) == "number" then
		-- pip tier of the shooter / caster (marker Pp): the same beat grows per tier (W1PipTier)
		beat = W1PipTier.apply(profile.id, beat, ctx.tier)
	end
	local isReady = (Layers.Host() :: any).Ready
	if isReady and not ctx.meshWaited and #DiceVfxLogic.missingMeshes(beat, isReady) > 0 then
		-- Mesh template still loading: wait up to the budget, then play (without the meshes if still missing).
		local cancelled = false
		local inner: (() -> ())? = nil
		task.spawn(function()
			local budget = if phaseName == "idle" then IDLE_MESH_WAIT_S else MESH_WAIT_S
			DiceVfxLogic.awaitMeshes(beat, isReady, os.clock, task.wait, budget)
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
	-- Audio follows the resolved visual beat (including pip-tier accents), not a second gameplay event.
	pcall(function()
		local receipt = ctx.impactAudio
		if receipt and receipt.closed then
			return -- the mesh wait missed this impact, and its hit pop already played
		end
		require(script.Parent.CombatAudio).Dice(profile.id, phaseName, beat, ctx)
	end)
	if reduced then
		beat = table.clone(beat)
		beat.layers = Quality.limitFlashes(beat.layers, flashLimiter, os.clock())
	end
	local host = Layers.Host()
	local cancelLoop: (() -> ())?
	local clip: any
	local idleClaim = 0
	if flying then
		local travel = DiceVfxLogic.toTravel(beat, q, reduced)
		cancelLoop = if travel then Loop.runTravel(travel, ctx, host) else nil
		clip = playClip(beat, q, reduced, ctx, ctx.flight)
	else
		local phase = DiceVfxLogic.toPhase(beat, q, reduced)
		local est = DiceVfxLogic.estimate(beat, q, reduced, phaseName == "idle") -- persistent idle: a steady decal layer = 1 particle
		local live = est.live
		if live > 0 and phaseName ~= "idle" then -- the idle's budget is the board idle cap below (it lives until removed)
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
		if phaseName == "idle" and live > 0 then
			local cap = if q == "Low" then Dice.IDLE_CAP_LOW else Dice.IDLE_CAP
			if idleLive + live > cap then
				phase = DiceVfxLogic.dropEmitters(phase)
			else
				idleLive += live
				idleClaim = live
			end
		end
		cancelLoop = if #phase.timeline > 0 then Loop.run(phase :: any, ctx, host) else nil
		clip = playClip(beat, q, reduced, ctx, nil)
	end
	if cancelLoop == nil and clip == nil then
		idleLive = math.max(0, idleLive - idleClaim)
		return true, nil
	end
	local stopFlares = if idleClaim > 0
			and ctx.anchor
			and not reduced
			and q ~= "Reduced"
		then startFlares(profile, beat, q, ctx, host)
		else nil
	return true,
		function()
			if stopFlares then
				stopFlares()
			end
			idleLive = math.max(0, idleLive - idleClaim)
			idleClaim = 0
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
		idleLive = 0
	end
end

-- Bisect switches for the live session (docs/DICE_IDLE_PERSISTENT.md, "screen flashes"): workspace attribute FxNoIdle = true stops every idle,
-- FxNoBeats = true stops every other dice beat (fire, hit, ability, merge). Presentation only; set from the command bar, clear to restore.
local function switchedOff(attr: string): boolean
	local ok, v = pcall(function()
		return (workspace :: any):GetAttribute(attr)
	end)
	return ok and v == true
end

function Dice.Play(id: string, phaseName: string, ctx: any): (boolean, (() -> ())?)
	if switchedOff(if phaseName == "idle" then "FxNoIdle" else "FxNoBeats") then
		return false, nil
	end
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
	ctx.persist = if phaseName == "idle" then true else nil -- the idle beat lives until IdleRegistry cancels it
	ctx.rarity = id:sub(1, 1)
	ctx.context = ctx.context or "board" -- "lobby" (LobbyFollowers) keeps ground light pools at full size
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
