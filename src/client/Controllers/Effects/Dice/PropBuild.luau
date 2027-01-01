--!strict
-- Builds a die's whole schema-2 effect profile from modelled props (tools/dice_props/<ID>.py -> PropMeshes) and one small particle set
-- in the die's own colours. Profiles/<ID>.luau holds nothing but this definition (guide: docs/DICE_PROPS.md):
--   PropBuild.die({ id, name, palette = { hot, mid, cool }, muzzleOffset?, moveBeats,
--     fx = { chip = sprite of the flying bits, star = sprite of the flash, mote = second idle sprite (Legendary and up) },
--     ability = { ability beat names in order }, (indexes: moveBeats, DiceMoves)
--     extra = { gameplay fields DiceWiring reads off the profile }?,
--     beats = { idle, summon, merge, flight, hit, <every ability name> = Plan, status = { start, loop, stop = Plan }? } })
--   Plan = { { track, mesh key, motion, { tier, role = "CORE", anchor, neon = false, ribbon = { width, life } }? } ...,
--     seconds = beat length, loop = true?, kind = "lane" | "aim" | "flight" (PropMotion.clip; an ability "aim" flies from the die: DiceMoves from = "die"),
--     at = moment of the flash and the burst (0..1, default 0.3), fx = "burst" | "rise" | "pull" | "fall" | "none",
--     y = height of the flash and the burst, add = { more layers } }
-- Particles fill what the rarity's layer and role caps leave free after the props. Low quality keeps the first two "low" layers.
local B = require(script.Parent.W1CommonsBuild)
local G = require(script.Parent.W1GrandBuild)
local Logic = require(script.Parent.DiceVfxLogic)
local M = require(script.Parent.MythicBuild)
local Motion = require(script.Parent.PropMotion)

local PropBuild = {}
local clips: { [string]: any } = {}

-- Per rarity: bits in a burst, idle bits per second, flash size in studs, idle flare every n seconds.
local GRADE: { [string]: { chips: number, idle: number, flash: number, flare: number? } } = {
	C = { chips = 6, idle = 2, flash = 3.4 },
	R = { chips = 7, idle = 3, flash = 3.8 },
	E = { chips = 9, idle = 4, flash = 4.4 },
	L = { chips = 11, idle = 5, flash = 5 },
	M = { chips = 13, idle = 7, flash = 5.6, flare = 9 },
	S = { chips = 15, idle = 9, flash = 6.2, flare = 8 },
}

-- Floating label for a plan's `add`: ctx.badgeText (a server value) when the wiring passes one, else the fixed text.
function PropBuild.label(id: string, ms: number, text: string?, color: string, anchor: string?, rise: number?): any
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "low",
		start_ms = 0,
		dur_ms = ms,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.4, rise or 1.6, 2.4 },
		count = 0,
		anchor = anchor,
		text = text,
	}
end

