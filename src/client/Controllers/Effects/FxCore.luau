--!strict
-- Pure (Roblox-free) logic behind FxLib: easing, curve sampling, generic pool, limiter, the one-loop
-- scheduler and the quality-tier rules. Kept separate so tests/luau can run it headless.

local FxTextures = require(script.Parent.FxTextures)

local FxCore = {}

export type Easing = (number) -> number
export type Key = { t: number, v: number, ease: Easing? } -- ease shapes the segment that ENDS at this key

FxCore.GLOBAL_CAP = 400 -- live effects across every style; over it callers drop flourishes, never gameplay
FxCore.POOL_WARM = 8

-- Easing -----------------------------------------------------------------------------------------

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

FxCore.Easing = table.freeze({
	linear = function(t: number): number
		return clamp01(t)
	end,
	quadOut = function(t: number): number
		t = clamp01(t)
		return 1 - (1 - t) * (1 - t)
	end,
	quadIn = function(t: number): number
		t = clamp01(t)
		return t * t
	end,
	quadInOut = function(t: number): number
		t = clamp01(t)
		if t < 0.5 then
			return 2 * t * t
		end
		return 1 - 2 * (1 - t) * (1 - t)
	end,
	cubicOut = function(t: number): number
		t = clamp01(t)
		local u = 1 - t
		return 1 - u * u * u
	end,
	backOut = function(t: number): number
		t = clamp01(t)
		local c1, c3 = 1.70158, 2.70158
		local u = t - 1
		return 1 + c3 * u * u * u + c1 * u * u
	end,
})

function FxCore.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Piecewise curve through keys sorted by t (seconds or 0..1). Clamps outside the range.
function FxCore.sample(keys: { Key }, t: number): number
	local n = #keys
	if n == 0 then
		return 0
	end
	local first = keys[1]
	if t <= first.t then
		return first.v
	end
	for i = 2, n do
		local b = keys[i]
		if t <= b.t then
			local a = keys[i - 1]
			local span = b.t - a.t
			local alpha = if span > 0 then (t - a.t) / span else 1
			if b.ease then
				alpha = b.ease(alpha)
			end
			return a.v + (b.v - a.v) * alpha
		end
	end
	return keys[n].v
end

-- Die-size scale: effects are authored for a 5-stud die.
function FxCore.scale(dieSize: number): number
	return dieSize / 5
end

-- Pool -------------------------------------------------------------------------------------------

export type Pool<T> = {
	borrow: () -> T?,
	release: (T) -> boolean,
	warm: (n: number) -> (),
	live: () -> number,
	free: () -> number,
	total: () -> number,
}

-- create may return nil (asset not ready): the borrow then returns nil and nothing is counted.
-- Borrow grows the pool up to `max` items, then returns nil. reset must undo every changed property; it may return false (or error) to drop an unusable item.
function FxCore.newPool<T>(create: () -> T?, reset: (T) -> any, max: number): Pool<T>
	local freeList: { T } = {}
	local out: { [T]: boolean } = {}
	local total, live = 0, 0

	local function make(): T?
		if total >= max then
			return nil
		end
		local item = create()
		if item ~= nil then
			total += 1
		end
		return item
	end

	local pool = {} :: Pool<T>
	function pool.borrow(): T?
		local n = #freeList
		local item: T? = nil
		if n > 0 then
			item = freeList[n]
			freeList[n] = nil
		else
			item = make()
		end
		if item == nil then
			return nil
		end
		out[item] = true
		live += 1
		return item
	end
	function pool.release(item: T): boolean
		if not out[item] then
			return false -- double release or foreign item
		end
		out[item] = nil
		live -= 1
		-- An item destroyed while out (e.g. its anchor part was removed) cannot be reset or re-parented: drop it.
		local ok, usable = pcall(reset, item)
		if ok and usable ~= false then
			table.insert(freeList, item)
		else
			total -= 1
		end
		return true
	end
	function pool.warm(n: number)
		while total < math.min(n, max) do
			local item = make()
			if item == nil then
				return
			end
			reset(item)
			table.insert(freeList, item)
		end
	end
	function pool.live(): number
		return live
	end
	function pool.free(): number
		return #freeList
	end
	function pool.total(): number
		return total
	end
	return pool
end

