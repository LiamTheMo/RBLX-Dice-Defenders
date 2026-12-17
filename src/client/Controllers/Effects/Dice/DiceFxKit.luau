--!strict
-- Shared structural kit effects for the per-die dice VFX builders (docs/DICE_VFX_KIT.md). Each builder is PURE: it returns an
-- EmitterLayers layer list (<= 6 layers, <= FxCore.LIVE_PER_EFFECT estimated live particles) for one structural effect, parameterised
-- by colour / size / lifetime. Kit.play / Kit.run hand it to EmitterLayers.Play (pooled emitters, global caps, cancel-all). Purely
-- visual: no damage, reward or gameplay state depends on any of it, a refused or cancelled play leaves nothing behind.
--
-- Options (all builders): color Color3 (hot, default white) | color2 Color3 (cool tint, default = color) | size studs (nominal,
-- authored for the 4-stud die, EmitterLayers multiplies by dieSize / 4) | life seconds (0.1 .. 2) | quality "Full" | "Low" | "Reduced"
-- (default Full; Kit.run takes it from Quality.current). Low (phone) and Reduced (reduced motion) drop the layers marked optional;
-- EmitterLayers itself halves the counts on Low, drops `spark` layers and softens `flash` layers under reduced motion, and the
-- builder also drops sparks and freezes sprite spin when Reduced. Key lists always start at t = 0 and end at t = 1.
local FxCore = require(script.Parent.Parent.FxCore)

export type Layer = { [string]: any }
export type Opts = {
	color: Color3?,
	color2: Color3?,
	size: number?,
	life: number?,
	quality: string?,
	dur: number?, -- window effects (beam, trail, motes, smoke): seconds the emission runs
	hold: boolean?, -- window effects: keep emitting until the handle is cancelled
	radius: number?, -- ring / motes / smoke: studs
}

local DiceFxKit = {}

DiceFxKit.SIZE_MIN, DiceFxKit.SIZE_MAX = 0.25, 12
DiceFxKit.LIFE_MIN, DiceFxKit.LIFE_MAX = 0.1, 2
DiceFxKit.MAX_LAYERS = FxCore.EMITTERS_PER_EFFECT
DiceFxKit.QUALITIES = table.freeze({ Full = true, Low = true, Reduced = true })

-- Option check: error string or nil (a builder raises it, so a wrong profile fails loudly in the lab and in the spec).
function DiceFxKit.checkOpts(o: Opts?): string?
	local opts: any = o or {}
	for _, k in { "color", "color2" } do
		if opts[k] ~= nil and typeof(opts[k]) ~= "Color3" then
			return k .. " must be a Color3"
		end
	end
	for _, c in
		{ { "size", DiceFxKit.SIZE_MIN, DiceFxKit.SIZE_MAX }, { "life", DiceFxKit.LIFE_MIN, DiceFxKit.LIFE_MAX } }
	do
		local k, lo, hi = c[1], c[2], c[3]
		local v = opts[k]
		if v ~= nil and not (type(v) == "number" and v == v and v >= lo and v <= hi) then
			return ("%s must be a number in [%g, %g]"):format(k, lo, hi)
		end
	end
	if
		opts.dur ~= nil and not (type(opts.dur) == "number" and opts.dur > 0 and opts.dur <= FxCore.MAX_LIFETIME * 5)
	then
		return "dur must be in (0, 10]"
	end
	if opts.radius ~= nil and not (type(opts.radius) == "number" and opts.radius > 0 and opts.radius <= 8) then
		return "radius must be in (0, 8]"
	end
	if opts.quality ~= nil and DiceFxKit.QUALITIES[opts.quality] == nil then
		return "quality must be Full, Low or Reduced"
	end
	return nil
end

