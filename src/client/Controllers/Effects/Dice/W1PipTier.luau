--!strict
-- Pip-tier escalation of the World 1 dice beats (docs/DICE_PIP_VISUALS.md). Pure data, no Instances, headless-testable.
-- The server stamps the shooter's / caster's pip count (`Pp`) on every shot and move marker; the client turns it into
-- ctx.pips / ctx.tier (tierOf) and Dice.playV2 runs the resolved beat through `apply` before playing it:
--   tier 1 = pips 1-2, tier 2 = pips 3-4 (the beat as authored), tier 3 = pips 5-6, tier 4 = pip 7 (capstone).
-- Each tier above 2 grows the beat (SIZE on every size_studs / size_keys / light range, COUNT on bursts and rates) and adds
-- accent emitters (MAX_ACCENTS: the die's own pip sprite as a motif burst, then a SoftGlow halo pop) in the role of the beat's
-- strongest emitter, so the layer count and role count never change (the rarity layer / role caps hold); tier 1 plays a
-- smaller, thinner copy. Everything is clamped back under the rarity live cap (Full and Low); accents are tier "full" (off on Low).
-- Beats with a per-ability entry in W1PipRecipes (all 17 dice, every ability, fire, flight and hit) take THAT recipe instead of the
-- baseline accents: its own shape / sprite / colour / delayed echo per tier. Loop / hold beats only scale (and may tint).
-- Presentation only: nothing here reads or changes a gameplay number.

local FxCore = require(script.Parent.Parent.FxCore)
local DiceVfxLogic = require(script.Parent.DiceVfxLogic)
local Recipes = require(script.Parent.W1PipRecipes)

local PipTier = {}

PipTier.TIERS = 4
PipTier.SIZE = table.freeze({ 0.8, 1, 1.12, 1.25 })
PipTier.COUNT = table.freeze({ 0.7, 1, 1.3, 1.6 })
PipTier.MAX_ACCENTS = table.freeze({ 0, 0, 1, 2 }) -- baseline accents (a beat without a W1PipRecipes entry)
PipTier.MAX_RECIPE_LAYERS = 3 -- tier 3 adds up to 1 recipe layer, tier 4 up to 3 in all
PipTier.ACCENT = table.freeze({
	C01 = "PipShard",
	C02 = "PipWindArcs",
	C03 = "PipRake",
	C04 = "PipFangDrops",
	C05 = "PipSightTicks",
	R01 = "PipChevrons",
	R02 = "PipCoinStar",
	R03 = "PipHoneycomb",
	R04 = "PipTripleBite",
	E01 = "PipEclipse",
	E02 = "PipEyeGlyph",
	E03 = "PipSnowflake",
	L01 = "PipScutes",
	L02 = "PipSpears",
	M01 = "PipFeathers",
	M02 = "TwelveTicks",
	M03 = "ClawMark",
	M04 = "InfinityLoop",
	M05 = "M04_SuitSpade",
	M06 = "Leaf",
	S03 = "PipWisp",
	S04 = "PipBloodBlade",
	L05 = "GearPair", -- LEG_B: the die's own sprite doubles as its pip accent
	L06 = "GhostCube",
	L07 = "SealTag",
	L08 = "SpokeWheel",
	L03 = "MoonPhase", -- LEG_A
	L04 = "DreamZz", -- LEG_A
})

local SCALED_KINDS = { emitter = true, mesh = true, decal = true, beam = true, trail = true, light = true }
local MAX_STUDS = 40

-- Recipe key of a resolved beat: "hit.heavy" -> "hit", "ability[3]" -> the ability's name, else the beat name.
function PipTier.keyOf(resolved: string?, beat: { [string]: any }): string
	if beat.name then
		return beat.name
	end
	return (resolved or ""):match("^[^%.%[]+") or ""
end

function PipTier.has(id: string): boolean
	return PipTier.ACCENT[id] ~= nil
end

-- Server pip count (a number from the wire) -> integer 1..7, nil when it is not a usable number.
function PipTier.pips(pp: any): number?
	if type(pp) ~= "number" or pp ~= pp or pp == math.huge or pp == -math.huge then
		return nil
	end
	return math.clamp(math.floor(pp), 1, 7)
end

-- Pip count -> tier 1..4 (1-2, 3-4, 5-6, 7), nil for an unusable count.
function PipTier.tierOf(pp: any): number?
	local n = PipTier.pips(pp)
	if n == nil then
		return nil
	end
	return if n >= 7 then 4 elseif n >= 5 then 3 elseif n >= 3 then 2 else 1
end

-- Size / budget score of a beat: bigger tiers must score strictly higher (spec).
function PipTier.score(beat: DiceVfxLogic.Beat): number
	local total = 0
	for _, l in beat.layers do
		local s = l.size_studs
		total += (s[1] + s[2] + s[3]) / 3 * 10
		if l.kind == "emitter" then
			total += 20 + (l.count or 0) + (l.rate or 0) * (l.lifetime or 1) * 0.5
		end
	end
	return total
end

local function cloneLayer(l: { [string]: any }): { [string]: any }
	local out = table.clone(l)
	out.size_studs = table.clone(l.size_studs)
	if l.size_keys then
		out.size_keys = {}
		for i, k in l.size_keys do
			out.size_keys[i] = table.clone(k)
		end
	end
	return out
end

local function grow(l: { [string]: any }, size: number, count: number)
	local kind = l.kind
	if not SCALED_KINDS[kind] then
		return
	end
	local s = l.size_studs
	if kind == "light" then
		s[1] = math.min(MAX_STUDS, s[1] * size) -- range only: the brightness cap (<= 10) is not touched
		return
	end
	for i = 1, 3 do
		s[i] = math.min(MAX_STUDS, s[i] * size)
	end
	if l.size_start then
		l.size_start = math.min(MAX_STUDS, l.size_start * size)
	end
	if l.size_keys then
		for _, k in l.size_keys do
			k[2] = math.min(MAX_STUDS, k[2] * size)
		end
	end
	if kind == "emitter" then
		if l.count > 0 then
			l.count = math.clamp(math.floor(l.count * count + 0.5), 1, 40)
		end
		if l.rate and l.rate > 0 then
			l.rate = math.clamp(l.rate * count, 1, 100)
		end
	end
end

-- Pulls counts and rates down until the beat fits the rarity live cap on Full and Low.
local function fit(id: string, beat: DiceVfxLogic.Beat)
	local caps = DiceVfxLogic.CAPS[assert(DiceVfxLogic.rarityOf(id))]
	local full = math.min(caps.live, FxCore.LIVE_PER_EFFECT)
	for _ = 1, 6 do
		local worst = 1
		for _, q in { "Full", "Low" } do
			local cap = if q == "Low" then math.floor(caps.live / 2) else full
			local live = DiceVfxLogic.estimate(beat, q :: any).live
			if live > cap then
				worst = math.min(worst, cap / live * 0.97)
			end
		end
		if worst >= 1 then
			return
		end
		for _, l in beat.layers do
			if l.kind == "emitter" then
				if l.count > 0 then
					l.count = math.max(1, math.floor(l.count * worst))
				end
				if l.rate and l.rate > 0 then
					l.rate = math.max(1, l.rate * worst)
				end
			end
		end
	end
end

local function hostOf(beat: DiceVfxLogic.Beat): { [string]: any }?
	local best, bestLive = nil, -1
	for _, l in beat.layers do
		if l.kind == "emitter" then
			local live = (l.count or 0) + (l.rate or 0) * (l.lifetime or 1)
			if live > bestLive then
				best, bestLive = l, live
			end
		end
	end
	return best
end

local function accents(id: string, beat: DiceVfxLogic.Beat, tier: number, palette: any)
	local want = PipTier.MAX_ACCENTS[tier]
	local host = hostOf(beat)
	local emitters = 0
	local taken: { [string]: boolean } = {}
	for _, l in beat.layers do
		taken[l.id] = true
		if l.kind == "emitter" then
			emitters += 1
		end
		if l.hold then
			return -- loop / hold beats only scale
		end
	end
	if want == 0 or host == nil then
		return
	end
	local startMs = math.min(host.start_ms + 30, math.max(0, beat.dur_ms - 140))
	local dur = math.max(100, math.min(500, beat.dur_ms - startMs))
	local colors = { palette.hot, palette.mid }
	local size = PipTier.SIZE[tier]
	for n = 1, want do
		local lid = "pip_a" .. n
		if emitters >= FxCore.EMITTERS_PER_EFFECT or taken[lid] then
			return
		end
		local layer: { [string]: any }
		if n == 1 then -- the die's pip motif bursts out of the host
			layer = {
				id = lid,
				role = host.role,
				kind = "emitter",
				tier = "full",
				texture = "FxTex_" .. PipTier.ACCENT[id],
				start_ms = startMs,
				dur_ms = dur,
				curves = { size = "easeOut", alpha = "decay" },
				colors = colors,
				size_studs = { 1.1 * size, 1.1 * size, 1.1 * size },
				size_start = 0.3,
				count = 2 + tier * 1, -- 5 at tier 3, 6 at tier 4
				lifetime = 0.45,
				speed_range = { 6, 14 },
				spread = 180,
				rot_speed = { -120, 120 },
				neon = true,
			}
		else -- a soft halo pop behind it
			layer = {
				id = lid,
				role = host.role,
				kind = "emitter",
				tier = "full",
				texture = "FxTex_SoftGlow",
				start_ms = startMs,
				dur_ms = dur,
				curves = { size = "outCubic", alpha = "decay" },
				colors = colors,
				size_studs = { 3.2 * size, 3.2 * size, 3.2 * size },
				size_start = 1,
				count = 1,
				lifetime = 0.35,
				neon = true,
			}
		end
		layer.att_offset = host.att_offset
		layer.anchor = host.anchor
		table.insert(beat.layers, layer)
		taken[lid] = true
		emitters += 1
	end
end

local function ramp(col: string, palette: any): { string }
	if col == "h" then
		return { palette.hot, palette.mid }
	elseif col == "m" then
		return { palette.mid, palette.cool }
	elseif col == "c" then
		return { palette.cool, palette.mid }
	end
	return { col, palette.hot }
end

-- One recipe layer (Recipes.L) as a schema-2 emitter in the host's role, or nil when it is a tint / does not fit.
local function recipeLayer(
	spec: any,
	host: { [string]: any },
	beat: DiceVfxLogic.Beat,
	tier: number,
	palette: any,
	n: number
)
	local size = PipTier.SIZE[tier]
	local startMs = host.start_ms + spec.delay
	local base: { [string]: any } = {
		id = "pip_r" .. n,
		role = host.role,
		kind = "emitter",
		tier = "full",
		texture = "FxTex_" .. spec.tex,
		start_ms = startMs,
		colors = ramp(spec.col, palette),
		att_offset = host.att_offset,
		anchor = host.anchor,
		neon = true,
		count = 0,
	}
	local shape = spec.shape
	local function set(fields: { [string]: any })
		for k, v in fields do
			base[k] = v
		end
	end
	local sz = spec.size
	if shape == "burst" then
		set({
			dur_ms = 450,
			curves = { size = "easeOut", alpha = "decay" },
			size_studs = { (sz or 0.9) * size, (sz or 0.9) * size, (sz or 0.9) * size },
			size_start = 0.3,
			count = spec.count or 5,
			lifetime = 0.45,
			speed_range = { 6, 14 },
			spread = 180,
			rot_speed = { -120, 120 },
		})
	elseif shape == "fan" then
		local v = (sz or 1) * size
		set({
			dur_ms = 400,
			curves = { size = "easeOut", alpha = "decay" },
			size_studs = { v, v, v },
			size_start = 0.3,
			count = spec.count or 4,
			lifetime = 0.4,
			speed_range = { 16, 26 },
			spread = 35,
			emit_dir = host.emit_dir,
		})
	elseif shape == "pop" then
		local v = (sz or 3) * size
		set({
			dur_ms = 300,
			curves = { size = "easeOut", alpha = "decay" },
			size_studs = { v, v, v },
			size_start = 1,
			count = 1,
			lifetime = 0.3,
		})
	elseif shape == "ring" then
		local v = (sz or 7) * size
		set({
			dur_ms = 500,
			curves = { size = "outCubic", alpha = "linearOut" },
			size_studs = { v, v, v },
			size_start = 1.2,
			count = 1,
			lifetime = 0.5,
			orient = "VelocityPerpendicular",
			emit_dir = "Top",
		})
	elseif shape == "column" then
		local v = (sz or 0.8) * size
		set({
			dur_ms = 500,
			curves = { size = "linearOut", alpha = "decay" },
			size_studs = { v, v, v },
			size_start = 0.4,
			rate = spec.count or 28,
			lifetime = 0.6,
			speed_range = { 5, 9 },
			spread = 15,
			emit_dir = "Top",
		})
	elseif shape == "rain" then
		local v = (sz or 0.9) * size
		local o = host.att_offset or { 0, 0, 0 }
		set({
			dur_ms = 500,
			curves = { size = "linearOut", alpha = "decay" },
			size_studs = { v, v, v },
			size_start = 0.4,
			count = spec.count or 8,
			lifetime = 0.5,
			speed_range = { 8, 14 },
			spread = 45,
			emit_dir = "Bottom",
			att_offset = { o[1], math.min(6, o[2] + 3), o[3] },
		})
	elseif shape == "echo" then
		base = cloneLayer(host)
		base.id = "pip_r" .. n
		base.tier = "full"
		base.texture = "FxTex_" .. spec.tex
		base.start_ms = startMs
		base.colors = ramp(spec.col, palette)
		for i = 1, 3 do
			base.size_studs[i] = math.min(MAX_STUDS, base.size_studs[i] * 1.15)
		end
		base.hold = nil
	else
		return nil
	end
	if base.start_ms + base.dur_ms > beat.dur_ms then
		beat.dur_ms = math.min(4000, base.start_ms + base.dur_ms)
	end
	base.dur_ms = math.min(base.dur_ms, beat.dur_ms - base.start_ms)
	if base.dur_ms < 1 then
		return nil
	end
	return base
end

-- The recipe of (id, key) for `tier` on the grown beat: tint recolours the host, the rest become emitters in its role.
local function applyRecipe(id: string, key: string, beat: DiceVfxLogic.Beat, tier: number, palette: any): boolean
	local recipe = Recipes.get(id, key)
	if recipe == nil then
		return false
	end
	local host = hostOf(beat)
	if host == nil then
		return true
	end
	local holds = false
	local emitters = 0
	for _, l in beat.layers do
		holds = holds or l.hold == true
		if l.kind == "emitter" then
			emitters += 1
		end
	end
	local specs = table.clone(recipe.t3)
	if tier >= 4 then
		table.move(recipe.t4, 1, #recipe.t4, #specs + 1, specs)
	end
	local n = 0
	for _, spec in specs do
		if spec.shape == "tint" then
			host.colors = ramp(spec.col, palette)
		elseif not holds then
			local victim: { [string]: any }? = nil
			if emitters >= FxCore.EMITTERS_PER_EFFECT then
				-- at the emitter cap: the weakest non-host emitter makes room (its role is kept, so roles never change)
				local least = math.huge
				for _, l in beat.layers do
					if l.kind == "emitter" and l ~= host and not l.id:find("^pip_r") and l.role ~= "FLASH" then
						local live = (l.count or 0) + (l.rate or 0) * (l.lifetime or 1)
						if live < least then
							victim, least = l, live
						end
					end
				end
			end
			if victim then
				-- shortcut: the beat is at the emitter cap, so the weakest non-host emitter is re-skinned (sprite + colours) instead of adding one
				victim.texture = "FxTex_" .. spec.tex
				victim.colors = ramp(spec.col, palette)
				break
			elseif emitters < FxCore.EMITTERS_PER_EFFECT then
				n += 1
				local layer = recipeLayer(spec, host, beat, tier, palette, n)
				if layer then
					table.insert(beat.layers, layer)
					emitters += 1
				end
			end
		end
	end
	return true
end

local cache: { [any]: { [number]: DiceVfxLogic.Beat } } = setmetatable({}, { __mode = "k" }) :: any

-- The beat as it plays for `tier` (1..4) of die `id` (`key` = PipTier.keyOf: fire / flight / hit / the ability name); `palette` = the profile palette. A new table; the input is never touched.
function PipTier.apply(id: string, key: string, beat: DiceVfxLogic.Beat, tier: number, palette: any): DiceVfxLogic.Beat
	if not PipTier.has(id) or tier < 1 or tier > PipTier.TIERS or tier % 1 ~= 0 then
		return beat
	end
	local byTier = cache[beat]
	if byTier == nil then
		byTier = {}
		cache[beat] = byTier
	end
	local hit = byTier[tier]
	if hit then
		return hit
	end
	local out = table.clone(beat)
	out.layers = {}
	for i, l in beat.layers do
		out.layers[i] = cloneLayer(l)
		grow(out.layers[i], PipTier.SIZE[tier], PipTier.COUNT[tier])
	end
	if tier >= 3 and not applyRecipe(id, key, out, tier, palette) then
		accents(id, out, tier, palette)
	end
	fit(id, out)
	byTier[tier] = out
	return out
end

return PipTier
