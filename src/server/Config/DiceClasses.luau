-- Class scaling: what each die's ability numbers are at a given class (class = level + the rarity's offset, see
-- Config/Progression). Every die starts at its rarity's start class, where these equal the plain Config/Dice values,
-- and a function here returns only the top-level keys that change with class; View merges them over the base entry.
-- Ramps are linear from the die's start class (so "per class" below = per class above the start); step thresholds are
-- "from class N". All numbers are the owner's class table (2026-11-27). Damage growth is separate (Progression.DamageMul).
local Dice = require(script.Parent.Dice)

local DiceClasses = {}

-- n at `from` rising by `per` each class above `start`.
local function ramp(class: number, start: number, from: number, per: number): number
	return from + per * (class - start)
end

-- value of the highest threshold class <= `class`: pick(c, 6, { { 5, 5 }, { 10, 4 }, { 15, 3 } }).
local function pick(class: number, base: number, steps: { { number } }): number
	local value = base
	for _, step in steps do
		if class >= step[1] then
			value = step[2]
		end
	end
	return value
end

local scale = {
	C01 = function(c)
		return { vsKind = { Grunt = ramp(c, 1, 1.05, 0.01) } }
	end,
	C02 = function(c)
		return { procEvery = pick(c, 6, { { 5, 5 }, { 10, 4 }, { 15, 3 } }) }
	end,
	C03 = function(c)
		return { vsArmored = ramp(c, 1, 1.12, 0.02) }
	end,
	C04 = function(c)
		return { diffChance = ramp(c, 1, 0.5, 0.5 / 14) } -- 50% at class 1 to 100% at class 15
	end,
	-- C05 (Longshot) has no class scaling: its spec says "no bonus and no status" (the ability is the Strongest target choice).
	C06 = function(c)
		return { slow = ramp(c, 1, 0.15, 0.01), slowDuration = ramp(c, 1, 1.5, 0.05) }
	end,
	C07 = function(c)
		return { chainEvery = pick(c, 4, { { 8, 3 }, { 15, 2 } }) }
	end,
	-- C14..XC11 ramps are *tune* guesses (no owner class table yet): about +20-45% on the perk by class 15.
	C14 = function(c)
		local bonus = ramp(c, 1, 1.6, 0.02)
		return { vsKind = { Brute = bonus, Boss = bonus } }
	end,
	C15 = function(c)
		local wager = table.clone(Dice.Types.C15.wager)
		wager.min = ramp(c, 1, 0.4, 0.02)
		return { wager = wager }
	end,
	XC10 = function(c)
		local root = table.clone(Dice.Types.XC10.root)
		root.chance = ramp(c, 1, 0.08, 0.005)
		return { root = root }
	end,
	XC11 = function(c)
		local splash = table.clone(Dice.Types.XC11.splash)
		splash.mul = ramp(c, 1, 0.5, 0.02)
		return { splash = splash }
	end,
	R05 = function(c)
		return {
			slowChance = ramp(c, 3, 0.20, 0.015),
			freezeEvery = pick(c, 8, { { 7, 7 }, { 11, 6 }, { 15, 5 } }),
		}
	end,
	XR02 = function(c)
		local cascade = { 0.9, 0.4, 0.2 } -- front, then the enemies behind it: 2 chained, 3 from class 9, 4 from class 15
		if c >= 9 then
			table.insert(cascade, 0.1)
		end
		if c >= 15 then
			table.insert(cascade, 0.05)
		end
		return { cascade = cascade }
	end,
	R04 = function(c)
		return { shots = pick(c, 3, { { 10, 4 }, { 15, 5 } }) }
	end,
	R06 = function(c)
		return {
			poison = {
				dps = 75,
				duration = ramp(c, 3, 4, 0.1),
				maxStacks = pick(c, 4, { { 7, 5 }, { 11, 6 }, { 15, 7 } }),
			},
		}
	end,
	XR05 = function(c)
		local aura = Dice.Types.XR05.aura
		return { aura = { base = ramp(c, 3, aura.base, 0.005), perPip = aura.perPip, perTier = aura.perTier } }
	end,
	-- R01 / R02 had no owner class table (new dice): tune guesses, Rare class 3..15. Hex perStack is read from Dice.Types by Rules/NewDice/Rares, so
	-- only the stack cap grows; Tithe's killMp comes through the class view.
	R01 = function(c)
		local mark = table.clone(Dice.Types.R01.mark)
		mark.maxStacks = pick(c, 3, { { 11, 4 } })
		return { mark = mark }
	end,
	R02 = function(c)
		return { killMp = ramp(c, 3, 0.25, 0.01) }
	end,
	E04 = function(c)
		return {
			burn = { dps = 375, duration = ramp(c, 5, 3, 0.1) },
			detonate = { every = pick(c, 6, { { 11, 5 }, { 15, 4 } }), radius = ramp(c, 5, 10, 0.5) },
		}
	end,
	-- E11..XE14 ramps are *tune* guesses (no owner class table yet), Epic class 5..15.
	E11 = function(c)
		local p = table.clone(Dice.Types.E11.pctHit)
		p.pct = ramp(c, 5, 0.03, 0.002)
		return { pctHit = p }
	end,
	XE12 = function(c)
		return { tether = { count = 3, share = ramp(c, 5, 0.3, 0.01) } }
	end,
	XE13 = function(c)
		local mint = table.clone(Dice.Types.XE13.mint)
		mint.every = pick(c, 10, { { 11, 9 }, { 15, 8 } })
		return { mint = mint }
	end,
	XE14 = function(c)
		local surge = table.clone(Dice.Types.XE14.surge)
		surge.speed = ramp(c, 5, 0.5, 0.01)
		return { surge = surge }
	end,
	E07 = function(c)
		local pull = Dice.Types.E07.pull
		return {
			pull = {
				every = pick(c, 7, { { 15, 5.5 } }),
				count = pick(c, 5, { { 15, 8 } }),
				back = ramp(c, 5, 0.12, 0.004),
				bossSlow = pull.bossSlow,
				bossSlowFor = pull.bossSlowFor,
			},
		}
	end,
	L07 = function(c)
		local rift = table.clone(Dice.Types.L07.rift)
		rift.every = pick(c, 10, { { 15, 7 } })
		rift.radius = ramp(c, 7, 18, 1)
		rift.rewindEvery = pick(c, 3, { { 12, 2 } })
		rift.maxRewinds = pick(c, 3, { { 15, 4 } })
		return { rift = rift }
	end,
	XL02 = function(c)
		return { forge = { every = pick(c, 4, { { 11, 3 }, { 15, 2 } }), gap = pick(c, 5, { { 15, 3 } }) } }
	end,
	-- XL07..XL11 ramps are *tune* guesses (no owner class table yet), Legendary class 7..15.
	XL07 = function(c)
		local p = table.clone(Dice.Types.XL07.pctHit)
		p.pct = ramp(c, 7, p.pct, 0.001)
		return { pctHit = p }
	end,
	XL08 = function(c)
		local g = table.clone(Dice.Types.XL08.growth)
		g.perWave = ramp(c, 7, g.perWave, 0.001)
		return { growth = g }
	end,
	XL09 = function(c)
		local link = table.clone(Dice.Types.XL09.link)
		link.share = ramp(c, 7, link.share, 0.01)
		return { link = link }
	end,
	XL10 = function(c)
		local relay = table.clone(Dice.Types.XL10.relay)
		relay.every = pick(c, relay.every, { { 11, 11 }, { 15, 10 } })
		return { relay = relay }
	end,
	XL11 = function(c)
		local vault = table.clone(Dice.Types.XL11.vault)
		vault.interest = ramp(c, 7, vault.interest, 0.003)
		return { vault = vault }
	end,
	-- L04..XL06 / XM03..XM05 (*tune* guesses): the fill bonuses rise with class, the Mythic effects by step.
	L04 = function(c)
		local fill = table.clone(Dice.Types.L04.rowFill)
		fill.bonus = ramp(c, 7, fill.bonus, 0.02)
		return { rowFill = fill }
	end,
	XL04 = function(c)
		local fill = table.clone(Dice.Types.XL04.colFill)
		fill.bonus = ramp(c, 7, fill.bonus, 0.05)
		return { colFill = fill }
	end,
	XL05 = function(c)
		local fill = table.clone(Dice.Types.XL05.boardFill)
		fill.bonus = ramp(c, 7, fill.bonus, 0.03)
		return { boardFill = fill }
	end,
	XL06 = function(c)
		local v = table.clone(Dice.Types.XL06.variety)
		v.perType = ramp(c, 7, v.perType, 0.005)
		return { variety = v }
	end,
	XM03 = function(c)
		local g = table.clone(Dice.Types.XM03.gavel) -- the co-op stacks (15% / 7.5% per merge, cap 100) do not grow with class
		g.locks = pick(c, 2, { { 12, 3 } })
		g.lockFor = pick(c, 5, { { 12, 6 }, { 15, 7 } })
		return { gavel = g }
	end,
	XM04 = function(c)
		return { harlequin = { dice = pick(c, 2, { { 12, 3 } }), coopPips = pick(c, 2, { { 12, 3 } }) } }
	end,
	XM05 = function(c)
		return { marauder = { grunts = pick(c, 6, { { 12, 8 }, { 15, 10 } }), coopMp = pick(c, 2, { { 12, 3 } }) } }
	end,
	XS01 = function(c)
		local fire = table.clone(Dice.Types.XS01.wyrmfire)
		fire.every = pick(c, 10, { { 15, 9 } })
		fire.pct = ramp(c, 11, 0.02, 0.0005)
		return { pierce = 5, wyrmfire = fire }
	end,
	-- XM02/XS02 ramps are *tune* guesses (no owner class table yet): +1% Eclipse bonus, +0.5% Doomsday chunk per class.
	XM02 = function(c)
		local eclipse = table.clone(Dice.Types.XM02.eclipse)
		eclipse.bonus = ramp(c, 9, 0.5, 0.01)
		return { eclipse = eclipse }
	end,
	XS02 = function(c)
		local doom = table.clone(Dice.Types.XS02.doom)
		doom.pct = ramp(c, 11, 0.10, 0.005)
		return { doom = doom }
	end,
}

