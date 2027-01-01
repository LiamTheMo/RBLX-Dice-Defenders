-- Pure match simulation (docs/GDD.md). No Roblox services: the caller passes
-- the clock (`now`) and a Random. Intents (TrySummon/TryMerge) validate fully before
-- mutating. All MP changes go through Economy.
--
-- Outbox: state.out = { S, H, R, F, A, dirty }. Match.TakeOut drains it for the
-- Enemies push; `dirty` flags that the State snapshot changed.
--
-- Time: Step simulates at most Balance.MaxStep seconds per call, so state.lastNow is
-- a virtual clock that trails `now` after a hitch (never jumps).
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Stages = require(script.Parent.Parent.Config.Stages)
local ChallengeConfig = require(script.Parent.Parent.Config.Challenges)
local DiceClasses = require(script.Parent.Parent.Config.DiceClasses)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)
local Progression = require(script.Parent.Parent.Config.Progression)
local CoopWaves = require(script.Parent.Parent.Config.CoopWaves)
local Enemies = require(script.Parent.Parent.Config.Enemies)
local Board = require(script.Parent.Board)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local ProjectileFlight = require(game:GetService("ReplicatedStorage").Shared.ProjectileFlight)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local BossAbilities = require(script.Parent.BossAbilities)
local BossPrims = require(script.Parent.BossPrims)
local Burn = require(script.Parent.Burn)
local RaidFight = require(script.Parent.RaidFight)
local RaidPlay = require(script.Parent.RaidPlay)
local RaidTravel = require(script.Parent.RaidTravel)
local Quests = require(script.Parent.Quests)
local Abilities = require(script.Parent.Abilities)
local StatusStamps = require(script.Parent.StatusStamps)
local Moveset = require(script.Parent.Moveset)
local MovesetData = require(script.Parent.Parent.Config.Movesets)

local Match = {}

local moveEnv: any -- Rules/Moveset's view of Match; assigned above attack() once damage and updateEnemy exist

local RESULTS = { Lost = true, Aborted = true, Error = true, Duel = true, Cleared = true } -- Cleared: a stage run reached its clear wave
-- Every die of the 62-die roster draws a projectile on its shots (Commons always did; the old per-id list covered every other rarity).
local FEATURED_VFX = setmetatable({}, {
	__index = function(_, id)
		return Dice.Types[id] ~= nil
	end,
})

local function newOut()
	return { S = {}, H = {}, R = {}, F = {}, A = {}, Hidx = {}, dirty = false }
end

local function newSeat(
	deck: { string },
	critBonus: number?,
	levels: { [string]: number }?,
	traits: { [string]: string }?
)
	return {
		deck = table.clone(deck),
		critBonus = critBonus or 0, -- crit damage percent from this player's die levels
		levels = levels or {}, -- this player's die levels by type id (a missing die plays at level 1)
		traits = traits or {}, -- this player's dice traits by type id (Trait Reroll): a damage and an attack-speed bonus
		mp = Balance.StartMP,
		kills = 0, -- enemies killed on this seat's lane (state.kills is seat one's, and the lane total in Co-op)
		summons = 0,
		-- Quest run record (Rules/Quests.RunCounts): best pip, last-hit kills and boss last hits per die type, boss kills, dice that reached pip 5 / 7
		peak = {},
		killsBy = {},
		bossBy = {},
		bossKills = 0,
		pip5 = 0,
		pip7 = 0,
		board = Board.New(),
		nextDieId = 1,
		mastery = {}, -- die mastery damage fraction by type id (Rules/Mastery.DamageBy); MatchService sets it for Solo / Co-op, a Duel has none
		evo = {}, -- dice evolution stage by type id (Rules/Evolution); MatchService sets it for Solo / Co-op, a Duel has none
		shiny = {}, -- [type id] = true: drawn with the Shiny look (Match.SetShiny); changes nothing else
		autoUlt = "Default", -- Auto Ultimate (Moveset): "Default" = on in Solo / Co-op, off in Duel; MatchService sets the player's choice
	}
end

-- A challenge run's one modifier: an id of Config/Challenges.Modifiers, or a raid's own field table (Config/Raids, server-made; it may
-- also carry BossVariant = every boss of the run is that variant). Unknown id = refused, the run stays plain.
function Match.SetModifier(state, id: any): boolean
	local mod = if type(id) == "string" then ChallengeConfig.Modifiers[id] elseif type(id) == "table" then id else nil
	if mod == nil then
		return false
	end
	state.modifier = if type(id) == "string" then id else "Raid"
	state.modDef = if type(id) == "table" then id else nil
	if mod.Lives then
		state.lives = math.min(state.lives, mod.Lives)
	end
	if mod.BossVariant then
		state.nextBossVariant = mod.BossVariant
	end
	return true
end

local function modifierOf(state)
	return state.modDef or (if state.modifier then ChallengeConfig.Modifiers[state.modifier] else nil)
end

-- The run's world: 1 (default) to 4; anything else (a bad admin/remote value) falls back to 1.
function Match.ValidWorld(world: any): number
	return if Worlds.Valid(world) then world else 1
end

