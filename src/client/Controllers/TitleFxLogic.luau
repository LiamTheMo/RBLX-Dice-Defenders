-- How every title (Shared/TitleDefs) looks in motion. Pure numbers and colours; TitleFx draws them.
-- A look: Colors = the palette that flows through the letters without a seam (Speed = palettes per second)
--         Glow   = optional colour of the soft light behind the text
--         Bits   = optional small sprites round the text: { Tex = FxTextures key, N, Move, Size (text heights), Life (s), Colors? }
-- The rarer the title, the more goes on: Common only flows, Uncommon and Rare get a few sprites, Epic and up a glow as well.
-- Places are measured on the TEXT, not its box: x 0..1 = its left to right end, y in text heights from its middle (up is negative).
local TitleFxLogic = {}

local TAU = 2 * math.pi
local WHITE = Color3.new(1, 1, 1)

local function rgb(...: number): { Color3 }
	local v, out = { ... }, {}
	for i = 1, #v, 3 do
		table.insert(out, Color3.fromRGB(v[i], v[i + 1], v[i + 2]))
	end
	return out
end

local SILVER = rgb(196, 198, 212, 255, 255, 255, 160, 172, 200)
local GREEN = rgb(90, 220, 120, 200, 255, 170, 50, 190, 130)
local BLUE = rgb(70, 160, 255, 170, 230, 255, 70, 110, 255)
local PURPLE = rgb(190, 110, 255, 240, 200, 255, 140, 80, 255)
local GOLD = rgb(255, 190, 40, 255, 246, 170, 255, 150, 30)

local function look(colors: { Color3 }, speed: number, bits: any?, glow: Color3?)
	return table.freeze({ Colors = colors, Speed = speed, Bits = bits, Glow = glow })
end
local function bits(tex: string, move: string, n: number, size: number, life: number, colors: { Color3 }?)
	return table.freeze({ Tex = "FxTex_" .. tex, Move = move, N = n, Size = size, Life = life, Colors = colors })
end