local cache = {}

-- The die's config at `class` (the plain entry for a die without class scaling). Cached; treat as read-only.
function DiceClasses.View(typeId: string, class: number)
	local base = Dice.Types[typeId]
	local make = scale[typeId]
	if make == nil then
		return base
	end
	local perDie = cache[typeId]
	if perDie == nil then
		perDie = {}
		cache[typeId] = perDie
	end
	local view = perDie[class]
	if view == nil then
		view = table.clone(base)
		for key, value in make(class) do
			view[key] = value
		end
		perDie[class] = view
	end
	return view
end

-- The ability numbers the Bag shows for a die at `class` (and the green "+N" an UPGRADE adds): { { Label, Value, Suffix? } }
-- in display order. `damageMul` is the level's hit-damage multiplier (Needle's flat bonus grows with it).
local function pct(fraction: number): number
	return math.floor(fraction * 1000 + 0.5) / 10
end

local function hundredth(n: number): number
	return math.floor(n * 100 + 0.5) / 100
end

local function tenth(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

local shown = {
	C01 = function(v)
		return { { "Damage Bonus", pct(v.vsKind.Grunt - 1), "%" } }
	end,
	C02 = function(v, mul)
		return {
			{ "Boost Every", v.procEvery, " hits" },
			{ "Boost Damage", math.floor(v.procFlat * mul + 1e-9) },
		}
	end,
	C03 = function(v)
		return { { "Armor Bonus", pct(v.vsArmored - 1), "%" } }
	end,
	C06 = function(v)
		return { { "Slow Chance", pct(v.slow), "%" }, { "Slow Time", hundredth(v.slowDuration), "s" } }
	end,
	C07 = function(v)
		return { { "Chain Every", v.chainEvery, " hits" } }
	end,
	C14 = function(v)
		return { { "Brute/Boss Bonus", pct(v.vsKind.Brute - 1), "%" } }
	end,
	C15 = function(v)
		return { { "Min Roll", pct(v.wager.min), "%" }, { "Max Roll", pct(v.wager.max), "%" } }
	end,
	XC10 = function(v)
		return { { "Root Chance", pct(v.root.chance), "%" }, { "Root Time", tenth(v.root.duration), "s" } }
	end,
	XC11 = function(v)
		return { { "Splash", pct(v.splash.mul), "%" }, { "Splash Radius", v.splash.radius } }
	end,
	R05 = function(v)
		return { { "Slow Chance", pct(v.slowChance), "%" }, { "Freeze Every", v.freezeEvery, " hits" } }
	end,
	XR02 = function(v)
		return { { "Chained Enemies", #v.cascade - 1 } }
	end,
	R04 = function(v)
		return { { "Bolts", v.shots } }
	end,
	R06 = function(v)
		return { { "Max Stacks", v.poison.maxStacks }, { "Poison Time", tenth(v.poison.duration), "s" } }
	end,
	XR05 = function(v)
		return { { "Aura", pct(v.aura.base), "%" } }
	end,
	R01 = function(v)
		return { { "Max Stacks", v.mark.maxStacks }, { "Per Stack", pct(v.mark.perStack), "%" } }
	end,
	R02 = function(v)
		return { { "Kill MP Bonus", pct(v.killMp), "%" } }
	end,
	E04 = function(v)
		return {
			{ "Burn Time", tenth(v.burn.duration), "s" },
			{ "Burst Every", v.detonate.every, "s" },
			{ "Burst Radius", tenth(v.detonate.radius) },
		}
	end,
	E11 = function(v)
		return { { "Chunk", pct(v.pctHit.pct), "%" }, { "Chunk Every", v.pctHit.every, " hits" } }
	end,
	XE12 = function(v)
		return { { "Shared", pct(v.tether.share), "%" }, { "Linked", v.tether.count } }
	end,
	XE13 = function(v)
		return { { "MP Every", v.mint.every, "s" }, { "MP", v.mint.mp } }
	end,
	XE14 = function(v)
		return { { "Zap Every", v.surge.every, "s" }, { "Attack Speed", pct(v.surge.speed), "%" } }
	end,
	E07 = function(v)
		return {
			{ "Pull Every", v.pull.every, "s" },
			{ "Pulled", v.pull.count },
			{ "Pull Back", pct(v.pull.back), "%" },
		}
	end,
	L07 = function(v)
		return {
			{ "Rift Every", v.rift.every, "s" },
			{ "Rift Radius", v.rift.radius },
			{ "Rewind Every", v.rift.rewindEvery, " rifts" },
			{ "Max Rewinds", v.rift.maxRewinds },
		}
	end,
	XL02 = function(v)
		return { { "Free Die Every", v.forge.every, " merges" }, { "Free Die Gap", v.forge.gap, "s" } }
	end,
	XL07 = function(v)
		return { { "Hit Chunk", pct(v.pctHit.pct), "% HP" }, { "Chunk Every", v.pctHit.every, " hits" } }
	end,
	XL08 = function(v)
		return { { "Growth", pct(v.growth.perWave), "%/wave" } }
	end,
	XL09 = function(v)
		return { { "Linked", v.link.count }, { "Shared", pct(v.link.share), "%" } }
	end,
	XL10 = function(v)
		return { { "Relay Every", v.relay.every, "s" } }
	end,
	XL11 = function(v)
		return { { "MP Bonus", pct(v.vault.interest), "%" }, { "Power Up Discount", pct(v.vault.powerUpDiscount), "%" } }
	end,
	L04 = function(v)
		return { { "Row Bonus", pct(v.rowFill.bonus), "%" } }
	end,
	XL04 = function(v)
		return { { "Column Bonus vs Bosses", pct(v.colFill.bonus), "%" } }
	end,
	XL05 = function(v)
		return { { "Full Board Bonus", pct(v.boardFill.bonus), "%" } }
	end,
	XL06 = function(v)
		return { { "Per Die Type", pct(v.variety.perType), "%" }, { "Max Types", v.variety.max } }
	end,
	XM03 = function(v)
		return {
			{ "Duel Locks", v.gavel.locks },
			{ "Lock Time", v.gavel.lockFor, "s" },
			{ "Merge Damage", pct(v.gavel.coopBonus), "%" },
			{ "Merge Speed", pct(v.gavel.coopSpeed), "%" },
			{ "Merge Cap", v.gavel.cap },
		}
	end,
	XM04 = function(v)
		return { { "Duel Targets", v.harlequin.dice }, { "Co-op Pips", "1-" .. v.harlequin.coopPips } }
	end,
	XM05 = function(v)
		return { { "Duel Grunts", v.marauder.grunts }, { "Co-op MP", v.marauder.coopMp, " Summons" } }
	end,
	M04 = function(v)
		return {
			{ "Solo Damage", v.singularity.damage, "x" },
			{ "Solo Speed", 1 + v.singularity.speed, "x" },
			{ "Solo Crit", v.singularity.critDamage * v.singularity.damage, "x" },
		}
	end,
	XS01 = function(v)
		return {
			{ "Pierce", v.pierce },
			{ "Wyrmfire Every", v.wyrmfire.every, "s" },
			{ "Wyrmfire Burn", math.floor(v.wyrmfire.pct * 10000 + 0.5) / 100, "%/s" },
			{ "Burn Duration", v.wyrmfire.duration, "s" },
		}
	end,
	XM02 = function(v)
		return {
			{ "Damage", hundredth(1 + v.eclipse.bonus), "x" },
			{ "Boss Damage", hundredth(1 + v.eclipse.bossBonus), "x" },
		}
	end,
	XS02 = function(v)
		return { { "Chunk", pct(v.doom.pct), "%" }, { "Boss Chunk", pct(v.doom.bossPct), "%" } }
	end,
}

function DiceClasses.Stats(typeId: string, class: number, damageMul: number?)
	local show = shown[typeId]
	if show == nil then
		return {}
	end
	return show(DiceClasses.View(typeId, class), damageMul or 1)
end

return table.freeze(DiceClasses)