-- Limiter (per-style MAX_SHOTS) --------------------------------------------------------------------

export type Limiter = { max: number, count: number }

function FxCore.newLimiter(max: number): Limiter
	return { max = max, count = 0 }
end

-- Scheduler (one shared loop) -----------------------------------------------------------------------

export type Handle = { cancel: () -> (), isDone: () -> boolean }
type Entry = {
	update: (number) -> boolean,
	onEnd: (() -> ())?,
	limiter: Limiter?,
	finished: boolean,
}

export type Scheduler = {
	run: (update: (number) -> boolean, onEnd: (() -> ())?, limiter: Limiter?) -> Handle?,
	step: (dt: number) -> (),
	live: () -> number,
	clear: () -> (),
	isConnected: () -> boolean,
}

-- connect(step) must hook the step to a per-frame signal and return a function that disconnects it.
function FxCore.newScheduler(connect: ((number) -> ()) -> () -> (), cap: number): Scheduler
	local entries: { Entry } = {}
	local n = 0
	local live = 0
	local disconnect: (() -> ())? = nil
	local stepping = false
	local sched = {} :: Scheduler

	local function finish(e: Entry)
		if e.finished then
			return
		end
		e.finished = true
		live -= 1
		if e.limiter then
			e.limiter.count -= 1
		end
		local onEnd = e.onEnd
		if onEnd then
			local ok, err = pcall(onEnd)
			if not ok then
				warn("FxCore onEnd failed: " .. tostring(err))
			end
		end
	end

	local function stop()
		if disconnect then
			disconnect()
			disconnect = nil
		end
	end

	function sched.step(dt: number)
		stepping = true
		for i = n, 1, -1 do
			local e = entries[i]
			if e ~= nil then
				if not e.finished then
					local ok, done = pcall(e.update, dt)
					if not ok then
						warn("FxCore update failed: " .. tostring(done))
						done = true
					end
					if done then
						finish(e)
					end
				end
				if e.finished then -- swap-remove; the entry moved into i was already visited (or is new)
					entries[i] = entries[n]
					entries[n] = nil
					n -= 1
				end
			end
		end
		stepping = false
		if n == 0 then
			stop()
		end
	end

	function sched.run(update, onEnd, limiter): Handle?
		if live >= cap then
			return nil
		end
		if limiter then
			if limiter.count >= limiter.max then
				return nil
			end
			limiter.count += 1
		end
		local e: Entry = { update = update, onEnd = onEnd, limiter = limiter, finished = false }
		n += 1
		entries[n] = e
		live += 1
		if disconnect == nil then
			disconnect = connect(sched.step)
		end
		return {
			cancel = function()
				finish(e)
			end,
			isDone = function()
				return e.finished
			end,
		}
	end

	function sched.live(): number
		return live
	end

	function sched.clear()
		for i = 1, n do
			local e = entries[i]
			if e then
				finish(e)
			end
		end
		if not stepping then -- inside a step the loop sweeps the finished entries itself
			table.clear(entries)
			n = 0
			stop()
		end
	end

	function sched.isConnected(): boolean
		return disconnect ~= nil
	end

	return sched
end

-- Quality tier -------------------------------------------------------------------------------------

export type Tier = "Low" | "High"
local LOW_LAYERS = { projectile = true, flash = true }

-- Phone or reduced motion -> Low (projectile + one flash only).
function FxCore.tier(reducedMotion: boolean, isPhone: boolean): Tier
	if reducedMotion or isPhone then
		return "Low"
	end
	return "High"
end

-- layer: "projectile" | "flash" | "trail" | "ring" | "shard" | "support" | "status" (emitter layers: see scaleCount)
function FxCore.layerAllowed(tier: Tier, layer: string): boolean
	if tier == "High" then
		return true
	end
	return LOW_LAYERS[layer] == true
end

-- Reduced flash: opacity <= 0.6 (callers also skip sparks and shake).
function FxCore.flashOpacity(reducedMotion: boolean, opacity: number): number
	if reducedMotion then
		return math.min(opacity, 0.6)
	end
	return opacity
end

-- Emitter layers (pure) -----------------------------------------------------------------------------------
-- Caps and rules behind FxLib's emitter pool and EmitterLayers. All numbers are untested starting points.

