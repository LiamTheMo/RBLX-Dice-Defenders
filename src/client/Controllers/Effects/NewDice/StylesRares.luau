--!strict
-- Effect data for the new Rare dice R06 Hex and R07 Tithe (ND\reports\V2.md). Registered by ONE require line at the end of
-- NewDiceStyles.luau: require(script.Parent.NewDice.StylesRares).register(NewDiceStyles). Pure data, no Instances, no uploads.
--   in flight / on hit : RarityStyles profile (core mesh + Trails + impact layers) + `emitters` (EmitterLayers, impact point)
--   status / trigger   : RareFx.luau (Hex marks over the enemy from F.Hx, Tithe coins to the MP meter from R.Tt/Ts)
--   merge              : StylesRares.Merge[id] = EmitterLayers spec, played by RareFx.Merge
-- Sizes are authored for a 5-stud die (x k = dieSize / 5). Client-only garnish: no damage or reward reads any of it.
local FxCore = require(script.Parent.Parent.FxCore)

local Ease = FxCore.Easing
local PI = math.pi

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

-- Same shape as RarityStyles.curve (that local is not exported before this module loads).
local function curve(...)
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, { t = key[1], v = key[2], ease = if key[3] then Ease[key[3]] else nil })
	end
	return keys
end

local StylesRares = {}

-- R06 Hex: palette #5B2A86 body, #C77DFF accent, #E0AAFF glow ----------------------------------------------------------
local HEX_BODY, HEX_ACCENT, HEX_GLOW = hex("5B2A86"), hex("C77DFF"), hex("E0AAFF")
local STAMP, FADE = 0.12, 0.45 -- rune stamp (ease-out) then linear fade
local STAMP_END = STAMP + FADE

-- Six tick dots on the rune ring, 60 degrees apart (the hexagon's own symmetry; no glyph shapes).
local function ticks(i: number, _u: number, ctx, _n: number?)
	local a = (i - 1) * PI / 3 + PI / 6
	return ctx.ground + Vector3.new(math.cos(a) * 2.3 * ctx.k, 0.1 * ctx.k, math.sin(a) * 2.3 * ctx.k)
end

local function stampLayer(mesh: string, role: string, size: number, color: Color3, peak: number, lift: number)
	return {
		role = role,
		mesh = mesh,
		orient = "ground",
		full = size,
		scale = curve({ 0, 0.6 }, { STAMP, 1, "quadOut" }, { STAMP_END, 1 }),
		opacity = curve({ 0, 0 }, { STAMP, peak, "quadOut" }, { STAMP_END, 0 }),
		colors = { color },
		dur = STAMP_END,
		lift = lift,
	}
end

local R06 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.8, 0.9, 0.7), color = HEX_GLOW, spin = 7 },
	trails = { -- three streak lines behind the bolt; Low tier drops all trails
		{ c0 = HEX_ACCENT, c1 = HEX_BODY, width = 0.14, length = 1.8, life = 0.25, light = 1, transparency = 0.2 },
		{
			c0 = HEX_ACCENT,
			c1 = HEX_BODY,
			width = 0.14,
			length = 1.8,
			life = 0.25,
			light = 1,
			transparency = 0.3,
			offset = -0.3,
		},
		{
			c0 = HEX_ACCENT,
			c1 = HEX_BODY,
			width = 0.14,
			length = 1.8,
			life = 0.25,
			light = 1,
			transparency = 0.3,
			offset = 0.3,
		},
	},
	-- 9 parts at most: outer ring (kept on Low), inner ring, ground glow, 6 ticks.
	impact = {
		stampLayer("Fx_Ring", "flash", 6.0, HEX_ACCENT, 1, 0.02),
		stampLayer("Fx_Ring", "ring", 3.7, HEX_GLOW, 0.9, 0.03),
		stampLayer("Chrono_GroundGlow", "support", 5.2, HEX_BODY, 0.75, 0.01),
		{
			role = "shard",
			mesh = "Fx_Orb",
			orient = "camera",
			full = 0.3,
			scale = curve({ 0, 0 }, { STAMP, 1, "quadOut" }, { 0.45, 1 }, { STAMP_END, 0 }),
			opacity = curve({ 0, 0 }, { STAMP, 1 }, { STAMP_END, 0 }),
			colors = { HEX_GLOW },
			dur = STAMP_END,
			count = 6,
			motion = ticks,
		},
	},
	emitters = { -- 8 + 12 + 1 live at most; sparks skipped on Low / reduced motion
		{
			texture = "sparkles",
			burst = 8,
			lifetime = 0.3,
			speed = 6,
			spread = 360,
			drag = 3,
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
			color = { { 0, HEX_GLOW }, { 1, HEX_ACCENT } },
			flash = true,
		},
		{
			texture = "fireSparks",
			burst = 12,
			lifetime = 0.35,
			speed = 9,
			spread = 360,
			drag = 3,
			accel = Vector3.new(0, -18, 0),
			size = { { 0, 0.35 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = HEX_ACCENT,
			spark = true,
			low = "skip",
		},
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.4,
			size = { { 0, 1 }, { 1, 6 } },
			transparency = { { 0, 0.3 }, { 1, 1 } },
			color = HEX_BODY,
			flash = true,
		},
	},
}

