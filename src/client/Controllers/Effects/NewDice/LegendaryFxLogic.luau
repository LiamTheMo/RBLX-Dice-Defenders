--!strict
-- Pure (Roblox-free) rules behind the Legendary dice effects XL07..XL11 (Sunder, Overgrowth, Nexus, Prism, Vault):
-- timelines anchored to server times, counters, vine density, web strands and ripple, Prism phases, caps.
-- LegendaryFx draws them; everything here is client-only garnish and is tested headless (legendaryfx.spec).

local Logic = {}

-- Sunder (XL07) ---------------------------------------------------------------------------------------------
-- All times are offsets from the server impact time Ti of the hit that carries the proc (rulings XL07).
Logic.SUNDER = table.freeze({ every = 5, windup = 0.30, crack = 0.10, drain = 0.40, reset = 0.15 })
Logic.SUNDER_DRAIN_AT = 0.10 -- drain starts as the crack finishes: Ti + 0.10 .. Ti + 0.50
Logic.SUNDER_RESET_AT = 0.50 -- counter reset: Ti + 0.50 .. Ti + 0.65

-- Scale (0..1) of each of the 5 counter pips at time `now`, for the latest counted hit (counter k at impact ti).
-- k < 5: pips 1..k lit. k = 5 (the proc): all lit until ti + 0.50, then they shrink away over 0.15 s.
function Logic.sunderPips(k: number, ti: number, now: number): { number }
	local pips = {}
	local reset = 1
	if k >= Logic.SUNDER.every then
		local u = math.clamp((now - ti - Logic.SUNDER_RESET_AT) / Logic.SUNDER.reset, 0, 1)
		reset = 1 - u * u * (3 - 2 * u)
	end
	for i = 1, Logic.SUNDER.every do
		pips[i] = if i <= k then reset else 0
	end
	return pips
end

-- Absolute times of the proc cues for an impact at ti (nil when the hit is not the 5th).
function Logic.sunderCues(k: number, ti: number): { windup: number, crack: number, drain: number, reset: number }?
	if k < Logic.SUNDER.every then
		return nil
	end
	return {
		windup = ti - Logic.SUNDER.windup,
		crack = ti,
		drain = ti + Logic.SUNDER_DRAIN_AT,
		reset = ti + Logic.SUNDER_RESET_AT,
	}
end

-- Health-bar chunk as a fraction of the bar (0..1); chunk is absolute HP from the F record.
function Logic.chunkFraction(chunk: number?, maxHp: number): number
	if chunk == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- Overgrowth (XL08) -----------------------------------------------------------------------------------------