-- Resolved options + helpers shared by the builders.
local function resolve(name: string, o: Opts?, defSize: number, defLife: number)
	local err = DiceFxKit.checkOpts(o)
	if err then
		error(("DiceFxKit.%s: %s"):format(name, err), 3)
	end
	local opts: any = o or {}
	local hot: Color3 = opts.color or Color3.new(1, 1, 1)
	local cool: Color3 = opts.color2 or hot
	return {
		hot = hot,
		cool = cool,
		size = opts.size or defSize,
		life = opts.life or defLife,
		dur = opts.dur,
		hold = opts.hold == true,
		radius = opts.radius,
		quality = opts.quality or "Full",
	}
end

-- Key list helpers: { {t, v}, ... } with the first t = 0 and the last t = 1 (enforced by `keys`).
local function keys(list: { { any } }): { { any } }
	list[1][1] = 0
	list[#list][1] = 1
	return list
end

local function fadeOut(from: number?): { { number } }
	return keys({ { 0, from or 0 }, { 0.6, (from or 0) + 0.2 }, { 1, 1 } })
end

local function tint(hot: Color3, cool: Color3): { { any } }
	return keys({ { 0, hot }, { 1, cool } })
end

-- optional layers are dropped on Low / Reduced; spark layers also on Reduced. The marker never reaches EmitterLayers.
local function finish(layers: { Layer }, quality: string): { Layer }
	local out: { Layer } = {}
	for _, l in layers do
		local optional, spark = l.kitOpt == true, l.spark == true
		l.kitOpt = nil
		local lt = l.lifetime -- a long `life` option must never push a particle past the engine cap
		if type(lt) == "number" then
			l.lifetime = math.min(lt, FxCore.MAX_LIFETIME)
		elseif type(lt) == "table" then
			l.lifetime = { math.min(lt[1], FxCore.MAX_LIFETIME), math.min(lt[2], FxCore.MAX_LIFETIME) }
		end
		if not ((optional and quality ~= "Full") or (spark and quality == "Reduced")) then
			if quality == "Reduced" then
				l.rotSpeed = nil
			end
			table.insert(out, l)
		end
	end
	return out
end

local function opt(l: Layer): Layer
	l.kitOpt = true
	return l
end

-- Builders ------------------------------------------------------------------------------------------------------------------------

-- Ground ring pulse. Mirrors atlas "Meteor Spawn" / "TargetCircle": a thin hard ring edge over a soft glow fill, flat on the ground,
-- a second ring a beat later (Full only). `radius` is the final ring radius in studs (default 2.6).
function DiceFxKit.groundRing(o: Opts?): { Layer }
	local r = resolve("groundRing", o, 2.6, 0.55)
	local d = (r.radius or r.size) * 2
	local flat = { orientation = "VelocityPerpendicular", speed = 0, spread = 0 }
	local ring = {
		texture = "FxTex_RingThin",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, d * 0.25 }, { 0.35, d * 0.85 }, { 1, d } }),
		transparency = keys({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
	}
	local fill = {
		texture = "FxTex_SoftGlow",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, d * 0.4 }, { 1, d * 0.95 } }),
		transparency = fadeOut(0.55),
		color = tint(r.cool, r.cool),
		lightEmission = 1,
	}
	local ring2 = opt({
		texture = "FxTex_RingThin",
		burst = 1,
		at = 0.12,
		lifetime = r.life * 0.8,
		size = keys({ { 0, d * 0.2 }, { 1, d * 0.7 } }),
		transparency = keys({ { 0, 0.3 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 1,
	})
	for _, l in { ring, fill, ring2 } do
		for k2, v in flat do
			l[k2] = v
		end
	end
	return finish({ ring, fill, ring2 }, r.quality)
end

-- Vertical beam (pillar). Mirrors atlas "HealAoe" column / "Cero_FREE" core: bright streaks rising from the ground plus a soft core
-- glow and a few rising sparks. `size` = column width, `dur` = seconds it runs (`hold` keeps it until cancelled).
function DiceFxKit.beam(o: Opts?): { Layer }
	local r = resolve("beam", o, 1.2, 0.5)
	local dur: number = r.dur or 0.6
	local window = { 0, if r.hold then 10 else dur }
	local core = {
		texture = "FxTex_SoftGlow",
		rate = 6,
		window = window,
		lifetime = r.life,
		speed = 0,
		spread = 0,
		size = keys({ { 0, r.size * 1.6 }, { 0.5, r.size * 2.2 }, { 1, r.size * 1.2 } }),
		transparency = fadeOut(0.5),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
	}
	local streak = {
		texture = "FxTex_Streak",
		rate = 24,
		window = window,
		lifetime = { r.life * 0.6, r.life },
		speed = { 18, 30 },
		spread = 4,
		size = keys({ { 0, r.size * 0.5 }, { 0.5, r.size * 0.9 }, { 1, 0 } }),
		squash = keys({ { 0, 3 }, { 1, 1 } }),
		transparency = keys({ { 0, 0.1 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		orientation = "VelocityParallel",
		lightEmission = 1,
	}
	local sparks = opt({
		texture = "FxTex_Sparkle4",
		rate = 10,
		window = window,
		lifetime = { r.life, r.life * 1.4 },
		speed = { 6, 14 },
		spread = 12,
		spark = true,
		size = keys({ { 0, r.size * 0.35 }, { 1, 0 } }),
		transparency = keys({ { 0, 0 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
	})
	if r.hold then
		core.hold, streak.hold, sparks.hold = true, true, true
	end
	return finish({ core, streak, sparks }, r.quality)
end

-- Muzzle flash. Mirrors atlas "Pull" starburst: a hard-edged flare plus a spark fan and a soft bloom, 0.1 .. 0.2 s.
function DiceFxKit.muzzleFlash(o: Opts?): { Layer }
	local r = resolve("muzzleFlash", o, 1.4, 0.16)
	local flare = {
		texture = "FxTex_Flare",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, r.size * 0.6 }, { 0.3, r.size * 1.6 }, { 1, r.size } }),
		transparency = keys({ { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		flash = true,
	}
	local bloom = {
		texture = "FxTex_SoftGlow",
		burst = 1,
		lifetime = r.life * 1.4,
		size = keys({ { 0, r.size * 1.2 }, { 1, r.size * 2.4 } }),
		transparency = keys({ { 0, 0.4 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 1,
		flash = true,
	}
	local fan = opt({
		texture = "FxTex_ThinStreak",
		burst = 6,
		lifetime = { r.life * 1.5, r.life * 2.5 },
		speed = { 14, 28 },
		spread = 30,
		drag = 3,
		spark = true,
		size = keys({ { 0, r.size * 0.5 }, { 1, 0 } }),
		transparency = keys({ { 0, 0 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		orientation = "VelocityParallel",
		lightEmission = 1,
	})
	return finish({ flare, bloom, fan }, r.quality)
end

-- Projectile trail (play it with `anchor` = the moving carrier part). Mirrors the atlas "Jump Trail Pack" capsule trail: a tapering
-- streak plus embers shed behind. `dur` = flight seconds (the carrier's own flight time), `size` = trail width.
function DiceFxKit.projectileTrail(o: Opts?): { Layer }
	local r = resolve("projectileTrail", o, 0.5, 0.3)
	local dur: number = r.dur or 0.5
	local window = { 0, dur }
	local trail = {
		texture = "FxTex_CometTail",
		rate = 40,
		window = window,
		lifetime = r.life,
		speed = 0,
		spread = 0,
		size = keys({ { 0, r.size }, { 1, 0 } }),
		transparency = keys({ { 0, 0.1 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		lockedToPart = false,
	}
	local glow = {
		texture = "FxTex_SoftGlow",
		rate = 14,
		window = window,
		lifetime = r.life,
		speed = 0,
		size = keys({ { 0, r.size * 2 }, { 1, 0 } }),
		transparency = keys({ { 0, 0.5 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 1,
	}
	local embers = opt({
		texture = "FxTex_Ember",
		rate = 12,
		window = window,
		lifetime = { r.life, r.life * 2 },
		speed = { 1, 4 },
		spread = 180,
		spark = true,
		size = keys({ { 0, r.size * 0.45 }, { 1, 0 } }),
		transparency = keys({ { 0, 0 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
	})
	return finish({ trail, glow, embers }, r.quality)
end

-- Hit burst. Mirrors atlas "Blood-Punch-01" / "Crack-01" spiky burst: flash flare, a radial streak fan, a flat shock ring.
function DiceFxKit.hitBurst(o: Opts?): { Layer }
	local r = resolve("hitBurst", o, 1.6, 0.35)
	local flare = {
		texture = "FxTex_Flare",
		burst = 1,
		lifetime = r.life * 0.6,
		size = keys({ { 0, r.size * 0.5 }, { 0.25, r.size * 1.5 }, { 1, r.size } }),
		transparency = keys({ { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		flash = true,
	}
	local fan = {
		texture = "FxTex_ThinStreak",
		burst = 10,
		lifetime = { r.life * 0.6, r.life },
		speed = { 12, 26 },
		spread = 180,
		drag = 2.5,
		spark = true,
		size = keys({ { 0, r.size * 0.55 }, { 1, 0 } }),
		transparency = keys({ { 0, 0 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		orientation = "VelocityParallel",
		lightEmission = 1,
	}
	local ring = opt({
		texture = "FxTex_Shockwave",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, r.size * 0.4 }, { 1, r.size * 2.6 } }),
		transparency = keys({ { 0, 0.2 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		orientation = "VelocityPerpendicular",
		speed = 0,
		spread = 0,
		lightEmission = 1,
	})
	return finish({ flare, fan, ring }, r.quality)
end

-- Ground crack. Mirrors atlas "Crack-01" (spiky white crack) with the "Big-Crack-01" glow in the seam: a flat crack decal sprite
-- that lingers, a seam glow and a puff of dust. `life` is how long the crack stays (<= 2 s).
function DiceFxKit.groundCrack(o: Opts?): { Layer }
	local r = resolve("groundCrack", o, 3, 1)
	local crack = {
		texture = "FxTex_Crack",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, r.size * 0.55 }, { 0.12, r.size }, { 1, r.size * 1.02 } }),
		transparency = keys({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		orientation = "VelocityPerpendicular",
		speed = 0,
		spread = 0,
		rotation = { 0, 360 },
		lightEmission = 0.4,
	}
	local seam = {
		texture = "FxTex_SoftGlow",
		burst = 1,
		lifetime = r.life * 0.7,
		size = keys({ { 0, r.size * 0.7 }, { 1, r.size * 1.2 } }),
		transparency = keys({ { 0, 0.4 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		orientation = "VelocityPerpendicular",
		speed = 0,
		spread = 0,
		lightEmission = 1,
	}
	local dust = opt({
		texture = "FxTex_Dust",
		burst = 8,
		lifetime = { r.life * 0.5, r.life },
		speed = { 3, 9 },
		spread = 70,
		accel = Vector3.new(0, 4, 0),
		drag = 2,
		size = keys({ { 0, r.size * 0.25 }, { 1, r.size * 0.6 } }),
		transparency = keys({ { 0, 0.5 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 0,
	})
	return finish({ crack, seam, dust }, r.quality)
end

-- Orbiting motes (ambient, usually `hold`). Mirrors atlas "RNG-Aura-01" ring of chain links / "ChainAuraVFX": small motes spawned on
-- a disc ring around the die that follow the anchor (lockedToPart) and drift up. A true circular orbit is not possible with
-- particles; for one use a clip track (ClipData/M04.luau pattern). Play it with the die anchor and the Ambient class.
function DiceFxKit.orbitingMotes(o: Opts?): { Layer }
	local r = resolve("orbitingMotes", o, 0.35, 1.2)
	local rad = r.radius or 3
	local window = { 0, if r.hold then 10 else (r.dur or 2) }
	local motes = {
		texture = "FxTex_Sparkle4",
		rate = 8,
		window = window,
		lifetime = r.life,
		speed = { 0.5, 1.5 },
		spread = 8,
		shape = "Disc",
		shapeStyle = "Surface",
		shapeRadius = rad,
		emissionDirection = "Top",
		lockedToPart = true,
		rotSpeed = { -90, 90 },
		size = keys({ { 0, 0 }, { 0.3, r.size }, { 1, 0 } }),
		transparency = keys({ { 0, 1 }, { 0.3, 0.1 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		hold = r.hold or nil,
		low = "halve",
	}
	local halo = opt({
		texture = "FxTex_SoftGlow",
		rate = 3,
		window = window,
		lifetime = r.life,
		speed = 0.5,
		shape = "Disc",
		shapeStyle = "Surface",
		shapeRadius = rad,
		lockedToPart = true,
		size = keys({ { 0, r.size * 3 }, { 1, r.size * 5 } }),
		transparency = keys({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 1,
		hold = r.hold or nil,
	})
	return finish({ motes, halo }, r.quality)
end

-- Aura smoke (ambient). Mirrors atlas "SasukeCurseAura" / "Wind-02": slow curling smoke rising off a disc around the die, with a
-- tinted under-glow. Always keep rates low: it is a looping effect.
function DiceFxKit.auraSmoke(o: Opts?): { Layer }
	local r = resolve("auraSmoke", o, 2.2, 1.4)
	local rad = r.radius or 1.8
	local window = { 0, if r.hold then 10 else (r.dur or 2) }
	local smoke = {
		texture = "FxTex_CurlSmoke1",
		rate = 6,
		window = window,
		lifetime = r.life,
		speed = { 1.5, 3 },
		spread = 15,
		shape = "Disc",
		shapeStyle = "Volume",
		shapeRadius = rad,
		rotSpeed = { -20, 20 },
		rotation = { 0, 360 },
		size = keys({ { 0, r.size * 0.5 }, { 1, r.size * 1.4 } }),
		transparency = keys({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
		color = tint(r.cool, r.cool),
		lightEmission = 0.3,
		hold = r.hold or nil,
	}
	local under = opt({
		texture = "FxTex_SoftGlow",
		rate = 3,
		window = window,
		lifetime = r.life,
		speed = 0,
		shape = "Disc",
		shapeStyle = "Volume",
		shapeRadius = rad,
		size = keys({ { 0, r.size * 1.2 }, { 1, r.size * 2 } }),
		transparency = keys({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		hold = r.hold or nil,
	})
	return finish({ smoke, under }, r.quality)
end

-- Screen-free impact flash: a world-space bloom (never a ScreenGui tint), `flash` layers so reduced motion keeps opacity <= 0.6.
-- Mirrors atlas "Parry burst" big soft bloom.
function DiceFxKit.impactFlash(o: Opts?): { Layer }
	local r = resolve("impactFlash", o, 3, 0.18)
	local bloom = {
		texture = "FxTex_SoftGlow",
		burst = 1,
		lifetime = r.life,
		size = keys({ { 0, r.size * 0.5 }, { 0.3, r.size }, { 1, r.size * 1.3 } }),
		transparency = keys({ { 0, 0.1 }, { 0.4, 0.3 }, { 1, 1 } }),
		color = tint(r.hot, r.cool),
		lightEmission = 1,
		flash = true,
	}
	local core = {
		texture = "FxTex_HardGlow",
		burst = 1,
		lifetime = r.life * 0.7,
		size = keys({ { 0, r.size * 0.3 }, { 0.3, r.size * 0.55 }, { 1, r.size * 0.4 } }),
		transparency = keys({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }),
		color = tint(r.hot, r.hot),
		lightEmission = 1,
		flash = true,
	}
	return finish({ bloom, core }, r.quality)
end

-- Registry: profile data names a builder as a string ("hitBurst"); Kit.run resolves it here.
DiceFxKit.BUILDERS = table.freeze({
	groundRing = DiceFxKit.groundRing,
	beam = DiceFxKit.beam,
	muzzleFlash = DiceFxKit.muzzleFlash,
	projectileTrail = DiceFxKit.projectileTrail,
	hitBurst = DiceFxKit.hitBurst,
	groundCrack = DiceFxKit.groundCrack,
	orbitingMotes = DiceFxKit.orbitingMotes,
	auraSmoke = DiceFxKit.auraSmoke,
	impactFlash = DiceFxKit.impactFlash,
})

-- Ambient effects loop for a while; the rest are one-shots.
local AMBIENT = { orbitingMotes = true, auraSmoke = true }

-- Authoring check of a built list: FxCore.validateSpec plus the key rule (first key at 0, last at 1 in size / transparency /
-- color / squash). Error string or nil.
function DiceFxKit.validate(layers: { Layer }): string?
	local err = FxCore.validateSpec(layers)
	if err then
		return err
	end
	for i, l in layers do
		for _, field in { "size", "transparency", "color", "squash" } do
			local ks = l[field]
			if type(ks) == "table" and (ks[1] ~= nil and type(ks[1]) == "table") then
				if ks[1][1] ~= 0 or ks[#ks][1] ~= 1 then
					return ("layer %d %s keys must run from t=0 to t=1"):format(i, field)
				end
				for j = 2, #ks do
					if ks[j][1] < ks[j - 1][1] then
						return ("layer %d %s keys not ascending"):format(i, field)
					end
				end
			end
		end
	end
	return nil
end

-- Runtime (client only) ------------------------------------------------------------------------------------------------------------

local live: { [any]: boolean } = {}

-- Play a built list at `cf` (emission goes along cf's up axis). k = dieSize / 4. anchor: BasePart the emitters ride. Returns the
-- handle or nil (nothing to play / over a cap). Every handle is tracked so Kit.Clear() can drop a whole match's effects.
function DiceFxKit.play(
	layers: { Layer },
	cf: CFrame,
	k: number?,
	anchor: any?,
	ambient: boolean?,
	reducedMotion: boolean?
): any?
	local EmitterLayers = require(script.Parent.Parent.EmitterLayers) :: any
	local Quality = require(script.Parent.Quality) :: any
	local _, reduced = Quality.current(reducedMotion)
	for h in live do
		if (h :: any).isDone() then
			live[h] = nil
		end
	end
	local h = EmitterLayers.Play(layers, cf, reduced, k, anchor, if ambient then "Ambient" else "Action")
	if h then
		live[h] = true
	end
	return h
end

-- Build `name` for the current quality tier and play it. Returns the handle or nil.
function DiceFxKit.run(name: string, o: Opts?, cf: CFrame, k: number?, anchor: any?): any?
	local build = DiceFxKit.BUILDERS[name]
	if build == nil then
		error("DiceFxKit.run: unknown effect " .. tostring(name), 2)
	end
	local Quality = require(script.Parent.Quality) :: any
	local q, reduced = Quality.current()
	local opts: any = table.clone(o or {})
	opts.quality = if reduced then "Reduced" else q
	return DiceFxKit.play(build(opts), cf, k, anchor, AMBIENT[name] == true)
end

-- Cancel every effect this module started (round / place teardown). Safe to call twice.
function DiceFxKit.Clear()
	for h in live do
		pcall((h :: any).cancel)
		live[h] = nil
	end
end

function DiceFxKit.liveCount(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

return DiceFxKit