-- R07 Tithe: palette #B8860B body, #F7E7A1 accent, #FFD700 glow --------------------------------------------------------
local GOLD_BODY, GOLD_ACCENT, GOLD = hex("B8860B"), hex("F7E7A1"), hex("FFD700")

local R07 = {
	-- thin Neon disc (0.7 x 0.12), faces the camera, glints with the core's own pulse
	core = { mesh = "Forge_GroundGlow", aim = "flat", size = Vector3.new(0.7, 0.12, 0.7), color = GOLD, twinkle = 0.18 },
	trails = {
		{ c0 = GOLD, c1 = GOLD_BODY, width = 0.3, length = 1.5, life = 0.15, light = 1, transparency = 0.2 },
	},
	impact = { -- ONE Neon sphere flash, 0.15 s (kept on Low)
		{
			role = "flash",
			mesh = "Fx_Orb",
			orient = "camera",
			full = 1.7,
			scale = curve({ 0, 0.4 }, { 0.04, 1, "quadOut" }, { 0.15, 0 }),
			opacity = curve({ 0, 1 }, { 0.15, 0 }),
			colors = { GOLD_ACCENT, GOLD },
			dur = 0.15,
		},
	},
	emitters = { -- 8-ray starburst (8 particles) + one soft flare, <= 9 live
		{
			texture = "star",
			burst = 8,
			lifetime = 0.25,
			speed = 7,
			spread = 360,
			drag = 4,
			size = { { 0, 0.7 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, GOLD_ACCENT }, { 1, GOLD } },
			flash = true,
		},
		{
			texture = "flare",
			burst = 1,
			lifetime = 0.15,
			size = { { 0, 0.5 }, { 1, 2.4 } },
			transparency = { { 0, 0.2 }, { 1, 1 } },
			color = GOLD,
			flash = true,
		},
	},
}

-- Merge cues (EmitterLayers specs, played at the merged die's top by RareFx.Merge) ----------------------------------------
StylesRares.Merge = {
	R06 = { -- rune flash: flare burst + a ring that opens on the ground
		{
			texture = "sparkles",
			burst = 10,
			lifetime = 0.5,
			speed = 5,
			spread = 360,
			drag = 2,
			size = { { 0, 1.2 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = { { 0, HEX_GLOW }, { 1, HEX_ACCENT } },
			flash = true,
		},
		{
			texture = "shockwave",
			burst = 1,
			lifetime = 0.5,
			speed = 0.5,
			spread = 0,
			orientation = "VelocityPerpendicular",
			size = { { 0, 0.5 }, { 1, 6 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			color = HEX_ACCENT,
			flash = true,
		},
		{
			texture = "glow",
			burst = 1,
			lifetime = 0.6,
			size = { { 0, 2 }, { 1, 7 } },
			transparency = { { 0, 0.4 }, { 1, 1 } },
			color = HEX_BODY,
			flash = true,
		},
	},
	R07 = { -- coin shower: gold squares up and down, a ring on the ground, glints (<= 30 + 11 + 1 live)
		{
			texture = "square",
			burst = 30,
			lifetime = 1.0,
			speed = 24,
			spread = 35,
			accel = Vector3.new(0, -70, 0),
			drag = 0.3,
			size = 0.55,
			rotSpeed = { -360, 360 },
			rotation = { 0, 360 },
			lightEmission = 0.3,
			transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } },
			color = { { 0, GOLD }, { 1, GOLD_BODY } },
			low = "halve",
		},
		{
			texture = "sparkles",
			rate = 22,
			window = { 0, 0.5 },
			lifetime = 0.45,
			speed = 3,
			spread = 360,
			size = { { 0, 0.8 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 1, 1 } },
			color = GOLD_ACCENT,
			spark = true,
			low = "skip",
		},
		{
			texture = "shockwave",
			burst = 1,
			lifetime = 0.6,
			speed = 0.5,
			spread = 0,
			orientation = "VelocityPerpendicular",
			size = { { 0, 0.5 }, { 1, 6 } },
			transparency = { { 0, 0.1 }, { 1, 1 } },
			color = GOLD,
			flash = true,
		},
	},
}

-- Registration (called once by NewDiceStyles) --------------------------------------------------------------------------
-- reg = NewDiceStyles: reg.profiles[id] = RarityStyles profile, reg.Registry[id](style, curve) = style table.
-- Specs are checked here too (NewDiceStyles.merge validates `emitters` later; Merge specs only here).
StylesRares.Profiles = { R06 = R06, R07 = R07 }

local function register(reg: { profiles: { [string]: any }, Registry: { [string]: any } })
	for id, spec in StylesRares.Merge do
		local err = FxCore.validateSpec(spec)
		if err then
			error(("StylesRares %s merge: %s"):format(id, err), 2)
		end
	end
	for id, profile in StylesRares.Profiles do
		reg.profiles[id] = profile
	end
	reg.Registry.R06 = function(style, _curve)
		return style("R06", "Hex", "Orb", "E0AAFF", "C77DFF", "C77DFF", "5B2A86", "E0AAFF")
	end
	reg.Registry.R07 = function(style, _curve)
		return style("R07", "Tithe", "Orb", "FFD700", "F7E7A1", "FFD700", "B8860B", "F7E7A1")
	end
end

StylesRares.register = register

return StylesRares