Logic.GROWTH_MAX = 2 -- growth.max: damage multiplier tops out at 1 + 2 = 3 (the F record's Gw)
Logic.GROWTH_PER_WAVE = 0.02
Logic.VINE_LEAVES = 12
Logic.VINE_LEAVES_LOW = 6

-- Fraction of the full growth (0..1) from the F record's Gw multiplier.
function Logic.growthFraction(gw: number): number
	return math.clamp((gw - 1) / Logic.GROWTH_MAX, 0, 1)
end

-- Same fraction before any shot told us Gw: from the wave number (waves cleared = wave - 1).
function Logic.growthFromWave(wave: number): number
	return math.clamp(math.max(0, wave - 1) * Logic.GROWTH_PER_WAVE / Logic.GROWTH_MAX, 0, 1)
end

-- Ease-out vine density (rulings XL08): waves 50 / 100 are unreachable in practice, so the early waves already show.
function Logic.vineDensity(g: number): number
	local u = 1 - math.clamp(g, 0, 1)
	return 1 - u * u
end

function Logic.vineLeaves(density: number, low: boolean): number
	local total = if low then Logic.VINE_LEAVES_LOW else Logic.VINE_LEAVES
	return math.clamp(math.floor(density * total + 0.5), 0, total)
end

-- Presentation stage 1..3 (the sheet's wave 0 / 50 / 100 looks) for a density.
function Logic.vineStage(density: number): number
	if density >= 0.75 then
		return 3
	elseif density >= 0.25 then
		return 2
	end
	return 1
end

function Logic.growthTag(gw: number?): string
	if gw ~= nil and gw >= 1 + Logic.GROWTH_MAX - 1e-6 then
		return "MAX"
	end
	return "+2%"
end

-- Nexus (XL09) -----------------------------------------------------------------------------------------------
Logic.WEB = table.freeze({ form = 0.30, ripple = 0.15, relink = 0.25, fade = 0.25, expires = 5, maxStrands = 6 })
Logic.STRAND_WIDTH = 0.30 -- 0.12 / 0.06 were ~2 px at body centre
Logic.STRAND_WIDTH_BRUTE = 0.15

-- Strands run over the heads, not through the bodies (enemy size = body diameter).
function Logic.strandLift(size: number?): number
	return (size or 2.4) / 2 + 0.4
end

-- Sunder crack sits on the camera-facing skin of the body (local -Z of the lookAt frame points at the camera).
function Logic.crackOffset(size: number?): number
	return -((size or 2.4) / 2 + 0.15)
end

function Logic.strandWidth(thin: boolean): number
	return if thin then Logic.STRAND_WIDTH_BRUTE else Logic.STRAND_WIDTH
end

-- Strands of a web: the hexagon ring through the members in order (target first). 2 members = one strand.
function Logic.strands(count: number): { { number } }
	local out = {}
	if count < 2 then
		return out
	end
	for i = 1, count - 1 do
		table.insert(out, { i, i + 1 })
	end
	if count >= 3 then
		table.insert(out, { count, 1 })
	end
	return out
end

-- Ripple pulse (0..1) on strand i (1-based) for a hit landing at ti; one strand after another, 0.15 s each.
function Logic.ripple(i: number, ti: number, now: number): number
	local start = ti + Logic.WEB.ripple * (i - 1)
	local u = (now - start) / Logic.WEB.ripple
	if u < 0 or u > 1 then
		return 0
	end
	return 1 - math.abs(u * 2 - 1)
end

function Logic.rippleEnd(strandCount: number, ti: number): number
	return ti + Logic.WEB.ripple * strandCount
end

-- Prism (XL10) -----------------------------------------------------------------------------------------------
Logic.PRISM = table.freeze({ charge = 0.40, fan = 0.15, flash = 0.30, lock = 10 })

-- The Pq marker carries the re-fire time; the charge started 0.55 s before it.
function Logic.prismStart(refireAt: number): number
	return refireAt - Logic.PRISM.charge - Logic.PRISM.fan
end

-- "charge" / "fan" with progress 0..1, or nil outside the sequence.
function Logic.prismPhase(now: number, refireAt: number): (string?, number)
	local t0 = Logic.prismStart(refireAt)
	local t1 = t0 + Logic.PRISM.charge
	if now < t0 then
		return nil, 0
	elseif now < t1 then
		return "charge", (now - t0) / Logic.PRISM.charge
	elseif now < refireAt then
		return "fan", (now - t1) / Logic.PRISM.fan
	end
	return nil, 0
end

-- Orthogonal neighbours of a cell on the 5x3 board, same order as the server's Board.Neighbours.
function Logic.neighbours(cell: number, cols: number, cells: number): { number }
	local col = (cell - 1) % cols
	local out = {}
	if col > 0 then
		table.insert(out, cell - 1)
	end
	if col < cols - 1 then
		table.insert(out, cell + 1)
	end
	if cell - cols >= 1 then
		table.insert(out, cell - cols)
	end
	if cell + cols <= cells then
		table.insert(out, cell + cols)
	end
	return out
end

-- Neighbours whose die type the Prism can re-fire (visual guess; the server's Pr.cells is the truth for the flash).
function Logic.fanTargets(
	cell: number,
	cols: number,
	cells: number,
	typeAt: (number) -> string?,
	refire: { [string]: boolean }
): { number }
	local out = {}
	for _, c in Logic.neighbours(cell, cols, cells) do
		local t = typeAt(c)
		if t ~= nil and refire[t] then
			table.insert(out, c)
		end
	end
	return out
end

-- Fraction of the 10 s lock bar left (1 -> 0) for a lock ending at untilT.
function Logic.lockFraction(now: number, untilT: number): number
	return math.clamp((untilT - now) / Logic.PRISM.lock, 0, 1)
end

-- Vault (XL11) -----------------------------------------------------------------------------------------------
Logic.VAULT = table.freeze({ flight = 0.5, tag = 0.6, pulse = 0.3, sparkles = 6, sparklesLow = 3 })

function Logic.sparkleCount(low: boolean): number
	return if low then Logic.VAULT.sparklesLow else Logic.VAULT.sparkles
end

-- Quadratic arc between two points with a lift in the middle; u 0..1. Works on any Vector3-like (+, *).
function Logic.arc(a: Vector3, b: Vector3, u: number, lift: number): Vector3
	local mid = (a + b) * 0.5 + Vector3.new(0, lift, 0)
	local v = 1 - u
	return a * (v * v) + mid * (2 * v * u) + b * (u * u)
end

-- Shared ----------------------------------------------------------------------------------------------------

-- Orbit angle of pip i of n after t seconds at `period` seconds per revolution (reduced motion: frozen).
function Logic.orbitAngle(i: number, n: number, t: number, period: number, still: boolean): number
	local turn = if still then 0 else t / period
	return (i - 1) / n * math.pi * 2 + turn * math.pi * 2
end

-- Bob offset in studs.
function Logic.bob(t: number, amplitude: number, period: number, still: boolean): number
	if still then
		return 0
	end
	return math.sin(t / period * math.pi * 2) * amplitude
end

-- Time an impact lands: when the record arrives plus the server-stamped flight (0.3 s fallback = the Common flight).
function Logic.impactTime(now: number, flight: number?): number
	return now + (flight or 0.3)
end

return Logic
