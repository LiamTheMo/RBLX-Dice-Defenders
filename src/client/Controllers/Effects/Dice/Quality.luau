--!strict
-- Quality tiers of the schema-2 dice VFX (ruling W-019). Pure except Quality.current (reads settings + touch input).
--   Full     everything
--   Low      phone: half the tier's particle cap (counts halved), FLASH layers + the 2 strongest other layers
--            (layer.tier "low" / "reduced"), no SCREEN layers
--   Reduced  reduced motion: Full minus SCREEN layers, flash opacity <= 0.6, <= 3 flashes per second
-- A phone with reduced motion is "Low" and the `reduced` flag (second return of Quality.of) stays true, so the flash
-- rules still apply: pass it as the third argument where a function takes it.

export type Tier = "Full" | "Low" | "Reduced"
export type Layer = { [string]: any }

local Quality = {}

Quality.TIERS = table.freeze({ "Full", "Low", "Reduced" })
Quality.LOW_KEEP = 2 -- non-flash layers a Low beat keeps
Quality.MAX_FLASHES_PER_S = 3
Quality.FLASH_MAX_OPACITY = 0.6

-- Lab / debug override (a tier name or nil).
Quality.override = nil :: Tier?

function Quality.of(reducedMotion: boolean, isPhone: boolean): (Tier, boolean)
	if isPhone then
		return "Low", reducedMotion
	end
	return if reducedMotion then "Reduced" else "Full", reducedMotion
end

local function isReduced(q: Tier, reduced: boolean?): boolean
	return reduced == true or q == "Reduced"
end

-- Is this single layer kept on tier q (the Low 2-strongest cap is applied by Quality.select).
function Quality.allowed(layer: Layer, q: Tier, reduced: boolean?): boolean
	if layer.kind == "screen" and (q == "Low" or isReduced(q, reduced)) then
		return false
	end
	if q == "Low" then
		return layer.role == "FLASH" or layer.tier == "low" or layer.tier == "reduced"
	end
	return true
end

-- Low keeps the strongest non-flash layers by role (W-039): CORE, then the distinctive draft element (TRAIL, RING,
-- SPARKS), then badge / decal, and GLOW, LIGHT and SMOKE-DUST go first. Ties keep declaration order.
Quality.ROLE_ORDER = table.freeze({
	CORE = 1,
	TRAIL = 2,
	RING = 3,
	SPARKS = 4,
	BADGE = 5,
	DECAL = 6,
	GLOW = 7,
	LIGHT = 8,
	["SMOKE-DUST"] = 9,
})

-- Layers of a beat that play on tier q, in declaration order.
function Quality.select(layers: { Layer }, q: Tier, reduced: boolean?): { Layer }
	local pool: { { i: number, layer: Layer } } = {}
	for i, layer in layers do
		if Quality.allowed(layer, q, reduced) then
			table.insert(pool, { i = i, layer = layer })
		end
	end
	if q == "Low" then
		local rest = {}
		for _, e in pool do
			if e.layer.role ~= "FLASH" then
				table.insert(rest, e)
			end
		end
		table.sort(rest, function(a, b)
			local ra, rb = Quality.ROLE_ORDER[a.layer.role] or 10, Quality.ROLE_ORDER[b.layer.role] or 10
			return ra < rb or (ra == rb and a.i < b.i)
		end)
		local drop: { [Layer]: boolean } = {}
		for n = Quality.LOW_KEEP + 1, #rest do
			drop[rest[n].layer] = true
		end
		local out: { Layer } = {}
		for _, e in pool do
			if not drop[e.layer] then
				table.insert(out, e.layer)
			end
		end
		return out
	end
	local out: { Layer } = {}
	for _, e in pool do
		table.insert(out, e.layer)
	end
	return out
end

-- Burst / rate after the tier: Low halves (rounding up so a lone flash survives).
function Quality.scaleCount(q: Tier, n: number): number
	if n <= 0 then
		return 0
	end
	return if q == "Low" then math.ceil(n / 2) else n
end

function Quality.flashOpacity(q: Tier, reduced: boolean?, opacity: number): number
	if isReduced(q, reduced) then
		return math.min(opacity, Quality.FLASH_MAX_OPACITY)
	end
	return opacity
end

-- Flash rate limiter for reduced motion: allow(now) is true for at most 3 flashes in any one second.
function Quality.newFlashLimiter(): { allow: (now: number) -> boolean }
	local stamps: { number } = {}
	return {
		allow = function(now: number): boolean
			local kept = {}
			for _, s in stamps do
				if now - s < 1 then
					table.insert(kept, s)
				end
			end
			stamps = kept
			if #stamps >= Quality.MAX_FLASHES_PER_S then
				return false
			end
			table.insert(stamps, now)
			return true
		end,
	}
end

-- Reduced motion: a beat whose FLASH layers would exceed the limiter plays without them (the limiter is only asked
-- when the beat has a flash, so flash-free beats never use up the allowance).
function Quality.limitFlashes(layers: { Layer }, limiter: { allow: (now: number) -> boolean }, now: number): { Layer }
	local has = false
	for _, l in layers do
		has = has or l.role == "FLASH"
	end
	if not has or limiter.allow(now) then
		return layers
	end
	local kept = {}
	for _, l in layers do
		if l.role ~= "FLASH" then
			table.insert(kept, l)
		end
	end
	return kept
end

-- Runtime: the override, else settings (reducedMotion, Effects Quality under High = the phone tier) + touch-only device. Studio / client only.
function Quality.current(reducedMotion: boolean?): (Tier, boolean)
	local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic) :: any
	local reduced = reducedMotion
	if reduced == nil then
		reduced = SettingsLogic.get("reducedMotion") == true
	end
	if Quality.override then
		return Quality.override, reduced == true
	end
	local uis = game:GetService("UserInputService")
	local phone = uis.TouchEnabled and not uis.KeyboardEnabled and not uis.MouseEnabled
	return Quality.of(reduced == true, phone or SettingsLogic.get("effectsQuality") ~= "High")
end

return Quality