-- The enemy look (Worlds variant id) of the next spawn slot of `kind`: a pure function of (world, kind, runId, slot counter), so
-- it never touches the match rng. Every lane of a slot shares it (a Duel's lanes get the same sequence). `ability` = a boss's variant.
local function takeLook(state, kind: string, ability: string?, world: number?): string?
	state.lookSeq = (state.lookSeq or 0) + 1
	return Worlds.Look(world or state.world, kind, ability, state.runId, state.lookSeq)
end

function Match.New(
	runId: number,
	rng: any,
	now: number,
	deck: { string },
	partnerDeck: { string }?,
	critBonus: number?,
	partnerCritBonus: number?,
	levels: { [string]: number }?,
	partnerLevels: { [string]: number }?,
	traits: { [string]: string }?,
	partnerTraits: { [string]: string }?,
	world: number?
)
	-- Keep the primary seat on the original state for solo callers.
	local state = {
		kills = 0,
		mode = if partnerDeck then "Coop" else "Solo",
		world = Match.ValidWorld(world),
		runId = runId,
		rng = rng,
		-- Crits roll on their own stream so they never shift the main one (spawns, targets); critChance is the account-wide
		-- percent every die uses (Balance.Crit.Chance; a spec may zero it for exact damage).
		critRng = Random.new(runId),
		critChance = Balance.Crit.Chance,
		phase = "Playing",
		result = nil,
		lives = Balance.StartLives,
		playerCount = if partnerDeck then 2 else 1,
		partner = if partnerDeck then newSeat(partnerDeck, partnerCritBonus, partnerLevels, partnerTraits) else nil,
		wave = 0,
		wavesCompleted = 0,
		waveState = "Prep",
		nextWaveAt = now + Balance.FirstWaveDelay,
		bossAt = nil,
		bossCount = 0, -- bosses spawned so far
		bossByWave = {}, -- [wave] = the boss variant that spawned on it (Balance.BossDieDrop)
		bossDropByWave = {}, -- [wave][seat] = the die id that seat's boss drops when its wave is cleared and it was killed, or false (rolled at spawn)
		nextBossVariant = Bosses.Roll(runId, 1, nil, Match.ValidWorld(world)), -- the upcoming boss, fixed until it spawns (shown in advance)
		queue = {},
		carriedHp = CoopWaves.InitialHp,
		qi = 1,
		pass = 0, -- Duel: how many times this wave's list has repeated (startWave)
		passHp = 0, -- Duel: the HP one repeat pass adds to each slot
		nextSpawnAt = 0,
		enemies = {},
		pending = {}, -- Goblin King portal spawns not yet due: { at, dist, kind, seat }
		nextEnemyId = 1,
		lastNow = now,
		paused = 0, -- seconds of drop-cutscene pause so far: sim time = clock - paused, clients get SpawnAt/At + paused
		startedAt = now, -- read-only: the Ended snapshot reports lastNow - startedAt as the run time
		rewardGranted = false,
		out = newOut(),
		sent = {}, -- [enemy id] = its spawn record, for somebody who looks on later (Match.Roster)
	}
	for key, value in newSeat(deck, critBonus, levels, traits) do
		state[key] = value
	end
	return state
end

-- 1v1 Duel (docs/DICE_RATING.md section 4): two seats, the same waves on both lanes, own lives, own MP, no crit bonus.
-- Seat two lives on state.partner like Co-op; each seat carries its own `lives`.
function Match.NewDuel(runId: number, rng: any, now: number, deckA: { string }, deckB: { string }, world: number?)
	local state = Match.New(runId, rng, now, deckA, deckB, 0, 0, nil, nil, nil, nil, world)
	state.mode = "Duel"
	state.duelPower = Formulas.DuelPower(deckA, deckB) -- both lanes' HP scale with the decks' average power
	state.partner.lives = Balance.StartLives
	return state
end

-- A die type's config for this seat: the plain entry at the player's class (Config/DiceClasses), and its level's
-- hit-damage multiplier (Progression.DamageMul).
function Match.DieCfg(seat, typeId: string)
	local rarity = Dice.Types[typeId].rarity
	return DiceClasses.View(typeId, Progression.Class(rarity, seat.levels[typeId] or 1))
end

-- The seat's trait on a die type (TraitDefs), or nil.
function Match.Trait(seat, typeId: string)
	return TraitDefs.ById[seat.traits[typeId] or ""]
end

function Match.ClassMul(seat, typeId: string): number
	local trait = Match.Trait(seat, typeId)
	return Progression.DamageMul(Dice.Types[typeId].rarity, seat.levels[typeId] or 1)
		* (1 + (trait and trait.Dmg or 0) + (Match.MpStats(seat, trait)))
		* (1 + (seat.mastery[typeId] or 0))
		* (1 + (seat.ruleDmg or 0)) -- raid rule cards (Rules/RaidScore)
end

-- Fortune's MP bank (seat.mpBank, see convertMp): the damage and attack speed it gives a die with `trait`.
function Match.MpStats(seat, trait): (number, number)
	local c = trait and trait.Convert
	if not c or not seat.mpBank then
		return 0, 0
	end
	local steps = math.min(c.Max, math.floor(seat.mpBank / c.Per))
	return steps * c.Dmg, steps * c.Spd
end

function Match.Seat(state, index: number?)
	return if index == 2 then state.partner else state
end

function Match.SummonCost(state): number
	return Formulas.SummonCost(state.summons)
end

-- Ends the match once. `result` is Lost, Aborted or Error (a run is endless); "Duel" only via endDuel/Forfeit.
function Match.Finish(state, result: string): boolean
	if state.phase ~= "Playing" or not RESULTS[result] or (result == "Duel") ~= (state.duel ~= nil) then
		return false
	end
	state.phase = "Ended"
	state.result = if state.fight and state.fight.fellAt then "Cleared" else result -- who leaves while the last boss falls has won
	state.out.dirty = true
	return true
end

local function endDuel(state, winner: number, why: string)
	state.duel = {
		Winner = winner,
		Why = why,
		Lives = { state.lives, state.partner.lives },
		Kills = { state.kills, state.partner.kills },
	}
	Match.Finish(state, "Duel")
end

local function concede(state, seatIndex: number, why: string): boolean
	if state.mode ~= "Duel" or state.phase ~= "Playing" or (seatIndex ~= 1 and seatIndex ~= 2) then
		return false
	end
	endDuel(state, if seatIndex == 1 then 2 else 1, why)
	return true
end

-- A seat leaves: it loses, the opponent wins. No effect outside a Duel in progress.
function Match.Forfeit(state, seatIndex: number): boolean
	return concede(state, seatIndex, "Forfeit")
end

-- A seat surrenders on purpose (same effect as Forfeit, Why = "Surrender"). Only while Playing in a Duel.
function Match.Surrender(state, seatIndex: number): boolean
	return concede(state, seatIndex, "Surrender")
end

-- Solo / Co-op: the player ends the run on purpose; it pays like a lost run. Only while Playing.
function Match.GiveUp(state): boolean
	return state.mode ~= "Duel" and Match.Finish(state, "Lost")
end

function Match.TakeOut(state)
	local out = state.out
	for _, record in out.S do
		state.sent[record.Id] = record
	end
	for _, record in out.R do
		state.sent[record.Id] = nil
	end
	local batch = { S = out.S, H = out.H, R = out.R, F = out.F, A = out.A }
	local dirty = out.dirty
	state.out = newOut()
	return batch, dirty
end

-- Intents ---------------------------------------------------------------------

-- Id = 0 marker record for a summon / merge event with no enemy (client info only: Mirror link, Forge anvil).
local function eventMarker(state, index: number?, cell: number, typeId: string, fields)
	local rec = {
		Cell = cell,
		Seat = if index == 2 then 2 else 1,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = typeId,
		Damage = 0,
	}
	for key, value in fields do
		rec[key] = value
	end
	table.insert(state.out.F, rec)
end

local function mirrored(state, index: number?, board, cell: number, source: number?)
	if source then
		eventMarker(state, index, cell, board[cell].type, { CopiedCell = source })
	end
end

-- A Solo run of someone who never merged: wave 1 waits for the first merge, at most Balance.FirstMergeWait seconds.
function Match.HoldFirstWave(state)
	state.holdUntil, state.nextWaveAt = state.lastNow + Balance.FirstMergeWait, math.huge
end

-- Codes: WrongPhase, NoMP, BoardFull.
function Match.TrySummon(state, index: number?): (boolean, string?)
	if state.phase ~= "Playing" then
		return false, "WrongPhase"
	end
	local seat = Match.Seat(state, index)
	if not seat then
		return false, "WrongPhase"
	end
	local freeSummon = (seat.freeSummons or 0) > 0 -- a Moveset Free effect: this summon costs nothing
	local cost = if freeSummon then 0 else Formulas.SummonCost(seat.summons)
	if seat.mp < cost then
		return false, "NoMP"
	end
	local empty = Board.EmptyCells(seat.board)
	if #empty == 0 then
		return false, "BoardFull"
	end
	local cell = empty[state.rng:NextInteger(1, #empty)]
	local typeId = seat.deck[state.rng:NextInteger(1, #seat.deck)]
	if seat.lent and seat.summons == 0 then -- the borrowed die comes first, so the first merge is a pair of it
		typeId = seat.lent
	end
	if seat.firstPair and seat.summons == 1 then -- a first run: the second die repeats the first, so there is a merge to make at once
		for i = 1, Balance.BoardCells do
			typeId = if seat.board[i] then seat.board[i].type else typeId
		end
	end
	local ok, code = Economy.TryChange(seat, "mp", -cost)
	if not ok then
		return false, if code == "Insufficient" then "NoMP" else code
	end
	if freeSummon then
		seat.freeSummons -= 1
	end
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.board[cell].cd = state.lastNow -- ready now, no catch-up hits from time 0
	seat.nextDieId += 1
	seat.summons += 1
	mirrored(state, index, seat.board, cell, Abilities.Copy(seat.board, cell, state.lastNow))
	Moveset.Fire(moveEnv, state, "Summon", index or 1, { cell = cell })
	state.out.dirty = true
	return true, nil
end

-- Tap-to-cast of one die type's ultimate (deck-slot button, Rules/Moveset). Codes: WrongPhase, NotCastable, Cooldown, NotReady, NoTarget, BadPick (`pick` = { enemy | cell, cell2 | row } of a tap + pick move).
function Match.TryCast(state, typeId: any, index: number?, pick: any?): (boolean, string?)
	if state.castHold then -- the cast lesson: the clock stands still; the next Step starts it again and casts
		if typeId ~= state.lent then
			return false, "NotReady"
		end
		state.castHold = "Pressed"
		return true, nil
	end
	return Moveset.Cast(moveEnv, state, index or 1, typeId, state.lastNow, pick)
end

-- Auto Ultimate choice of one seat ("Default" | "On" | "Off"); anything else is ignored. Returns whether it was set.
function Match.SetAutoUlt(state, index: number?, value: any): boolean
	local seat = Match.Seat(state, index)
	for _, allowed in MovesetData.AutoUlt.Values do
		if value == allowed and seat then
			seat.autoUlt = value
			return true
		end
	end
	return false
end

-- Sets the seat's evolution stages ({[typeId] = 1..2}); other values are ignored. Not used in a Duel (level 1, no traits, no evolution).
function Match.SetEvo(state, index: number?, stages: any): boolean
	if type(stages) ~= "table" then
		return false
	end
	local seat = Match.Seat(state, index)
	for typeId, stage in stages do
		if type(typeId) == "string" and Dice.Types[typeId] and (stage == 1 or stage == 2) then
			seat.evo[typeId] = stage
		end
	end
	return true
end

-- Which of the seat's dice wear their Shiny look; `owner` = a profile or a Raids.Fighter.
function Match.SetShiny(state, index: number?, owner: any)
	local seat = Match.Seat(state, index)
	for typeId in owner.Dice do
		if TradeRules.Look(owner, typeId) then
			seat.shiny[typeId] = true
		end
	end
end

-- Sets the seat's mastery damage fractions ({[typeId] = 0.04}, Rules/Mastery.DamageBy); non-numbers and unknown ids are ignored.
function Match.SetMastery(state, index: number?, damage: any): boolean
	if type(damage) ~= "table" then
		return false
	end
	local seat = Match.Seat(state, index)
	for typeId, fraction in damage do
		if
			type(typeId) == "string"
			and Dice.Types[typeId]
			and type(fraction) == "number"
			and fraction >= 0
			and fraction < 1
		then
			seat.mastery[typeId] = fraction
		end
	end
	return true
end

-- Fires a Moveset event trigger by hand (Rules/Moveset.Fire); Match itself calls it at the real events. For specs and admin tools.
function Match.Fire(state, event: string, index: number?, info: any?)
	Moveset.Fire(moveEnv, state, event, index, info)
end

-- Deck-slot rows for the State snapshot (Moveset.View): tap buttons, pip tier rows, evolution stage and meters.
function Match.MovesView(state, index: number?): { any }
	local rows = Moveset.View(state, index or 1, state.lastNow)
	for _, row in rows do
		row.ReadyAt = if row.ReadyAt then row.ReadyAt + state.paused else nil -- the clients' clock ran on through every pause
	end
	return rows
end

-- State snapshot rows {Id, Trait?} in deck order (one per distinct deck die): the bottom bar's die tiles; Trait is the seat's trait id on that die.
function Match.TiersView(state): { any }
	local rows, seen = {}, {}
	for _, id in state.deck do
		if not seen[id] then
			seen[id] = true
			table.insert(rows, { Id = id, Trait = state.traits[id] })
		end
	end
	return rows
end

-- Aura attack-speed bonus (fraction) per occupied cell, recomputed from the board: every aura die adds its
-- bonus to each orthogonal neighbour; a die's total is capped at Balance.AuraCap.
local function auraFrom(state, die): number
	return Formulas.Aura(die.type, die.pip, Match.DieCfg(state, die.type))
end

function Match.Auras(state): { [number]: number }
	local bonus = {}
	for cell = 1, Balance.BoardCells do
		local die = state.board[cell]
		if die then
			local give = auraFrom(state, die)
			if give > 0 then
				for _, n in Board.Neighbours(cell) do
					bonus[n] = math.min(Balance.AuraCap, (bonus[n] or 0) + give)
				end
			end
		end
	end
	return bonus
end

function Match.SupportCells(state, typeId: string, sourceCell: number?): { number }?
	local cells
	local seen = {}
	for cell = sourceCell or 1, sourceCell or Balance.BoardCells do
		local die = state.board[cell]
		if die and die.type == typeId and auraFrom(state, die) > 0 then
			for _, neighbor in Board.Neighbours(cell) do
				if state.board[neighbor] and not seen[neighbor] then
					seen[neighbor] = true
					cells = cells or {}
					table.insert(cells, neighbor)
				end
			end
		end
	end
	return cells
end

-- Both a normal merge and a partner's pip upgrade advance the recipient's pip quests.
local function recordPip(seat, die)
	seat.peak[die.type] = math.max(seat.peak[die.type] or 0, die.pip)
	if die.pip == 5 then
		seat.pip5 += 1
	elseif die.pip == 7 then
		seat.pip7 += 1
	end
end

-- The dice a merge can turn into (Solo / Co-op): the deck's dice of the merged pair's rarity or better, so merging never costs a strong die.
-- The pair's own type always qualifies, unless it is not in the deck (a copied or hatched die): then the whole deck.
local function mergePool(deck: { string }, typeId: string): { string }
	local function rank(id: string): number
		return table.find(MovesetData.Rarities, Dice.Types[id].rarity) or 1
	end
	local least, pool = rank(typeId), {}
	for _, id in deck do
		if rank(id) >= least then
			table.insert(pool, id)
		end
	end
	return if #pool > 0 then pool else deck
end

-- Every living enemy loses the share of its full health that `cfg` gives its kind.
local function blast(state, index: number, cell: number, typeId: string, cfg)
	for _, enemy in state.enemies do
		if enemy.hp > 0 then
			local before = enemy.hp
			local share = if enemy.standing then cfg.RaidBoss else cfg[enemy.kind] or cfg.Mob
			moveEnv.damage(state, enemy, math.ceil(enemy.maxHp * share))
			moveEnv.impactOnly(state, index, cell, typeId, nil, enemy, before)
		end
	end
end

-- Quick merges in a row fill the streak; the last one sets off the blast (Balance.MergeStreak).
local function mergeStreak(state, index: number, cell: number, typeId: string)
	if state.mode == "Duel" then
		return
	end
	local cfg, now, seat = Balance.MergeStreak, state.lastNow, Match.Seat(state, index)
	local s = seat.streak or { n = 0, at = -math.huge, blasts = 0, ready = -math.huge }
	seat.streak = s
	s.n = if now - s.at <= cfg.Window then math.min(s.n + 1, cfg.Goal) else 1
	s.at, s.cell = now, cell
	if s.n >= cfg.Goal and now >= s.ready then
		s.n, s.blasts, s.ready = 0, s.blasts + 1, now + cfg.Cooldown
		blast(state, index, cell, typeId, cfg)
	end
end

-- The snapshot's Streak: N merges of Goal so far, Left = seconds until it is lost, Blasts so far and the Cell of the last merge.
function Match.StreakView(state, index: number)
	local s, cfg = Match.Seat(state, index).streak, Balance.MergeStreak
	if s == nil then
		return nil
	end
	local left = s.at + cfg.Window - state.lastNow
	return {
		N = if left > 0 then s.n else 0,
		Goal = cfg.Goal,
		Left = math.max(left, 0),
		Window = cfg.Window,
		Blasts = s.blasts,
		Cell = s.cell,
	}
end

-- Co-op: a merge soon after the partner's sets off the Duo Merge (Balance.DuoMerge).
local function duoMerge(state, index: number, cell: number, typeId: string)
	if state.mode ~= "Coop" then
		return
	end
	local cfg, now = Balance.DuoMerge, state.lastNow
	local seat, mate = Match.Seat(state, index), Match.Seat(state, 3 - index)
	seat.duoAt, seat.duoCell = now, cell
	if now < (state.duoReady or 0) or now - (mate.duoAt or -math.huge) > cfg.Window then
		return
	end
	seat.duoAt, mate.duoAt = nil, nil
	state.duoReady, state.duos = now + cfg.Cooldown, (state.duos or 0) + 1
	state.duoCells = if index == 1 then { cell, mate.duoCell } else { mate.duoCell, cell }
	blast(state, index, cell, typeId, cfg)
end

-- The snapshot's Duo: N = Duo Merges so far, Cells = the last one's merged cells { seat 1, seat 2 }, Mate = the partner merged and is waiting for this seat's merge.
function Match.DuoView(state, index: number)
	if state.mode ~= "Coop" then
		return nil
	end
	local now, mateAt = state.lastNow, Match.Seat(state, 3 - index).duoAt
	local open = mateAt ~= nil and now - mateAt <= Balance.DuoMerge.Window and now >= (state.duoReady or 0)
	return { N = state.duos or 0, Cells = state.duoCells, Mate = open or nil }
end

-- What a merge does to the raid: fire and taint go out, and the boss's task hears of it.
local function settled(state, seat, index: number, from: number, to: number)
	Burn.Douse(seat, to, state.lastNow)
	seat.board[to].taint = nil
	local fight = state.fight
	if fight and fight.play then
		RaidPlay.Merged(fight.play, index, from, to)
	end
end

-- Patchwork: like a merge, but it keeps its type and carries the other die's abilities.
local function sew(state, seat, index: number, from: number, to: number): (boolean, string?)
	local board = seat.board
	local pip = board[from].pip
	local id = if Dice.Types[board[to].type].sews then board[to].type else board[from].type
	Board.Sew(board, from, to, MovesetData.Dice[id].sews[1 + (seat.evo and seat.evo[id] or 0)])
	settled(state, seat, index, from, to)
	if pip < Board.MAX_PIP then
		recordPip(seat, board[to])
	end
	seat.merges = (seat.merges or 0) + 1
	Moveset.Fire(moveEnv, state, "MergeA", index, { cell = to })
	duoMerge(state, index, to, id)
	mergeStreak(state, index, to, id)
	state.out.dirty = true
	return true, nil
end

-- Codes: WrongPhase, IllegalMerge.
function Match.TryMerge(state, from: any, to: any, index: number?): (boolean, string?)
	if state.phase ~= "Playing" then
		return false, "WrongPhase"
	end
	local seat = Match.Seat(state, index)
	if not seat then
		return false, "WrongPhase"
	end
	local mod = modifierOf(state)
	if mod and mod.Fight and Board.Move(seat.board, from, to) then -- the raid's boss fight: a die may step to an empty cell
		state.out.dirty = true
		return true, nil
	end
	local joker, copied = Board.CheckCopy(seat.board, from, to)
	if joker and copied then -- not a merge: no pip, no merge count, no on-merge abilities; both dice stay
		Board.Retype(seat.board[joker], seat.board[copied].type)
		mirrored(state, index, seat.board, joker, copied) -- the copy link the client already draws for a mirror
		state.out.dirty = true
		return true, nil
	end
	local sews = Board.CheckSew(seat.board, from, to)
	local legal, code = Board.CheckMerge(seat.board, from, to)
	if not legal and not sews then
		if mod and mod.Fight and mod.Fight.Swap and Board.Swap(seat.board, from, to) then
			state.out.dirty = true
			return true, nil
		end
		return false, code
	end
	local board = seat.board
	if mod and mod.MaxMergePip and board[from].pip >= mod.MaxMergePip then
		return false, "IllegalMerge" -- challenge modifier: no merging above this pip
	end
	if sews and not (legal and board[from].type == board[to].type) then
		return sew(state, seat, index or 1, from, to)
	end
	-- Forge: a merge next to one keeps the merged type (no re-roll) and every `every`th also pays out a free pip-1 die.
	local forge, forgeCell
	for _, n in Board.Neighbours(to) do -- only the cell the merge lands on counts, not the one the dragged die left
		local near = board[n]
		if n ~= from and near and Dice.Types[near.type].forge then
			forge, forgeCell = near, n
		end
	end
	local keep = forge ~= nil
	local fixedType = if keep then board[from].type else Moveset.MergeType(state, board, from, to)
	local pool = if state.mode == "Duel" then seat.deck else mergePool(seat.deck, board[from].type)
	local typeId = fixedType or pool[state.rng:NextInteger(1, #pool)]
	if sews and typeId == board[to].type then -- two Patchworks roll like any pair; the roll kept their type, so their patches stay too
		return sew(state, seat, index or 1, from, to)
	end
	local mergedType = if board[from].wild then board[to].type else board[from].type -- both dice are this type (CheckMerge; a wildcard takes the other's); Gavel / Harlequin / Marauder fire on it
	local snaps = { { type = board[from].type, pip = board[from].pip }, { type = board[to].type, pip = board[to].pip } } -- Moveset Merged moves run as the dice were
	local ok, mergeCode = Board.Merge(board, from, to, typeId)
	if not ok then
		return false, mergeCode
	end
	local now = state.lastNow
	settled(state, seat, index or 1, from, to)
	seat.merges = (seat.merges or 0) + 1
	recordPip(seat, board[to])
	mirrored(state, index, board, to, Abilities.Copy(board, to, now))
	Abilities.Merge(state, index or 1, to, now, mergedType)
	local twin = Match.Trait(seat, mergedType)
	if twin and twin.MergeTwice then
		Abilities.Merge(state, index or 1, to, now, mergedType)
	end
	local merged = board[to]
	local mergedTrait = merged and Match.Trait(seat, merged.type)
	if mergedTrait and mergedTrait.Momentum then
		merged.tSpd, merged.tSpdUntil = mergedTrait.Momentum.Spd, now + mergedTrait.Momentum.Secs
	end
	if forge then
		local cfg = Match.DieCfg(seat, forge.type).forge
		forge.merges = (forge.merges or 0) + 1
		local empty = Board.EmptyCells(board)
		local cell
		if forge.merges % cfg.every == 0 and #empty > 0 and now >= (forge.freeAt or -math.huge) + cfg.gap then
			cell = empty[state.rng:NextInteger(1, #empty)]
		end
		-- the merged die kept its type; FreeCell / Fp / Fe = the free die's cell and the merge counter (client look only)
		eventMarker(
			state,
			index,
			forgeCell,
			forge.type,
			{ TransformedCell = to, FreeCell = cell, Fp = forge.merges % cfg.every, Fe = cfg.every }
		)
		if cell then
			forge.freeAt = now
			Board.Summon(board, cell, typeId, seat.nextDieId)
			board[cell].cd = now
			seat.nextDieId += 1
			mirrored(state, index, board, cell, Abilities.Copy(board, cell, now))
		end
	end
	Moveset.FireMerged(moveEnv, state, index or 1, snaps, to)
	duoMerge(state, index or 1, to, mergedType)
	mergeStreak(state, index or 1, to, mergedType)
	Moveset.Fire(moveEnv, state, "MergeA", index or 1, { cell = to })
	state.out.dirty = true
	return true, nil
end

-- Growth (Movesets M06.sprout, seconds per evolution stage): that long after it appears it gains a pip and becomes a random die of the seat's deck
-- (Growth included, which starts a new timer). Not a merge. It waits while a boss locks it and stops at the top pip.
local function grow(state, seat, now: number)
	for cell, die in seat.board do
		local cfg = if die and MovesetData.Dice[die.type] then MovesetData.Dice[die.type].sprout else nil
		if not cfg or die.pip >= Board.MAX_PIP then
			continue
		end
		die.growAt = die.growAt or now + cfg[1 + (seat.evo and seat.evo[die.type] or 0)]
		if now >= die.growAt and not die.lockedBy then
			Board.Retype(die, seat.deck[state.rng:NextInteger(1, #seat.deck)])
			die.pip += 1
			recordPip(seat, die)
			state.out.dirty = true
			local index = if seat == state then 1 else 2
			table.insert(
				state.out.F,
				{ Id = 0, Type = "M06", Cell = cell, Seat = index, Arena = state.mode, Did = "Grow" }
			)
		end
	end
end

-- Step ------------------------------------------------------------------------

local function startWave(state)
	local wave = state.wave + 1
	state.wave = wave
	local duel = state.mode == "Duel"
	local base = state.carriedHp
	state.queue, state.carriedHp = CoopWaves.Next(wave, base, duel)
	state.pass, state.passHp = 0, 0
	if not duel then -- every stage multiplies enemy HP (later stages scale harder); Infinite mode uses the last stage's multiplier
		local mul = state.runHpMul -- Challenge / Ranger runs: their number x Stages.HardHpMul
			or (
				if state.stage
					then Stages.StoryHpMul(state.world or 1, state.stage)
					else (state.infiniteHpMul or Stages.InfiniteHpMul) -- tests set infiniteHpMul = 1
			)
		for _, entry in state.queue do
			entry.hp = math.max(1, math.floor(entry.hp * mul + 0.5))
		end
	end
	local mod = modifierOf(state)
	if mod and (mod.HpMul or mod.BossHpMul) then -- challenge modifier (carried base stays unscaled)
		for _, entry in state.queue do
			local mul = (mod.HpMul or 1) * (if entry.kind == "Boss" then mod.BossHpMul or 1 else 1)
			entry.hp = math.max(1, math.floor(entry.hp * mul + 0.5))
		end
	end
	if Worlds.Hard(state.world) and not duel and not state.stage then -- Infinite in worlds 2-4 (StoryHpMul covers the stages; the carried base stays unscaled: no compounding)
		for _, entry in state.queue do
			entry.hp = math.max(1, math.floor(entry.hp * Stages.InfiniteWorldMul(state.world) + 0.5))
		end
	end
	if duel then
		local mul = Balance.Duel.DeathHpGrowth ^ math.max(0, wave - Balance.Duel.DeathWave + 1)
			* Balance.Duel.MobHpMul
			* state.duelPower ^ Balance.Duel.MobExp
		for _, entry in state.queue do
			entry.hp = math.max(1, math.floor(entry.hp * mul + 0.5))
		end
		-- The Duel list repeats until the round timer ends: each pass continues the HP ramp where the last one stopped (one pass =
		-- the wave's whole base step) instead of dropping back to the first slot's HP.
		state.passHp = (state.carriedHp - base) * mul
	end
	for _, entry in state.queue do
		entry.wave = wave
	end
	state.qi = 1
	state.nextSpawnAt = state.nextWaveAt
	state.waveStartAt = state.nextWaveAt
	state.bossSpawned = false
	state.waveState = "Active"
	state.bossAt = if not duel and CoopWaves.IsBoss(wave) then state.nextSpawnAt else nil
	Moveset.Fire(moveEnv, state, "Wave", nil, nil)
	state.out.dirty = true
end

-- Seed of a boss's ability stream: the run and the boss number only, so both lanes of a Duel (same boss) cast alike.
local function abilitySeed(state): number
	return state.runId * 131071 + state.bossCount * 8191
end

-- Takes the upcoming boss variant for a spawn and rolls the next one (never the same twice in a row).
local function takeBossVariant(state): string
	local variant = state.nextBossVariant
	state.bossCount += 1
	state.bossByWave[state.wave] = variant -- the loot roll reads which boss a wave had
	local mod = modifierOf(state)
	state.nextBossVariant = (mod and mod.BossVariant)
		or Bosses.Roll(state.runId, state.bossCount + 1, variant, state.world)
	return variant
end

-- Co-op: each seat's boss rolls the Mythic drop once at spawn; rollLoot pays that seat only. Returns whether the seat's roll won.
local function rollSeatDrop(state, seat: number, variant: string): boolean
	local seats = state.bossDropByWave[state.wave]
	if seats == nil then
		seats = {}
		state.bossDropByWave[state.wave] = seats
	end
	if seats[seat] == nil then
		seats[seat] = if state.stage
			then false
			else (Quests.BossDieDrop(state.wave, variant, if state.mode == "Duel" then 1 else state.world) or false)
	end
	return seats[seat] ~= false
end

-- Wave number of the boss still to come (nil when none is near): this wave while its boss has not spawned, else a later one.
function Match.NextBossWave(state): number?
	local start = state.wave + 1
	if state.waveState == "Active" then
		local spawned = if state.mode == "Duel" then state.bossSpawned else state.qi > #state.queue
		if not spawned then
			start = state.wave
		end
	end
	if state.mode == "Duel" then
		return start
	end
	for wave = start, start + 40 do
		if CoopWaves.IsBoss(wave) then
			return wave
		end
	end
	return nil
end

-- The next `count` (co-op) boss waves as { Wave, Variant }, from the same Roll chain takeBossVariant walks; entry 1 is NextBossWave/nextBossVariant.
function Match.BossPlan(state, count: number): { { Wave: number, Variant: string } }
	local plan = {}
	local wave = Match.NextBossWave(state)
	if state.mode == "Duel" or wave == nil then
		return plan
	end
	local variant = state.nextBossVariant
	local mod = modifierOf(state)
	for i = 1, count do
		table.insert(plan, { Wave = wave, Variant = variant })
		repeat
			wave += 1
		until CoopWaves.IsBoss(wave)
		variant = (mod and mod.BossVariant) or Bosses.Roll(state.runId, state.bossCount + 1 + i, variant, state.world)
	end
	return plan
end

-- Seconds a Duel wave lasts before its boss: 90, 80, 70 ... down to 40.
function Match.RoundTime(wave: number): number
	local cfg = Balance.Duel
	return math.max(cfg.RoundMin, cfg.RoundStart - cfg.RoundStep * (wave - 1))
end

-- Walking speed multiplier of an enemy kind this wave (Balance.PveSpeed outside a Duel).
local function speedOf(state, kind: string): number
	local base = if kind == "Runner" then Enemies.Kinds.Grunt.speed * 1.5 else Enemies.Kinds[kind].speed
	return base * Formulas.SpeedMul(state.wave) * (if state.mode == "Duel" then 1 else Balance.PveSpeed[kind])
end

-- Duel speed: the death wave and later mobs run faster.
local function duelSpeedMul(wave: number): number
	return 1 + Balance.Duel.DeathSpeedPerWave * math.max(0, wave - Balance.Duel.DeathWave + 1)
end

-- The clients announce this boss (BossIntro.luau) when N goes up.
local function introduce(state, variant: string)
	state.intro = { N = if state.intro then state.intro.N + 1 else 1, Boss = variant }
	state.out.dirty = true
end

-- Duel boss (Random Dice PvP): once a wave's mobs have spawned and the round timer has run out, or both lanes are clear, each
-- lane's remaining mobs are absorbed into one boss: HP = BossPerRound x wave + AbsorbShare x their HP.
local function spawnDuelBosses(state, now: number)
	local cfg = Balance.Duel
	local speedMul = Formulas.SpeedMul(state.wave) * duelSpeedMul(state.wave)
	if state.wave >= cfg.BerserkWave then
		speedMul *= cfg.BerserkBossSpeed
	end
	local keep = {}
	local absorbed = { 0, 0 }
	for _, enemy in state.enemies do
		if enemy.hp > 0 then
			absorbed[enemy.seat] += enemy.hp
			table.insert(state.out.R, { Id = enemy.id, Why = "Absorb", Arena = state.mode, Seat = enemy.seat })
		else
			table.insert(keep, enemy)
		end
	end
	state.enemies = keep
	local variant = takeBossVariant(state) -- both lanes face the same boss
	introduce(state, variant)
	local look = takeLook(state, "Boss", variant)
	for index = 1, 2 do
		local hp = math.max(
			1,
			math.floor(
				cfg.BossPerRound
						* state.wave
						* cfg.BossGrowth ^ math.max(0, state.wave - cfg.BossRampWave)
						* (cfg.BossEarlyMul[state.wave] or 1)
						* state.duelPower ^ cfg.PowerExp
					+ cfg.AbsorbShare * absorbed[index]
					+ 0.5
			)
		)
		local enemy = {
			id = state.nextEnemyId,
			kind = "Boss",
			hp = hp,
			maxHp = hp,
			speed = Enemies.Kinds.Boss.speed * speedMul,
			spawnAt = now,
			bornAt = now,
			dist = 0,
			seat = index,
			ability = BossAbilities.New(variant, now, abilitySeed(state), state.world),
		}
		state.nextEnemyId += 1
		table.insert(state.enemies, enemy)
		table.insert(state.out.S, {
			Id = enemy.id,
			Kind = "Boss",
			Variant = variant,
			Look = look,
			SpawnAt = now,
			Speed = enemy.speed,
			MaxHp = hp,
			Hp = hp,
			Seat = index,
			PlayerCount = state.playerCount,
			Arena = state.mode,
		})
	end
	state.bossSpawned = true
	state.qi = #state.queue + 1 -- the wave's mob list stops here: the round is over
	state.out.dirty = true
end

local function spawn(state, now: number)
	local interval = Formulas.SpawnInterval(state.wave) / CoopWaves.CountMul(state.mode == "Duel") -- the wave sends that many times the mobs
	local speedMul = 1
	if state.mode == "Duel" then
		speedMul *= duelSpeedMul(state.wave)
	end
	local mod = modifierOf(state)
	if mod then -- challenge modifier
		speedMul *= mod.SpeedMul or 1
		interval /= mod.SpawnMul or 1
	end
	-- Duel: the wave's mobs repeat until the round timer runs out (the boss then comes); Co-op / Solo spawn the list once.
	local roundEnds = if state.mode == "Duel"
			and not state.bossSpawned
			and state.waveStartAt
			and #state.queue > 0
		then state.waveStartAt + Match.RoundTime(state.wave)
		else nil
	while (state.qi <= #state.queue or (roundEnds and state.nextSpawnAt < roundEnds)) and state.nextSpawnAt <= now do
		if state.qi > #state.queue then
			state.qi = 1
			state.pass += 1
		end
		local waveEnemies = 0
		for _, e in state.enemies do
			if not e.summoned then
				waveEnemies += 1
			end
		end
		if waveEnemies + state.playerCount > Balance.MaxAlive then
			state.nextSpawnAt = math.max(state.nextSpawnAt, now) -- wait, never drop
			return
		end
		local entry = state.queue[state.qi]
		if entry.kind == "Boss" and state.bossIntro and state.introWave ~= state.wave then
			introduce(state, state.nextBossVariant)
			state.introWave = state.wave
			state.standStill = state.bossIntro -- alone: everything waits for the banner; a pair only waits for the boss
			state.nextSpawnAt = if state.mode == "Solo" then now else now + state.bossIntro
			return
		end
		local hp = entry.hp
		if state.pass > 0 then -- a Duel repeat pass: the ramp keeps climbing (a Runner's HP is half)
			hp = math.max(
				1,
				math.floor(hp + state.pass * state.passHp * (if entry.kind == "Runner" then 0.5 else 1) + 0.5)
			)
		end
		local variant = if entry.kind == "Boss" then takeBossVariant(state) else nil
		local look = takeLook(state, entry.kind, variant)
		for index = 1, state.playerCount do
			local special = if variant and state.mode ~= "Duel" then rollSeatDrop(state, index, variant) else nil
			local enemy = {
				id = state.nextEnemyId,
				kind = entry.kind,
				hp = hp,
				maxHp = hp,
				speed = speedOf(state, entry.kind) * speedMul,
				spawnAt = state.nextSpawnAt,
				bornAt = state.nextSpawnAt,
				dist = 0,
				seat = index,
				wave = entry.wave,
				ability = if variant
					then BossAbilities.New(variant, state.nextSpawnAt, abilitySeed(state), state.world)
					else nil,
				floor = if variant and state.showBoss
					then math.ceil(
						hp * (if state.lent and not state.lesson then Balance.CastLesson.BossAt else Balance.ShowBossAt)
					)
					else nil,
			}
			state.nextEnemyId += 1
			table.insert(state.enemies, enemy)
			table.insert(state.out.S, {
				Id = enemy.id,
				Kind = enemy.kind,
				Variant = variant,
				Look = look,
				Special = special,
				SpawnAt = enemy.spawnAt + state.paused,
				Speed = enemy.speed,
				MaxHp = enemy.maxHp,
				Hp = enemy.hp,
				Seat = index,
				PlayerCount = state.playerCount,
				Arena = state.mode,
			})
			Moveset.Fire(moveEnv, state, "Spawn", index, { enemy = enemy })
		end
		state.qi += 1
		state.nextSpawnAt += interval * (entry.gap or 1)
		if entry.wave ~= state.wave then
			state.out.dirty = true -- the last wave's mobs run out: the next one may be sent soon (CanSend)
		end
	end
end

-- May a player send the next wave while this one is on the road? Never past a stage's last wave or two waves ahead, and a boss wave always
-- comes alone. Bots in Stage 1 (2026-12-29): two waves sent are safe for a quick player, every wave sent loses it.
function Match.CanSend(state): boolean
	if state.phase ~= "Playing" or state.waveState ~= "Active" or state.mode == "Duel" or state.fight then
		return false
	end
	if state.stage and state.wave >= Stages.ClearWave(state.world, state.stage) then
		return false
	end
	if CoopWaves.IsBoss(state.wave) or CoopWaves.IsBoss(state.wave + 1) then
		return false
	end
	for i = state.qi, #state.queue do
		if state.queue[i].wave ~= state.wave then
			return false
		end
	end
	return true
end

-- Sends the next wave now; the mobs of this one still to come take turns with it, twice as close. Co-op: every one of the `humans` in the
-- match has to ask during the same wave.
function Match.TrySend(state, index: number, humans: number?): (boolean, string?)
	if not Match.CanSend(state) then
		return false, "Gone"
	end
	Match.Seat(state, index).sendWave = state.wave
	state.out.dirty = true
	if Match.SendVotes(state) < (humans or 1) then
		return true, nil
	end
	local late = table.move(state.queue, state.qi, #state.queue, 1, {})
	state.shared = true -- two waves on the road: Step clears them one by one
	state.nextWaveAt = state.lastNow
	startWave(state)
	local mixed = {}
	for i = 1, math.max(#state.queue, #late) do
		local both = state.queue[i] and late[i]
		for _, entry in { state.queue[i] or late[i], both and late[i] or nil } do
			entry.gap = if both then 0.5 else nil
			table.insert(mixed, entry)
		end
	end
	state.queue = mixed
	for _, seat in { state, state.partner } do
		Economy.TryChange(seat, "mp", Balance.SendWaveMp)
	end
	return true, nil
end

-- How many seats have asked for the next wave during this one.
function Match.SendVotes(state): number
	local votes = 0
	for _, seat in { state, state.partner } do
		votes += if seat.sendWave == state.wave then 1 else 0
	end
	return votes
end

-- Admin: puts one extra Boss (a named variant, or the next in the run's chain) or Brute on every seat's lane right now. Co-op / Solo only.
-- HP is the strongest entry of this wave's list times the kind's multiplier (a close stand-in for the schedule's own boss HP);
-- `drop` makes it a die-dropping boss (the aura one): that variant's boss die is paid to every seat when the wave is cleared.
-- Otherwise no loot is rolled for it. Naming a variant leaves the run's boss chain alone.
function Match.AdminSpawn(state, kind: string, variant: string?, drop: boolean?): (boolean, string?)
	if state.phase ~= "Playing" or state.mode == "Duel" or state.wave < 1 or #state.queue == 0 then
		return false, "NoLiveMatch"
	end
	local hp = 1
	for _, entry in state.queue do
		hp = math.max(
			hp,
			if entry.kind == "Boss" or entry.kind == "Brute"
				then entry.hp / (if entry.kind == "Boss" then 10 else 5)
				else entry.hp
		)
	end
	hp = math.floor(hp * (if kind == "Boss" then 10 else 5) + 0.5)
	local picked = if kind == "Boss" then variant or takeBossVariant(state) else nil
	local look = takeLook(state, kind, picked)
	local at = state.lastNow
	local dieId = if drop and picked then Balance.BossDice[picked] else nil
	for index = 1, state.playerCount do
		if dieId then
			local seats = state.bossDropByWave[state.wave] or {}
			state.bossDropByWave[state.wave] = seats
			seats[index] = dieId
		end
		local enemy = {
			id = state.nextEnemyId,
			kind = kind,
			hp = hp,
			maxHp = hp,
			speed = speedOf(state, kind),
			spawnAt = at,
			bornAt = at,
			dist = 0,
			seat = index,
			ability = if picked then BossAbilities.New(picked, at, abilitySeed(state), state.world) else nil,
		}
		state.nextEnemyId += 1
		table.insert(state.enemies, enemy)
		table.insert(state.out.S, {
			Id = enemy.id,
			Kind = kind,
			Variant = picked,
			Look = look,
			Special = if dieId then true else nil,
			SpawnAt = at + state.paused,
			Speed = enemy.speed,
			MaxHp = hp,
			Hp = hp,
			Seat = index,
			PlayerCount = state.playerCount,
			Arena = state.mode,
		})
	end
	state.out.dirty = true
	return true, nil
end

local HOLD_SPEED = 1e-4 -- Speed of a held enemy: ~0 (the client reproduces dist = speed x (now - spawnAt), so a true 0 would lose the position)

-- Taps that break this boss the next time.
local function breakNeed(state, enemy): number
	local tap = Balance.Tap
	return tap.BreakTaps * tap.BreakGrow ^ (enemy.breaks or 0) * (if state.mode == "Duel" then 1 else state.playerCount)
end

-- His break bar, 0 to 1; nil while it is empty.
function Match.BreakShare(state, enemy): number?
	return if enemy.brk then enemy.brk / breakNeed(state, enemy) else nil
end

-- held: tell the client to stand the enemy still where it is now (the cutscene pause).
local function updateEnemy(state, enemy, held: boolean?)
	local out = state.out
	local spawnAt = enemy.spawnAt + state.paused
	if held then
		spawnAt = state.lastNow + state.paused - math.max(0, enemy.speed * (state.lastNow - enemy.spawnAt)) / HOLD_SPEED
	end
	local speed = if held then HOLD_SPEED else enemy.speed
	if enemy.standing then -- the raid boss: only RaidFight ever moves him (enemy.stride)
		speed = if held or (enemy.stride or 0) == 0 then HOLD_SPEED else enemy.stride
		spawnAt = state.lastNow + state.paused - enemy.standing / speed
	end
	-- Over: how far the shots counted so far overshoot 0 hp, so the client can tell which landing is the lethal one.
	local record = {
		Id = enemy.id,
		Hp = math.max(0, enemy.hp),
		Over = if enemy.hp < 0 then -enemy.hp else nil,
		Speed = speed,
		SpawnAt = spawnAt,
		Wd = if enemy.wk then enemy.wk.at + state.paused else nil, -- broken by taps: the clock his extra damage ends at
		Bk = Match.BreakShare(state, enemy),
		Arena = if enemy.standing and enemy.road then RaidTravel.Key(state, enemy.road) else nil, -- he may have changed roads
		RideUntil = if enemy.away and state.travel.rideUntil then state.travel.rideUntil + state.paused else nil, -- he waits at the next stop
	}
	for field, t in StatusStamps.Build(enemy, state.lastNow, state.paused) do -- dice statuses: only the active ones
		record[field] = t
	end
	local index = out.Hidx[enemy.id]
	if index then
		out.H[index] = record
	else
		table.insert(out.H, record)
		out.Hidx[enemy.id] = #out.H
	end
end

local function damage(state, enemy, amount: number)
	local wk = enemy.wk
	if wk and state.lastNow < wk.at then -- broken by taps (Match.Tap): takes more damage from every source
		amount *= wk.mul -- not rounded: small DoT chunks must still scale (the client ceils hp)
	end
	local weak = enemy.weak
	if weak and state.lastNow < weak.at then -- Weak (Moveset): the strongest source takes more from every die
		amount *= weak.mul
	end
	local curse = enemy.curse
	if curse and state.lastNow < curse.at then -- Curse (Moveset): takes more per stack, and a share of it is dealt again at the end
		amount *= 1 + curse.amount * curse.n
		curse.stored += amount * curse.store
	end
	local link = enemy.mvLink
	if link and state.lastNow < link.at and not state.linking then -- Link (Moveset): the others take a share, which never links again
		state.linking = true
		for _, other in link.members do
			if other ~= enemy and other.hp > 0 then
				damage(state, other, amount * link.share)
			end
		end
		state.linking = nil
	end
	if enemy.openUntil and state.lastNow < enemy.openUntil then -- the raid boss after his attack (RaidFight)
		amount *= enemy.openMul
	end
	local ward = enemy.ward
	if ward and state.lastNow < ward.at then -- Ward (boss ability): takes Mul x damage; the absorbed total feeds the parry reflect (BossPrims.Tick)
		amount *= ward.mul
		ward.taken += amount
	end
	local shield = enemy.shield or 0
	if shield > 0 then -- a shield (Glacial Armor, ShieldAura ...) takes the hit before the health
		local absorbed = math.min(shield, amount)
		enemy.shield, amount = shield - absorbed, amount - absorbed
		if enemy.shieldCap then -- a boss shield: the client draws the shell and its fill
			table.insert(state.out.A, {
				Id = enemy.id,
				Ability = "GlacialArmor",
				Phase = "state",
				At = state.lastNow + state.paused,
				Info = { Shield = enemy.shield / enemy.shieldCap },
			})
		end
	end
	enemy.hp = math.max(enemy.hp - amount, enemy.floor or -math.huge) -- floor: his next phase waits at the next stop (RaidFight), or his first ability (state.showBoss)
	updateEnemy(state, enemy)
end

local function setSpeed(state, enemy, speed, now)
	now = math.max(now, enemy.speedAt or now) -- changes of one enemy within a step never run backwards in time
	enemy.speedAt = now
	enemy.dist = math.max(0, enemy.speed * (now - enemy.spawnAt))
	enemy.speed = speed
	enemy.spawnAt = now - enemy.dist / speed
	updateEnemy(state, enemy)
end

-- An Enemies batch of everybody on the road right now, where they are and with what they have left (an admin starts to look on).
function Match.Roster(state)
	local live = state.out
	state.out = newOut()
	local batch = state.out
	for _, enemy in state.enemies do
		local record = state.sent[enemy.id]
		if record then
			updateEnemy(state, enemy, state.pauseUntil ~= nil)
			local now = batch.H[#batch.H]
			record = table.clone(record)
			record.SpawnAt, record.Speed, record.Hp = now.SpawnAt, now.Speed, now.Hp
			record.Arena = now.Arena or record.Arena
			table.insert(batch.S, record)
		end
	end
	state.out = live
	return { S = batch.S, H = batch.H, R = {}, F = {}, A = {} }
end

-- Solo boss-die drop cutscene: freezes the whole simulation for `seconds` of clock (Step does nothing until then, then
-- resumes from the same sim time). Drops while paused add their own seconds. Co-op / Duel never pause.
function Match.Pause(state, now: number, seconds: number)
	if state.mode ~= "Solo" or state.phase ~= "Playing" then
		return
	end
	if state.pauseUntil then
		state.pauseUntil += seconds
		return
	end
	state.pauseStart, state.pauseUntil = now, now + seconds
	for _, enemy in state.enemies do
		updateEnemy(state, enemy, true)
	end
end

-- One speed from every modifier: base x slow, or HOLD_SPEED while a boss ability keeps it still.
-- baseSpeed exists only while a modifier is active, so a hand-set enemy.speed is never shadowed.
local function refreshSpeed(state, enemy, now: number)
	if enemy.standing then
		return
	end
	if enemy.slowMul or enemy.held or enemy.frozen or enemy.stunned or enemy.rush then
		local base = enemy.baseSpeed or enemy.speed
		enemy.baseSpeed = base
		local slow = (enemy.slowMul or 1) * (enemy.rush or 1) -- rush = Duel speed pressure
		setSpeed(state, enemy, if enemy.held or enemy.frozen or enemy.stunned then HOLD_SPEED else base * slow, now)
	else
		setSpeed(state, enemy, enemy.baseSpeed or enemy.speed, now)
		enemy.baseSpeed = nil
	end
end

local function pathLengthOf(state): number
	return if state.playerCount == 2 then Layout.CoopPathLength else Layout.PathLength
end

local function distAt(enemy, t: number): number
	return math.max(0, enemy.speed * (t - enemy.spawnAt))
end

-- Own random stream of one cast (never the gameplay rng): a pure function of the run, the boss and the cast number.
local function castRng(_state, boss)
	return Random.new(boss.ability.seed + boss.ability.casts)
end

-- Waves send SLOTS mobs at the normal rate (Match.spawn, CoopWaves): the Goblin King's portal spawns at the same normal rate.
local SUMMON_MUL = 1

-- Hit points of a Goblin King summon: the wave's last regular slot (state.carriedHp) / SUMMON_HP_DIV, the same for every
-- summon kind (Grunt and the fast one alike), Duel scaling included. It was / 10 (too frail to matter); / 4 is half a regular
-- wave mob. *tune*
local SUMMON_HP_DIV = 2 -- doubled with the halved summon count

local function summonHp(state): number
	local hp = state.carriedHp / SUMMON_HP_DIV
	if state.mode == "Duel" then
		hp *= Balance.Duel.DeathHpGrowth ^ math.max(0, state.wave - Balance.Duel.DeathWave + 1) * Balance.Duel.MobHpMul * state.duelPower ^ Balance.Duel.MobExp
	end
	return math.max(1, math.floor(hp + 0.5))
end

-- Portal Summon: opens a portal just ahead of the boss (none when it is dead, too near the end, or this boss already has
-- one open). The portal keeps spawning (feedPortals) until players break it (Match.PortalHit). Returns the portal or nil.
local function portalSummon(state, boss, at: number, cfg)
	local limit = cfg.MaxRouteFraction * pathLengthOf(state)
	local bossDist = distAt(boss, at)
	if boss.hp <= 0 or bossDist > limit then
		return nil
	end
	state.portals = state.portals or {}
	for _, p in state.portals do
		if p.bossId == boss.id then
			return nil
		end
	end
	state.nextPortalId = (state.nextPortalId or 0) + 1
	local portal = {
		id = state.nextPortalId,
		bossId = boss.id,
		seat = boss.seat,
		dist = math.min(bossDist + cfg.PortalAhead, limit), -- in front of the boss, in its walking direction
		hits = cfg.PortalHits,
		nextAt = at,
		count = 0,
		runnerEvery = cfg.RunnerEvery,
		hpGrowth = cfg.SummonHpGrowth,
	}
	table.insert(state.portals, portal)
	return portal
end

-- One hit on a goblin portal. The last hit breaks it: it stops spawning. Returns false for an unknown portal. Only the unassigned
-- RiftWarden kit opens portals: no tap reaches them.
function Match.PortalHit(state, portalId: number): boolean
	for i, portal in state.portals or {} do
		if portal.id == portalId then
			portal.hits -= 1
			if portal.hits <= 0 then
				table.remove(state.portals, i)
			end
			table.insert(state.out.A, {
				Id = portal.bossId,
				Ability = "PortalSummon",
				Phase = "state",
				At = state.lastNow + state.paused,
				Info = { PortalId = portalId, Hits = math.max(0, portal.hits) },
			})
			state.out.dirty = true
			return true
		end
	end
	return false
end

-- Queues the spawns every open portal owes by `now`: one per half regular spawn interval, every RunnerEvery-th a Runner, each
-- one hpGrowth stronger than the last (a portal's own ramp; it never feeds the wave's HP). Paused while the field is full.
local function feedPortals(state, now: number)
	for _, portal in state.portals or {} do
		local gap = Formulas.SpawnInterval(state.wave) / SUMMON_MUL
		portal.nextAt = math.max(portal.nextAt, now - gap) -- never a burst to catch up
		while portal.nextAt <= now do
			if #state.enemies >= Balance.MaxAlive then
				portal.nextAt = now + gap
				break
			end
			portal.count += 1
			table.insert(state.pending, {
				at = portal.nextAt,
				dist = portal.dist,
				kind = if portal.count % portal.runnerEvery == 0 then "Runner" else "Grunt",
				seat = portal.seat,
				hpMul = 1 + portal.hpGrowth * (portal.count - 1),
			})
			portal.nextAt += gap
		end
	end
end

-- Creates the portal spawns that are due. SpawnAt is back-dated so dist = speed x (now - spawnAt) is the portal point
-- at its spawn time. They are ordinary enemies but not part of the wave queue, so they never count toward its quota.
local function spawnPending(state, now: number)
	feedPortals(state, now)
	local pending = state.pending
	if #pending == 0 then
		return
	end
	local kept = {}
	for _, p in pending do
		if p.at > now then
			table.insert(kept, p)
			continue
		end
		local speed = speedOf(state, p.kind)
		if state.mode == "Duel" then
			speed *= duelSpeedMul(state.wave)
		end
		local hp = p.hp or math.max(1, math.floor(summonHp(state) * (p.hpMul or 1) + 0.5)) -- p.hp: a raid curse (RaidFight)
		local look = p.look or takeLook(state, p.kind, p.variant, p.lookWorld)
		local road = if not state.roads
			then nil
			elseif p.dist > 0 then state.travel.place.road -- out of the boss
			else RaidTravel.Road(state)
		local seat = if road then RaidTravel.SeatOf(state, road) else p.seat
		local enemy = {
			id = state.nextEnemyId,
			kind = p.kind,
			hp = hp,
			maxHp = hp,
			speed = speed,
			spawnAt = p.at - p.dist / speed,
			bornAt = p.at,
			summoned = true, -- not part of the wave: the wave ends and the next one starts without it
			dist = p.dist,
			seat = seat,
			road = road,
			ability = if p.variant -- a boss visiting the raid (RaidFight)
				then BossAbilities.New(p.variant, p.at, abilitySeed(state), p.lookWorld)
				else nil,
		}
		state.nextEnemyId += 1
		table.insert(state.enemies, enemy)
		table.insert(state.out.S, {
			Id = enemy.id,
			Kind = enemy.kind,
			Variant = p.variant,
			Look = look,
			SpawnAt = enemy.spawnAt + state.paused,
			Speed = speed,
			MaxHp = hp,
			Hp = hp,
			Seat = seat,
			PlayerCount = state.playerCount,
			Arena = if road then RaidTravel.Key(state, road) else state.mode,
		})
		state.out.dirty = true
	end
	state.pending = kept
end

-- Hammer Lock: locks up to LockCount unlocked dice of the boss's board, never more than MaxLocked held by this boss.
local function hammerLock(state, boss, rng, cfg): { number }
	local board = Match.Seat(state, boss.seat).board
	local free, mine = {}, 0
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and die.lockedBy == boss.id then
			mine += 1
		elseif die and not die.lockedBy then
			table.insert(free, cell)
		end
	end
	local cells = Board.Pick(rng, free, math.min(cfg.LockCount, cfg.MaxLocked - mine))
	for _, cell in cells do
		board[cell].lockedBy = boss.id
		board[cell].lockHits = cfg.LockHits
	end
	return cells
end

-- One tap on a boss-locked die (`seatIndex` 1 or 2 is whose board). The LockHits-th hit breaks the lock and the die fires again. Returns false for a die that
-- is absent or not boss-locked.
function Match.LockHit(state, seatIndex: number?, cell: number): boolean
	local die = Match.Seat(state, seatIndex).board[cell]
	if not die or not die.lockedBy or not die.lockHits then
		return false
	end
	die.lockHits -= 1
	if die.lockHits <= 0 then
		die.lockedBy, die.lockHits = nil, nil
	end
	state.out.dirty = true
	return true
end

-- Dice Shuffle: Dice random dice of the boss's board each go up or down 1 to Change pips (type and cell stay, a rise stops
-- at MAX_PIP). A die that would drop to 0 or below is removed from the board; its entry in the returned pips is 0. Mode "Down" only lowers
-- (BossPrims.LowerPips: a die at 1 pip is removed, one above it stops at 1).
local function diceShuffle(state, boss, rng, cfg): ({ number }, { number })
	local board = Match.Seat(state, boss.seat).board
	local occupied = {}
	for cell = 1, Balance.BoardCells do
		if board[cell] then
			table.insert(occupied, cell)
		end
	end
	local cells, pips = Board.Pick(rng, occupied, cfg.Dice), {}
	for i, cell in cells do
		local step = rng:NextInteger(1, cfg.Change)
			* (if rng:NextInteger(0, 1) == 1 and cfg.Mode ~= "Down" then 1 else -1)
		local pip = math.min(Board.MAX_PIP, board[cell].pip + step)
		if cfg.Mode == "Down" then
			pip = BossPrims.LowerPips(state, board, cell, -step) -- a die already at 1 pip is removed (0)
		elseif pip < 1 then
			board[cell] = false
			pip = 0
		else
			board[cell].pip = pip
		end
		pips[i] = pip
	end
	return cells, pips
end

-- A lock ends the moment the boss that set it is dead or gone.
local function releaseLocks(state)
	local alive
	for _, seat in { state, state.partner } do
		for cell = 1, Balance.BoardCells do
			local die = seat.board[cell]
			if die and die.lockedUntil and state.lastNow >= die.lockedUntil then
				die.lockedUntil = nil -- a timed lock (Gavel) ran out
				state.out.dirty = true
			end
			if die and die.lockedBy then
				if alive == nil then
					alive = {}
					for _, enemy in state.enemies do
						if enemy.hp > 0 then
							alive[enemy.id] = true
						end
					end
				end
				if not alive[die.lockedBy] then
					die.lockedBy, die.lockHits = nil, nil
					state.out.dirty = true
				end
			end
		end
	end
end

-- Whiteout Pillars: puts a pillar in a free socket of the boss's seat and marks up to Dice unmarked dice with it (their shots
-- then pick a random reachable enemy, see the attack loop). Returns the pillar and the marked cells, or nil when no socket or
-- no unmarked die is left. Pillars live on the seat, not the boss: they outlast it.
local function whiteoutPillars(state, boss, rng, cfg)
	local seat = Match.Seat(state, boss.seat)
	seat.pillars = seat.pillars or {}
	local taken, socket = {}, nil
	for _, p in seat.pillars do
		taken[p.socket] = true
	end
	for _, o in state.objects or {} do -- a boss object may stand on a socket too
		if o.seat == boss.seat and o.socket then
			taken[o.socket] = true
		end
	end
	for slot = 1, cfg.Sockets do
		if not taken[slot] then
			socket = slot
			break
		end
	end
	local free = {}
	for cell = 1, Balance.BoardCells do
		if seat.board[cell] and not seat.board[cell].pillar then
			table.insert(free, cell)
		end
	end
	if boss.hp <= 0 or not socket or #free == 0 then
		return nil, nil
	end
	local cells = Board.Pick(rng, free, cfg.Dice)
	state.nextPillarId = (state.nextPillarId or 0) + 1
	local pillar = { id = state.nextPillarId, socket = socket, hits = cfg.Hits, bossId = boss.id }
	for _, cell in cells do
		seat.board[cell].pillar = pillar.id
	end
	table.insert(seat.pillars, pillar)
	return pillar, cells
end

-- One hit on a pillar (either co-op player's hits count). Only the unassigned DrumDemon kit raises pillars: no tap reaches them.
-- The tenth hit breaks it and frees its dice. Returns false for an unknown pillar.
function Match.PillarHit(state, pillarId: number): boolean
	for _, seat in { state, state.partner } do
		for i, pillar in seat.pillars or {} do
			if pillar.id == pillarId then
				pillar.hits -= 1
				if pillar.hits <= 0 then
					table.remove(seat.pillars, i)
					for cell = 1, Balance.BoardCells do
						local die = seat.board[cell]
						if die and die.pillar == pillarId then
							die.pillar = nil
						end
					end
				end
				table.insert(state.out.A, {
					Id = pillar.bossId,
					Ability = "WhiteoutPillars",
					Phase = "state",
					At = state.lastNow + state.paused,
					Info = { PillarId = pillarId, Hits = math.max(0, pillar.hits), Socket = pillar.socket, Cells = {} },
				})
				state.out.dirty = true
				return true
			end
		end
	end
	return false
end

-- Match internals the BossPrims ops need (Rules/BossPrims requires nothing from here).
local primEnv = {
	Seat = Match.Seat,
	refreshSpeed = refreshSpeed,
	updateEnemy = updateEnemy,
	damage = damage,
	distAt = distAt,
	pathLength = pathLengthOf,
	pickDistinct = Board.Pick,
}

-- The legacy ops (the six migrated abilities): (state, boss, p = the op table, ctx) -> Target, Info. Their results keep the exact
-- shapes the hand-made BossFx hooks read.
local LEGACY = {}

function LEGACY.Portal(state, boss, p, ctx)
	local portal = portalSummon(state, boss, ctx.at, p)
	if portal == nil then
		return nil, nil
	end
	return portal.dist, { Distance = portal.dist, Lane = boss.seat, PortalId = portal.id, Hits = portal.hits }
end

function LEGACY.Lock(state, boss, p, ctx)
	local cells = hammerLock(state, boss, ctx.rng, p)
	state.out.dirty = true
	return if #cells > 0 then cells else nil, { Cells = cells, Seat = boss.seat }
end

function LEGACY.Shuffle(state, boss, p, ctx)
	local cells, pips = diceShuffle(state, boss, ctx.rng, p)
	state.out.dirty = true
	return if #cells > 0 then cells else nil, { Cells = cells, Pips = pips, Seat = boss.seat }
end

function LEGACY.Shield(_state, boss, p, _ctx)
	if boss.hp <= 0 then
		return nil, nil
	end
	local cap = p.ShieldCap * boss.maxHp
	boss.shieldCap = cap
	boss.shield = math.min(cap, (boss.shield or 0) + p.ShieldAdd * boss.maxHp)
	return nil, { Shield = boss.shield / cap }
end

function LEGACY.Pillar(state, boss, p, ctx)
	local pillar, cells = whiteoutPillars(state, boss, ctx.rng, p)
	if pillar == nil then
		return nil, nil
	end
	state.out.dirty = true
	return cells, { PillarId = pillar.id, Socket = pillar.socket, Cells = cells, Hits = pillar.hits, Seat = boss.seat }
end

function LEGACY.Dive(state, boss, p, ctx)
	local len = pathLengthOf(state)
	local from = distAt(boss, ctx.at)
	local to = math.min(from + p.Advance * len, p.MaxRouteFraction * len)
	if boss.hp > 0 and to > from then
		boss.spawnAt = ctx.at - to / boss.speed -- the boss is held, so its speed is HOLD_SPEED and this lands it at `to`
		updateEnemy(state, boss)
		return to, { From = from, Distance = to, Lane = boss.seat }
	end
	return nil, nil
end

-- Runs an ops list in order; returns the first op's (Target, Info) and, when there are more ops, Info.Also = { { Op, Info } ... }.
local function runOps(state, boss, ops, ctx)
	local target, info, also
	for i, op in ops do
		local t, r
		local fn = LEGACY[op.Op]
		if fn then
			t, r = fn(state, boss, op, ctx)
		else
			t, r = BossPrims.Run(primEnv, state, boss, op, ctx)
		end
		if i == 1 then
			target, info = t, r
		elseif r then
			also = also or {}
			table.insert(also, { Op = op.Op, Cells = r.Cells, Count = r.Count, Seconds = r.Seconds })
		end
	end
	if also then
		info = info or {}
		info.Also = also
	end
	return target, info
end

-- How much of the boss's life is "used" (0 = full HP .. 1): picks its phase. HP in Solo / Co-op; the clock in a Duel, so both lanes
-- (whose bosses have different HP) are in the same phase at the same time.
local function bossProgress(state, boss, now: number): number
	if state.mode == "Duel" then
		return math.min(1, (now - boss.ability.bornAt) / boss.ability.kit.DuelSpan)
	end
	return 1 - math.clamp(boss.hp / boss.maxHp, 0, 1)
end

-- Applies one boss ability event on the match clock. Replication: windup and cast go out as A records; objects as Phase "object" records.
local function bossEvent(state, boss, event)
	local out = state.out
	local ability = event.Cfg
	local phase = event.Phase
	if phase == "windup" then
		boss.held = true
		refreshSpeed(state, boss, event.At)
		event.Info = {
			Lead = ability.CastAt,
			Clip = ability.ClipSeconds,
			Mk = ability.Marks.Windup,
			Phase = boss.ability.phaseIndex,
			Seat = if boss.standing then boss.seat else nil, -- the raid boss turns to one board or the other
		}
		local spec = ability.Object
		if spec and spec.Mode == "Cancel" then
			local rng = Random.new(boss.ability.seed + boss.ability.casts * 7 + 1)
			local obj = BossPrims.Spawn(
				primEnv,
				state,
				boss,
				ability,
				{ rng = rng, at = event.At, castAt = event.CastAt, cells = {} }
			)
			event.Info.ObjectId = if obj then obj.id else nil
		end
	elseif phase == "resume" then
		boss.held = nil
		if state.showBoss then
			boss.floor = nil -- his first ability was seen: he can fall now
		end
		refreshSpeed(state, boss, event.At)
	elseif phase == "cast" then
		local spec = ability.Object
		local ctx = { rng = castRng(state, boss), at = event.At, ability = ability.Id, cells = {} }
		local broken = spec
			and spec.Mode == "Cancel"
			and not event.Landed -- a second board's copy: the first one took the object already
			and BossPrims.TakeChannel(state, boss.id, ability.Id) == nil
		if broken then
			event.Info = { Cancelled = true, Mk = ability.Marks.Cancel } -- the object was broken in time: nothing lands
		else
			if spec and spec.Mode == "Persist" then
				ctx.objId = BossPrims.NewId(state)
			end
			event.Target, event.Info = runOps(state, boss, ability.Ops, ctx)
			event.Info = event.Info or {}
			event.Info.Mk = ability.Marks.Cast
			event.Info.Seat = if boss.standing then boss.seat else nil
			if spec and spec.Mode == "Persist" then
				local obj = BossPrims.Spawn(primEnv, state, boss, ability, ctx)
				event.Info.ObjectId = if obj then obj.id else nil
			end
		end
	end
	if phase ~= "resume" then
		table.insert(out.A, {
			Id = boss.id,
			Ability = ability.Id,
			Phase = phase,
			At = event.CastAt + state.paused,
			Target = event.Target,
			Info = event.Info,
		})
	end
end

-- One hit on a boss object; false for an unknown id.
function Match.ObjectHit(state, objectId: number): boolean
	return BossPrims.Hit(primEnv, state, objectId)
end

local function tapBoss(state, boss, seat)
	local tap, now = Balance.Tap, state.lastNow
	seat.taps = (seat.taps or 0) + 1
	damage(state, boss, boss.maxHp * (if boss.standing then tap.RaidPct else tap.BossPct))
	boss.hp = math.max(1, boss.hp) -- the dice land the kill
	if now >= (boss.breakRest or 0) then -- the bar rests while he reels from the last break
		boss.brk = (boss.brk or 0) + 1 + (seat.ruleTap or 0)
		if boss.brk >= breakNeed(state, boss) then
			boss.brk, boss.breaks, boss.breakRest = nil, (boss.breaks or 0) + 1, now + tap.StunSeconds
			if boss.standing then
				RaidFight.Open(state, modifierOf(state).Fight, now, tap.StunSeconds)
			else
				boss.wk = { at = now + tap.StunSeconds, mul = tap.StunMul }
				BossPrims.Ops.Stun(primEnv, state, boss, { Seconds = tap.StunSeconds }, { at = now })
				table.insert(state.out.A, {
					Id = boss.id,
					Ability = "Break",
					Phase = "state",
					At = now + state.paused,
					Info = { Op = "open", Seconds = tap.StunSeconds },
				})
			end
		end
	end
	updateEnemy(state, boss)
	state.out.dirty = true
end

-- The player in seat `index` swings the wagon's board round (remote TurnBoard; Rules/RaidTravel).
function Match.TurnBoard(state, index: number): boolean
	return state.phase == "Playing" and RaidTravel.Turn(state, index, state.lastNow)
end

-- One tap of the player in seat `index` (remote Tap): a boss, a boss object or a boss-locked die. In a Duel only on the own lane.
function Match.Tap(state, index: number, kind: string, id: number): (boolean, string?)
	if state.phase ~= "Playing" then
		return false, "NoLiveMatch"
	end
	local own = if state.mode == "Duel" then index else nil
	local hit, now = nil, state.lastNow
	state.tapFree = state.tapFree or {} -- when each seat may tap again if it taps at the full rate
	local free = math.max(state.tapFree[index] or now, now)
	if free - now > Balance.Tap.Slack then
		return false, "Cooldown"
	end
	if kind == "Lock" then
		local seat = (id - 1) // Balance.BoardCells + 1
		hit = seat <= (if state.partner then 2 else 1)
			and (own or seat) == seat
			and Match.LockHit(state, seat, (id - 1) % Balance.BoardCells + 1)
	else
		for _, target in (if kind == "Object" then state.objects else state.enemies) or {} do
			if target.id == id and (own or target.seat) == target.seat then
				if kind == "Object" then
					hit = Match.ObjectHit(state, id)
				elseif target.kind == "Boss" and target.hp > 0 and not target.away then
					tapBoss(state, target, Match.Seat(state, index))
					hit = true
				end
				break
			end
		end
	end
	if not hit then
		return false, "Gone"
	end
	state.tapFree[index] = free + Balance.Tap.Cooldown
	return true, nil
end

-- Running boss effects (marks, regeneration, wards, slowed dice) for the State snapshot.
function Match.EffectsView(state): { any }?
	return BossPrims.EffectsView(primEnv, state)
end

-- Boss objects for the State snapshot.
function Match.ObjectsView(state): { any }
	return BossPrims.View(state)
end

local abilityEnv = {
	damage = damage,
	refreshSpeed = refreshSpeed,
	updateEnemy = updateEnemy,
	pathLength = pathLengthOf,
}

-- Fortune: while the seat's deck holds a die with Convert, MP above Over is drained into seat.mpBank (stats, see Match.MpStats).
local function convertMp(seat)
	for _, typeId in seat.deck do
		local c = Match.Trait(seat, typeId) and Match.Trait(seat, typeId).Convert
		if c then
			if seat.mp > c.Over then
				seat.mpBank = (seat.mpBank or 0) + seat.mp - c.Over
				seat.mp = c.Over
			end
			return
		end
	end
end

-- Per-attack trait rolls (Shared/TraitDefs): Overload's Nth attack, Jackpot, Echo. They draw from their own stream so the
-- match rng (spawns, targets, merges) is untouched. Returns the attack's damage multiplier and whether it fires again at once.
local function traitAttack(state, seat, die, tr, now: number): (number, boolean)
	local mul, echo = 1, false
	if tr.Decree and die.hits % tr.Decree.Every == 0 then
		for cell = 1, Balance.BoardCells do
			local other = seat.board[cell]
			if other then
				other.dSpd, other.dSpdUntil = tr.Decree.Spd, now + tr.Decree.Secs
			end
		end
	end
	if tr.Overload and die.hits % tr.Overload.Every == 0 then
		mul *= tr.Overload.Mul
		die.did = "Overload" -- client info: a proc to name (the shot's Did)
	end
	if tr.Jackpot or tr.Echo then
		local rng = state.traitRng
		if not rng then
			rng = Random.new(7919)
			state.traitRng = rng
		end
		if tr.Jackpot and rng:NextNumber() < tr.Jackpot.Chance then
			mul *= tr.Jackpot.Mul
			die.did = "Jackpot"
			die.tSpd, die.tSpdUntil = tr.Jackpot.Spd, now + tr.Jackpot.Secs
		end
		echo = tr.Echo ~= nil and rng:NextNumber() < tr.Echo
		die.did = if echo then "Echo" else die.did
	end
	return mul, echo
end

-- Damage multiplier from the target: the die's own trait (boss / healthy / wounded / focus) and any Hex mark on the enemy.
local function traitTargetMul(tr, die, target, now: number): number
	local mul = 1
	if tr then
		if tr.Boss and target.kind == "Boss" then
			mul += tr.Boss
		end
		if tr.Opener and target.hp > target.maxHp * 0.75 then
			mul += tr.Opener
		end
		if tr.Exec and target.hp < target.maxHp * 0.25 then
			mul += tr.Exec
		end
		if tr.Focus then
			if die.focusId == target.id then
				die.focusN = math.min(tr.Focus.Max, (die.focusN or 0) + 1)
			else
				die.focusId, die.focusN = target.id, 0
			end
			mul += tr.Focus.Step * die.focusN
		end
	end
	if target.hexUntil and now < target.hexUntil then
		mul *= 1 + target.hexPct
	end
	return mul
end

local PYRE_RANGE = 10 -- studs along the lane

-- Which enemies seat `index`'s dice can reach: a Duel die only sees its own lane; Co-op also shares the stretch past the
-- junction. A new enemy is out of reach for Balance.SpawnGrace seconds (bornAt is nil only for enemies a spec builds by hand).
local function reachFor(state, index: number, now: number): (any) -> boolean
	local restrictLane = state.partner ~= nil
	local duel = state.mode == "Duel"
	if state.roads then
		restrictLane = false -- a travelling raid: guarded() decides
	end
	return function(enemy): boolean
		return enemy.hp > 0
			and not enemy.away
			and (enemy.bornAt == nil or now - enemy.bornAt >= Balance.SpawnGrace)
			and (not restrictLane or enemy.seat == index or (not duel and enemy.dist >= Layout.CoopJunction))
	end
end

-- The same for one die of a board that travels: only what its cell guards.
local function guarded(state, index: number, cell: number, reach)
	if not (state.roads and state.roads.guard) then
		return reach
	end
	return function(enemy): boolean
		return reach(enemy) and RaidTravel.Reaches(state, index, cell, enemy)
	end
end

-- Ground damage and shadow strikes can kill before any projectile has fired.
-- Present the contact in the same batch as the HP update, without inventing a launch.
local function impactOnly(state, index, cell, owner, pip, enemy, before)
	if not owner or enemy.hp >= before then
		return
	end
	table.insert(state.out.F, {
		ImpactOnly = true,
		Cell = cell,
		Seat = index,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = enemy.id,
		Type = owner,
		Pp = pip,
		Distance = enemy.dist,
		Damage = before - enemy.hp,
	})
end

-- What Rules/Moveset needs from Match (it cannot require Match back).
moveEnv = {
	damage = damage,
	impactOnly = impactOnly,
	recordPip = recordPip,
	refreshSpeed = refreshSpeed,
	updateEnemy = updateEnemy,
	pathLength = pathLengthOf,
	seat = Match.Seat,
	reach = reachFor,
	guarded = guarded,
	cfgOf = Match.DieCfg,
	classMul = Match.ClassMul,
	trait = Match.Trait,
}

-- Where a target stands in the queue: the furthest along the lane first. The raid boss comes last while anything else walks, but first
-- while he is open.
local function rank(enemy, now: number): number
	if enemy.standing then
		return if enemy.openUntil and now < enemy.openUntil then math.huge else -1
	end
	return enemy.dist
end

local function attack(state, seat, index: number, now: number)
	local enemies = state.enemies
	local auras = Match.Auras(seat)
	local singularity = Formulas.HasSingularity(seat.board)
	local reach = reachFor(state, index, now)
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		local reachable = if die then guarded(state, index, cell, reach) else reach
		if die and (die.lockedBy or (die.lockedUntil and now < die.lockedUntil) or die.wet) then
			die.cd = math.max(die.cd, now) -- a locked die neither fires nor banks shots
		elseif die then
			local cfg = Match.DieCfg(seat, die.type)
			local bonusDmg, bonusSpd = Moveset.Bonus(seat, die, now, cell) -- placeholder pip-tier and evolution bonus of a die with no moveset yet
			local classMul = Match.ClassMul(seat, die.type)
				* (1 + bonusDmg)
				* (if die.taint then Balance.TaintMul else 1)
			local hitMul = classMul * Formulas.PipDamage(state, die.pip)
			local tr = Match.Trait(seat, die.type)
			die.tDot = tr and tr.Dot or nil -- Abilities.addDot reads it for every DoT this die applies
			local ab = cfg
			if (seat.silencedUntil or 0) <= now then -- a Duel silence stops the die's timer abilities, never its base attack
				Abilities.Timers(abilityEnv, state, die, ab, now, reachable)
			end
			local period = Formulas.Period(
				die.type,
				die.pip,
				(auras[cell] or 0)
					+ Abilities.Speed(die, now, seat, cell)
					+ (if tr then tr.Spd or 0 else 0)
					+ (if die.tSpdUntil and now < die.tSpdUntil then die.tSpd else 0)
					+ (if die.dSpdUntil and now < die.dSpdUntil then die.dSpd else 0)
					- (if die.bSlowUntil and now < die.bSlowUntil then die.bSlow else 0) -- boss Slow (Gravity Hymn)
					+ Moveset.Speed(die, now)
					+ bonusSpd
					+ select(2, Match.MpStats(seat, tr))
					+ (seat.ruleSpd or 0)
			)
			local twinshot = die.type == "C04"
			local showProjectile = cfg.rarity == "Common" or FEATURED_VFX[die.type]
			local attacks = 0
			while die.cd <= now and attacks < Balance.MaxAttacksPerTick do
				local first
				local alive = 0
				for _, enemy in enemies do
					if reachable(enemy) then
						alive += 1
						if
							first == nil
							or (
								if cfg.targeting == "Strongest"
									then enemy.hp > first.hp
									else rank(enemy, now) > rank(first, now)
							)
						then
							first = enemy
						end
					end
				end
				if first == nil then
					die.cd = now -- idle cooldown does not bank
					break
				end
				if die.pillar then -- Whiteout Pillar: a random valid enemy instead of the normal priority
					local pool = {}
					for _, enemy in enemies do
						if reachable(enemy) then
							table.insert(pool, enemy)
						end
					end
					first = pool[state.rng:NextInteger(1, #pool)]
				end
				-- Every target is chosen before any shot deals damage.
				local shots = cfg.shots or 1
				local targets = { first }
				if shots > 1 and alive > 1 then
					local pool = {}
					for _, enemy in enemies do
						if reachable(enemy) and (not cfg.spread or enemy ~= first) then
							table.insert(pool, enemy)
						end
					end
					for shot = 2, shots do
						if cfg.spread then
							if #pool > 0 then
								local at = state.rng:NextInteger(1, #pool)
								targets[shot] = pool[at]
								pool[at] = pool[#pool]
								pool[#pool] = nil
							else
								targets[shot] = first
							end
						elseif cfg.diffChance then
							-- Twinshot: the extra shot picks another enemy with diffChance, else it joins the first
							local others = {}
							for _, enemy in pool do
								if enemy ~= first then
									table.insert(others, enemy)
								end
							end
							targets[shot] = if #others > 0 and state.rng:NextNumber() < cfg.diffChance
								then others[state.rng:NextInteger(1, #others)]
								else first
						else
							targets[shot] = pool[state.rng:NextInteger(1, #pool)] -- may repeat the first
						end
					end
				end
				die.hits += 1
				local attackMul, echoed = 1, false
				if tr then
					attackMul, echoed = traitAttack(state, seat, die, tr, now)
				end
				local flat = if cfg.procEvery and die.hits % cfg.procEvery == 0
					then math.floor(cfg.procFlat * hitMul + 1e-9)
					else 0
				local supportCells = if die.type == "XR05" then Match.SupportCells(seat, die.type, cell) else nil
				local lastAmount = 0
				local lastRec -- the last shot's F record (moves add marker records after it)
				for shot = 1, shots do
					local target = targets[shot] or first
					local rolled = Formulas.SingularityCrit(die.type, singularity, state.critRng, state.critChance)
					local critical = Moveset.TakeCrit(die, shot) or rolled -- a move's forced crit (the roll is always drawn: the stream never shifts)
					local amount = Formulas.HitDamage(
						die.type,
						target.kind,
						if shot == 1 then flat else 0,
						singularity,
						critical,
						seat.critBonus,
						cfg,
						hitMul
					)
					local traitMul = attackMul
						* traitTargetMul(tr, die, target, now)
						* Moveset.Vs(seat, die, target.kind, cell)
					if traitMul ~= 1 then
						amount = math.max(1, math.floor(amount * traitMul + 1e-9))
					end
					lastAmount = amount -- the cascade and pierce hits scale from the full hit
					if ab.cascade then
						amount = math.max(1, math.floor(amount * ab.cascade[1]))
					end
					local extra = {} -- compact client fields of the new dice rules (Rules/NewDice)
					amount = Abilities.Amount(abilityEnv, state, die, ab, target, amount, extra)
					local hpBefore = target.hp
					damage(state, target, amount)
					local hpDamage = hpBefore - target.hp
					seat.damageDealt = (seat.damageDealt or 0)
						+ math.min(if target.openMul then hpDamage else amount, math.max(0, hpBefore)) -- no overkill
					local killed = target.hp <= 0 and not target.lastHit
					if killed then
						target.lastHit =
							{ seat = index, cell = cell, ab = ab, tr = tr, amount = amount, die = die.type } -- kill attribution (Rules/NewDice); the trait pays Siphon / Pyre
					end
					if tr and tr.Hex then
						target.hexUntil, target.hexPct = now + tr.Hex.Secs, tr.Hex.Pct
					end
					local slowed = Abilities.OnHit(abilityEnv, state, die, ab, target, now, amount, extra)
					table.insert(state.out.F, {
						Cell = cell,
						Seat = index,
						PlayerCount = state.playerCount,
						Arena = state.mode,
						Id = target.id,
						Type = die.type,
						Pp = die.pip, -- the shooter's pip count: presentation only (the client scales the fire / flight / hit VFX by pip tier)
						Distance = if showProjectile then target.dist else nil,
						-- Seconds the shot is in the air; the client lands the hit (HP bar, damage number) on this clock.
						Flight = if showProjectile
							then ProjectileFlight.Seconds(
								die.type,
								cell,
								index,
								target.seat,
								target.dist,
								if target.road
									then RaidTravel.Key(state, target.road)
									else state.mode or state.playerCount
							)
							else nil,
						Boosted = if showProjectile
								and (flat > 0 or (cfg.chainEvery and die.hits % cfg.chainEvery == 0))
							then true
							else nil,
						Critical = if critical then true else nil,
						Damage = if target.openMul then math.floor(hpDamage + 0.5) else amount, -- floating damage number (display only); an open raid boss shows the raised hit
						-- The bar restores the actual airborne HP loss, including weakness and shields.
						HpDamage = if hpDamage ~= amount then hpDamage else nil,
						ProcFlat = if shot == 1 and flat > 0 then flat else nil, -- client info: the flat proc bonus in Damage
						Slowed = if showProjectile and slowed then true else nil,
						SlowUntil = if slowed then target.slowUntil else nil,
						Sl = if showProjectile and slowed and ab.slow then math.floor(ab.slow * 100 + 0.5) else nil, -- C06 "-N%": the slow percent
						Sg = if singularity and die.type == "M04" then true else nil, -- M04: the lone Astral's singularity shot
						Vo = if cfg.spread and shot == 2 then true else nil, -- R04: the attack is a multi-bolt volley (one beat)
						PoisonUntil = if ab.poison and target.hp > 0 then now + ab.poison.duration else nil,
						Hu = if tr and tr.Hex then target.hexUntil else nil, -- Deathmark trait mark: its end
						SupportCells = supportCells,
						Lane = if twinshot then (if shot == 1 then 1 else -1) else nil,
						SharedTarget = if twinshot and first == (targets[2] or first) then true else nil,
					})
					lastRec = state.out.F[#state.out.F]
					lastRec.Did, die.did = die.did, nil
					Abilities.Stamp(lastRec, extra)
					Moveset.OnShot(
						moveEnv,
						state,
						index,
						cell,
						die,
						cfg,
						classMul,
						tr,
						now,
						reachable,
						target,
						amount,
						critical,
						shot,
						killed
					)
				end
				Abilities.OnAttack(abilityEnv, state, die, ab, first, lastAmount, reachable, lastRec)
				Moveset.OnAttack(moveEnv, state, index, cell, die, cfg, classMul, tr, now, reachable, first, lastAmount)
				attacks += 1
				if not echoed then
					die.cd += period
				end
			end
			die.cd = math.max(die.cd, now - period)
		end
	end
end

-- A raid boss takes the field: both seats can reach him, he stands where the lanes meet above the boards.
local function standBoss(state, cfg, now: number, variant: string, hp: number)
	local place = state.travel and state.travel.place
	local dist = if place then place.dist elseif state.partner then Layout.CoopJunction + 1 else cfg.SoloDist
	local boss = {
		id = state.nextEnemyId,
		kind = "Boss",
		hp = hp,
		maxHp = hp,
		speed = HOLD_SPEED,
		spawnAt = now - dist / HOLD_SPEED,
		bornAt = now,
		dist = dist,
		standing = dist,
		road = if place then place.road else nil,
		variant = variant,
		pctMul = cfg.PctMul,
		unstoppable = true, -- no freeze, no rewind
		holdMark = math.huge,
		seat = 1,
		ability = BossAbilities.New(variant, now, abilitySeed(state), state.world),
	}
	state.nextEnemyId += 1
	introduce(state, variant)
	table.insert(state.enemies, boss)
	table.insert(state.out.S, {
		Id = boss.id,
		Kind = "Boss",
		Variant = variant,
		Look = takeLook(state, "Boss", variant),
		SpawnAt = boss.spawnAt + state.paused,
		BornAt = now + state.paused, -- he stands: SpawnAt only encodes where
		Speed = HOLD_SPEED,
		MaxHp = hp,
		Hp = hp,
		Seat = 1,
		PlayerCount = state.playerCount,
		Arena = if place then RaidTravel.Key(state, place.road) else state.mode,
	})
	return boss
end

local fightEnv = { -- what Rules/RaidFight needs from Match (it cannot require Match back)
	event = bossEvent,
	finish = Match.Finish,
	stand = standBoss,
	update = updateEnemy,
	pathLength = pathLengthOf,
	clear = function(state, boss) -- the raid rides on: everything else on the roads is left behind
		state.pending = {}
		for i = #state.enemies, 1, -1 do
			local enemy = state.enemies[i]
			if enemy ~= boss then
				table.insert(state.out.R, { Id = enemy.id, Why = "Left", Arena = state.mode, Seat = enemy.seat })
				table.remove(state.enemies, i)
			end
		end
		for _, obj in state.objects or {} do
			obj.left = true
		end
	end,
	fire = function(state, event: string)
		Moveset.Fire(moveEnv, state, event, nil, nil)
	end,
}

-- The raid's boss fight instead of waves (Config/Raids Modifier.Fight). The wave list stays empty, so the "wave" ends, and the run is
-- cleared, when the last boss dies.
local function startFight(state, cfg, now: number)
	state.wave, state.queue, state.qi, state.waveState = 1, {}, 1, "Active"
	state.waveStartAt, state.bossAt = now, nil
	if cfg.Travel then
		state.travel = RaidTravel.Start(state, cfg.Travel, cfg.Bosses[1].Phases[1].Stop)
	end
	local boss = standBoss(state, cfg, now, takeBossVariant(state), RaidFight.Hp(cfg, state.playerCount))
	Moveset.Fire(moveEnv, state, "Wave", nil, nil)
	RaidFight.Start(state, cfg, boss, now)
end

-- The cast lesson of a first game (Balance.CastLesson): true once, when the first boss stands on the road and the borrowed die on the board.
local function lessonDue(state): boolean
	if state.lent == nil or state.lesson then
		return false
	end
	local boss, die = false, false
	for _, enemy in state.enemies do
		boss = boss
			or (enemy.kind == "Boss" and enemy.hp > 0 and state.lastNow >= enemy.bornAt + Balance.CastLesson.After)
	end
	for cell = 1, Balance.BoardCells do
		die = die or (state.board[cell] and state.board[cell].type == state.lent)
	end
	return boss and die
end

-- Advances the match to `now`. Order: wave advance, spawn, move + breach, dice
-- attacks, deaths + kill MP, wave clear.
function Match.Step(state, now: number)
	if state.phase ~= "Playing" then
		return
	end
	if state.pauseUntil then
		if state.castHold == "Pressed" then
			state.pauseUntil = math.min(state.pauseUntil, now)
		end
		if now < state.pauseUntil then
			return
		end
		state.paused += state.pauseUntil - state.pauseStart
		state.pauseStart, state.pauseUntil = nil, nil
		for _, enemy in state.enemies do
			updateEnemy(state, enemy) -- moving again, in the shifted clients' time
		end
		if state.castHold then
			state.castHold = nil
			for _, enemy in state.enemies do
				enemy.floor = if enemy.floor then math.ceil(enemy.maxHp * Balance.ShowBossAt) else nil
			end
			Moveset.Cast(moveEnv, state, 1, state.lent, state.lastNow) -- a player who never pressed sees it too
			state.out.dirty = true
		end
	elseif state.standStill then
		Match.Pause(state, now, state.standStill)
		state.standStill = nil
		return
	elseif lessonDue(state) then
		state.lesson, state.castHold = true, "Wait"
		Match.Pause(state, now, Balance.CastLesson.Wait)
		state.out.dirty = true
		return
	end
	now -= state.paused
	local dt = math.clamp(now - state.lastNow, 0, Balance.MaxStep)
	now = state.lastNow + dt
	state.lastNow = now

	local run = modifierOf(state)
	if state.holdUntil and (now >= state.holdUntil or (state.merges or 0) > 0) then
		state.holdUntil, state.nextWaveAt = nil, now + 1
		state.out.dirty = true
	end
	if state.waveState == "Prep" and now >= state.nextWaveAt then
		if run and run.Fight then
			startFight(state, run.Fight, now)
		else
			startWave(state)
		end
	end
	if state.waveState == "Active" then
		spawn(state, now)
		if state.mode == "Duel" and not state.bossSpawned and state.waveStartAt then
			if now >= state.waveStartAt + Match.RoundTime(state.wave) then
				spawnDuelBosses(state, now)
			end
		end
	end

	-- Move + breach. dist is a pure function of time so clients can reproduce it.
	spawnPending(state, now)
	local survivors, leaks = {}, {}
	local duel = state.mode == "Duel"
	for _, enemy in state.enemies do
		if enemy.ability and not enemy.standing then -- the raid boss casts on RaidFight's clock
			for _, event in BossAbilities.Tick(enemy.ability, now, bossProgress(state, enemy, now)) do
				bossEvent(state, enemy, event)
			end
		end
		if enemy.slowUntil and now >= enemy.slowUntil then
			local at = enemy.slowUntil
			enemy.slowUntil, enemy.slowMul = nil, nil
			refreshSpeed(state, enemy, at)
		end
		if enemy.wk and now >= enemy.wk.at then
			enemy.wk = nil
		end
		if enemy.frozenUntil and now >= enemy.frozenUntil then
			local at = enemy.frozenUntil
			enemy.frozenUntil, enemy.frozen = nil, nil
			refreshSpeed(state, enemy, at)
		end
		if enemy.stunUntil and now >= enemy.stunUntil then
			local at = enemy.stunUntil
			enemy.stunUntil, enemy.stunned = nil, nil
			refreshSpeed(state, enemy, at)
		end
		if enemy.weak and now >= enemy.weak.at then
			enemy.weak = nil
		end
		if enemy.curse and now >= enemy.curse.at then -- Curse ends: the stored share is dealt now
			local stored = enemy.curse.stored
			enemy.curse = nil
			if stored > 0 and enemy.hp > 0 then
				damage(state, enemy, stored)
			end
		end
		if enemy.mvLink and now >= enemy.mvLink.at then
			enemy.mvLink, enemy.linkUntil = nil, nil
		end
		if enemy.rushUntil and now >= enemy.rushUntil then -- enemy speed pressure (Moveset Duel move) ends
			local at = enemy.rushUntil
			enemy.rush, enemy.rushUntil = nil, nil
			refreshSpeed(state, enemy, at)
		end
		if enemy.standing then
			enemy.standing = math.max(0, enemy.standing + (enemy.stride or 0) * dt)
			enemy.speed, enemy.spawnAt = HOLD_SPEED, now - enemy.standing / HOLD_SPEED
		end
		enemy.dist = math.max(0, enemy.speed * (now - enemy.spawnAt))
		if enemy.holdMark == nil or enemy.dist >= enemy.holdMark then
			enemy.holdStep = if enemy.unstoppable then enemy.holdStep * 2 else enemy.holdStep or Balance.HoldStep
			enemy.holdMark, enemy.holdAt, enemy.unstoppable = enemy.dist + enemy.holdStep, now, nil
		elseif
			not enemy.unstoppable
			and now - enemy.holdAt > (if enemy.kind == "Boss" then Balance.BossHoldLimit else Balance.HoldLimit)
		then
			enemy.unstoppable = true
			enemy.frozenUntil, enemy.frozen, enemy.stunUntil, enemy.stunned = nil, nil, nil, nil
			refreshSpeed(state, enemy, now)
		end
		-- Duel lanes are the same 124-stud balance length as Co-op (docs/DICE_RATING.md section 5).
		local pathLength = pathLengthOf(state)
		if enemy.dist >= pathLength then
			local owner = if duel then Match.Seat(state, enemy.seat) else state
			owner.lives -= Enemies.Kinds[enemy.kind].lives
			local seats = if enemy.kind == "Boss" and not duel then state.bossDropByWave[state.wave] else nil
			if seats then
				seats[enemy.seat] = false -- a boss that breaches is not killed: no Mythic for its seat
			end
			table.insert(state.out.R, { Id = enemy.id, Why = "Breach", Arena = state.mode, Seat = enemy.seat })
			table.insert(leaks, enemy)
			state.out.dirty = true
		else
			table.insert(survivors, enemy)
		end
	end
	state.enemies = survivors
	releaseLocks(state)
	BossPrims.Tick(primEnv, state, now)
	if run and run.Burn then
		Burn.Tick(state, run.Burn, now)
	end
	if state.fight and state.waveState == "Active" then
		RaidFight.Tick(fightEnv, state, run.Fight, now, Stages.FightWaves, dt)
		if state.phase ~= "Playing" then
			return -- his timer ran out
		end
	end
	for _, enemy in leaks do -- a life was lost on that lane (Moveset Leak moves)
		Moveset.Fire(moveEnv, state, "Leak", enemy.seat, { enemy = enemy })
	end
	if duel then
		local a, b = state.lives <= 0, state.partner.lives <= 0
		if a or b then
			state.lives, state.partner.lives = math.max(0, state.lives), math.max(0, state.partner.lives)
			if not (a and b) then
				endDuel(state, if a then 2 else 1, "Lives")
			elseif state.kills ~= state.partner.kills then
				endDuel(state, if state.kills > state.partner.kills then 1 else 2, "Lives")
			else
				endDuel(state, state.rng:NextInteger(1, 2), "Tiebreak") -- seeded coin flip: never a draw
			end
			return
		end
	elseif state.lives <= 0 then
		state.lives = 0
		Match.Finish(state, "Lost")
		return
	end

	grow(state, state, now)
	if state.partner then
		grow(state, state.partner, now)
	end

	-- Dice attacks.
	Moveset.Tick(moveEnv, state, now)
	attack(state, state, 1, now)
	if state.partner then
		attack(state, state.partner, 2, now)
	end

	Abilities.Tick(abilityEnv, state, now, dt)

	-- Deaths + kill MP.
	local alive = {}
	local poisoned, deathRec = {}, {} -- deathRec: the Kill record of a poisoned enemy, for the spread info
	for _, enemy in survivors do
		if enemy.hp <= 0 and enemy.consumed then -- eaten by its boss (Devour): gone, no MP, kill credit or on-kill procs
			table.insert(state.out.R, { Id = enemy.id, Why = "Kill", Arena = state.mode, Seat = enemy.seat })
			state.out.dirty = true
		elseif enemy.hp <= 0 then
			if state.fight then
				RaidFight.Kill(state, run.Fight, enemy.kind)
			end
			local gain = if enemy.summoned then 0 else Formulas.KillMp(enemy.kind, state.wave) -- Goblin portal spawns pay no MP
			if enemy.kind == "Grunt" or enemy.kind == "Runner" then
				gain *= Balance.PveMobMpMul
			end
			if duel and not enemy.summoned then
				-- Owner spec: regular kill = min(110, 10 x wave) SP, a boss 2x that (max 220).
				gain = math.min(Balance.Duel.BerserkMp, Balance.Duel.KillMpPerWave * state.wave)
					* (if enemy.kind == "Boss" then Balance.Duel.BossKillMul else 1)
			end
			if duel then
				local owner = Match.Seat(state, enemy.seat)
				Economy.TryChange(owner, "mp", gain)
				owner.kills += 1
			else
				Economy.TryChange(state, "mp", gain)
				if state.partner then
					Economy.TryChange(state.partner, "mp", gain)
				end
				state.kills += 1
			end
			local hit = enemy.lastHit
			if not duel and not enemy.summoned then -- quest tallies: the last hit's die gets the kill (portal spawns count for nothing)
				local credit = if hit and hit.die then Match.Seat(state, hit.seat) else nil
				local boss = enemy.kind == "Boss"
				if credit then
					credit.killsBy[hit.die] = (credit.killsBy[hit.die] or 0) + 1
					if boss then
						credit.bossBy[hit.die] = (credit.bossBy[hit.die] or 0) + 1
					end
				end
				if boss then -- the lane is shared: every seat counts the boss
					state.bossKills += 1
					if state.partner then
						state.partner.bossKills += 1
					end
				end
			end
			if hit and hit.tr and not duel then
				if hit.tr.Siphon then
					Economy.TryChange(Match.Seat(state, hit.seat), "mp", math.floor(gain * hit.tr.Siphon + 0.5))
				end
				if hit.tr.Pyre then
					local splash = math.max(1, math.floor(hit.amount * hit.tr.Pyre))
					for _, other in survivors do
						if other ~= enemy and other.hp > 0 and math.abs(other.dist - enemy.dist) <= PYRE_RANGE then
							local before = other.hp
							damage(state, other, splash)
							impactOnly(state, hit.seat, hit.cell, hit.die or hit.fxOwner, nil, other, before)
						end
					end
				end
			end
			local bonus, bonusSeat, bonusCell = Abilities.Kill(state, enemy, gain)
			if bonus and not Economy.TryChange(Match.Seat(state, bonusSeat), "mp", bonus) then -- only the killer's owner
				bonus = nil -- not paid: no Tt on the record
			end
			table.insert(state.out.R, {
				Id = enemy.id,
				Why = "Kill",
				Arena = state.mode,
				Seat = enemy.seat,
				Tt = bonus,
				Ts = if bonus then bonusSeat else nil,
				Tc = bonusCell,
			})
			state.out.dirty = true
			Moveset.Fire(moveEnv, state, "KillA", enemy.seat, { enemy = enemy })
			if enemy.dots then
				table.insert(poisoned, enemy)
				deathRec[enemy] = state.out.R[#state.out.R]
			end
		else
			table.insert(alive, enemy)
		end
	end
	for _, dead in poisoned do
		local to, stacks = Abilities.SpreadPoison(dead, alive, now)
		if to then -- client info only (R06): where the poison went, its stacks and where the dead enemy stood
			updateEnemy(state, to) -- the receiver now carries poison: its H record shows the icon
			local rec = deathRec[dead]
			rec.SpreadTo, rec.PoisonStacks, rec.Dist = to.id, stacks, dead.dist
			rec.PoisonUntil = StatusStamps.Build(to, now, 0).Pu
		end
	end
	state.enemies = alive
	releaseLocks(state)
	if not duel then
		convertMp(state)
		if state.partner then
			convertMp(state.partner)
		end
	end

	-- Wave clear.
	-- Goblin King portal summons (enemy.summoned, and the ones still queued) never hold a wave open; they just keep walking.
	local waveAlive = 0
	local done = state.wave - 1 -- the last wave whose own mobs are all gone (after TrySend)
	for _, enemy in alive do
		if not enemy.summoned then
			waveAlive += 1
			done = math.min(done, (enemy.wave or state.wave) - 1)
		end
	end
	if state.shared then
		for i = state.qi, #state.queue do
			done = math.min(done, state.queue[i].wave - 1)
		end
		while state.wavesCompleted < done do
			state.wavesCompleted += 1
			state.out.dirty = true
			Moveset.Fire(moveEnv, state, "Clear", nil, nil)
		end
		state.shared = done < state.wave - 1
	end
	if
		state.waveState == "Active"
		and state.qi > #state.queue
		and waveAlive == 0
		and (state.mode ~= "Duel" or state.bossSpawned)
		and not (state.fight and RaidFight.Holds(state, run.Fight, now))
	then
		if state.fight then -- the raid boss is dead: the whole run counts
			state.wave = Stages.FightWaves
		end
		state.wavesCompleted = state.wave
		state.out.dirty = true
		Moveset.Fire(moveEnv, state, "Clear", nil, nil)
		if state.stage and state.wave >= Stages.ClearWave(state.world, state.stage) then
			Match.Finish(state, "Cleared")
			return
		end
		state.waveState = "Prep"
		state.nextWaveAt = now -- nothing left alive: the next wave starts at once
		state.bossAt = if state.mode ~= "Duel" and CoopWaves.IsBoss(state.wave + 1) then state.nextWaveAt else nil
	end
end

return Match