FxCore.EMITTER_POOL_MAX = 200 -- hard cap on pooled ParticleEmitters alive in the whole game (was 24: a full board of 15 dice ran dry)
FxCore.EMITTERS_PER_EFFECT = 6
FxCore.LIVE_PER_EFFECT = 150 -- estimated live particles one effect may claim
FxCore.EMITTER_LIVE_BUDGET = 2000 -- estimated live particles across every playing effect
FxCore.EMITTER_PLAYS = 96 -- simultaneous emitter effects
FxCore.MAX_RATE = 100 -- Roblox's mobile Rate cap
FxCore.MAX_LIFETIME = 2
FxCore.MAX_BURST = 40

local P = "rbxasset://textures/particles/"
local BUILTIN_TEXTURES = { -- built-in engine textures (rulings R2)
	sparkles = P .. "sparkles_main.dds",
	smoke = P .. "smoke_main.dds",
	fire = P .. "fire_main.dds",
	fireSparks = P .. "fire_sparks_main.dds",
	core = P .. "explosion01_core_main.dds",
	implosion = P .. "explosion01_implosion_main.dds",
	shockwave = P .. "explosion01_shockwave_main.dds",
	darkSmoke = P .. "explosion01_smoke_main.dds",
	glow = P .. "forcefield_glow_main.dds",
	vortex = P .. "forcefield_vortex_main.dds",
	square = P .. "SquareParticle.png",
	flare = "rbxasset://textures/glow.png",
	star = "rbxasset://textures/sparkle.png",
	dot = "rbxasset://textures/whiteCircle.png",
}

-- Built-ins merged with the generated FxTextures (uploaded painted sprites): a key whose upload is missing or not
-- Approved resolves to its built-in fallback, so nothing draws a blank square. Built-in keys never change.
local merged = table.clone(BUILTIN_TEXTURES)
for key, info in FxTextures do
	merged[key] = info.Texture or BUILTIN_TEXTURES[info.fallback]
end
-- Dissonance uses the Note1Mini attachment sprite from the A Ton Of VFX reference place.
merged.FxTex_RecitalNote = "rbxassetid://" .. tostring(94430859745782)
FxCore.EMITTER_TEXTURES = table.freeze(merged)

-- True for a generated key whose upload is missing / not Approved: it draws the built-in soft glow disc, which at ring / pool size
-- (10-20 studs, additive) is a huge white flash (docs/DICE_IDLE_PERSISTENT.md, "screen flashes"). DiceVfxLogic clamps such layers.
function FxCore.isPlaceholderTexture(key: string?): boolean
	local info = if key then (FxTextures :: any)[key] else nil
	return info ~= nil and info.Texture == nil
end

-- Numeric properties a layer's `tween` may drive over the effect's time (keys {{t, v}}).
FxCore.TWEEN_PROPS = table.freeze({ Rate = true, LightEmission = true, Speed = true })

-- Reset a pooled emitter for reuse: stop, zero the rate, kill live particles, detach, restore defaults.
function FxCore.resetEmitter(e: any, defaults: { [string]: any })
	e.Enabled = false
	e.Rate = 0
	e:Clear()
	e.Parent = nil
	for name, value in defaults do
		e[name] = value
	end
end

-- Estimated-live-particle budget. claim() refuses (false) when it would pass the cap; release() gives back.
export type Budget = { claim: (n: number) -> boolean, release: (n: number) -> (), live: () -> number, reset: () -> () }

function FxCore.newBudget(cap: number): Budget
	local live = 0
	local b = {} :: Budget
	function b.claim(n: number): boolean
		if live + n > cap then
			return false
		end
		live += n
		return true
	end
	function b.release(n: number)
		live = math.max(0, live - n)
	end
	function b.live(): number
		return live
	end
	function b.reset()
		live = 0
	end
	return b
end

-- Particles to emit / rate to use after quality rules. Low tier halves (rounding up so a lone flash
-- survives), layer.low == "skip" drops the layer on Low, reduced motion drops spark layers entirely.
export type Layer = { [string]: any }

function FxCore.scaleCount(tier: Tier, reducedMotion: boolean, layer: Layer, n: number): number
	if n <= 0 or (reducedMotion and layer.spark) then
		return 0
	end
	if tier == "Low" or reducedMotion then
		if layer.low == "skip" then
			return 0
		end
		return math.ceil(n / 2)
	end
	return n
