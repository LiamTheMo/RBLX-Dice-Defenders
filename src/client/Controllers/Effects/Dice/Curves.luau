--!strict
-- Named easings and NumberSequence / ColorSequence generators for the dice VFX (pure; the Roblox datatypes are
-- only built inside numberSequence / colorSequence). f(u), u in 0..1, is a SHAPE; a value curve is a + (b - a) * f(u):
--   linear 0->1 | linearOut 1->0 | easeIn 0->1 | easeOut 0->1 | easeInOut 0->1 | backOut 0->1 (overshoots ~1.1)
--   outCubic 0->1 | outExpo 0->1 | pulse 0->1->0 (sin) | snap 1 until 85% then linear to 0 | decay 1->0 (exp(-4u))
-- CONVENTIONS ease names (inQuad, outQuad, inOutQuad, outBack, step) are aliases of the same functions.
-- Sequences: first key t = 0, last t = 1, strictly increasing, <= 20 keypoints (Roblox limit).

export type Key = { t: number, v: number }
export type RGB = { r: number, g: number, b: number }
export type ColorKey = { t: number, c: RGB }

local Curves = {}

local MAX_KEYS = 20
Curves.MAX_KEYS = MAX_KEYS

local S = 1.70158
local DECAY_END = math.exp(-4)

local function clamp01(u: number): number
	return math.clamp(u, 0, 1)
end

local fns: { [string]: (number) -> number } = {
	linear = clamp01,
	linearOut = function(u)
		return 1 - clamp01(u)
	end,
	easeOut = function(u)
		u = clamp01(u)
		return 1 - (1 - u) * (1 - u)
	end,
	easeIn = function(u)
		u = clamp01(u)
		return u * u
	end,
	easeInOut = function(u)
		u = clamp01(u)
		if u < 0.5 then
			return 2 * u * u
		end
		return 1 - 2 * (1 - u) * (1 - u)
	end,
	backOut = function(u)
		u = clamp01(u) - 1
		return u * u * ((S + 1) * u + S) + 1
	end,
	outCubic = function(u)
		u = 1 - clamp01(u)
		return 1 - u * u * u
	end,
	outExpo = function(u)
		u = clamp01(u)
		return (1 - 2 ^ (-10 * u)) / (1 - 2 ^ -10)
	end,
	pulse = function(u)
		return math.sin(math.pi * clamp01(u))
	end,
	snap = function(u)
		u = clamp01(u)
		if u <= 0.85 then
			return 1
		end
		return (1 - u) / 0.15
	end,
	decay = function(u)
		return (math.exp(-4 * clamp01(u)) - DECAY_END) / (1 - DECAY_END)
	end,
	step = function(u)
		return if u >= 1 then 1 else 0
	end,
}
fns.inQuad, fns.outQuad, fns.inOutQuad, fns.outBack = fns.easeIn, fns.easeOut, fns.easeInOut, fns.backOut

Curves.fns = table.freeze(fns)

local names = {}
for name in fns do
	table.insert(names, name)
end
table.sort(names)
Curves.NAMES = table.freeze(names)

function Curves.has(name: any): boolean
	return type(name) == "string" and fns[name] ~= nil
end

function Curves.get(name: string): (number) -> number
	return fns[name] or error("unknown curve " .. tostring(name), 2)
end

function Curves.sample(name: string, u: number): number
	return Curves.get(name)(u)
end

-- Keypoint times: snap is exactly piecewise linear (3 keys); others uniform samples (n clamped 2..20).
local function times(name: string, n: number?): { number }
	if name == "snap" then
		return { 0, 0.85, 1 }
	end
	if name == "step" then
		return { 0, 0.999, 1 }
	end
	local count = math.clamp(math.floor(n or 8), 2, MAX_KEYS)
	local out = table.create(count)
	for i = 1, count do
		out[i] = (i - 1) / (count - 1)
	end
	return out
end

-- Value keys a -> b along the curve; lo / hi clamp the values (e.g. 0 / 1 for Transparency).
function Curves.numberKeys(name: string, a: number, b: number, n: number?, lo: number?, hi: number?): { Key }
	local f = Curves.get(name)
	local out: { Key } = {}
	for _, t in times(name, n) do
		local v = a + (b - a) * f(t)
		if lo then
			v = math.max(v, lo)
		end
		if hi then
			v = math.min(v, hi)
		end
		table.insert(out, { t = t, v = v })
	end
	return out
end

function Curves.hexToRGB(hex: string): RGB
	local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
	if r == nil then
		error("bad hex colour " .. tostring(hex), 2)
	end
	return { r = tonumber(r, 16) / 255, g = tonumber(g, 16) / 255, b = tonumber(b, 16) / 255 }
end

-- Colour keys through `colors` (hex strings, hot to cool, evenly spaced) with progress shaped by the curve.
function Curves.colorKeys(colors: { string }, name: string?, n: number?): { ColorKey }
	local f = Curves.get(name or "linear")
	local rgb = {}
	for i, hex in colors do
		rgb[i] = Curves.hexToRGB(hex)
	end
	local out: { ColorKey } = {}
	if #rgb == 0 then
		error("colorKeys needs at least one colour", 2)
	end
	for _, t in times(name or "linear", n) do
		local p = math.clamp(f(t), 0, 1) * (#rgb - 1)
		local i = math.min(math.floor(p), math.max(#rgb - 2, 0))
		local a, b = rgb[i + 1], rgb[math.min(i + 2, #rgb)]
		local k = p - i
		table.insert(out, {
			t = t,
			c = { r = a.r + (b.r - a.r) * k, g = a.g + (b.g - a.g) * k, b = a.b + (b.b - a.b) * k },
		})
	end
	return out
end

-- Roblox datatype builders (Studio / client only).
function Curves.numberSequence(name: string, a: number, b: number, n: number?, lo: number?, hi: number?): NumberSequence
	local pts = {}
	for _, k in Curves.numberKeys(name, a, b, n, lo, hi) do
		table.insert(pts, NumberSequenceKeypoint.new(k.t, k.v))
	end
	return NumberSequence.new(pts)
end

function Curves.colorSequence(colors: { string }, name: string?, n: number?): ColorSequence
	local pts = {}
	for _, k in Curves.colorKeys(colors, name, n) do
		table.insert(pts, ColorSequenceKeypoint.new(k.t, Color3.new(k.c.r, k.c.g, k.c.b)))
	end
	return ColorSequence.new(pts)
end

-- Authoring check for any key list: error string or nil.
function Curves.validateKeys(keys: { { t: number } }): string?
	if #keys < 2 or #keys > MAX_KEYS then
		return "needs 2.." .. MAX_KEYS .. " keypoints"
	end
	if keys[1].t ~= 0 or keys[#keys].t ~= 1 then
		return "first key must be t=0 and last t=1"
	end
	for i = 2, #keys do
		if keys[i].t <= keys[i - 1].t then
			return "key times must strictly increase"
		end
	end
	return nil
end

return Curves
