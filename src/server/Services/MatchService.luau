-- Thin glue between the remotes, the profile and the pure Rules.Match. Owns the server's rooms: each running match has its
-- own room on one of Balance.MaxPlots plots (Rules/Plots), so Solo, Co-op and bot Duels run side by side in one server, and
-- every State / Enemies push goes only to the players of that room. A full server sends the next Solo / Co-op to a fresh one.
-- A Duel never uses the local ready-up: it is queued through QueueService and runs in a reserved "Duel server"
-- (this module detects that role from the TeleportData and starts the match itself). Only when the queue or the
-- teleport service is unavailable (Studio) does a human-vs-bot Duel run in the lobby server.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Balance = require(script.Parent.Parent.Config.Balance)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Matchmaking = require(script.Parent.Parent.Config.Matchmaking)
local Progression = require(script.Parent.Parent.Config.Progression)
local Passes = require(script.Parent.Parent.Config.Passes)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local ShopConfig = require(script.Parent.Parent.Config.Shop)
local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local RemoteGuard = require(script.Parent.Parent.Infrastructure.RemoteGuard)
local Board = require(script.Parent.Parent.Rules.Board)
local SecretAnnounce = require(script.Parent.Parent.Rules.SecretAnnounce)
local Admin = require(script.Parent.Parent.Rules.Admin)
local Bag = require(script.Parent.Parent.Rules.Bag)
local Catalog = require(script.Parent.Parent.Rules.Catalog)
local Bot = require(script.Parent.Parent.Rules.Bot)
local RaidFight = require(script.Parent.Parent.Rules.RaidFight)
local Burn = require(script.Parent.Parent.Rules.Burn)
local Claims = require(script.Parent.Parent.Rules.Claims)
local Daily = require(script.Parent.Parent.Config.Daily)
local Milestones = require(script.Parent.Parent.Config.Milestones)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)
local ShopService = require(script.Parent.ShopService)
local Deck = require(script.Parent.Parent.Rules.Deck)
local DuelRoom = require(script.Parent.Parent.Rules.DuelRoom)
local LoadingService = require(script.Parent.LoadingService)
local DuelSettle = require(script.Parent.Parent.Rules.DuelSettle)
local Matchmaker = require(script.Parent.Parent.Rules.Matchmaker)
local Rating = require(script.Parent.Parent.Rules.Rating)
local ResultCarry = require(script.Parent.Parent.Rules.ResultCarry)
local Teams = require(script.Parent.Parent.Rules.Teams)
local Economy = require(script.Parent.Parent.Rules.Economy)
local Rewards = require(script.Parent.Parent.Rules.Rewards)
local Formulas = require(script.Parent.Parent.Rules.Formulas)
local Match = require(script.Parent.Parent.Rules.Match)
local Speed = require(script.Parent.Parent.Rules.Speed)
local Quests = require(script.Parent.Parent.Rules.Quests)
local Stages = require(script.Parent.Parent.Config.Stages)
local ChallengeConfig = require(script.Parent.Parent.Config.Challenges)
local ChallengeRules = require(script.Parent.Parent.Rules.Challenges)
local RaidRules = require(script.Parent.Parent.Rules.Raids)
local RangerRules = require(script.Parent.Parent.Rules.Ranger)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local QuestConfig = require(script.Parent.Parent.Config.Quests)
local Roll = require(script.Parent.Parent.Rules.Roll)
local Shop = require(script.Parent.Parent.Rules.Shop)
local Stars = require(script.Parent.Parent.Rules.Stars)
local Settings = require(script.Parent.Parent.Rules.Settings)
local Titles = require(script.Parent.Parent.Rules.Titles)
local PublicProfile = require(script.Parent.Parent.Rules.PublicProfile)
local Upgrade = require(script.Parent.Parent.Rules.Upgrade)
local DiceStats = require(script.Parent.Parent.Rules.DiceStats)
local Evolution = require(script.Parent.Parent.Rules.Evolution)
local Mastery = require(script.Parent.Parent.Rules.Mastery)
local Market = require(script.Parent.Parent.Rules.Market)
local Refund = require(script.Parent.Parent.Rules.Refund)
local Traits = require(script.Parent.Parent.Rules.Traits)
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
local PlayerPolicy = require(script.Parent.PlayerPolicy)
local BadgeService = require(script.Parent.BadgeService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local ProfileService = require(script.Parent.ProfileService)
local PartyService = require(script.Parent.PartyService)
local AwayService = require(script.Parent.AwayService)
local Plots = require(script.Parent.Parent.Rules.Plots)
local QueueService = require(script.Parent.QueueService)
local VipService = require(script.Parent.VipService)
local AnnounceService = require(script.Parent.AnnounceService)

local MatchService = {}

local owner: Player? = nil
local order: { Player } = {} -- loaded players, oldest first
local plots = Plots.new(Balance.MaxPlots)
-- A room is { plot, participants, held, match, duelResults, rewards, xpFrom, loot, botState, lastScorePush }; a player in no
-- room is in the lobby. `duelResults` = the DuelResult per player, `xpFrom` = {XpFrom, LevelFrom, XpNeedFrom} taken before the reward.
local duelRoom = nil -- the one room of a reserved Duel server
local adminWorld: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- admin test hook: the world of this player's next run
local stageChoice: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- the stage a player picked (nil = Infinite mode)
local worldChoice: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- the world a player picked in the Play menu
-- Worlds 2 and 3 need their feature lock open and the previous world's final stage cleared
-- (admins skip the stage requirement). World 4 is an event world governed by its feature lock.
local function worldOpen(player: Player, world: number): boolean
	if world == 1 then
		return true
	end
	local admin = Admin.IsAllowed(player.UserId)
	if world == 4 then
		return FeatureLocks.CanAccess("World4", admin)
	end
	local profile = ProfileService.Get(player)
	local through = profile ~= nil and profile.StagesCleared[Stages.Flag(world - 1, Stages.Count)] == true
	return FeatureLocks.CanAccess("World" .. world, admin) and (admin or through)
end
local function worldOf(player: Player): number? -- an admin override wins over the menu pick; nil = World 1
	local world = adminWorld[player] or worldChoice[player]
	if world and not worldOpen(player, world) then
		return nil
	end
	return world
end
local challengeChoice: { [Player]: { Kind: string, Index: number, Key: string } } = setmetatable({}, { __mode = "k" }) :: any -- the challenge a player picked for Co-op (nil = the Story pick)
local pendingResult: { [Player]: any } = {} -- lobby: {Data, Until} validated Duel result carried in TeleportData
local PENDING_RESULT_SECONDS = 60 -- PendingResult rides every State push this long after join (the client may connect late)
local returning: { [Player]: boolean } = {} -- a lobby teleport is already in flight
local shuttingDown = false -- set first thing in BindToClose: leavers then Abort a Duel instead of forfeiting
-- A reserved Duel server (not a VIP server): PrivateServerId is set and nobody owns it.
local isDuelServer = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local soloServer = false -- a reserved server that hosts one fresh Solo run (not a Duel)
local soloAuto: { [Player]: boolean } = {} -- arrivals whose Solo run starts once they have loaded
local trySoloServer
local coopRoom: { number }? = nil -- a reserved server made for a Co-op pair: { leaderId, otherId }; the match starts when both loaded
local coopPick: any = nil -- the leader's run pick from their TeleportData (untrusted: the normal pick handlers check it)
local duelDesc = nil -- DuelRoom descriptor read from the first expected player's TeleportData
local duelFirstSeen = 0 -- server time the first expected player arrived
local duelArrived: { [number]: Player } = {} -- expected humans that joined, by UserId
local duelAborted = false -- the Duel was called off before it began (no DR)
local cancelledAt: { [Player]: number } = {} -- server time each player last cancelled a Duel search
local SEARCH_COOLDOWN_SECONDS = 4 -- a Cancel blocks the next Find match this long
local searchSince: { [Player]: number } = {} -- server time each searching player pressed Find match
local catalog = Catalog.Build(os.time()) -- the same display catalogue for every player
local featuredSlot = RollConfig.FeaturedSlot(os.time())
local lastTick = 0
local runRng = Random.new()
-- The gem bonus a player earns in this match: additive sources, so VIP (+10%) and a Co-op friend (+15%) together are +25%.
-- Returns the total as a fraction and the display list { {Name, Pct} } (the HUD's hover).
local function gemBonusOf(match: any?, player: Player): (number, { any })
	local sources, total = {}, 0
	if player.MembershipType == Enum.MembershipType.Premium then
		total += Balance.PremiumGemBonus
		table.insert(sources, { Name = "Roblox Premium", Pct = math.floor(Balance.PremiumGemBonus * 100 + 0.5) })
	end
	if VipService.IsVip(player) then
		total += Balance.VipGemBonus
		table.insert(sources, { Name = "VIP", Pct = math.floor(Balance.VipGemBonus * 100 + 0.5) })
	end
	if match and match.friendBonus then
		total += Balance.CoopFriendGemBonus
		table.insert(
			sources,
			{ Name = "Playing with a friend", Pct = math.floor(Balance.CoopFriendGemBonus * 100 + 0.5), Friend = true }
		)
	end
	return total, sources
end
local function lobbyGemBonus(player: Player): any
	local total, sources = gemBonusOf(nil, player)
	return { Total = math.floor(total * 100 + 0.5), Sources = sources }
end
local LOOT_TAIL = 60 -- newest drops each State push carries; far more than two waves drop
local rollRng = Random.new() -- server-only: every Roll draw
-- Shard drops rolled wave by wave for the run in progress (the HUD's loot feed); settle pays exactly these.
-- room.loot = { runId, wave, totals, dice, log }, totals/log by player: {[tabletId] = n} / { {Wave, Id, Count} }
local function newLoot()
	return { runId = -1, wave = 0, totals = {}, dice = {}, crystals = {}, log = {} }
end
-- The humans still in a room (a vote counts only for those): a faster speed needs all of them.
local function seatedHumans(room): { Player }
	local humans = {}
	for _, member in room.participants do
		if member.Parent ~= nil then
			table.insert(humans, member)
		end
	end
	return humans
end
-- The speed the votes give; a boss fight always runs at 1x (its cuts are dodged by hand).
local function roomSpeed(room): number
	if room.match.modDef and room.match.modDef.Fight then
		return 1
	end
	return Speed.Mult(room.votes, seatedHumans(room), room.match.mode == "Coop")
end
-- Room speed: each human's saved vote (Profile.SpeedVote) starts the match; the clock starts at match time `now`.
local function initSpeed(room, now: number)
	room.votes = {}
	for _, member in room.participants do
		local profile = ProfileService.Get(member)
		room.votes[member] =
			Speed.Allowed(if profile then profile.SpeedVote else 1, VipService.Owns(member, "TripleSpeed"))
	end
	room.clock = Speed.NewClock(now)
	room.clock.mult = roomSpeed(room)
end
local function rollLoot(room)
	local match, participants, loot = room.match, room.participants, room.loot
	if match.stage then
		return -- stage runs have no wave drops: dice, shards and crystals come from Infinite mode
	end
	if loot.runId ~= match.runId then
		loot = newLoot()
		loot.runId = match.runId
		room.loot = loot
	end
	while loot.wave < match.wavesCompleted do
		loot.wave += 1
		for seat, player in participants do
			local profile = ProfileService.Get(player)
			local log = loot.log[player] or {}
			loot.log[player] = log
			local hard = Worlds.Hard(match.world) and match.mode ~= "Duel" -- a Duel's world is only its map: no world loot scaling
			local pay = Formulas.WorldMul(if hard then match.world else 1)
			local gems = math.floor(
				Formulas.BonusGems(Formulas.WaveGems(loot.wave), math.floor((gemBonusOf(match, player)) * 100 + 0.5))
					* pay.Gems
			)
			table.insert(log, { Wave = loot.wave, Id = "Gems", Count = gems }) -- display only: settle pays from Formulas
			table.insert(
				log,
				{ Wave = loot.wave, Id = "Gold", Count = math.floor(Formulas.WaveGold(loot.wave) * pay.Gold) }
			)
			local seats = match.bossDropByWave[loot.wave]
			local die = if profile and seats then seats[seat] or nil else nil -- this seat's roll at boss spawn
			if die then
				local won = loot.dice[player] or {}
				won[die] = (won[die] or 0) + 1
				loot.dice[player] = won
				table.insert(log, { Wave = loot.wave, Id = die, Count = 1 })
			end
			local drops = if profile then Quests.WaveDrops(loot.wave, if hard then match.world else 1) else nil
			if profile and hard and Quests.Rng:NextNumber() * 100 < Balance.WorldPay[match.world].CrystalPct then
				local n = Quests.Rng:NextInteger(Balance.World2.CrystalMin, Balance.World2.CrystalMax)
				loot.crystals[player] = (loot.crystals[player] or 0) + n
				table.insert(log, { Wave = loot.wave, Id = "TraitCrystals", Count = n })
			end
			if drops then
				local totals = loot.totals[player] or {}
				for id, count in drops do
					totals[id] = (totals[id] or 0) + count
					table.insert(log, { Wave = loot.wave, Id = id, Count = count })
				end
				loot.totals[player] = totals
			end
		end
	end
end
local rollForce = {} -- [userId] = {Rarity, Left}: an admin's forced rarity for that player's next rolls; memory only, dropped when they leave
local lastMinute = os.time() // 60 -- the last Meta check: a new hour, a new day or a player's Daily opening

local CLAIM_REASON = {
	Quest = Analytics.Reason.QuestClaim,
	Milestone = Analytics.Reason.MilestoneClaim,
	RankReward = Analytics.Reason.MilestoneClaim,
	Login = Analytics.Reason.LoginClaim,
	Unlock = Analytics.Reason.MilestoneClaim,
	Pass = Analytics.Reason.MilestoneClaim,
}

local function seatFor(player: Player): number?
	local room = plots:RoomOf(player)
	return room and table.find(room.participants, player)
end

-- The new-player funnels (Analytics.Steps), with what this player has done in the run they are in.
local function logFunnels(player: Player)
	local room, index = plots:RoomOf(player), seatFor(player)
	local match = if room then room.match else nil
	Analytics.Progress(player, ProfileService.Get(player), match, match and index and Match.Seat(match, index))
end

-- The player is seated in a match that is running.
local function playing(player: Player): boolean
	local room = plots:RoomOf(player)
	return room ~= nil and room.match ~= nil and room.match.phase == "Playing"
end

local function byId(a, b)
	return a.Id < b.Id
end

local function boardView(match, seat)
	local view = {}
	for i = 1, Balance.BoardCells do
		local die = seat.board[i]
		view[i] = if die
			then {
				T = die.type,
				P = die.pip,
				L = if die.lockedBy or (die.lockedUntil and match.lastNow < die.lockedUntil) then true else nil,
				LH = if die.lockedBy then die.lockHits else nil, -- taps left to break that lock (the client shows the number)
				Sw = Board.SewnTypes(die), -- the dice sewn into a Patchwork
				Tn = die.taint, -- touched by the black water: half damage until it is merged
				Sh = seat.shiny[die.type], -- wears its Shiny look
			}
			else false
	end
	return view
end

-- Everything the lobby needs to draw the Find match button for this player.
local function duelUnlocked(profile): boolean
	return Progression.Level(profile.Xp, Progression.Account) >= Balance.DuelMinLevel
end

local function canQueue(profile, match): boolean
	return not isDuelServer
		and duelUnlocked(profile)
		and (match == nil or match.phase ~= "Playing")
		and Deck.IsReady(profile)
end

local function snapshot(player: Player)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return { Phase = if ProfileService.LoadState(player) == "Failed" then "Failed" else "Loading" }
	end
	local watched = plots:Watching(player) -- an admin who looks on gets that player's match on top of their own lobby data
	local subject = watched or player
	local room = plots:RoomOf(subject)
	local match = if room then room.match else nil
	local out = {
		Gold = profile.Gold,
		BestWave = profile.BestWave,
		BestWave2 = profile.BestWave2 or 0,
		StagesCleared = profile.StagesCleared,
		StageStars = profile.StageStars,
		Stage = if match then match.stage else nil,
		FeatureAccess = {
			World2 = worldOpen(player, 2),
			World3 = worldOpen(player, 3),
			World4 = worldOpen(player, 4),
			TraitReroll = FeatureLocks.CanAccess("TraitReroll", Admin.IsAllowed(player.UserId)),
			Challenges = FeatureLocks.CanAccess("Challenges", Admin.IsAllowed(player.UserId)),
			Raids = FeatureLocks.CanAccess("Raids", Admin.IsAllowed(player.UserId)),
			EventUruk = FeatureLocks.CanAccess("EventUruk", Admin.IsAllowed(player.UserId)),
			Ranger = FeatureLocks.CanAccess("Ranger", Admin.IsAllowed(player.UserId)),
			Trading = FeatureLocks.CanAccess("Trading", Admin.IsAllowed(player.UserId)),
		},
		RunsPlayed = profile.RunsPlayed,
		Onboarded = profile.Onboarded == true, -- the first-match Spotlight steps (client OnboardingSteps) run only while false
		TrialCleared = profile.TrialCleared,
		MP = 0,
		SummonCost = Formulas.SummonCost(0),
		Wave = 0,
		Lives = 0,
		MaxLives = Balance.StartLives,
		Board = {},
		CanSolo = not isDuelServer,
		CanParty = not isDuelServer,
		Party = PartyService.View(player), -- {Code, Leader, Members = {{UserId, Name, Rank, Tier}}, Searching} or nil
		CanQueue = canQueue(profile, match),
		DuelLocked = not duelUnlocked(profile), -- 1v1 opens at Balance.DuelMinLevel
		DuelLevel = Balance.DuelMinLevel,
		QueueState = QueueService.State(player),
		QueueSince = searchSince[player],
		QueueBotAfter = Matchmaking.BotAfterSeconds,
		CanSurrender = false,
		InDuelServer = isDuelServer,
		DuelWaiting = isDuelServer and duelRoom == nil and not duelAborted,
		Rating = Rating.View(profile.Rating),
	}
	if out.Party then
		for _, member in out.Party.Members do
			local who = Players:GetPlayerByUserId(member.UserId)
			local memberProfile = if who then ProfileService.Get(who) else nil
			if memberProfile then
				local view = Rating.View(memberProfile.Rating)
				member.Rank, member.Tier = view.Rank, view.Tier -- the DR emblem beside the name
			end
		end
	end
	for i = 1, Balance.BoardCells do
		out.Board[i] = false
	end
	local pending = pendingResult[player]
	if pending and os.clock() >= pending.Until then
		pendingResult[player] = nil
		pending = nil
	end
	out.PendingResult = if pending then pending.Data else nil -- lobby only: a Duel result carried by teleport
	if match == nil then
		out.Phase = "Lobby" -- a match running for others never touches this player: it is not even sent to them
		return out
	end
	local participants, loot, rewards, duelResults, xpFrom =
		room.participants, room.loot, room.rewards, room.duelResults, room.xpFrom
	local index = table.find(participants, subject)
	local clock = room.clock
	out.Clock = { Real = clock.real, Sim = clock.sim, Mult = clock.mult }
	local humans = seatedHumans(room)
	out.Speed = if match.modDef and match.modDef.Fight
		then nil
		else { -- the raid runs at 1x: its cuts are dodged by hand
			Rate = clock.mult,
			Mine = room.votes[subject] or 1,
			Votes = Speed.Count(room.votes, humans, Speed.FAST),
			TripleVotes = Speed.TripleCount(room.votes, humans, room.match.mode == "Coop"),
			Need = #humans,
		}
	local seat = Match.Seat(match, index)
	local partner = Match.Seat(match, 3 - index)
	out.Phase = match.phase
	out.Seat = index
	out.PlayerCount = match.playerCount
	out.MP = seat.mp
	out.SummonCost = Match.SummonCost(seat)
	out.Summons = seat.summons
	out.Merges = seat.merges or 0
	out.Lent = seat.lent -- the die borrowed for a new player's first game
	out.CastHold = match.castHold == "Wait" -- the match stands still until they press its star
	out.CastTaught = if seat.lent then seat.lesson == true else nil
	if match.stage and not (match.raid or match.ranger or match.challenge) then
		out.StarGoal = Stars.Goal(match.world, match.stage, seat)
	end
	out.Wave = match.wave
	out.WavesCompleted = match.wavesCompleted
	if match.mode ~= "Duel" then -- the HUD's gem bonus badge and loot feed (Duels pay differently)
		local bonus, sources = gemBonusOf(match, subject)
		local pct = math.floor(bonus * 100 + 0.5)
		out.GemBonus = { Total = pct, Sources = sources }
		local log = if loot.runId == match.runId then loot.log[subject] else nil
		if log then -- the newest drops only: the whole log grows all run and State goes out many times a second
			out.Loot, out.LootCount = table.move(log, math.max(1, #log - LOOT_TAIL + 1), #log, 1, {}), #log
		end
	end
	local scores = {} -- the in-game player list: only the players of this match, with their total damage
	for _, member in participants do
		local at = table.find(participants, member)
		if at then
			table.insert(
				scores,
				{ UserId = member.UserId, Damage = math.floor(Match.Seat(match, at).damageDealt or 0) }
			)
		end
	end
	out.Scores = scores
	out.Mode = match.mode
	out.World = match.world
	out.Map = match.map -- a raid's own map, else nil (the world's)
	out.CanSurrender = match.phase == "Playing" -- every mode: the HUD flag
	out.Lives = match.lives
	if match.mode == "Duel" then
		local other = 3 - index
		out.Lives = seat.lives
		out.OpponentLives = partner.lives
		local opponent = participants[other]
		local opponentDr = match.duelDr[other]
		out.Opponent = {
			Name = if opponent then opponent.DisplayName elseif match.bot then match.bot.Name else "Opponent",
			DR = opponentDr,
			Rank = Rating.RankOf(opponentDr).Name,
			IsBot = match.bot ~= nil,
		}
		out.DuelResult = if match.phase == "Ended" then duelResults[player] else nil
	end
	out.NextWaveAt = if match.waveState == "Prep"
			and match.phase == "Playing"
			and match.nextWaveAt ~= math.huge
		then match.nextWaveAt + match.paused
		else nil
	out.RoundEndsAt = if match.mode == "Duel"
			and match.phase == "Playing"
			and match.waveState == "Active"
			and not match.bossSpawned
		then match.waveStartAt + Match.RoundTime(match.wave)
		else nil -- Duel: when this wave's round timer runs out and the boss comes
	out.BossVariant = match.nextBossVariant -- the boss that comes next, fixed until it spawns
	out.BossWave = Match.NextBossWave(match)
	out.Intro = match.intro
	out.Fight = RaidFight.View(match, index) -- the raid's boss fight, kept on the results: health left, phase, marked cells, clash
	out.Stops = RaidFight.FirstStops(match)
	if out.Fight then
		out.Fight.Break = Match.BreakShare(match, match.fight.boss)
	end
	out.CanMove = if match.modDef and match.modDef.Fight then true else nil -- a die may be dragged to an empty cell
	out.CanSwap = if out.CanMove and match.modDef.Fight.Swap then true else nil -- ... and onto a die it cannot merge with
	out.StageWaves = if match.stage and not out.CanMove then Stages.ClearWave(match.world, match.stage) else nil -- Story stages show WAVE n/total
	out.BossPlan = Match.BossPlan(match, 4) -- read-only: upcoming boss waves, all fixed by runId
	out.Result = match.result
	-- Music needs the run kind on every snapshot, including late joins into a raid.
	out.RunKind = if match.raid
		then "Raid"
		elseif match.ranger then "Ranger"
		elseif match.challenge then "Challenge"
		elseif match.stage then "Story"
		else "Infinite"
	if out.RunKind ~= "Story" and not seat.firstPair and Match.CanSend(match) then -- the SKIP WAVE? card; Story stays calm
		out.Send = { Mp = Balance.SendWaveMp, Mine = seat.sendWave == match.wave, Votes = Match.SendVotes(match) }
	end
	if match.phase == "Ended" then -- read-only result-card extras; the client only displays them
		out.Stage = if match.ranger then match.ranger.Level elseif out.RunKind == "Story" then match.stage else nil
		out.Kills = if match.mode == "Duel" then seat.kills else match.kills -- Co-op: the shared lane total
		out.DurationSec = math.max(0, math.floor(match.playedReal or (match.lastNow - match.startedAt))) -- real seconds, not sim
		local opponent = if match.mode == "Duel" then participants[3 - index] else nil
		out.OpponentUserId = if opponent and match.bot == nil then opponent.UserId else nil
	end
	if match.phase == "Ended" then
		local before = xpFrom[player]
		if before then
			out.XpFrom, out.LevelFrom, out.XpNeedFrom = before.XpFrom, before.LevelFrom, before.XpNeedFrom
		end
		local duel = out.DuelResult
		out.RatingBefore = if type(duel) == "table" then duel.DRBefore else nil
	end
	local reward = rewards[player]
	out.RewardGold, out.RewardXp, out.RewardGems =
		if reward then reward.Gold or 0 else nil,
		if reward then reward.Xp or 0 else nil,
		if reward then reward.Gems or 0 else nil
	if reward then -- the shards and boss dice the run dropped, for the results cells
		out.Stars = reward.Stars -- a cleared Story stage (Rules/Stars)
		local drops = {}
		for id, count in reward.Items or {} do
			local item = Inventory.Items[id]
			table.insert(
				drops,
				{ Id = id, Name = item and item.Name, Rarity = item and item.Rarity, Count = count, Item = true }
			)
		end
		for id, count in reward.Dice or {} do
			-- a Story run pays a die only on a new player's first win: the client plays the roll cutscene for it. A raid's die is a
			-- drop: shown like every other reward, a Secret after its own cutscene (RaidDropShow)
			table.insert(drops, { Id = id, Count = count, Roll = (match.stage ~= nil and match.raid == nil) or nil })
		end
		for id in reward.Shiny or {} do
			table.insert(drops, { Id = id, Count = 1, Cell = "ShinyDie" })
		end
		if (reward.TraitCrystals or 0) > 0 then
			table.insert(drops, { Id = "TraitCrystals", Count = reward.TraitCrystals, Cell = "TraitCrystal" })
		end
		if (reward.RaidTokens or 0) > 0 then
			table.insert(drops, { Id = "RaidTokens", Count = reward.RaidTokens, Cell = "RaidToken" })
		end
		if (reward.PassXp or 0) > 0 then
			table.insert(drops, { Id = "PassXp", Count = reward.PassXp, Cell = "PassXp" }) -- the Odyssey Pass (Rules/Pass)
		end
		if (reward.Lapis or 0) > 0 then
			table.insert(drops, { Id = "Lapis", Count = reward.Lapis, Cell = "Lapis" })
		end
		table.sort(drops, byId)
		out.Drops = if #drops > 0 then drops else nil
	end
	out.Tiers = Match.TiersView(seat)
	out.Duo = if match.phase == "Playing" then Match.DuoView(match, index) else nil
	out.Streak = if match.phase == "Playing" then Match.StreakView(match, index) else nil
	out.Moves = if match.phase == "Playing" then Match.MovesView(match, index) else nil -- tap buttons, pip tier rows, evolution, meters
	out.DiceStats = if match.phase == "Playing" then DiceStats.View(match, index) else nil -- live per-die stats + modifiers for the stats popup
	out.ChronoCells = if match.phase == "Playing" then Match.SupportCells(seat, "L07") else nil
	out.BossEffects = if match.phase == "Playing" then Match.EffectsView(match) else nil -- marks / regen / wards / slowed dice (client boss VFX)
	out.Board = boardView(match, seat)
	out.PartnerBoard = if partner then boardView(match, partner) else nil
	out.Burn, out.BurnEnded = Burn.View(seat, match)
	if partner then
		out.PartnerBurn, out.PartnerBurnEnded = Burn.View(partner, match)
	end
	if watched then
		out.Watching = watched.DisplayName -- the client shows the match and sends nothing
		out.CanSurrender, out.CastHold, out.Send = false, false, nil
	end
	return out
end

local function push(player: Player)
	local watched = plots:Watching(player)
	if watched and not playing(watched) then
		plots:Watch(player, nil) -- that match is over: back to their own lobby
	end
	-- Read by the client's Tab list (rank icon, name, gems); InMatch keeps lobby and in-game players apart.
	local profile = ProfileService.Get(player)
	if profile then
		local dr = profile.Rating.DR
		player:SetAttribute("Rank", Rating.RankOf(dr).Name .. Rating.TierOf(dr))
		player:SetAttribute("Gems", profile.Gems)
		for w = 2, Worlds.Count do
			player:SetAttribute("World" .. w .. "Access", worldOpen(player, w)) -- the Co-op invite list hides players who cannot enter the chosen world
		end
	end
	local room = plots:RoomOf(player)
	local match = if room then room.match else nil
	local live = match ~= nil and match.phase ~= "Ended" -- a finished match is back to the lobby list
	player:SetAttribute("MatchWorld", if live then match.map or match.world or 1 else nil) -- the map under the name
	local waves = if not (live and match.stage)
		then nil
		elseif match.fight then Stages.FightWaves
		else Stages.ClearWave(match.world or 1, match.stage)
	player:SetAttribute("MatchWaves", waves) -- nil = no last wave (Infinite, 1v1)
	player:SetAttribute("MatchDuel", if live and match.mode == "Duel" then true else nil)
	player:SetAttribute("InMatch", live)
	player:SetAttribute("MatchPlot", if live and room then room.plot else nil) -- whose punches a client replays (TapController)
	Net.Fire("State", player, snapshot(player))
end

-- {{Id, Quantity}} sorted by Id for a {[id] = count} map.
local function quantities(map)
	local list = {}
	for id, quantity in map do
		table.insert(list, { Id = id, Quantity = quantity })
	end
	table.sort(list, byId)
	return list
end

-- Lobby data for one player, sent to that player only. Arrays only (no sparse keys).
-- Saved team presets as {["1"] = {ids}, ...} (string keys: a sparse number-keyed table does not survive a remote).
local function teamsView(profile)
	local out = {}
	for key, ids in profile.Teams do
		out[key] = table.clone(ids)
	end
	return out
end

local function meta(player: Player, profile)
	local dice = {}
	for id, die in profile.Dice do
		table.insert(dice, {
			Id = id,
			Level = die.Level,
			Copies = die.Copies,
			Trait = die.Trait,
			StoredTrait = die.StoredTrait,
			Evo = die.Evo,
			Mas = die.Mas,
			Shiny = Rewards.Look(profile, id), -- nil = no card, true = worn, false = switched off
			No = die.No, -- its number (Rules/Numbers)
		})
	end
	table.sort(dice, byId)
	local equipped = {}
	for _, id in profile.Cosmetics.Equipped do
		equipped[id] = true
	end
	local cosmetics = {}
	for id in profile.Cosmetics.Owned do
		table.insert(cosmetics, { Id = id, Equipped = equipped[id] == true })
	end
	table.sort(cosmetics, byId)
	local pity = {}
	for _, pool in RollConfig.Pools do
		table.insert(pity, {
			Pool = pool.Id,
			Count = profile.RollPity[pool.Id] or 0,
			Secret = profile.RollSecretPity[pool.Id] or 0,
		})
	end
	local purchases = {}
	for _, offer in ShopConfig.Offers do
		if offer.Limit or offer.FirstBonus then
			table.insert(purchases, { Id = offer.Id, Count = profile.Purchases[offer.Id] or 0 })
		end
	end
	local level, xpInto, xpNeed = Progression.Level(profile.Xp, Progression.Account)
	local now = os.time()
	local view, claims = Quests.View(profile, now, Admin.IsAllowed(player.UserId)), Claims.View(profile, now)
	return {
		Dice = dice,
		Deck = table.clone(profile.Deck),
		Teams = teamsView(profile), -- {[slot 1..5] = {dieIds}} for the saved presets only
		Quests = view.Quests,
		DiceQuests = view.DiceQuests, -- owned dice: {Id, Kills, Boss, Pip, Level, Evo, Claimed bitmask} (Shared/DiceQuestDefs names and goals them)
		DailyResetAt = view.DailyResetAt,
		WeeklyResetAt = view.WeeklyResetAt,
		Login = claims.Login,
		Milestones = claims.Milestones,
		RankRewards = claims.RankRewards,
		LevelSeen = claims.LevelSeen,
		Locked = claims.Locked,
		Rating = Rating.View(profile.Rating),
		DoubleRun = profile.DoubleRun ~= nil and profile.DoubleRun.RunId ~= 0, -- the results screen offers Double Rewards
		Gems = profile.Gems,
		TraitCrystals = profile.TraitCrystals, -- the Trait Reroll NPC spends them
		RaidTokens = profile.RaidTokens, -- the raid page shows them, the Evolver spends them
		Lapis = profile.Lapis, -- the event's roll menu and shop spend it
		Pass = claims.Pass, -- the Odyssey Pass menu
		Codes = claims.Codes, -- the Codes menu's tickets: public codes only
		CommunityClaimed = profile.Redeemed.community == true, -- the Rewards NPC's gift was taken
		BoardClaimed = LeaderboardService.Claimed(profile), -- the Leaderboard NPC's season reward was taken
		Gold = profile.Gold, -- die level-ups spend it
		CritBonus = Upgrade.CritBonus(profile) + Mastery.CritBonus(profile), -- account crit damage percent earned from die levels and masteries
		MasteryOn = Balance.Masteries.Enabled, -- the Bag shows the MASTER button at a die's top level only while on
		Challenges = ChallengeRules.View(profile, now, Admin.IsAllowed(player.UserId)), -- the half-hourly, daily and weekly challenges for the Play menu's Challenges page
		Ranger = RangerRules.View(profile), -- [world] = the three Ranger levels for the Play menu's Ranger page
		Market = Market.View(profile, now), -- the lobby shops: today's stock
		Raids = RaidRules.View(profile), -- one row per raid (Play menu's Raids page)
		Refund = Refund.Pending(profile), -- { Gems, Coins, Breakdown } while the revamp refund waits for its claim popup, else nil
		Xp = profile.Xp,
		PlaySeconds = profile.PlaySeconds,
		Level = level,
		XpInto = xpInto,
		XpNeed = xpNeed,
		Items = quantities(profile.Items),
		CardNo = table.clone(profile.CardNo), -- { [card id] = { number, ... } }
		Cosmetics = cosmetics,
		Settings = table.clone(profile.Settings), -- {[settingId] = value}; a missing id is its default
		Titles = Titles.View(profile, level, player.UserId), -- { Equipped = id or "", Earned = {[id] = true} } (Shared/TitleDefs)
		GemBonus = lobbyGemBonus(player), -- { Total, Sources } for the lobby HUD's gem tag (a Co-op friend adds more in a match)
		RollAllowed = true, -- rolling with earned Gems is never region-blocked; only buying Gems / random dice with Robux is (GemBuyAllowed)
		GemBuyAllowed = PlayerPolicy.RollAllowed(player), -- false until the policy answer arrives (fail closed)
		RollDiscountPct = if VipService.IsVip(player) then RollConfig.VipDiscountPct else 0, -- VIP pass perk
		VipOffer = if Passes.Vip.Id ~= 0
				and not VipService.IsVip(player) -- the pass for sale: nil once owned or not created
			then { PassId = Passes.Vip.Id, Robux = Passes.Vip.Robux, Pct = RollConfig.VipDiscountPct }
			else nil,
		AutoRollOwned = VipService.Owns(player, "AutoRoll"), -- the Roll menu's AUTO toggle (client-side loop of normal rolls)
		AutoRollOffer = if Passes.AutoRoll.Id ~= 0 and not VipService.Owns(player, "AutoRoll")
			then { PassId = Passes.AutoRoll.Id, Robux = Passes.AutoRoll.Robux }
			else nil,
		DisplayAllOwned = VipService.Owns(player, "DisplayAll"), -- all 5 equipped dice follow in the lobby (LobbyDiceService)
		DisplayAllOffer = if Passes.DisplayAll.Id ~= 0 and not VipService.Owns(player, "DisplayAll")
			then { PassId = Passes.DisplayAll.Id, Robux = Passes.DisplayAll.Robux }
			else nil,
		TripleSpeedOwned = VipService.Owns(player, "TripleSpeed"), -- the match HUD's 3x button
		TripleSpeedOffer = if Passes.TripleSpeed.Id ~= 0 and not VipService.Owns(player, "TripleSpeed")
			then { PassId = Passes.TripleSpeed.Id, Robux = Passes.TripleSpeed.Robux }
			else nil,
		Pity = pity, -- {{Pool, Count, Secret}}: rolls toward each pool's two guarantees, in Config/Roll order
		Purchases = purchases, -- {{Id, Count}}: purchases of each limited Shop offer, in Config/Shop order
		SuperRollUntil = profile.SuperRollUntil, -- same for the Super Roll Potion
		RollPotionUntil = profile.RollPotionUntil, -- os.time the Roll Potion runs to (the client compares it with its own clock)
	}
end

local function pushMeta(player: Player)
	local profile = ProfileService.Get(player)
	if profile ~= nil then
		Net.Fire("Meta", player, meta(player, profile))
	end
end

local function pushAll()
	for _, player in Players:GetPlayers() do
		push(player)
	end
end

-- State to the players of one room only: nobody else is told about this match.
local function pushRoom(room)
	for _, player in plots:Audience(room) do
		if player.Parent ~= nil then
			push(player)
		end
	end
end

-- Drains the room's outbox to its players: Enemies batch if non-empty, State if changed.
local function flush(room, intent: boolean?)
	local match = room.match
	if match == nil then
		return
	end
	local batch, dirty = Match.TakeOut(match)
	if #batch.S > 0 or #batch.H > 0 or #batch.R > 0 or #batch.F > 0 or #batch.A > 0 then
		for _, player in plots:Audience(room) do
			if player.Parent ~= nil then
				Net.Fire("Enemies", player, batch)
			end
		end
	end
	if dirty or intent then
		pushRoom(room)
	end
end

-- Stage waves pay as they are completed. Settlement pays any outstanding amount
-- and the first-clear bonus; lost and aborted runs keep their earned waves.
-- A Challenge or Ranger run borrows Story stage 6 of its map: runFlag names its own clear flag (Ranger) or is false (Challenge: nothing
-- unlocks), and rewardMul scales the pay.
local function runFlagOf(match): string?
	if match.runFlag ~= nil then
		return match.runFlag or nil
	end
	return Stages.Flag(match.world, match.stage)
end

local function stageSpec(match, profile)
	local flag = runFlagOf(match)
	local mul = match.rewardMul or 1
	local cleared = match.result == "Cleared"
	local first = cleared and flag ~= nil and profile.StagesCleared[flag] ~= true
	local total = if match.ranger
		then RangerRules.Pay(match.ranger.World, match.ranger.Level, first, match.wavesCompleted)
		else Stages.Reward(match.world, match.stage, first, mul, match.wavesCompleted)
	if first and flag == Stages.FirstWin.Flag then
		total.Dice = { [Shop.RandomDie(Stages.FirstWin.Rarity)] = 1 }
	end
	local prior = profile.StageWaveReward
	local remainder = table.clone(total)
	if prior and prior.RunId == match.runId then
		for _, key in { "Gold", "Gems", "Xp" } do
			remainder[key] = math.max(0, (total[key] or 0) - (prior[key] or 0))
		end
	end
	for _, key in { "Gold", "Gems", "Xp" } do
		if remainder[key] == 0 then
			remainder[key] = nil
		end
		if total[key] == 0 then
			total[key] = nil
		end
	end
	return { Bundle = remainder, TotalBundle = total, Flag = if cleared then flag else nil }
end

local function payStageWaves(room)
	local match = room.match
	if not match or not match.stage or match.wavesCompleted <= 0 or match.result == "Error" then
		return
	end
	local mul = match.rewardMul or 1
	for _, player in room.participants do
		local profile = ProfileService.Get(player)
		if not profile or profile.LastRewardRunId == match.runId then
			continue
		end
		local prior = profile.StageWaveReward
		if not prior or prior.RunId ~= match.runId then
			prior = { RunId = match.runId, Waves = 0, Gold = 0, Gems = 0, Xp = 0 }
		end
		if prior.Waves >= match.wavesCompleted then
			continue
		end
		local level, into, need = Progression.Level(profile.Xp, Progression.Account)
		local total = Stages.Reward(match.world, match.stage, false, mul, match.wavesCompleted)
		local grant = {}
		for _, key in { "Gold", "Gems", "Xp" } do
			local amount = total[key] - prior[key]
			if amount > 0 then
				grant[key] = amount
			end
		end
		local ok = Rewards.Apply(profile, grant)
		if ok then
			room.xpFrom[player] = room.xpFrom[player] or { XpFrom = into, LevelFrom = level, XpNeedFrom = need }
			profile.StageWaveReward = {
				RunId = match.runId,
				Waves = match.wavesCompleted,
				Gold = total.Gold,
				Gems = total.Gems,
				Xp = total.Xp,
			}
			ProfileService.MarkChanged(player)
			ProfileService.SaveSoon(player)
		end
	end
end

local function settle(room, skipPlayer: Player?)
	local match, participants = room.match, room.participants
	if match == nil or match.phase ~= "Ended" or match.rewardGranted then
		return
	end
	match.rewardGranted = true
	plots:Release(room) -- the plot is free for the next match; the room stays until its players leave it
	local rewards, duelResults, xpFrom, loot = room.rewards, room.duelResults, room.xpFrom, room.loot
	for _, player in participants do
		local profile = if player ~= skipPlayer then ProfileService.Get(player) else nil
		if profile and not xpFrom[player] then
			local level, into, need = Progression.Level(profile.Xp, Progression.Account)
			xpFrom[player] = { XpFrom = into, LevelFrom = level, XpNeedFrom = need }
		end
	end
	if match.result == "Duel" then
		-- DR and Gold apply once (Rating guards by run id); no quests for a Duel.
		local profiles = {}
		for index, player in participants do
			profiles[index] = if player ~= skipPlayer then ProfileService.Get(player) else nil
		end
		local vsBot = match.bot ~= nil
		local before = {}
		for index, profile in profiles do
			before[index] = Analytics.Snap(profile)
		end
		local results = DuelSettle.Run(
			profiles,
			match.duelDr,
			match.duel,
			match.runId,
			match.wavesCompleted,
			if vsBot then Matchmaking.BotGoldFactor else nil,
			vsBot
		)
		local now = os.time()
		for index, player in participants do
			local profile = profiles[index]
			if profile == nil then
				continue
			end
			if not vsBot then
				-- Two humans: each remembers the other (cooldown). A bot is never recorded.
				local opponent = participants[3 - index]
				if opponent then
					Matchmaker.Record(profile, opponent.UserId, now)
				end
			end
			duelResults[player] = results[index]
			local result = results[index]
			if result and not vsBot and result.Outcome == "Win" and result.Why ~= "EarlyForfeit" then
				Quests.Bump(profile, "DuelWins", 1, now) -- a duel against a player only (a bot never counts)
			end
			if result then
				rewards[player] = { Gold = result.Gold, Xp = result.Xp, Gems = result.Gems }
				local who = if vsBot then "Bot" else "Human"
				Analytics.Settle(
					player,
					profile,
					before[index],
					Analytics.Reason.DuelPayout,
					{ fields = { result.Outcome, who } }
				)
			end
			ProfileService.MarkChanged(player) -- Changed pushes State and Meta (DR, Gold, Recent)
			ProfileService.SaveSoon(player)
			LeaderboardService.DR(player, profile.Rating.DR)
		end
		return
	end
	if match.mode == "Duel" then
		return -- an Aborted or Error Duel: no DR, no quest rewards, no reward panel
	end
	if match.result ~= "Lost" and match.result ~= "Aborted" and match.result ~= "Cleared" then
		return
	end
	for index, player in participants do
		local profile = if player ~= skipPlayer then ProfileService.Get(player) else nil
		if profile then
			local seat = Match.Seat(match, index)
			local before = Analytics.Snap(profile)
			local storyClear = match.stage ~= nil
				and match.result == "Cleared"
				and not (match.raid or match.ranger or match.challenge)
			local ok, bundle, passXp = Quests.SettleRun(
				profile,
				match.runId,
				match.wavesCompleted,
				match.kills,
				os.time(),
				seat.deck,
				(gemBonusOf(match, player)),
				if loot.runId == match.runId then loot.totals[player] or {} else nil,
				if loot.runId == match.runId then loot.dice[player] or {} else nil,
				match.world,
				if loot.runId == match.runId then loot.crystals[player] else nil,
				if match.stage then stageSpec(match, profile) else nil,
				{ -- this seat's quest record (Rules/Quests.RunCounts applies the Active rule and the caps)
					Summons = seat.summons,
					Merges = seat.merges or 0,
					BossKills = seat.bossKills,
					Pip5 = seat.pip5,
					Pip7 = seat.pip7,
					Peak = seat.peak,
					KillsBy = seat.killsBy,
					BossBy = seat.bossBy,
					Coop = match.mode == "Coop",
					Ranger = match.ranger ~= nil and match.result == "Cleared",
					Cleared = match.result == "Cleared",
					Mode = if match.raid
						then (if RaidRules.Find(match.raid.Index).Feature == "EventUruk" then "Odyssey" else "Raid")
						elseif match.ranger then "Ranger"
						elseif match.challenge then "Challenge"
						elseif match.stage then "Story"
						else "Infinite",
					Seconds = match.playedReal,
					Admin = Admin.IsAllowed(player.UserId),
					Flawless = storyClear and match.lives >= Balance.StartLives,
				}
			)
			local paid: boolean, got: any = false, nil
			local stars = nil
			if ok and storyClear then
				stars, got = Stars.Settle(profile, match.world, match.stage, match.lives, seat)
				paid = got ~= nil
			elseif ok and match.challenge and match.result == "Cleared" then
				-- one pay per key (Rules/Challenges.Claim); not part of the run bundle, so Double Rewards never repeats it
				paid, got = ChallengeRules.Claim(profile, match.challenge, os.time(), Random.new())
				if paid then
					Quests.Bump(profile, "ChallengeClears", 1, os.time())
				end
			elseif ok and match.ranger and match.result == "Cleared" then
				local items = RangerRules.Roll(match.ranger.World, match.ranger.Level, Random.new())
				got = { Items = if next(items) then items else nil }
				paid = got.Items ~= nil and Rewards.Apply(profile, got)
			elseif ok and match.raid and match.result == "Cleared" then
				-- the raid's flat pay (Rules/Raids.Claim)
				paid, got = RaidRules.Claim(profile, match.raid.Index, Random.new())
			end
			if paid then
				bundle.Gems = (bundle.Gems or 0) + (got.Gems or 0)
				bundle.TraitCrystals = (bundle.TraitCrystals or 0) + (got.TraitCrystals or 0)
				bundle.RaidTokens = got.RaidTokens
				bundle.Lapis = got.Lapis
				for _, map in { "Items", "Dice" } do -- Dice: the raid's die drops
					for id, n in got[map] or {} do
						bundle[map] = bundle[map] or {}
						bundle[map][id] = (bundle[map][id] or 0) + n
					end
				end
			end
			if ok then
				bundle.Stars, bundle.PassXp = stars, passXp
				bundle.Shiny = Rewards.ShinyLuck(bundle.Dice or {}, Random.new())
				Rewards.Apply(profile, { Shiny = bundle.Shiny })
				rewards[player] = bundle
				Analytics.Settle(player, profile, before, Analytics.Reason.RunPayout, { fields = { match.mode } })
				Analytics.Progress(player, profile, match, seat)
				BadgeService.Run(player, match.wavesCompleted)
				local won = if loot.runId == match.runId then loot.dice[player] else nil
				if won and next(won) then
					BadgeService.BossDie(player)
				end
				if not match.stage then -- stage runs end at a fixed wave: they do not rank on the Infinite boards
					LeaderboardService.Wave(player, match.wavesCompleted, match.mode, match.world)
				end
			else
				warn("[MatchService] Reward refused: " .. tostring(bundle))
			end
			Analytics.Custom(
				player,
				Analytics.Event.RunWaves,
				match.wavesCompleted,
				{ match.mode, match.result, Analytics.RunBucket(profile.RunsPlayed) }
			)
			if ok then
				ProfileService.MarkChanged(player)
				ProfileService.SaveSoon(player)
			end
		end
	end
end

local function assignOwner()
	owner = order[1]
	pushAll()
end

local function removeFromOrder(player: Player)
	local index = table.find(order, player)
	if index then
		table.remove(order, index)
	end
end

-- Sends a player back to the public lobby server (never yields the caller).
local function returnToLobby(player: Player, withResult: boolean?)
	if returning[player] then
		return
	end
	returning[player] = true
	local room = plots:RoomOf(player)
	local match = if room then room.match else nil
	local carry = if withResult and match and match.phase == "Ended" then ResultCarry.Build(snapshot(player)) else nil
	task.spawn(function()
		local ok = QueueService.TeleportToLobby(player, if carry then { [ResultCarry.KEY] = carry } else nil)
		if not ok then
			returning[player] = nil -- a failed teleport may be retried
		end
	end)
end

-- A Duel server whose Duel never began (second player missing or failed to load): no DR changes, everyone goes home.
local function abortDuel()
	if duelAborted then
		return
	end
	duelAborted = true
	for _, player in duelArrived do
		returnToLobby(player)
	end
	pushAll()
end

local function onLoaded(player: Player)
	if table.find(order, player) == nil then
		table.insert(order, player)
	end
	if owner == nil then
		owner = player
	end
	pushAll()
	Net.Fire("Catalog", player, catalog) -- before the first Meta, which refers to its ids
	pushMeta(player)
end

-- A departing teammate ends the shared run and settles earned rewards before profile release.
local function onRemoving(player: Player)
	removeFromOrder(player)
	QueueService.Cancel(player)
	searchSince[player] = nil
	cancelledAt[player] = nil
	duelArrived[player.UserId] = nil
	local seat = seatFor(player)
	local room = plots:RoomOf(player)
	local match = if room then room.match else nil
	if seat and match and match.phase == "Playing" then
		if match.mode == "Duel" and not (shuttingDown or ProfileService.IsShuttingDown()) then
			Match.Forfeit(match, seat) -- the leaver takes the loss; settle runs before the profile is released
		else
			Match.Finish(match, "Aborted")
		end
		settle(room)
	end
	if isDuelServer and duelRoom == nil and duelDesc and DuelRoom.SeatOf(duelDesc, player.UserId) then
		abortDuel() -- an expected player left before the Duel began
	end
	if player == owner then
		assignOwner()
	end
	if room then
		pushRoom(room) -- the partner (and who looks on) sees the run end; nobody else is affected
	end
	if room then
		room.rewards[player], room.duelResults[player], room.xpFrom[player] = nil, nil, nil
		plots:Leave(player)
	end
	plots:Watch(player, nil)
	pendingResult[player] = nil
	returning[player] = nil
	Analytics.Forget(player)
end

-- runId is a random 31-bit integer so ids never repeat across servers; it only
-- has to differ from the profile's last paid id.
local function newRunId(profile, otherProfile): number
	-- shortcut: a fresh id collides with LastRewardRunId with probability 1/2^31 (re-rolled here); two matches sharing an id elsewhere is accepted.
	local id = runRng:NextInteger(1, 2 ^ 31 - 1)
	while
		id == profile.LastRewardRunId
		or (profile.StageWaveReward and id == profile.StageWaveReward.RunId)
		or id == profile.Rating.LastDuelRunId
		or (
			otherProfile
			and (
				id == otherProfile.LastRewardRunId
				or id == otherProfile.Rating.LastDuelRunId
				or (otherProfile.StageWaveReward and id == otherProfile.StageWaveReward.RunId)
			)
		)
	do
		id = runRng:NextInteger(1, 2 ^ 31 - 1)
	end
	return id
end

-- A fresh room: nothing left of an earlier match, and starting a match ends a search.
local function resetRoom(room)
	room.rewards, room.duelResults, room.xpFrom, room.loot = {}, {}, {}, newLoot()
	for _, member in room.participants do
		PartyService.Handle(member, "Search", false)
		QueueService.Cancel(member)
		searchSince[member] = nil
	end
end

-- Solo and Co-op only (a Duel starts through beginDuel).
local function startMatch(
	player,
	partner,
	challenge: any?
): (boolean, string?) -- challenge = a Rules/Challenges entry: World 1, Stage 1 with its modifier
	if isDuelServer or playing(player) or (partner and playing(partner)) then
		return false, "WrongPhase"
	end
	if plots:Free() <= 0 then
		return false, "ServerBusy" -- every plot is in use (handleStart sends the player to a fresh server before this)
	end
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local otherProfile = if partner then ProfileService.Get(partner) else nil
	if partner and not otherProfile then
		return false, "NotLoaded"
	end
	local pickedWorld = if challenge then challenge.World else worldOf(player) -- a Challenge / Ranger run names its own map
	if pickedWorld and pickedWorld >= 2 and partner and not worldOpen(partner, pickedWorld) then
		return false, "PartnerLocked"
	end
	local stage = if challenge then (challenge.Stage or ChallengeConfig.Stage) else stageChoice[player]
	local w = pickedWorld or 1
	if not (challenge and challenge.World) then
		local function open(cleared): boolean -- no stage = Infinite mode: it needs every stage cleared
			return if stage then Stages.Open(cleared, w, stage) else Stages.InfiniteOpen(cleared, w)
		end
		if not open(profile.StagesCleared) then
			return false, "StageLocked"
		elseif otherProfile and not open(otherProfile.StagesCleared) then
			return false, "PartnerLocked"
		end
	end
	if not Deck.IsReady(profile) then
		return false, if partner then "PartnerDeck" else "BadDeck"
	end
	if otherProfile and not Deck.IsReady(otherProfile) then
		return false, "PartnerDeck"
	end
	local room = plots:Open(if partner then { player, partner } else { player })
	resetRoom(room)
	local fighter = RaidRules.Fighter(profile, challenge) -- the profile itself, or the lent deck of an Odyssey run
	local other = if otherProfile then RaidRules.Fighter(otherProfile, challenge) else nil
	local firstStage = not (partner or challenge) and w == 1 and stage == 1
	local lend = firstStage and profile.RunsPlayed == 0
	if lend then
		fighter = Deck.Lend(profile, Balance.LentDie)
	end
	local match = Match.New(
		newRunId(profile, otherProfile),
		Random.new(),
		workspace:GetServerTimeNow(),
		fighter.Deck,
		other and other.Deck,
		Upgrade.CritBonus(profile) + Mastery.CritBonus(profile),
		otherProfile and Upgrade.CritBonus(otherProfile) + Mastery.CritBonus(otherProfile),
		Upgrade.Levels(fighter),
		other and Upgrade.Levels(other),
		Traits.Of(fighter),
		other and Traits.Of(other),
		pickedWorld
	)
	match.stage = stage
	if challenge then
		if challenge.Modifier then
			Match.SetModifier(match, challenge.Modifier)
		end
		if challenge.HpMul then -- Challenge / Ranger: their own enemy HP, pay and clear flag (see stageSpec)
			match.runHpMul, match.rewardMul = challenge.HpMul, challenge.RewardMul
			match.runFlag = challenge.Flag or false
		end
		if challenge.Raid then
			match.map = challenge.Map -- the raid's own map; its enemies stay those of challenge.World
			match.raid = { Index = challenge.Index } -- a Rules/Raids entry: settle pays its flat reward
		elseif challenge.Level then
			match.ranger = { World = challenge.World, Level = challenge.Level } -- settle rolls the level's relics
		else
			match.challenge = challenge.Key -- settle pays this key once
		end
	end
	Match.SetAutoUlt(match, 1, profile.Settings.autoUltimate)
	Match.SetEvo(match, 1, Evolution.Stages(fighter))
	Match.SetShiny(match, 1, fighter)
	Match.SetMastery(match, 1, Mastery.DamageBy(fighter))
	if otherProfile then
		Match.SetAutoUlt(match, 2, otherProfile.Settings.autoUltimate)
		Match.SetEvo(match, 2, Evolution.Stages(other))
		Match.SetShiny(match, 2, other)
		Match.SetMastery(match, 2, Mastery.DamageBy(other))
	end
	room.match = match
	initSpeed(room, match.lastNow)
	match.showBoss = firstStage
	if lend and fighter ~= profile then
		Match.Seat(match, 1).lent = Balance.LentDie
		profile.Lent = Balance.LentDie -- Rules/Claims pays it with the first Daily die of its rarity
		ProfileService.MarkChanged(player)
	end
	for _, member in room.participants do
		local own = ProfileService.Get(member)
		if own and (own.RunsPlayed == 0 or own.Stats.Merges == 0) then -- until the first merge is paid; five different dice and MP for four left 1 in 5 without a pair
			Match.Seat(match, seatFor(member)).firstPair = true
			if match.partner == nil then
				Match.HoldFirstWave(match) -- a slow reader lost the whole run before the first merge
			end
		end
		logFunnels(member)
	end
	match.friendBonus = partner ~= nil and PartyService.FriendsTogether(player) -- Co-op with a friend: bonus run gems
	flush(room, true)
	return true, nil
end

-- Starts a Duel for `humans` (seat order) with their pre-match DR; `bot` fills seat 2 of a one-human Duel.
local function beginDuel(humans: { Player }, duelDr: { number }, bot): boolean
	local profiles = {}
	for index, human in humans do
		profiles[index] = ProfileService.Get(human)
		if profiles[index] == nil or not Deck.IsReady(profiles[index]) then
			return false
		end
	end
	for _, human in humans do
		if playing(human) then
			return false
		end
	end
	local room = plots:Open(humans)
	if room == nil then
		return false -- every plot is in use: the search simply ends
	end
	resetRoom(room)
	-- A random world's map, route and enemy looks (an admin's pick wins); scaling stays the Duel's own (Worlds.Hard is ignored in a Duel).
	local pool = Worlds.DuelPool()
	local duelWorld = adminWorld[humans[1]] or pool[Random.new():NextInteger(1, #pool)]
	local match = Match.NewDuel(
		newRunId(profiles[1], profiles[2]),
		Random.new(),
		workspace:GetServerTimeNow(),
		profiles[1].Deck,
		if bot then bot.Deck else profiles[2].Deck,
		duelWorld
	)
	for index, profile in profiles do
		Match.SetAutoUlt(match, index, profile.Settings.autoUltimate) -- Default = off in a Duel (a bot seat keeps it)
		Match.SetShiny(match, index, profile)
	end
	-- Both seats are rated against the other's DR from before the match.
	room.match = match
	initSpeed(room, match.lastNow)
	match.duelDr = duelDr
	match.bot = bot
	room.botState = if bot then Bot.New(bot.RankIndex, Random.new()) else nil
	if isDuelServer then
		duelRoom = room
	end
	flush(room, true)
	return true
end

-- Teleports a player to a newly reserved server that starts their Solo run on arrival (see trySoloServer).
local function sendToFreshServer(player: Player): (boolean, string?)
	if RunService:IsStudio() then
		return false, "WrongPhase" -- Studio cannot teleport
	end
	if not returning[player] then
		returning[player] = true
		task.spawn(function()
			if not QueueService.TeleportToFreshServer(player) then
				returning[player] = nil -- a failed teleport may be retried
			end
		end)
	end
	return true, nil
end

-- The Play menu's world pick (1 Rift Dungeon, 2 Infinite Rooms, 3 Spiral Town, 4 Cursed School event). Feature access is checked against the player's admin identity.
local function handleSetWorld(player: Player, world: number, stage: number?): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	if not worldOpen(player, world) then
		return false, "WorldLocked"
	end
	if stage == 0 then
		stage = nil -- Infinite mode
		if not Stages.InfiniteOpen(profile.StagesCleared, world) then
			return false, "StageLocked"
		end
	end
	if stage ~= nil and not Stages.Open(profile.StagesCleared, world, stage) then
		return false, "StageLocked"
	end
	worldChoice[player] = if world >= 2 then world else nil
	stageChoice[player] = stage
	challengeChoice[player] = nil
	return true, nil
end

-- The challenge this player may start now, or (nil, code).
local function challengeEntry(player: Player, kind: string, index: number): (any, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return nil, "NotLoaded"
	end
	if not FeatureLocks.CanAccess("Challenges", Admin.IsAllowed(player.UserId)) then
		return nil, "StageLocked" -- coming soon
	end
	return ChallengeRules.Pick(profile, kind, index, os.time(), Admin.IsAllowed(player.UserId))
end

-- The raid this player may start now (Config/Raids), or (nil, code). It must be unlocked.
local function raidEntry(player: Player, index: number): (any, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return nil, "NotLoaded"
	end
	local entry = RaidRules.Find(index)
	if entry == nil then
		return nil, "BadArgs"
	end
	if not FeatureLocks.CanAccess(entry.Feature or "Raids", Admin.IsAllowed(player.UserId)) then
		return nil, "StageLocked" -- coming soon
	end
	if RaidRules.Locked(profile, index) then
		return nil, "StageLocked"
	end
	return entry
end

-- The run a leader picked, as carried to a fresh server; applyPick puts it back there.
local function pickOf(player: Player): any
	return { World = worldChoice[player] or 1, Stage = stageChoice[player] or 0, Challenge = challengeChoice[player] }
end
local function applyPick(player: Player, pick: any)
	if type(pick) ~= "table" then
		return
	end
	if RemoteGuard.Specs.SetWorld.check(pick.World, pick.Stage) then
		handleSetWorld(player, pick.World, pick.Stage)
	end
	local c = pick.Challenge
	if
		type(c) == "table"
		and (
			if c.Kind == "Raid"
				then RemoteGuard.Specs.StartRaid.check(c.Index)
				else RemoteGuard.Specs.StartChallenge.check(c.Kind, c.Index)
		)
	then
		-- keeps the picked key even if the window rolled over on the way: startCoop then refuses instead of swapping the run
		challengeChoice[player] = { Kind = c.Kind, Index = c.Index, Key = tostring(c.Key) }
	end
end

-- Starts the Co-op run the leader picked. A partner who already finished the challenge may help: Claim pays each player once per key.
local function startCoop(first: Player, second: Player): (boolean, string?)
	local pick = challengeChoice[first]
	if pick == nil then
		return startMatch(first, second)
	end
	if pick.Kind == "Raid" then
		local raid, raidCode = raidEntry(first, pick.Index)
		if raid == nil then
			return false, raidCode
		end
		local partner = ProfileService.Get(second)
		if partner == nil then
			return false, "NotLoaded"
		elseif RaidRules.Locked(partner, pick.Index) then
			return false, "PartnerLocked"
		end
		return startMatch(first, second, raid)
	end
	local entry, code = challengeEntry(first, pick.Kind, pick.Index)
	local ok, coopCode =
		ChallengeRules.CoopReady(entry, code, pick.Key, ProfileService.Get(second), Admin.IsAllowed(second.UserId))
	if not ok then
		return false, coopCode
	end
	return startMatch(first, second, entry)
end

-- Teleports a Co-op pair together to a newly reserved server that starts their match on arrival (see tryCoopServer).
local function sendCoopToFreshServer(first: Player, second: Player): (boolean, string?)
	if RunService:IsStudio() or returning[first] or returning[second] then
		return false, "WrongPhase" -- Studio cannot teleport
	end
	returning[first], returning[second] = true, true
	task.spawn(function()
		local members = { first.UserId, second.UserId } -- the leader first
		local data = { CoopServer = true, Members = members, Pick = pickOf(first) }
		if not QueueService.TeleportToFreshServer({ first, second }, data) then
			returning[first], returning[second] = nil, nil -- a failed teleport may be retried
		end
	end)
	return true, nil
end

-- The one START of every page: alone it is a Solo run, with a partner in the party a Co-op run (being in the party is the yes, and only its
-- leader starts). entry = the challenge or raid (nil = the Story pick), pick = what startCoop needs to find it again.
local function begin(player: Player, entry: any?, pick: any?): (boolean, string?)
	challengeChoice[player] = pick
	local second = PartyService.Partner(player)
	if isDuelServer or playing(player) or QueueService.State(player) == "Matched" then
		return false, "WrongPhase" -- Matched: already being sent to a reserved Duel server
	elseif second == nil then
		if entry == nil and plots:Free() <= 0 then
			return sendToFreshServer(player) -- every plot of this server is busy: this player plays in a server of their own
		end
		return startMatch(player, nil, entry)
	elseif PartyService.View(player).Leader ~= player.UserId then
		return false, "NotLeader"
	elseif playing(second) or QueueService.State(second) == "Matched" then
		return false, "PartnerBusy"
	elseif plots:Free() <= 0 then
		return sendCoopToFreshServer(player, second)
	end
	return startCoop(player, second)
end

local function handleStart(player: Player): (boolean, string?)
	return begin(player)
end

-- StartChallenge (seq, kind, index): the window's random Story map. Everything (map, modifier, HP, drops) is derived here from the clock; a
-- finished key is refused so a repeat never pays or wastes a run.
local function handleStartChallenge(player: Player, kind: string, index: number): (boolean, string?)
	local entry, code = challengeEntry(player, kind, index)
	if entry == nil then
		return false, code
	end
	return begin(player, entry, { Kind = kind, Index = index, Key = entry.Key })
end

-- StartRaid (seq, index). Alone it never moves to a fresh server (a full server answers ServerBusy).
local function handleStartRaid(player: Player, index: number): (boolean, string?)
	local entry, code = raidEntry(player, index)
	if entry == nil then
		return false, code
	end
	return begin(player, entry, { Kind = "Raid", Index = index, Key = entry.Id })
end

-- StartRanger (seq, world, level): always a run for one player, of that Story map's Ranger level (Config/Ranger). The level must be open (admins too, as in
-- Story) and its world available to the player. Codes: NotLoaded, BadArgs, StageLocked, WorldLocked, WrongPhase, ServerBusy.
local function handleStartRanger(player: Player, world: number, level: number): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local admin = Admin.IsAllowed(player.UserId)
	if not FeatureLocks.CanAccess("Ranger", admin) then
		return false, "StageLocked" -- coming soon
	end
	local entry = RangerRules.Find(world, level)
	if entry == nil then
		return false, "BadArgs"
	end
	if not worldOpen(player, world) then
		return false, "WorldLocked"
	end
	if not RangerRules.Open(profile.StagesCleared, world, level) then
		return false, "StageLocked"
	end
	return startMatch(player, nil, entry)
end

-- Co-op party actions (Rules/Party.ACTIONS); the rules and the cross-server side live in PartyService.
local function handlePartyAction(player: Player, action: string, arg: any): (boolean, string?)
	if isDuelServer or playing(player) then
		return false, "WrongPhase"
	end
	local own = ProfileService.Get(player)
	if own and not require(script.Parent.Parent.Rules.Unlocks).MayParty(own, action) then -- here: Luau's limit of 200 locals
		return false, "CoopLocked"
	end
	if action == "Search" and arg == true then
		local profile = ProfileService.Get(player)
		if profile == nil then
			return false, "NotLoaded"
		end
		if not Deck.IsReady(profile) then
			return false, "BadDeck"
		end
		if QueueService.State(player) ~= nil then
			return false, "WrongPhase" -- a Duel search or match ticket is running
		end
	end
	return PartyService.Handle(player, action, arg)
end

-- Find match on (search) or off (stop). The decision logic lives in QueueService / Rules/DuelQueue.
local function handleQueueDuel(player: Player, on: boolean): (boolean, string?)
	if not on then
		if QueueService.State(player) == "Matched" then
			return false, "WrongPhase" -- the reserved server is already being joined
		end
		if QueueService.Cancel(player) then
			searchSince[player] = nil
			cancelledAt[player] = workspace:GetServerTimeNow()
			push(player)
		end
		return true, nil
	end
	if shuttingDown or ProfileService.IsShuttingDown() then
		return false, "Unavailable"
	end
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	if isDuelServer or playing(player) then
		return false, "WrongPhase"
	end
	if not duelUnlocked(profile) then
		return false, "DuelLocked"
	end
	if not Deck.IsReady(profile) then
		return false, "BadDeck"
	end
	if QueueService.State(player) == nil then
		local last = cancelledAt[player]
		if last and workspace:GetServerTimeNow() - last < SEARCH_COOLDOWN_SECONDS then
			return false, "Cooldown" -- a search/cancel loop would hammer MemoryStore
		end
		PartyService.Handle(player, "Search", false)
		if not QueueService.Enqueue(player) then
			return false, "Unavailable"
		end
		searchSince[player] = workspace:GetServerTimeNow()
	end
	push(player) -- only the searcher's own state changed
	return true, nil
end

-- Match speed: the vote (1, 2 or 3) of one player; it is also saved on the profile as their vote for every later match.
local function handleSetSpeed(player: Player, speed: number): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	if Speed.Allowed(speed, VipService.Owns(player, "TripleSpeed")) ~= speed then
		return false, "Unavailable"
	end
	profile.SpeedVote = speed
	ProfileService.MarkChanged(player)
	local room = plots:RoomOf(player)
	local match = if room then room.match else nil
	if match == nil or match.phase ~= "Playing" or not table.find(room.participants, player) then
		return true, nil -- not in a live match: only the saved vote changes
	end
	room.votes[player] = speed
	local clock = room.clock
	Speed.Advance(clock, workspace:GetServerTimeNow()) -- re-anchor at the old speed, then switch
	clock.mult = roomSpeed(room)
	pushRoom(room)
	logFunnels(player)
	return true, nil
end

-- Gives up the live match: a Duel seat loses; a Solo / Co-op run just ends (paid like a lost run).
local function handleSurrender(player: Player): (boolean, string?)
	local index = seatFor(player)
	local room = plots:RoomOf(player)
	local match = if room then room.match else nil
	if match == nil or not index then
		return false, "NotInDuel"
	end
	if match.phase ~= "Playing" then
		return false, "WrongPhase"
	end
	local ok = if match.mode == "Duel" then Match.Surrender(match, index) else Match.GiveUp(match)
	if not ok then
		return false, "WrongPhase"
	end
	payStageWaves(room)
	settle(room)
	flush(room, true)
	return true, nil
end

-- Back to the public lobby server from a Duel server: allowed while waiting for the opponent (DuelWaiting) and after
-- the end; not while seated in a Playing Duel (Surrender first, or leaving forfeits).
local function handleLeaveDuel(player: Player): (boolean, string?)
	if not isDuelServer then
		return false, "NotInDuel"
	end
	if playing(player) then
		return false, "WrongPhase"
	end
	returnToLobby(player, true)
	return true, nil
end

-- The room, its match and the seat of a player in a match; nil when there is none.
local function seated(player: Player): (any, any, number?)
	local room = plots:RoomOf(player)
	local index = seatFor(player)
	if room == nil or room.match == nil or not index then
		return nil, nil, nil
	end
	return room, room.match, index
end

local function handleSummon(player: Player): (boolean, string?)
	local room, match, index = seated(player)
	if match == nil then
		return false, "WrongPhase"
	end
	local ok, code = Match.TrySummon(match, index)
	if ok and match.mode ~= "Duel" then -- a Duel sends no Run Started
		logFunnels(player)
	end
	flush(room, ok) -- a refused intent pushes nothing: no spam lever
	return ok, code
end

local function handleMerge(player: Player, from: number, to: number): (boolean, string?)
	local room, match, index = seated(player)
	if match == nil then
		return false, "WrongPhase"
	end
	local ok, code = Match.TryMerge(match, from, to, index)
	if ok and match.mode ~= "Duel" then
		logFunnels(player)
	end
	flush(room, ok) -- a refused intent pushes nothing: no spam lever
	return ok, code
end

local function handleCast(player: Player, typeId: string): (boolean, string?)
	local room, match, index = seated(player)
	if match == nil then
		return false, "WrongPhase"
	end
	local ok, code = Match.TryCast(match, typeId, index) -- no target from the client: Rules/Moveset picks it
	if ok then
		Match.Seat(match, index).pressed = true -- the first-boss funnel
		match.standStill = Balance.CastMoment * room.clock.mult -- Solo only (Match.Pause)
		logFunnels(player)
	end
	flush(room, ok) -- a refused cast pushes nothing: no spam lever
	return ok, code
end

-- The profile of a player who is not in a running match (others in the lobby are not affected), else nil and the refusal code.
local function lobbyProfile(player: Player): (any, string?)
	if playing(player) then
		return nil, "WrongPhase"
	end
	local profile = ProfileService.Get(player)
	return profile, if profile == nil then "NotLoaded" else nil
end

-- A deck that is no longer complete leaves the Duel queue.
local function deckChanged(player: Player, profile)
	ProfileService.MarkChanged(player) -- Changed pushes Meta
	if #profile.Deck < Deck.SIZE and QueueService.Cancel(player) then
		searchSince[player] = nil
		push(player)
	end
end

local function handleEquipDeck(player: Player, ids: any): (boolean, string?)
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local ok, code = Deck.Equip(profile, ids)
	if ok then
		deckChanged(player, profile)
	end
	return ok, code
end

-- Save the equipped deck into a team slot, or equip a saved team (same rules as EquipDeck).
local function handleTeamAction(player: Player, action: string, slot: number): (boolean, string?)
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local ok, code = Teams.Run(profile, action, slot)
	if ok then
		deckChanged(player, profile)
	end
	return ok, code
end

local function handleUpgradeDie(player: Player, id: string): (boolean, string?)
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local before = Analytics.Snap(profile)
	local ok, code = Upgrade.Die(profile, id)
	if ok then
		Quests.Bump(profile, "Upgrades", 1, os.time())
		Analytics.Settle(player, profile, before, Analytics.Reason.DieUpgrade, { fields = { id } })
		ProfileService.MarkChanged(player) -- Changed pushes State and Meta
	end
	return ok, code
end

local function handleEvolveDie(player: Player, id: string): (boolean, string?)
	if not Balance.Evolution.Enabled then
		return false, "ComingSoon"
	end
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local before = Analytics.Snap(profile)
	local ok, code = Evolution.Evolve(profile, id)
	if ok then
		Quests.Bump(profile, "Evolves", 1, os.time())
		Analytics.Settle(player, profile, before, Analytics.Reason.DieUpgrade, { fields = { id, "Evo" } })
		ProfileService.MarkChanged(player) -- Changed pushes Meta (the new stage and the materials left)
		ProfileService.SaveSoon(player) -- saved within seconds: a crash or rejoin cannot refund the materials
	end
	return ok, code
end

local function handleRaiseMastery(player: Player, id: string): (boolean, string?)
	if not Balance.Masteries.Enabled then
		return false, "ComingSoon"
	end
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local before = Analytics.Snap(profile)
	local ok, code = Mastery.Raise(profile, id)
	if ok then
		Analytics.Settle(player, profile, before, Analytics.Reason.DieUpgrade, { fields = { id, "Mas" } })
		ProfileService.MarkChanged(player) -- Changed pushes Meta (the new level and the copies left)
		ProfileService.SaveSoon(player) -- saved within seconds: a crash or rejoin cannot refund the copies
	end
	return ok, code
end

-- FinishOnboarding (seq): the first-match Spotlight steps ended (finished or skipped); a plain idempotent flag, nothing to validate.
local function handleFinishOnboarding(player: Player): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	if profile.Onboarded ~= true then
		profile.Onboarded = true
		ProfileService.MarkChanged(player)
	end
	return true, nil
end

local function handleTraitReroll(player: Player, id: string, expectedTrait: string, stops: string): (boolean, string?)
	if not FeatureLocks.CanAccess("TraitReroll", Admin.IsAllowed(player.UserId)) then
		return false, "ComingSoon"
	end
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	if not require(script.Parent.Parent.Rules.Unlocks).Open(profile, "UTraits") then -- here: this file is at Luau's limit of 200 locals
		return false, "Locked"
	end
	local entry = if type(profile.Dice) == "table" and type(id) == "string" then profile.Dice[id] else nil
	if type(entry) ~= "table" then
		return false, "NotOwned"
	end
	if type(expectedTrait) ~= "string" or (entry.Trait or "") ~= expectedTrait then
		return false, "TraitChanged"
	end
	local before = Analytics.Snap(profile)
	local ok, result = Traits.RerollMany(profile, id, Random.new(), stops)
	if ok then
		Quests.Bump(profile, "Rerolls", #string.split(result, ","), os.time())
		Analytics.Settle(player, profile, before, Analytics.Reason.TraitReroll, { fields = { id, entry.Trait } })
		ProfileService.MarkChanged(player) -- Changed pushes Meta (the new trait and the crystals left)
		ProfileService.SaveSoon(player) -- saved within seconds: a crash or rejoin cannot undo the spend to re-roll for free
		return true, result
	end
	return false, result
end

local function handleTraitSwap(player: Player, id: string, active: string, stored: string): (boolean, string?)
	if not FeatureLocks.CanAccess("TraitReroll", Admin.IsAllowed(player.UserId)) then
		return false, "ComingSoon"
	end
	if playing(player) then
		return false, "WrongPhase"
	end
	local profile = ProfileService.Get(player)
	if not profile then
		return false, "NotLoaded"
	end
	local ok, code = Traits.Swap(profile, id, active, stored)
	if ok then
		ProfileService.MarkChanged(player)
		ProfileService.SaveSoon(player)
	end
	return ok, code
end

local function handleClaimQuest(player: Player, id: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local holdings = ShopService.Holdings(profile)
	local before = Analytics.Snap(profile)
	local ok, code = Claims.Claim(profile, id, os.time(), Admin.IsAllowed(player.UserId))
	if ok then
		local kind = Claims.Kind(id)
		local streak = if kind == "Login" and profile.Login then tostring(profile.Login.Streak) else nil
		local quest = QuestConfig.ById[id]
		if quest and (quest.Guide or quest.GuideFinal) then
			local funnel, step = Analytics.GuidebookStep(QuestConfig.List, quest.Id)
			if step and profile.Funnels then -- new players only: a step counts every step before it as done
				Analytics.Funnel(player, funnel, step, if quest.GuideFinal then "Guidebook complete" else quest.Name)
			end
		end
		local reason = CLAIM_REASON[kind]
		if reason then
			Analytics.Settle(player, profile, before, reason, { fields = { id, streak } })
		end
		-- whatever the profile gained; a die drawn just now plays the roll cutscene
		local random = nil
		if kind == "Login" then
			random = Daily.Days[profile.Login.Streak].Random
		elseif quest then
			random = if quest.Reward.RandomDie then { [quest.Reward.RandomDie] = 1 } else nil
		else
			local step = Milestones.ById[id] or RankRewards.ById[id]
			random = step and step.Random
		end
		ShopService.FireGain(player, profile, holdings, random)
		ProfileService.MarkChanged(player)
		if kind == "Login" then
			logFunnels(player)
			require(script.Parent.NotificationService).DayReady(player) -- here: this file is at Luau's limit of 200 locals
		end
	end
	return ok, code
end

-- CLAIM ALL in the Quests menu: one payment, one reward show.
local function handleClaimQuests(player: Player, ids: { string }): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local holdings = ShopService.Holdings(profile)
	local before = Analytics.Snap(profile)
	local paid, random = Quests.ClaimAll(profile, ids, os.time())
	if paid == 0 then
		return false, "NotComplete"
	end
	Analytics.Settle(player, profile, before, Analytics.Reason.QuestClaim, { fields = { "ALL" } })
	ShopService.FireGain(player, profile, holdings, random)
	ProfileService.MarkChanged(player)
	return true
end

local function handleSaveSettings(player: Player, patch: any): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	Settings.Merge(profile, patch)
	ProfileService.MarkChanged(player)
	return true
end

-- A player card: the summary rides back as a JSON string in the code slot (the guard passes only (ok, code string)).
local function handleViewPlayer(player: Player, userId: number): (boolean, string?)
	local ok, result = PublicProfile.View(userId, function(id)
		return Players:GetPlayerByUserId(id)
	end, function(id)
		local who = Players:GetPlayerByUserId(id)
		return if who then ProfileService.Get(who) else nil
	end, player.UserId)
	if not ok then
		return false, result
	end
	return true, game:GetService("HttpService"):JSONEncode(result)
end

local function handleEquipTitle(player: Player, id: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local ok, code = Titles.Equip(profile, id, (Progression.Level(profile.Xp, Progression.Account)), player.UserId)
	if ok then
		ProfileService.MarkChanged(player) -- pushes Meta; PlayerLevelService copies the title to the Player attribute
	end
	return ok, code
end

local function handleBagAction(player: Player, action: string, id: string, qty: number): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local before = Analytics.Snap(profile)
	local ok, code = Bag.Act(profile, action, id, qty)
	if ok then
		if action == "Tablet" then
			Quests.Bump(profile, "Shards", qty, os.time())
		end
		local reason = if action == "Sell"
			then Analytics.Reason.BagSell
			elseif action == "Use" then Analytics.Reason.BagUse
			elseif action == "Tablet" then Analytics.Reason.BagTablet
			else nil -- Equip / Unequip move nothing
		if reason then
			Analytics.Settle(player, profile, before, reason, { fields = { tostring(qty) } })
		end
		ProfileService.MarkChanged(player) -- Changed pushes State (Gold) and Meta
	end
	return ok, code
end

-- One Roll purchase: Rules/Roll validates, pays one bundle and writes the pity; the client sees the draw only in
-- RollResult. The policy is read from PlayerPolicy's cache (never yields; unknown = Restricted).
local function handleRoll(player: Player, poolId: string, count: number): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local pool = RollConfig.ById[poolId]
	if pool and pool.Lock and not FeatureLocks.CanAccess(pool.Lock, Admin.IsAllowed(player.UserId)) then
		return false, "Locked"
	end
	local discount = if VipService.IsVip(player) then RollConfig.VipDiscountPct else 0
	local luck = Roll.Luck(profile, os.time())
	local before = Analytics.Snap(profile)
	local ok, code, result = Roll.Buy(
		profile,
		poolId,
		count,
		true, -- the region rule gates Robux purchases of Gems, not spending them (see Meta.GemBuyAllowed)
		rollRng,
		discount,
		luck,
		rollForce[player.UserId],
		pool and RollConfig.FeaturedAt(pool, featuredSlot * RollConfig.FeaturedPeriod) -- the banner the clients see
	)
	if ok then
		Quests.Bump(profile, "Rolls", count, os.time())
		logFunnels(player)
		Analytics.Settle(player, profile, before, Analytics.Reason.RollBuy, { fields = { poolId, tostring(count) } })
		ProfileService.MarkChanged(player) -- Changed pushes Meta (Gems, dice, pity)
		Net.Fire("RollResult", player, result)
		BadgeService.Rolled(player, result.Results)
		for _, id in SecretAnnounce.Secrets(result.Results) do
			AnnounceService.Secret(id, if profile.Settings.announceRolls == false then nil else player.DisplayName) -- global chat line; only this paid roll path announces
		end
	end
	return ok, code
end

-- Admin: the target's next `count` Roll results are `rarity` (count 0 clears). The target must be in this server.
local function handleAdminRoll(admin: Player, userId: number, rarity: string, count: number): (boolean, string?)
	if not Admin.IsAllowed(admin.UserId) then
		return false, "Forbidden"
	end
	if Players:GetPlayerByUserId(userId) == nil then
		return false, "NotInServer"
	end
	rollForce[userId] = if count > 0 then { Rarity = rarity, Left = count } else nil
	print(("[Admin] %d forced %d's next %d rolls to %s"):format(admin.UserId, userId, count, rarity))
	return true, nil
end

-- Admin: spawn a Boss (variant "", "GoblinKing", "CursedKing", "CourtJester") or "Brute" in the target's live match; drop = it drops its boss die.
local function handleAdminBoss(
	admin: Player,
	userId: number,
	kind: string,
	variant: string,
	drop: boolean
): (boolean, string?)
	if not Admin.IsAllowed(admin.UserId) then
		return false, "Forbidden"
	end
	local target = Players:GetPlayerByUserId(userId)
	if target == nil then
		return false, "NotInServer"
	end
	if not playing(target) then
		return false, "NoLiveMatch"
	end
	local ok, code = Match.AdminSpawn(plots:RoomOf(target).match, kind, if variant == "" then nil else variant, drop)
	if ok then
		print(("[Admin] %d spawned %s %s in %d's match"):format(admin.UserId, kind, variant, userId))
		push(target)
	end
	return ok, code
end

-- One Gold or Gems Shop purchase: Rules/Shop validates, pays one bundle and counts a limited offer.
local function handleBuy(player: Player, offerId: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local before = Analytics.Snap(profile)
	local holdings = ShopService.Holdings(profile)
	local ok, code = Shop.Buy(profile, offerId)
	if ok then
		ShopService.FireGain(player, profile, holdings)
		Analytics.Settle(player, profile, before, Analytics.Reason.ShopBuy, { sku = offerId })
		ProfileService.MarkChanged(player) -- Changed pushes State (Gold) and Meta
	end
	return ok, code
end

local function handleBuyMarket(player: Player, shop: string, offerId: string): (boolean, string?)
	local profile, refused = lobbyProfile(player)
	if profile == nil then
		return false, refused
	end
	local before = Analytics.Snap(profile)
	local holdings = ShopService.Holdings(profile)
	local ok, code = Market.Buy(profile, shop, offerId, os.time(), Admin.IsAllowed(player.UserId))
	if ok then
		ShopService.FireGain(player, profile, holdings)
		Analytics.Settle(player, profile, before, Analytics.Reason.ShopBuy, { sku = `{shop}.{offerId}` })
		ProfileService.MarkChanged(player) -- Changed pushes Meta (the stock and the money left)
		ProfileService.SaveSoon(player)
	end
	return ok, code
end

-- A reserved server made by sendToFreshServer is no Duel server: its first player carries SoloServer in the teleport data and
-- starts a Solo run as soon as they have loaded (startArrivals).
trySoloServer = function(player: Player): boolean
	local ok, joinData = pcall(player.GetJoinData, player)
	local data = if ok and type(joinData) == "table" then joinData.TeleportData else nil
	if type(data) ~= "table" or data.SoloServer ~= true or (not isDuelServer and not soloServer) then
		return false
	end
	isDuelServer, soloServer = false, true
	soloAuto[player] = true
	return true
end

-- A reserved server made by sendCoopToFreshServer / PartyService.moveBothToFresh: both members carry CoopServer and the pair.
local function tryCoopServer(player: Player): boolean
	local ok, joinData = pcall(player.GetJoinData, player)
	local data = if ok and type(joinData) == "table" then joinData.TeleportData else nil
	if type(data) ~= "table" or data.CoopServer ~= true or (not isDuelServer and not soloServer) then
		return false
	end
	local m = data.Members
	if type(m) ~= "table" or type(m[1]) ~= "number" or type(m[2]) ~= "number" or not table.find(m, player.UserId) then
		return false
	end
	if coopRoom and (coopRoom[1] ~= m[1] or coopRoom[2] ~= m[2]) then
		return false
	end
	isDuelServer, soloServer = false, true
	coopRoom = { m[1], m[2] }
	if player.UserId == m[1] then
		coopPick = data.Pick
	end
	return true
end

-- Reserved Duel server: a joining player must be one the ticket expects; anyone else goes back to the lobby.
local duelLoading = false

-- The descriptor comes from MemoryStore (written by the lobby under this server's private id), never from the
-- client-carried TeleportData. Loaded once; concurrent joiners wait for the same read. nil = none found (fail closed).
local function loadDuelDesc(): any?
	if duelDesc ~= nil then
		return duelDesc
	end
	if duelLoading then
		local deadline = os.clock() + 20
		while duelLoading and os.clock() < deadline do
			task.wait(0.1)
		end
		return duelDesc
	end
	duelLoading = true
	local okCall, okStore, stored = pcall(QueueService.LoadDuelRoom)
	local desc = if okCall and okStore then DuelRoom.Parse(stored) else nil
	duelLoading = false
	if desc ~= nil and duelDesc == nil then
		duelDesc = desc
		duelFirstSeen = workspace:GetServerTimeNow()
	end
	return duelDesc
end

-- Reserved Duel server: a joining player must be one the stored descriptor seats; anyone else goes back to the lobby.
local function adoptDuelPlayer(player: Player)
	local ok, joinData = pcall(player.GetJoinData, player)
	local teleportData = if ok and type(joinData) == "table" then joinData.TeleportData else nil
	local desc = loadDuelDesc()
	-- TeleportData is client-forgeable: a server with a stored Duel descriptor never turns into a Solo/Co-op server.
	if desc == nil and (trySoloServer(player) or tryCoopServer(player)) then
		return
	end
	-- An AFK chamber (Services/AwayService): a reserved server that is an ordinary lobby under the chamber's screen.
	local afk = if type(teleportData) == "table" then teleportData.Afk else nil
	if desc == nil and type(afk) == "table" and (isDuelServer or soloServer) then
		isDuelServer, soloServer = false, true
		AwayService.Arrive(player, afk)
		return
	end
	if player.Parent == nil then
		return
	end
	if not DuelRoom.Admit(desc, teleportData, player.UserId) or duelAborted or duelRoom ~= nil or shuttingDown then
		returnToLobby(player) -- unexpected, late (the Duel began without them), called off, or no descriptor
		return
	end
	duelArrived[player.UserId] = player
end

-- Starts the ticketed Duel once every expected human has a loaded profile and is past their loading screen; aborts on a load failure or timeout.
local function checkDuelStart(now: number)
	if duelDesc == nil or duelRoom ~= nil or duelAborted then
		return
	end
	local loaded, ready, failed = {}, {}, {}
	for _, info in duelDesc.Players do
		local player = duelArrived[info.UserId]
		if player then
			ready[info.UserId] = LoadingService.IsReady(player)
			if ProfileService.Get(player) then
				loaded[info.UserId] = true
			elseif ProfileService.LoadState(player) == "Failed" then
				failed[info.UserId] = true
			end
		end
	end
	local decision = DuelRoom.Decide(duelDesc, loaded, ready, failed, duelFirstSeen, now)
	if decision == "Abort" then
		abortDuel()
	elseif decision == "Start" then
		local humans, duelDr = {}, {}
		for index, info in duelDesc.Players do
			humans[index] = duelArrived[info.UserId]
			duelDr[index] = info.DR -- DR from before the match, as ticketed
		end
		if duelDesc.Bot then
			duelDr[2] = duelDesc.Bot.DR
		end
		if not beginDuel(humans, duelDr, duelDesc.Bot) then
			abortDuel() -- a deck that is no longer valid: nobody is rated
		end
	end
end

-- Duel server upkeep: start or abort before the match. Once it ended the server simply becomes a lobby for the same players
-- (no teleport back: the result shows here, and the next Solo / Co-op / Duel starts from here).
local function duelServerTick(now: number)
	if duelRoom == nil then
		checkDuelStart(now)
	elseif duelRoom.match.phase == "Ended" and isDuelServer then
		isDuelServer, soloServer = false, true
		pushAll() -- the lobby buttons (Solo, Co-op, Find match) were drawn while this was still a Duel server: refresh them once
	end
end

-- The player list (Tab) shows everyone's damage and wave, also players in other rooms: published as attributes, once a second.
local statAt = setmetatable({}, { __mode = "k" })
local function publishStats(match, participants)
	local at = os.clock()
	for index, player in participants do
		if at - (statAt[player] or 0) >= 1 then
			statAt[player] = at
			player:SetAttribute("MatchDamage", math.floor(Match.Seat(match, index).damageDealt or 0))
			player:SetAttribute("MatchWave", match.wave)
			logFunnels(player) -- the wave steps
		end
	end
end

local function tickRoom(room, now: number)
	local match, participants = room.match, room.participants
	if match == nil or match.phase ~= "Playing" then
		return
	end
	-- The match runs on sim time: real time x the room's speed (Speed.Mult of the human votes: 1, 2 or 3).
	local clock, real = room.clock, now
	now = Speed.Advance(clock, real)
	local ran = clock.mult -- the speed this tick's time passed at
	local mult = roomSpeed(room)
	local changed = mult ~= ran
	clock.mult = mult -- from the next tick on; the anchor above is already at `real`
	if room.botState and match.bot then
		local botOk, botErr = pcall(Bot.Step, room.botState, match, 2, now)
		if not botOk then
			warn("[MatchService] Bot step failed: " .. tostring(botErr)) -- the Duel goes on without bot moves
			room.botState = nil
		end
	end
	publishStats(match, participants)
	match.bossIntro = nil
	for _, player in participants do
		local profile = ProfileService.Get(player)
		if profile and profile.Settings.bossIntro ~= false then
			match.bossIntro = Balance.BossIntro * ran -- real seconds
		end
	end
	local playedFrom = match.lastNow
	local ok, err = pcall(Match.Step, match, now)
	if ok and ran / Balance.TickHz > Balance.MaxStep then -- a 3x tick is longer than one Step may cover: the second takes the rest
		ok, err = pcall(Match.Step, match, now)
	end
	match.playedReal = (match.playedReal or 0) + (match.lastNow - playedFrom) / ran
	if not ok then
		warn("[MatchService] Step failed: " .. tostring(err))
		Match.Finish(match, "Error")
	end
	if match.mode ~= "Duel" then
		rollLoot(room)
	end
	local due = changed or real - (room.lastScorePush or 0) >= 1 -- the scores of a quiet match, once a second
	if due then
		room.lastScorePush = real
	end
	payStageWaves(room)
	settle(room)
	flush(room, due)
end

local function tick()
	local now = workspace:GetServerTimeNow()
	if now - lastTick < 1 / Balance.TickHz then
		return
	end
	lastTick = now
	if isDuelServer then
		duelServerTick(now)
	end
	-- Before the match early-out: the lobby needs the new day's quests and login too
	-- (a new week always starts on a new day, so this covers the weeklies).
	local slot = RollConfig.FeaturedSlot(os.time())
	if slot ~= featuredSlot then -- the Featured roll dice rotated: everyone gets the new catalogue
		featuredSlot = slot
		catalog = Catalog.Build(os.time())
		for _, player in order do
			Net.Fire("Catalog", player, catalog)
		end
	end
	local wall = os.time()
	local minute = wall // 60
	if minute ~= lastMinute then
		local hour = minute // 60 ~= lastMinute // 60 -- a new hour (the hourly challenge) or a new day (quests)
		for _, player in order do
			local profile = ProfileService.Get(player)
			local opensAt = if profile then Claims.LoginOpensAt(profile.Login) else 0
			if hour or (opensAt > lastMinute * 60 and opensAt <= wall) then -- ... or this player's Daily just opened
				pushMeta(player)
			end
		end
		lastMinute = minute
	end
	for _, room in plots:Rooms() do
		tickRoom(room, now)
	end
end

-- Tap remote (kind, id): the player hit a boss or something he left behind. The character attribute Punch tells the other clients.
local function handleTap(player: Player, kind: string, id: number): (boolean, string?)
	local index = seatFor(player)
	local room = plots:RoomOf(player)
	if not Balance.Tap.On or not index or not room or not room.match then
		return false, "NoLiveMatch"
	end
	local ok, code = Match.Tap(room.match, index, kind, id)
	if ok then
		flush(room, true)
		if player.Character then
			player.Character:SetAttribute("Punch", ((player.Character:GetAttribute("Punch") :: number?) or 0) + 1)
		end
	end
	return ok, code
end

-- PickRule remote (slot): the card the player takes from the raid's score round.
local function handlePickRule(player: Player, slot: number): (boolean, string?)
	local index = seatFor(player)
	if not index or not playing(player) then
		return false, "NoLiveMatch"
	end
	local ok = RaidFight.Pick(plots:RoomOf(player).match, index, slot)
	if ok then
		push(player)
	end
	return ok, if ok then nil else "Gone"
end

-- SendWave remote: the next wave now, on top of this one (Co-op: once both players asked).
local function handleSendWave(player: Player): (boolean, string?)
	local room, match, index = seated(player)
	if match == nil then
		return false, "NoLiveMatch"
	end
	local ok, code = Match.TrySend(match, index, #seatedHumans(room))
	flush(room, ok)
	return ok, code
end

function MatchService.AdminMP(player: Player?, delta: number)
	local index = if player then seatFor(player) else nil
	if not index or not playing(player) then
		return false, "NoLiveMatch"
	end
	local ok, code = Economy.TryChange(Match.Seat(plots:RoomOf(player).match, index), "mp", delta)
	if ok then
		push(player)
	end
	return ok, code
end

-- Admin test hook: the player's next Solo/Co-op/Duel run uses this world (1 or 2; AdminService has validated the caller).
-- A match is running with this player in it (no trading then).
function MatchService.InMatch(player: Player): boolean
	local room = plots:RoomOf(player)
	return room ~= nil and room.match ~= nil and room.match.phase == "Playing"
end

function MatchService.AdminWorld(player: Player, world: number)
	adminWorld[player] = Match.ValidWorld(world)
end

function MatchService.AdminReset(player: Player)
	adminWorld[player] = nil -- back to World 1 (the override is otherwise sticky across runs, as a test hook)
	QueueService.Cancel(player)
	searchSince[player] = nil
	if playing(player) then
		local room = plots:RoomOf(player)
		Match.Finish(room.match, "Aborted")
		settle(room, player)
		flush(room, true)
	end
end

function MatchService.Init()
	QueueService.HasPlot = function(): boolean
		return plots:Free() > 0
	end
	PartyService.PickOf = pickOf
	AwayService.InLobby = function(player: Player): boolean
		return not isDuelServer and not playing(player) and QueueService.State(player) ~= "Matched"
	end
	Net.SetReadyCheck(function(player, name)
		if
			name == "AdminAction"
			or name == "AdminGift"
			or name == "AdminAnnounce"
			or name == "AdminRoll"
			or name == "AdminBoss"
			or name == "Spectate"
		then
			return Admin.IsAllowed(player.UserId), "Forbidden"
		end
		if name == "LoadingDone" then
			return true, nil -- sent before the profile is necessarily in; it only spawns the sender's character
		end
		if name == "LeaveDuel" then
			return true, nil -- a player still loading in a Duel server may go home (the handler checks the server role)
		end
		if ProfileService.Get(player) == nil then
			return false, "NotLoaded"
		end
		return true, nil
	end)
	Net.Handle("AdminRoll", handleAdminRoll)
	Net.Handle("AdminBoss", handleAdminBoss)
	Net.Handle("Spectate", function(viewer: Player, userId: number): (boolean, string?) -- admins only (the ready check)
		if not Admin.IsAllowed(viewer.UserId) then
			return false, "Forbidden"
		end
		local target = Players:GetPlayerByUserId(userId) -- 0 = stop
		if userId ~= 0 and (target == nil or target == viewer or not playing(target)) then
			return false, "NoLiveMatch"
		end
		if playing(viewer) then
			return false, "WrongPhase"
		end
		local room = if target then plots:RoomOf(target) else nil
		if room then
			flush(room) -- what is on its way goes to the players first, so nothing reaches the viewer twice
			print(("[Admin] %d spectates %d"):format(viewer.UserId, userId))
		end
		plots:Watch(viewer, target)
		push(viewer)
		if room then
			Net.Fire("Enemies", viewer, Match.Roster(room.match))
		end
		return true, nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		rollForce[player.UserId] = nil
	end)
	Net.Handle("Start", handleStart)
	Net.Handle("SetWorld", handleSetWorld)
	Net.Handle("StartChallenge", handleStartChallenge)
	Net.Handle("StartRaid", handleStartRaid)
	Net.Handle("StartRanger", handleStartRanger)
	Net.Handle("ViewPlayer", handleViewPlayer)
	Net.Handle("PartyAction", handlePartyAction)
	Net.Handle("QueueDuel", handleQueueDuel)
	Net.Handle("SetSpeed", handleSetSpeed)
	Net.Handle("Surrender", handleSurrender)
	Net.Handle("LeaveDuel", handleLeaveDuel)
	Net.Handle("Summon", handleSummon)
	Net.Handle("Merge", handleMerge)
	Net.Handle("Tap", handleTap)
	Net.Handle("PickRule", handlePickRule)
	Net.Handle("SendWave", handleSendWave)
	Net.Handle("TurnBoard", function(player: Player): (boolean, string?) -- the war wagon's board swings round
		local index = seatFor(player)
		if not index or not playing(player) then
			return false, "NoLiveMatch"
		end
		local ok = Match.TurnBoard(plots:RoomOf(player).match, index)
		if ok then
			push(player)
		end
		return ok, if ok then nil else "Gone"
	end)
	Net.Handle("Cast", handleCast)
	Net.Handle("EquipDeck", handleEquipDeck)
	Net.Handle("TeamAction", handleTeamAction)
	Net.Handle("ClaimQuest", handleClaimQuest)
	Net.Handle("ClaimQuests", handleClaimQuests)
	Net.Handle("SaveSettings", handleSaveSettings)
	Net.Handle("EquipTitle", handleEquipTitle)
	Net.Handle("BagAction", handleBagAction)
	Net.Handle("Roll", handleRoll)
	Net.Handle("Buy", handleBuy)
	Net.Handle("UpgradeDie", handleUpgradeDie)
	Net.Handle("EvolveDie", handleEvolveDie)
	Net.Handle("BuyMarket", handleBuyMarket)
	Net.Handle("RaiseMastery", handleRaiseMastery)
	Net.Handle("FinishOnboarding", handleFinishOnboarding)
	Net.Handle("TraitReroll", handleTraitReroll)
	Net.Handle("TraitSwap", handleTraitSwap)
end

-- What opens at FeatureLocks.ReleaseAt shows up for the players already here, without a rejoin.
function MatchService.RefreshAtRelease()
	local wait = FeatureLocks.ReleaseAt - os.time()
	if wait > 0 then
		task.delay(wait + 1, function()
			for _, player in Players:GetPlayers() do
				push(player)
				pushMeta(player)
			end
		end)
	end
end

function MatchService.Start()
	MatchService.RefreshAtRelease()
	-- Lobby server: a player arriving from a finished Duel carries its result; keep it only if it validates.
	local function readCarry(player: Player)
		local ok, joinData = pcall(player.GetJoinData, player)
		local data = if ok then ResultCarry.FromJoinData(joinData) else nil
		pendingResult[player] = if data then { Data = data, Until = os.clock() + PENDING_RESULT_SECONDS } else nil
	end
	if not isDuelServer then
		Players.PlayerAdded:Connect(readCarry)
		for _, player in Players:GetPlayers() do
			readCarry(player)
		end
	end
	if isDuelServer then
		Players.PlayerAdded:Connect(adoptDuelPlayer)
		for _, player in Players:GetPlayers() do
			task.spawn(adoptDuelPlayer, player)
		end
	end
	QueueService.Changed:Connect(function(player)
		if player.Parent ~= nil then
			if QueueService.State(player) == nil then
				searchSince[player] = nil
			end
			push(player) -- Matched or the match ticket expired
		end
	end)
	-- The queue found no human opponent in time (or the queue is unavailable): the Duel against a bot runs right here.
	QueueService.LocalBot:Connect(function(player: Player, bot)
		searchSince[player] = nil
		local profile = ProfileService.Get(player)
		if profile == nil or player.Parent == nil or isDuelServer then
			push(player)
			return
		end
		if not beginDuel({ player }, { profile.Rating.DR, bot.DR }, bot) then
			push(player) -- busy (a match is Playing) or the deck went bad: the search simply ends
		end
	end)
	-- A Duel between two people in this public server: one was here already, the other just joined (or both were).
	QueueService.Paired:Connect(function(humans: { Player }, dr: { number })
		for _, human in humans do
			searchSince[human] = nil
		end
		if not beginDuel(humans, dr, nil) then -- one of them left, started a run or has no full deck: the search simply ends
			for _, human in humans do
				if human.Parent ~= nil then
					push(human)
				end
			end
		end
	end)
	PartyService.Changed:Connect(function(player)
		if player.Parent ~= nil and ProfileService.Get(player) then
			push(player)
		end
	end)
	ProfileService.Loaded:Connect(onLoaded)
	-- A fresh server's run starts once the profile is in and the loading screen is gone, whichever comes last.
	local function loaded(player: Player?): boolean
		return player ~= nil and ProfileService.Get(player) ~= nil and LoadingService.IsReady(player)
	end
	local function startArrivals(player: Player)
		logFunnels(player) -- Joined, Game Loaded
		if soloAuto[player] and loaded(player) then
			soloAuto[player] = nil
			task.defer(startMatch, player, nil)
		end
		local room = coopRoom
		if room then
			local a, b = Players:GetPlayerByUserId(room[1]), Players:GetPlayerByUserId(room[2])
			if a and b and loaded(a) and loaded(b) and not playing(a) and not playing(b) then
				coopRoom = nil
				applyPick(a, coopPick)
				task.defer(startCoop, a, b) -- both arrived and loaded: the leader takes seat 1
			end
		end
	end
	ProfileService.Loaded:Connect(startArrivals)
	LoadingService.Ready:Connect(startArrivals)
	ProfileService.Removing:Connect(onRemoving)
	ProfileService.LoadStateChanged:Connect(function(player)
		-- A lost lease (Failed) ends the owner's match like leaving: no reward, reassign.
		if ProfileService.LoadState(player) == "Failed" and table.find(order, player) then
			onRemoving(player)
		end
		push(player)
	end)
	ProfileService.Left:Connect(function(player)
		-- A player who failed to load or lost their lease is not in `order` or is dropped here.
		if table.find(order, player) then
			onRemoving(player)
		end
	end)
	ProfileService.Changed:Connect(function(player)
		push(player) -- Gold/stats live in State (a quest claim changes Gold)
		pushMeta(player)
	end)
	PlayerPolicy.Changed:Connect(pushMeta) -- RollAllowed arrived (no-op before the profile loads)
	VipService.Changed:Connect(pushMeta) -- the VIP discount arrived or was just bought
	RunService.Heartbeat:Connect(tick)
	-- Shutdown is a server reason, not a forfeit: end a live Duel as Aborted (no DR) before ProfileService's own
	-- BindToClose fires Removing for everyone (callbacks run concurrently: onRemoving also checks the shared flag).
	game:BindToClose(function()
		shuttingDown = true
		for _, room in plots:Rooms() do
			if room.match and room.match.phase == "Playing" and room.match.mode == "Duel" then
				Match.Finish(room.match, "Aborted")
				settle(room)
			end
		end
	end)
end

return MatchService