end

-- Reduced motion: a flash layer's opacity <= 0.6, i.e. transparency >= 0.4 (number or keys {{t, v}}).
function FxCore.flashTransparency(reducedMotion: boolean, layer: Layer, tr: any): any
	if not (reducedMotion and layer.flash) or tr == nil then
		return tr
	end
	if type(tr) == "number" then
		return math.max(tr, 0.4)
	end
	local out = {}
	for i, key in tr do
		out[i] = { key[1], math.max(key[2], 0.4) }
	end
	return out
end

local function rangeMax(r: any): number
	if type(r) == "number" then
		return r
	end
	return math.max(r[1], r[2])
end

function FxCore.layerLifetime(layer: Layer): number
	return rangeMax(layer.lifetime or 1)
end

-- Seconds a layer keeps emitting plus the longest a particle lives = when its emitter can be released.
function FxCore.layerEnd(layer: Layer): number
	local life = FxCore.layerLifetime(layer)
	local last = layer.at or 0
	if layer.window then
		last = math.max(last, layer.window[2])
	end
	return last + life
end

-- Estimated live particles of a layer at its peak (burst + steady rate over the window).
function FxCore.layerLive(layer: Layer, burst: number, rate: number): number
	local life = FxCore.layerLifetime(layer)
	local span = if layer.window then layer.window[2] - layer.window[1] else 0
	return burst + rate * math.min(life, span)
end

-- Authoring check for one layer spec; returns an error string or nil.
function FxCore.validateLayer(layer: Layer): string?
	if FxCore.EMITTER_TEXTURES[layer.texture] == nil then
		return "unknown texture " .. tostring(layer.texture)
	end
	local life = layer.lifetime or 1
	if type(life) ~= "number" and type(life) ~= "table" then
		return "lifetime must be a number or {min,max}"
	end
	if not (rangeMax(life) > 0 and rangeMax(life) <= FxCore.MAX_LIFETIME) then
		return "lifetime must be in (0, " .. FxCore.MAX_LIFETIME .. "]"
	end
	if (layer.rate or 0) < 0 or (layer.rate or 0) > FxCore.MAX_RATE then
		return "rate over " .. FxCore.MAX_RATE
	end
	if (layer.burst or 0) < 0 or (layer.burst or 0) > FxCore.MAX_BURST then
		return "burst over " .. FxCore.MAX_BURST
	end
	if (layer.at or 0) < 0 then
		return "negative at"
	end
	local w = layer.window
	if w and not (type(w) == "table" and w[1] >= 0 and w[2] > w[1]) then
		return "window must be {t0, t1} with t1 > t0"
	end
	if (layer.rate or 0) > 0 and w == nil then
		return "rate needs a window"
	end
	for name, keys in layer.tween or {} do
		if not FxCore.TWEEN_PROPS[name] then
			return "tween prop not allowed: " .. name
		end
		if type(keys) ~= "table" or #keys == 0 then
			return "tween " .. name .. " needs keys"
		end
	end
	return nil
end

-- Whole-effect check: layer count and estimated live particles (full tier, no scaling).
function FxCore.validateSpec(layers: { Layer }): string?
	if #layers > FxCore.EMITTERS_PER_EFFECT then
		return "more than " .. FxCore.EMITTERS_PER_EFFECT .. " layers"
	end
	local live = 0
	for i, layer in layers do
		local err = FxCore.validateLayer(layer)
		if err then
			return ("layer %d: %s"):format(i, err)
		end
		live += FxCore.layerLive(layer, layer.burst or 0, layer.rate or 0)
	end
	if live > FxCore.LIVE_PER_EFFECT then
		return "estimated live particles " .. live .. " over " .. FxCore.LIVE_PER_EFFECT
	end
	return nil
end

-- Developer kill-switch (docs/FLASH_BISECT.md): true while workspace attribute `attr` (FxNoBoss, FxNoFeel, FxNoLobbyDice, ...) is true.
-- Presentation only, pcall-guarded, set from the command bar to bisect a visual bug in a live session.
function FxCore.switchedOff(attr: string): boolean
	local ok, v = pcall(function()
		return (workspace :: any):GetAttribute(attr)
	end)
	return ok and v == true
end

return FxCore
