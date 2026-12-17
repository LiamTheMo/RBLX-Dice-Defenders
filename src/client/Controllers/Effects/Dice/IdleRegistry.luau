--!strict
-- One persistent idle effect per die (docs/DICE_IDLE_PERSISTENT.md). Pure logic, no Instances: the caller owns what start() builds.
--   Create(key, sig, start, token?)  idempotent: the same key with the same sig + token does nothing. A changed sig (die id, pip tier,
--                                    quality tier, reduced motion) or token (the anchor part) builds the new idle FIRST, then cancels
--                                    the old one (a swap, never a gap). start() returns a cancel function, or nil when nothing played
--                                    (budget / pool refused): the entry is kept and Step() retries it.
--   Remove(key, reason?) / RemoveAll(reason?)   cancel and forget; idempotent.
--   Stats()                          { live, created, removed, outstanding, leaks, reasons } - leaks = started handles nobody cancelled.
-- Plus the pure predicate that picks which idle emitter layers become ONE steady element (isSteady) and the steady constants.

local IdleRegistry = {}

IdleRegistry.RETRY_S = 2 -- a refused start is retried this often by Step
IdleRegistry.STEADY_LIFE_S = 24 -- Lifetime of the one steady particle (seconds)
IdleRegistry.STEADY_PERIOD_S = 20 -- it is re-emitted (same rotation phase) this often; the last 4 s of the old one cross-fade with the new
IdleRegistry.STEADY_FADE = 4 / 24 -- fade-in / fade-out share of the lifetime (STEADY_PERIOD_S = (1 - FADE) * LIFE)
IdleRegistry.STEADY_ROLES = table.freeze({ RING = true, GLOW = true, CORE = true })
IdleRegistry.MAX_STEADY_OVERLAP = 4 -- rate x lifetime above this is a stream (flames, drips), not a decal

-- Ground light pool (ruling O-032): a steady layer marked `pool = true` is authored at its LOBBY size (<= POOL_MULT x the die footprint); on the
-- board (ctx.context == "board") it is scaled down so it reaches at most BOARD_MULT x the footprint and never more than one cell of margin
-- beyond the die's own cell (CELL_STUDS * (1 + 2 * MARGIN_CELLS) studs across). Only Mythic and Secret may pool.
IdleRegistry.CELL_STUDS = 6 -- Layout.CELL_SIZE
IdleRegistry.MARGIN_CELLS = 1
IdleRegistry.POOL_MULT = table.freeze({ M = 2.5, S = 5 })
IdleRegistry.BOARD_MULT = 3

-- Largest allowed pool diameter in studs for a die of `dieSize` studs (math.huge when the rarity may not pool).
function IdleRegistry.poolCap(rarity: string, context: string?, dieSize: number): number
	local mult = IdleRegistry.POOL_MULT[rarity]
	if mult == nil then
		return math.huge
	end
	if context == "board" then
		return math.min(
			math.min(mult, IdleRegistry.BOARD_MULT) * dieSize,
			IdleRegistry.CELL_STUDS * (1 + 2 * IdleRegistry.MARGIN_CELLS)
		)
	end
	return mult * dieSize
end

-- Factor (<= 1) to multiply a pool layer's size by; diameter = its authored size in final studs (authored size x dieSize / 4).
function IdleRegistry.poolScale(diameter: number, rarity: string, context: string?, dieSize: number): number
	if diameter <= 0 then
		return 1
	end
	return math.min(1, IdleRegistry.poolCap(rarity, context, dieSize) / diameter)
end

-- Periodic flare: a global gate (<= FLARE_MAX_ACTIVE one-shots alive at once across every die) and per-die jittered timing.
IdleRegistry.FLARE_MAX_ACTIVE = 2
IdleRegistry.FLARE_RETRY_S = 2 -- a refused flare tries again this soon

function IdleRegistry.newFlareGate()
	local ends: { [number]: number } = {}
	local nextId = 0
	local gate = {}
	-- true + a ticket when a slot is free at `now`; the flare occupies it for dur seconds or until release(ticket)
	function gate.acquire(now: number, dur: number): number?
		local n = 0
		for id, t in ends do
			if t <= now then
				ends[id] = nil
			else
				n += 1
			end
		end
		if n >= IdleRegistry.FLARE_MAX_ACTIVE then
			return nil
		end
		nextId += 1
		ends[nextId] = now + dur
		return nextId
	end
	function gate.release(ticket: number)
		ends[ticket] = nil
	end
	function gate.active(now: number): number
		local n = 0
		for _, t in ends do
			if t > now then
				n += 1
			end
		end
		return n
	end
	return gate
