--!strict
-- Pure rules behind the Commons C14-XC11 effects (no Instances, tested headless in tests/luau/commonsfx.spec.luau).
-- Every number here is a timing from new\timing-and-design-brief.txt; the client never decides gameplay numbers,
-- it only reads the server's record fields (Hv, Wg, Rt) through plan().

local Easing = require(script.Parent.Parent.FxCore).Easing

local Logic = {}

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

-- C14 Anvil: lift 0.5 s, hold 0.1 s, slam 0.12 s = 0.72 s before the hit (brief: damage at 0.72 s). The real flight is
-- the server's (distance based): shorter flights compress all three phases by the same factor, longer ones idle first.
Logic.ANVIL = table.freeze({ lift = 0.5, hold = 0.1, slam = 0.12 })
Logic.ANVIL_RISE = 1.5 -- studs the slab climbs above the launch point

-- t = seconds since the shot left; returns raw 0..1 progress of the lift and of the slam (ease at the caller).
function Logic.anvilPhase(t: number, flight: number): (number, number)
	local a = Logic.ANVIL
	local total = a.lift + a.hold + a.slam
	if flight <= 0 then
		return 1, 1
	end
	local s = math.min(1, flight / total)
	local r = t - (flight - total * s) -- seconds since the lift began
	local lift = clamp01(r / (a.lift * s))
	local slam = clamp01((r - (a.lift + a.hold) * s) / (a.slam * s))
	return lift, slam
end

-- C15 Wager: the coin's face flickers through three tints at 20 Hz (brief: 0.12 s re-roll flicker, step 20 Hz).
Logic.FLICKER_HZ = 20
function Logic.faceIndex(t: number, count: number): number
	return math.floor(t * Logic.FLICKER_HZ) % count + 1
end

-- C15 number burst: studs 2.0 (bucket 1) to 5.0 (bucket 6); pop 0.25 s out-back, fade over the last 0.1 s of 0.4 s.
Logic.DIGIT = table.freeze({ life = 0.4, pop = 0.25, fade = 0.1, min = 2.0, max = 5.0 })
function Logic.digitStuds(wg: number): number
	local d = Logic.DIGIT
	return d.min + (d.max - d.min) * (math.clamp(wg, 1, 6) - 1) / 5
end
function Logic.digitScale(age: number, still: boolean): number
	if still then
		return 1
	end
	return Easing.backOut(age / Logic.DIGIT.pop)
end
function Logic.digitFade(age: number): number -- 0 = opaque, 1 = gone
	local d = Logic.DIGIT
	return clamp01((age - (d.life - d.fade)) / d.fade)
end

-- XC10 Shackle root: wrap 0.15 s, hold until `ending - 0.2`, snap 0.2 s. `ending` is the server's Rt (hit + 1.5 s).
Logic.ROOT = table.freeze({ wrap = 0.15, snap = 0.2, links = 8 })
-- wrap 0..1 (ease at the caller), arc 1..0 = fraction of the hold still left (the shrinking arc timer), snap 0..1.
function Logic.rootState(now: number, start: number, ending: number): (number, number, number)
	local r = Logic.ROOT
	local holdStart, holdEnd = start + r.wrap, ending - r.snap
	local wrap = clamp01((now - start) / r.wrap)
	local arc = if holdEnd > holdStart then clamp01((holdEnd - now) / (holdEnd - holdStart)) else 0
	local snap = clamp01((now - holdEnd) / r.snap)
	return wrap, arc, snap
end
function Logic.visibleLinks(arc: number, n: number): number
	return math.ceil(n * arc - 1e-9)
end

-- What an impact has to play, from the profile's `fx` table and the server's record. Pure data in, data out.
-- plays: { { layers, at = "hit" | "ground" } }; digit = Wager bucket 1..6; badge = Hv; root = Rt (server time).
export type Plan = { plays: { { layers: any, at: string } }, digit: number?, badge: boolean, root: number? }
function Logic.plan(fx: any, attack: { [string]: any }): Plan
	local plays = {}
	local function add(layers: any, at: string)
		if layers then
			table.insert(plays, { layers = layers, at = at })
		end
	end
	local heavy = attack.Hv == true
	add(fx.ground, "ground")
	if heavy and fx.heavy then
		add(fx.heavy.emitters, "hit")
		add(fx.heavy.ground, "ground")
	end
	local wg = attack.Wg
	local bucket: number? = if type(wg) == "number" and fx.roll then math.clamp(math.floor(wg + 0.5), 1, 6) else nil
	if bucket then
		add(fx.roll[bucket], "hit")
	end
	local rt = attack.Rt
	return {
		plays = plays,
		digit = if fx.digit then bucket else nil,
		badge = fx.badge ~= nil and heavy,
		root = if fx.root and type(rt) == "number" then rt else nil,
	}
end

return Logic