TitleFxLogic.Looks = table.freeze({
	-- granted
	OWNER = look(
		rgb(255, 60, 50, 255, 150, 40, 255, 236, 140, 255, 100, 40),
		0.45,
		bits("Ember", "rise", 12, 1.27, 1.5, rgb(255, 210, 90, 255, 120, 40, 255, 70, 50)),
		Color3.fromRGB(255, 60, 30)
	),
	VIP = look(
		rgb(255, 214, 70, 255, 250, 215, 255, 150, 40, 255, 96, 72),
		0.4,
		bits("StarBurst", "twinkle", 6, 1.4, 1.6),
		Color3.fromRGB(255, 150, 30)
	),
	DEVPICK = look(
		rgb(176, 255, 70, 250, 255, 205, 40, 230, 130, 90, 255, 220),
		0.45,
		bits("Chip", "orbit", 9, 0.7, 4, rgb(190, 255, 90, 90, 255, 200)),
		Color3.fromRGB(110, 255, 60)
	),
	BETA = look(
		rgb(70, 235, 225, 215, 255, 245, 60, 170, 255, 120, 255, 190),
		0.3,
		bits("StarFine", "twinkle", 6, 1.27, 1.7),
		Color3.fromRGB(40, 200, 220)
	),
	-- account level
	T01 = look(SILVER, 0.22),
	T02 = look(GREEN, 0.22, bits("Ember", "rise", 3, 0.85, 2.4)),
	T03 = look(GREEN, 0.26, bits("StarFine", "twinkle", 3, 1.02, 2)),
	T04 = look(BLUE, 0.28, bits("StarFine", "twinkle", 4, 1.1, 1.8)),
	T05 = look(PURPLE, 0.32, bits("Chip", "orbit", 6, 0.64, 5), Color3.fromRGB(150, 70, 255)),
	T06 = look(GOLD, 0.35, bits("StarBurst", "twinkle", 7, 1.61, 1.6), Color3.fromRGB(255, 170, 30)),
	-- runs played: always on the move
	T07 = look(SILVER, 0.35),
	T08 = look(GREEN, 0.35, bits("Streak", "dash", 2, 1.26, 1.8)),
	T09 = look(BLUE, 0.5, bits("Streak", "dash", 4, 1.54, 1.3)),
	T10 = look(PURPLE, 0.7, bits("Streak", "dash", 7, 1.82, 0.9), Color3.fromRGB(150, 70, 255)),
	-- best wave: water
	T11 = look(rgb(80, 225, 170, 210, 255, 240, 60, 190, 210), 0.25, bits("Bubble", "rise", 3, 0.65, 2.6)),
	T12 = look(rgb(60, 170, 255, 200, 245, 255, 50, 120, 245), 0.32, bits("Bubble", "rise", 5, 0.71, 2.2)),
	T13 = look(
		rgb(150, 100, 255, 120, 230, 255, 90, 120, 255, 215, 170, 255),
		0.38,
		bits("Bubble", "rise", 8, 0.78, 1.9, rgb(170, 220, 255, 210, 170, 255)),
		Color3.fromRGB(90, 90, 255)
	),
	T14 = look(GOLD, 0.3, bits("Chip", "orbit", 8, 0.72, 4), Color3.fromRGB(255, 160, 30)),
	T15 = look(
		rgb(255, 130, 225, 255, 225, 170, 160, 220, 255, 215, 150, 255),
		0.4,
		bits("StarFine", "orbit", 10, 1.12, 5),
		Color3.fromRGB(255, 90, 210)
	),
	-- duels: blades and confetti
	T16 = look(SILVER, 0.3, bits("ThinStreak", "slash", 1, 2.25, 3.2)),
	T17 = look(BLUE, 0.35, bits("ThinStreak", "slash", 2, 2.75, 2.6)),
	T18 = look(
		GOLD,
		0.45,
		bits(
			"Confetti",
			"fall",
			12,
			0.5,
			2.1,
			rgb(255, 90, 90, 255, 220, 80, 110, 230, 130, 100, 190, 255, 230, 120, 255)
		),
		Color3.fromRGB(255, 170, 30)
	),
	-- kills
	T19 = look(GREEN, 0.4, bits("ThinStreak", "slash", 2, 2.5, 2.2)),
	T20 = look(PURPLE, 0.5, bits("Bolt", "twinkle", 5, 2.21, 1), Color3.fromRGB(160, 60, 255)),
	-- play time, collection, rolls, trial
	T21 = look(BLUE, 0.18, bits("RingThin", "twinkle", 3, 1.61, 2.6)),
	T22 = look(BLUE, 0.28, bits("C09_Pips5", "fall", 4, 0.96, 2.8)),
	T23 = look(PURPLE, 0.34, bits("C09_CoinEmblem", "fall", 9, 0.58, 2.2, GOLD), Color3.fromRGB(190, 110, 255)),
	T24 = look(GREEN, 0.3, bits("C09_Star5", "twinkle", 4, 1.27, 1.8, GOLD)),
	T25 = look(GREEN, 0.28, bits("Leaf", "fall", 6, 1.04, 3)),
	-- first steps: the Guidebook, and the first die of each top rarity
	T26 = look(GREEN, 0.3, bits("C09_Star5", "twinkle", 3, 1.1, 2.2)),
	T27 = look(GOLD, 0.35, bits("C09_CoinEmblem", "fall", 5, 0.58, 2.4), Color3.fromRGB(255, 170, 30)),
	T28 = look(
		rgb(255, 120, 225, 255, 205, 245, 200, 120, 255, 255, 150, 210),
		0.4,
		bits("StarFine", "orbit", 7, 1.12, 5),
		Color3.fromRGB(255, 90, 210)
	),
	T29 = look(
		rgb(255, 80, 80, 90, 20, 40, 255, 130, 110, 150, 20, 40),
		0.35,
		bits("Ember", "rise", 8, 1.1, 1.8, rgb(255, 90, 90, 200, 30, 50)),
		Color3.fromRGB(255, 40, 60)
	),
})

