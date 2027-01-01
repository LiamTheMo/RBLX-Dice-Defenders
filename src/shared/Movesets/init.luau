-- Data-driven movesets (docs/MOVESET_FRAMEWORK.md, authoring guide docs/MOVESET_AUTHORING.md). One entry per die id in
-- `Movesets.Dice`, merged from the per-rarity files next to this module (Common, Rare, Epic, Legendary, Mythic, Secret); a die with
-- no entry has only its base attack. This module lives in Shared (not Server) because the pip texts are GENERATED from the same data
-- (Shared/PipText, Shared/PipAbilities) and the client draws them; Server/Config/Movesets re-exports it. The engine is Rules/Moveset. EVERY number lives here (or in Config/Dice for the base attack). A numeric slot takes a number OR a tag name; tags resolve in `Tags` (framework 2.4).
--
-- A move: { id, pip, on, ...trigger fields, ...filters, effects }. A die runs every move whose `pip` <= its pip.
-- The per-rarity files write a die as named slots (hit, skill, merge, ult, bond, evo1, evo2: see "named SLOTS" below); each slot is one move.
--   on      Hit (every shot) | Crit | Kill (this die's killing blow) | Nth (every `every`th shot) | Atk (every `every`th attack)
--           Cd (every `every` seconds, a cd tag) | Lane (an enemy of this lane crosses `at` of the path, once per enemy) | Tap (cast)
--           EVENTS fired by Match (Moveset.Fire), the move's trigger enemy is `target`: Wave (a wave starts) | Clear (a wave is cleared) |
--           Spawn (an enemy spawns on this lane; kinds = {Boss=true} is "boss spawn") | Leak (an enemy of this lane costs a life) |
--           KillA (any enemy of this lane dies) | Summon (this seat summons) | MergeA (this seat merges) | PU (this seat buys a Power Up)
--           Nth / Atk / the events above also take `every` (count) and `phase` (fires when count % every == phase % every, default 0)
--   filters kinds = {Grunt=true}  the target's kind          shot = n  only this shot of a multi-shot attack
--           armed = "Wave"        once per wave (the first Hit of each wave)
--           spend = {key, n}      needs and spends n of a seat flag/charge (see Charge `grant`)
--           cooldown              own cooldown after firing (a cd tag or seconds); for Tap it is the shared cast cooldown
--           after = {id, within, consume}  window stamp: only if this die's move `id` fired within `within` seconds (consume clears it)
--           window = "arise"      only while the seat meter `arise` (an end time, set by the Arise effect) is still running
--   Tap     need = {key, n} meter needed to cast; auto = {enemies, boss, full} when "Auto Ultimate" may cast it by itself
--   evo     1 | 2 (with pip = 7): an evolution row, on only while the seat's die type is at that evolution stage (Rules/Evolution)
--   effects a list run in order; `to` = "target" (the trigger's enemy, default) | "victims" (what the last Dmg hit)
--     Dmg    { shape = Front|Strong|Weak|Rand|All|Zone|Crosser|Target, count, per = "pip", mul (dmg tag), radius, perKey, perMul, spend, self }
--     Repeat { mul }                       hit the trigger's target again for mul x the shot
--     Pierce { count, mul }                the enemies behind the target
--     Charge { key, add, grant = {every, key} }  fill a meter kept on the SEAT (survives merges); grant: +1 flag per `every` charge
--     Haste  { add (buff), secs (dur), stacks }   attack speed on this die
--     Weak   { amount (buff), secs (dur), kinds } the enemy takes more damage from every die, the strongest source wins
--     Slow   { amount (buff), secs (dur) }   Stun { secs (dur) }, non-bosses only
--     Bleed  { dps (dmg tag), secs (dur) }   damage per second as a multiple of the reference hit
--     CritNext { other }                   the next shot (other = the other shot of a multi-shot die) is a guaranteed crit
--     Every effect may carry `evo = 1|2`: it runs only at that evolution stage or higher (a Duel has no evolution, see Rules/Evolution)
--     PctCur / PctMax { shape = All|Front|Target, pct (pct tag), bossMul }  % of the enemy's CURRENT / MAX hp (bosses x bossMul)
--     Gather { shape = Zone|All, radius, frac (frac tag), maxShift }  pulls non-boss enemies of the lane toward the target (Zone) or
--                                          the lane's mean position (All) by `frac` of the gap, at most maxShift studs each
--     Shadow { cap, capEvo, mul, wavesEvo }  a board-free temporary ally: a pip-1 copy of the seat's strongest type (it hits the front
--                                          enemy at `mul` of that die's hit, never merges, never casts, never copied); it ends with the
--                                          wave (Evo: wavesEvo waves). seat.shadows, ticked by Moveset.Tick
--     Arise { secs }                       opens the seat meter `arise` for secs;  ShadowHit { share }  (KillA, window = "arise") a
--                                          shadow hits the FRONT enemy once for share x the dead enemy's max hp (it never chains)
--     MP { cost (mp tag), mate }           pays MP (in summons' worth); mate = true pays the TEAMMATE (Co-op, falls back to you in Solo)
--     Boon { add (buff), secs (dur) }      attack-speed buff on every die of the TEAMMATE (Solo: your own); the strongest wins
--     PipUp { n }                          `n` random dice of the TEAMMATE (Solo: your own, not the caster) gain one pip
--     Duel pressure, run through the griefing budget in Rules/MovesetDuel and a no-op outside a Duel:
--       DLock { n, secs }   DPipDown { n }   DGrunts { n, hpMul }   DSilence { secs }   DDrain { cost (mp tag) }
--       DHaste { amount (buff), secs }   DSwap {}        (no effect deals life damage or removes a die)
local Movesets = {}

Movesets.Tags = {
	dmg = { low = 0.45, med = 1.2, high = 5, burst = 12 }, -- times the reference hit
	buff = { small = 0.10, med = 0.25, big = 0.50 },
	dur = { short = 1.5, mid = 4, long = 9 }, -- seconds
	cd = { quick = 4, mid = 10, long = 20, ult = 45 }, -- seconds
	count = { few = 3, several = 6 },
	pct = { low = 0.015, med = 0.04, high = 0.10 }, -- of the enemy's current or max hp
	share = { low = 0.02, med = 0.05, high = 0.10 }, -- of the dead enemy's max hp (Arise shadows)
	frac = { small = 0.35, med = 0.6, big = 1 }, -- of the gap closed by Gather
	mp = { tiny = 0.5, small = 2, big = 5 }, -- summons' worth of MP
}

-- Duel griefing budget (framework 5.3), read by Rules/MovesetDuel: one number each.
Movesets.Pressure = {
	Immunity = 3, -- seconds a seat is immune to the same kind of move after it ends
	Window = 10, -- seconds of the uptime window
	Cap = 0.3, -- timed moves may cover at most this share of any Window
	MinSecs = 0.5, -- a timed move with less budget left than this is dropped
	Gain = 1, -- meter added per move taken
	Decay = 0.15, -- meter lost per second
	HalveAt = 3, -- at this meter or more a move is halved
	MaxHaste = 0.5, -- the largest enemy speed gain a move may give
}

-- Shared by every die: the least time between two taps of one seat (framework 5.3) and the Auto Ultimate policy.
Movesets.CastGap = 2
Movesets.MaxMarkerIds = 12 -- victims listed on a marker record (client info)
Movesets.MaxMarkerHits = 24 -- enemies a marker names the damage of (the rest only lose their bar at once)
Movesets.AutoUlt = { Default = "Default", Values = { "Default", "On", "Off" } } -- Default = on in Solo / Co-op, off in Duel

-- Phase 3 vocabulary (all data-driven, see docs/MOVESET_AUTHORING.md for every field):
--   on      Passive (a permanent stat row: dmg, spd, vs = {Kind = +frac}, who, when, pu)  Merged (this die is merged into / consumed)
--           Ally (Co-op teammate did `of` = Summon|MergeA|KillA|PU|Cast)  Opp (the Duel opponent did `of`)
--   filters chance = 0.25 (random gate)  streak = n (n hits in a row on one enemy)  when = {Row|Col|Board = true, Types = n, Alone = true, Slowed|Burning|Poisoned = true, Marked = n}
--   Tap     pick = "Enemy" | "Cell" | "Cells" | "Row" (cast takes a validated choice, framework "tap + pick")
--   effects Freeze Root Seal Link Curse Exec Pull Burn Poison Zone (ground zone) Emp Recoil Free Life Pip Spawn Swap Rotate Morph Wild
--           Reset Mimic; Haste / Emp take `who` (Self|Nei|Row|Col|All|Rand|High|Mate|Trig); Dmg gains shapes Chain Behind Pick Linked
--   Passive  `per = "Same" | "Empty" | "Types"` with `max`: the row counts once for every other die of its type / empty cell / different type
--   effects Eat { pip, key, add, must }  removes the seat's lowest other die of at most `pip` pips: +add on the meter `key`; must = no food, no cast
--           Remold                         the highest die without a partner takes the type of another die with its pips (a pair to merge)
--           Spawn { own = true }           the free die is a copy of the caster's type
-- The pip a Tap works from: its own row, one tier earlier for each evolution of the die (a permanent payoff of evolving).
function Movesets.TapPip(move, stage: number?): number
	return math.max(1, move.pip - 2 * (stage or 0))
end

local PipRarities = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Exclusive", "Secret" }

Movesets.Rarities = table.freeze(PipRarities)
Movesets.MaxZones = 6 -- ground zones one seat may have at once (the oldest ends first)
Movesets.ZoneTick = 0.5 -- seconds between two ticks of a ground zone

-- A die's entry has named SLOTS, each one ability with one short line (`txt`) a player reads:
--   hit    { txt, aoe }   the base attack (its numbers live in Config/Dice)        skill   on from pip 1
--   merge  what merging two of this die does (Solo / Co-op): the dice act with the pips they had; an effect with perPip = "dmg" | "dur" |
--          "pct" grows with them; `name` is called out on the board      ult   the Tap, from pip 3
--   bond   a Passive while another die is on the board (when = { With = id })        evo1 / evo2   on once the die is evolved
--   extra  moves without a line of their own (they are what `hit` describes)
-- A slot without effects (`skill = { txt = ... }`) describes a rule that lives elsewhere (Config/Dice, Board).
Movesets.Slots = table.freeze({ "skill", "merge", "ult", "bond", "evo1", "evo2" })
local SLOT_DEFAULTS = {
	skill = {},
	merge = { on = "Merged", pvePair = true },
	ult = { on = "Tap", pip = 3, cooldown = 45, auto = { enemies = 6, boss = true } },
	bond = { on = "Passive" },
	evo1 = { evo = 1, pip = 7 },
	evo2 = { evo = 2, pip = 7 },
}

-- True when a slot reaches many enemies at once (the AOE tag of its row).
function Movesets.IsAoe(move): boolean
	for _, e in move.effects or {} do
		local wide = (e.count or 0) >= 3 and (e.spread or e.shape == "Rand" or e.shape == "Behind" or e.fx == "Pierce")
		if wide or e.shape == "All" or e.shape == "Zone" or e.shape == "Chain" or e.fx == "Zone" or e.to == "all" then
			return true
		end
	end
	return move.aoe == true
end

-- Prepares one entry (idempotent; the engine also calls it for an entry a spec injects): the slots become the move list, and
-- `passives` (Passive rows) and `hasEvo` (an Evo row or Evo effect) are cached.
function Movesets.Normalize(def)
	if def.ready then
		return def
	end
	def.ready, def.passives, def.hasEvo = true, {}, false
	if def.hit then
		def.hit.extra = def.extra -- its text names their numbers ({x1.fx1.mul:pct})
	end
	if def.moves == nil then
		def.moves = {}
		for _, move in def.extra or {} do
			move.pip = 1
			table.insert(def.moves, move)
		end
		for _, slot in Movesets.Slots do
			local move = def[slot]
			if move and (move.effects or slot == "bond") then
				for k, v in SLOT_DEFAULTS[slot] do
					move[k] = if move[k] == nil then v else move[k]
				end
				move.pip = move.pip or 1
				table.insert(def.moves, move)
			end
		end
	end
	for _, move in def.moves do
		if move.on == "Passive" then
			table.insert(def.passives, move)
		end
		if move.evo then
			def.hasEvo = true
		end
		for _, e in move.effects or {} do
			if e.evo then
				def.hasEvo = true
			end
		end
	end
	return def
end

Movesets.Dice = {}
for _, rarity in PipRarities do
	for id, def in require(script[rarity]) do
		Movesets.Dice[id] = Movesets.Normalize(def)
	end
end

return Movesets