function PropBuild.die(def: any): any
	local id, rarity, plans = def.id, def.id:sub(1, 1), def.beats
	local grade, fx = GRADE[rarity], def.fx
	local p = def.palette
	local ramp, hot = { p.hot, p.mid, p.cool }, { "#FFFFFF", p.hot, p.mid }
	local maxRoles = Logic.ROLE_CAPS[rarity][1]
	local maxLayers = Logic.CAPS[rarity].layers

	-- Adds `extra` in order while the caps allow it.
	local function fill(layers: { any }, extra: { any })
		local roles, n = {}, 0
		for _, l in layers do
			n += if roles[l.role] then 0 else 1
			roles[l.role] = true
		end
		for _, l in extra do
			if #layers < maxLayers and (roles[l.role] or n < maxRoles) then
				n += if roles[l.role] then 0 else 1
				roles[l.role] = true
				table.insert(layers, l)
			end
		end
	end

	local function flash(name: string, ms: number, size: number, y: number?, anchor: string?)
		return G.pop(name .. "_flash", "FLASH", fx.star, "low", ms, 240, size, hot, size * 0.35, {
			att_offset = { 0, y or 0.8, 0 },
			rot = { -25, 25 },
			anchor = anchor,
		})
	end
	local function chips(name: string, style: string, ms: number, count: number, y: number?, anchor: string?)
		local o: { [string]: any } = {
			count = count,
			lifetime = 0.55,
			rot_speed = { -160, 160 },
			size_start = 0.35,
			neon = true,
			anchor = anchor,
		}
		if style == "pull" then
			o.speed_range, o.shape, o.shape_style, o.shape_in_out = { 6, 10 }, "Sphere", "Surface", "Inward"
		else
			o.speed_range, o.drag = { 9, 19 }, 4
			o.spread = if style == "burst" then 180 else 35
			o.emit_dir = if style == "rise" then "Top" elseif style == "fall" then "Bottom" else nil
		end
		o.att_offset = { 0, y or (if style == "fall" then 4 elseif style == "rise" then -1.4 else 0.6), 0 }
		return B.em(name .. "_chips", "SPARKS", fx.chip, "full", ms, 550, 0.8, ramp, "easeOut", "linearOut", o)
	end
	local function stream(name: string, tex: string, rate: number, y: number, anchor: string?)
		return M.stream(name, "SPARKS", tex, "full", 0.9, ramp, rate, 1.4, 1.8, {
			spread = 110,
			rot_speed = { -90, 90 },
			att_offset = { 0, y, 0 },
			anchor = anchor,
		})
	end

	-- The beat of a plan: its props with their clip, then the particles.
	local function build(name: string, plan: any, extra: (number) -> { any }, k: number?): any
		local ms = math.round((plan.seconds or 2) * 1000)
		local beat: any = { dur_ms = ms, loop = plan.loop, layers = {}, clip = ("%s_prop_%s"):format(id, name) }
		local tracks, trails = {}, {}
		for _, t in ipairs(plan) do
			local track, o = t[1], table.clone(t[4] or {})
			local ribbon, tier = o.ribbon, o.tier or "low"
			o.ribbon, o.tier = nil, nil
			o.hold = plan.loop
			tracks[track] = { t[2], if k then Motion.scaled(t[3], k) else t[3] }
			table.insert(beat.layers, M.prop("prop_" .. name, track, o.role or "CORE", t[2], tier, ms, o))
			if ribbon then
				table.insert(trails, M.ribbon("prop_" .. name, track, p.hot, p.mid, ribbon[1], ribbon[2], ms))
			end
		end
		table.move(trails, 1, #trails, #beat.layers + 1, beat.layers)
		clips[beat.clip] = Motion.clip(ms / 1000, plan.loop == true, tracks, plan.kind)
		for _, l in plan.add or {} do -- cloned: a hit plan is built three times and layer ids are unique per die
			local own = table.clone(l)
			own.id = name .. "_" .. l.id
			fill(beat.layers, { own })
		end
		fill(beat.layers, extra(ms))
		local low = 0
		for _, l in beat.layers do
			if l.tier ~= "full" and l.role ~= "FLASH" then
				low += 1
				l.tier = if low > 2 then "full" else l.tier
			end
			if not plan.loop then
				beat.dur_ms = math.max(beat.dur_ms, l.start_ms + l.dur_ms)
			end
		end
		return beat
	end
	-- A one-shot or held ability / status beat.
	local function act(name: string, plan: any): any
		local style = plan.fx or "burst"
		local beat = build(name, plan, function(ms)
			if style == "none" then
				return {}
			elseif plan.loop then
				return {
					stream(
						name .. "_bits",
						fx.chip,
						grade.idle * 1.5,
						plan.y or 0,
						if plan[1][4] then plan[1][4].anchor else nil
					),
				}
			end
			local late = if plan.kind == "aim" then ms else ms - 550 -- a flight bursts where it arrives
			local at = math.round(math.max(0, math.min(ms * (plan.at or 0.3), late)))
			local anchor = if plan.kind == "lane" then "enemy" else nil -- it runs to the target: the blow is there, not at the die
			return {
				flash(name, at, grade.flash, plan.y, anchor),
				chips(name, style, at, grade.chips, plan.y, anchor),
			}
		end)
		beat.impact_ms = if plan.loop then nil else math.round((plan.seconds or 2) * 1000 * (plan.at or 0.3))
		return beat
	end

	plans.idle.loop, plans.idle.seconds = true, plans.idle.seconds or 6
	local idle = build("idle", plans.idle, function()
		local out = { stream("idle_bits", fx.chip, grade.idle, 0.8) }
		if grade.flare then
			table.insert(out, M.pool("idle_pool", 9, { p.mid, p.cool, p.cool }))
		end
		if fx.mote and maxLayers > 5 then
			table.insert(out, 1, stream("idle_motes", fx.mote, grade.idle * 0.6, 1.8))
		end
		return out
	end)
	idle.dur_ms = 2000 -- the emitters' loop; the clip keeps its own length
	if grade.flare then
		idle.flare = { every = grade.flare, beat = { flash("idle_flare", 0, grade.flash, 3.4) } }
	end

	local flight = build("flight", plans.flight, function()
		return {
			-- first: keeps the shot visible when a busy board has no clip slot left
			G.pop(
				"fl_glow",
				"CORE",
				"SoftGlow",
				"full",
				0,
				400,
				1.7,
				ramp,
				1.7,
				{ lifetime = 0.3, rate = 18, locked_to_part = true }
			),
			B.flightRibbon("fl", { p.hot, p.mid }, 0.7),
			B.em("fl_bits", "SPARKS", fx.chip, "full", 0, 400, 0.45, ramp, "linearOut", "linearOut", {
				rate = 14,
				lifetime = 0.35,
				speed = 1,
				spread = 40,
				neon = true,
			}),
		}
	end)

	flight.dur_ms = math.round(plans.flight.seconds * 1000)
	for _, l in flight.layers do
		l.dur_ms = math.min(l.dur_ms, flight.dur_ms)
	end

	local hit = {}
	for variant, k in { normal = 1, heavy = 1.25, boss = 1.7 } do
		local name = "hit_" .. variant
		hit[variant] = build(name, plans.hit, function()
			return { flash(name, 0, grade.flash * 0.75 * k), chips(name, "burst", 0, math.round(grade.chips * 0.6 * k)) }
		end, k)
	end

	local ability = {}
	for i, name in def.ability do
		ability[i] = act(name, assert(plans[name], id .. " has no plan for " .. name))
		ability[i].name = name
	end
	local status
	if plans.status then
		status = {}
		for stage, plan in plans.status do
			status[stage] = act("status_" .. stage, plan)
		end
	end

	local profile: any = {
		schema = 2,
		id = id,
		name = def.name,
		palette = p,
		muzzleOffset = def.muzzleOffset,
		moveBeats = def.moveBeats,
		beats = {
			idle = idle,
			fire = M.fire("fire", ramp, fx.chip, def.muzzleOffset or { 0, 1.2, -2 }),
			flight = flight,
			summon = build("summon", plans.summon, function(ms)
				return {
					M.shaft("summon_shaft", "full", 0, math.min(900, ms), 14, ramp, Motion.FLOOR),
					flash("summon", math.round(ms * 0.35), grade.flash),
					chips("summon", "rise", math.round(ms * 0.3), grade.chips),
				}
			end),
			merge = build("merge", plans.merge, function(ms)
				local at = math.round(ms * (plans.merge.at or 0.45))
				return { flash("merge", at, grade.flash * 1.2), chips("merge", "burst", at, grade.chips) }
			end),
			hit = hit,
			ability = ability,
			status = status,
		},
	}
	for field, v in def.extra or {} do -- values and functions DiceWiring reads off the profile (bossSlowMs, chunkFraction ...)
		profile[field] = v
	end
	return profile
end

function PropBuild.get(key: string): any?
	return clips[key]
end

return PropBuild