-- Colour of a palette at u (any number; every whole step is one pass through all its colours, with no seam).
function TitleFxLogic.palette(colors: { Color3 }, u: number): Color3
	local at = u % 1 * #colors
	local i = math.floor(at)
	return colors[i % #colors + 1]:Lerp(colors[(i + 1) % #colors + 1], at - i)
end

TitleFxLogic.KEYS = 17 -- colour keys across the text (a ColorSequence holds 20 at most: two more pin its ends)
local GLINT_EVERY, GLINT_HALF = 3.2, 0.17 -- a soft shine crosses the letters in about 1.8 s, then a short rest

-- Colour of the text at x (0..1) at time t: the flowing palette plus the shine.
function TitleFxLogic.color(l: any, x: number, t: number): Color3
	local shine = 1 - math.abs(x - (t / GLINT_EVERY % 1 * 1.8 - 0.3)) / GLINT_HALF
	return TitleFxLogic.palette(l.Colors, x * 0.7 - t * l.Speed):Lerp(WHITE, math.clamp(shine, 0, 1) * 0.85)
end

-- The gradient keys { {time, colour} } of a label whose text covers left..left + width of its box (fractions).
function TitleFxLogic.keys(l: any, left: number, width: number, t: number): { { any } }
	local n, keys = TitleFxLogic.KEYS, {}
	left = math.clamp(left, 0, 0.98)
	width = math.clamp(width, 0.01, 1 - left)
	for i = 0, n - 1 do
		local x = i / (n - 1)
		local at, c = left + x * width, TitleFxLogic.color(l, x, t)
		if i == 0 and at > 0 then
			table.insert(keys, { 0, c })
		end
		table.insert(keys, { if i == n - 1 and at > 0.999 then 1 else at, c })
		if i == n - 1 and at <= 0.999 then
			table.insert(keys, { 1, c })
		end
	end
	return keys
end

local function hash(a: number, b: number): number
	return math.abs(math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1
end

-- Sprite i of a look at time t: x, y (its centre), size (text heights), turn (degrees), alpha 0..1, in front of the text?
function TitleFxLogic.bit(b: any, i: number, t: number): (number, number, number, number, number, boolean)
	-- an orbit is evenly spaced; the rest start out of step with their place, or they would fly in a diagonal line
	local run = t / b.Life + (if b.Move == "orbit" then i / b.N else i * 0.618034)
	local p, seed = run % 1, math.floor(run) -- p runs 0..1 every Life seconds, then the sprite starts over somewhere else
	local fade = math.sin(p * math.pi)
	local r1, r2 = hash(i, seed), hash(i + 40, seed)
	local spread = (i - 1 + r1) / b.N
	if b.Move == "rise" then
		return spread + 0.02 * math.sin(t * 2 + i), 0.55 - 1.45 * p, b.Size * (1 - 0.45 * p), 0, fade, r2 > 0.6
	elseif b.Move == "fall" then
		return spread + 0.05 * math.sin(p * 5 + i), -0.95 + 1.8 * p, b.Size, 160 * (r2 - 0.5) + 200 * p, fade, r2 > 0.6
	elseif b.Move == "dash" then
		return -0.2 + 1.4 * p, r1 - 0.5, b.Size, 0, fade, false
	elseif b.Move == "orbit" then
		local a = p * TAU
		local near = 0.5 + 0.5 * math.sin(a) -- 1 = in front, 0 = behind
		return 0.5 + 0.56 * math.cos(a),
			0.62 * math.sin(a),
			b.Size * (0.65 + 0.35 * near),
			0,
			0.35 + 0.65 * near,
			near > 0.5
	elseif b.Move == "slash" then -- one quick cut, then a rest
		local cut = math.clamp(p / 0.22, 0, 1)
		return 0.15 + 0.7 * r1 + 0.2 * (cut - 0.5),
			0.5 * (cut - 0.5),
			b.Size,
			if r2 > 0.5 then 32 else -32,
			math.sin(cut * math.pi),
			true
	end
	-- twinkle: opens and closes on the spot, near the rim of the text
	return spread, (if r2 > 0.5 then 1 else -1) * (0.3 + 0.25 * r1), b.Size * fade, 40 * p, fade, true
end

return TitleFxLogic