end

-- Seconds until a die's first flare: uniform over one period (+1 s) so a freshly placed board never flares together; r in [0, 1).
function IdleRegistry.flareFirstDelay(every: number, r: number): number
	return 1 + every * r
end

-- Seconds between later flares: the period +-10% (a board drifts apart instead of re-syncing).
function IdleRegistry.flareNextDelay(every: number, r: number): number
	return every * (0.9 + 0.2 * r)
end

local function maxOf(x: any): number
	if type(x) == "number" then
		return x
	end
	if type(x) == "table" then
		return math.max(math.abs(x[1] or 0), math.abs(x[2] or 0))
	end
	return 0
end

-- True when an idle emitter layer (schema layer: role / rate / lifetime / speed / speed_range / accel; or the Layers copy of it) is a
-- decal-type element - ground ring, rune plate, seal, pool, halo, pip glow - that should be one steady particle, not a stream.
-- Streams (SPARKS / SMOKE / FLASH / TRAIL roles, anything drifting or accelerating, anything emitting many copies) stay rate based.
function IdleRegistry.isSteady(layer: { [string]: any }): boolean
	if layer.kind ~= "emitter" or not IdleRegistry.STEADY_ROLES[layer.role] then
		return false
	end
	local rate = layer.rate or 0
	if rate <= 0 or layer.accel ~= nil then
		return false
	end
	local life = layer.lifetime or 1
	if rate * maxOf(life) > IdleRegistry.MAX_STEADY_OVERLAP then
		return false
	end
	return maxOf(layer.speed_range or layer.speed) <= 0.05
end

type Entry = { sig: string, token: any, cancel: (() -> ())?, retryAt: number, start: () -> (() -> ())? }

export type Registry = {
	Create: (key: string, sig: string, start: () -> (() -> ())?, token: any?) -> boolean,
	Remove: (key: string, reason: string?) -> boolean,
	RemoveAll: (reason: string?) -> number,
	Step: (now: number) -> (),
	Has: (key: string) -> boolean,
	Sig: (key: string) -> string?,
	Stats: (
	) -> {
		live: number,
		created: number,
		removed: number,
		outstanding: number,
		leaks: number,
		reasons: { [string]: number },
	},
}

function IdleRegistry.new(clock: (() -> number)?): Registry
	local entries: { [string]: Entry } = {}
	local created, removed, outstanding, live = 0, 0, 0, 0
	local reasons: { [string]: number } = {}
	local now = clock or function()
		return 0
	end
	local reg = {} :: Registry

	local function launch(e: Entry)
		local cancel = e.start()
		if cancel then
			outstanding += 1
			created += 1
			local done = false
			e.cancel = function()
				if not done then
					done = true
					outstanding -= 1
					cancel()
				end
			end
		else
			e.cancel = nil
			e.retryAt = now() + IdleRegistry.RETRY_S
		end
	end

	function reg.Create(key, sig, start, token)
		local old = entries[key]
		if old and old.sig == sig and old.token == token then
			return false
		end
		local e: Entry = { sig = sig, token = token, cancel = nil, retryAt = 0, start = start }
		launch(e) -- the new idle is up before the old one goes
		entries[key] = e
		if old then
			if old.cancel then
				old.cancel()
			end
			removed += 1
			reasons.swap = (reasons.swap or 0) + 1
		else
			live += 1
		end
		return true
	end

	function reg.Remove(key, reason)
		local e = entries[key]
		if e == nil then
			return false
		end
		entries[key] = nil
		live -= 1
		removed += 1
		local r = reason or "remove"
		reasons[r] = (reasons[r] or 0) + 1
		if e.cancel then
			e.cancel()
		end
		return true
	end

	function reg.RemoveAll(reason)
		local keys = {}
		for key in entries do
			table.insert(keys, key)
		end
		for _, key in keys do
			reg.Remove(key, reason or "clear")
		end
		return #keys
	end

	function reg.Step(t)
		for _, e in entries do
			if e.cancel == nil and e.retryAt <= t then
				launch(e)
			end
		end
	end

	function reg.Has(key)
		return entries[key] ~= nil
	end

	function reg.Sig(key)
		local e = entries[key]
		return if e then e.sig else nil
	end

	function reg.Stats()
		local running = 0
		for _, e in entries do
			if e.cancel then
				running += 1
			end
		end
		return {
			live = live,
			created = created,
			removed = removed,
			outstanding = outstanding,
			leaks = outstanding - running,
			reasons = table.clone(reasons),
		}
	end

	return reg
end

return IdleRegistry
