--!strict
-- Remote names under ReplicatedStorage.Remotes (docs/GDD.md).
-- Function = RemoteFunction (client -> server intent, returns (ok, code?));
-- Event = RemoteEvent (server -> client). Nothing else is shared with clients
-- except Core/Loader, Core/Signal, Layout, Display and SettingsDefs.

local Remotes = {}

Remotes.Kinds = table.freeze({
	Start = "Function", -- (seq): the Story pick (SetWorld). All of Start, StartRaid and StartChallenge play Solo alone and Co-op with a partner in the party (its leader starts); then also NotLeader, PartnerBusy, PartnerLocked, PartnerDeck, ChallengeOver
	SetWorld = "Function", -- (seq, world 1-4): the Play menu's world pick for this player's next Solo / Co-op run
	StartRaid = "Function", -- (seq, index): a raid run (Rules/Raids, Config/Raids); modifier, stage and pay derive on the server; codes NotLoaded, BadArgs, StageLocked, BadDeck, WrongPhase, ServerBusy
	StartChallenge = "Function", -- (seq, kind "Half"|"Daily"|"Weekly", index): a run of the window's random Story map (Rules/Challenges); the map, modifier, HP and drops are derived on the server; codes NotLoaded, BadArgs, StageLocked, AlreadyDone, WrongPhase, ServerBusy
	StartRanger = "Function", -- (seq, world, level)
	ViewPlayer = "Function", -- (seq, userId): the public profile card of a player in THIS server (Rules/PublicProfile); replies (true, jsonSummary) with only public fields (name, level, title, rank, best wave, runs, deck dice), or (false, "NotFound")
	Summon = "Function", -- (seq)
	Merge = "Function", -- (seq, from, to)
	EquipDeck = "Function", -- (seq, ids): up to 5 distinct owned die ids
	TeamAction = "Function", -- (seq, "Save"|"Load", slot 1..5): team presets (Rules/Teams); the saved ids stay on the server
	ClaimQuest = "Function", -- (seq, questId)
	ClaimQuests = "Function", -- (seq, questIds): CLAIM ALL in the Quests menu; every listed quest that is ready pays, the rest are skipped; one PurchaseFx for all of it
	RedeemCode = "Function", -- (seq, code)
	ClaimBoardRewards = "Function", -- (seq): the Leaderboard NPC pays the closed season's Wave board placement, once
	ClaimCommunity = "Function", -- (seq): the Rewards NPC's one-time group reward
	Afk = "Function", -- (seq, on): the client was idle in the lobby (true: to the AFK chamber) or pressed BACK TO LOBBY (false) (Services/AwayService); code WrongPhase
	SaveSettings = "Function", -- (seq, patch): {[settingId] = value}, cleaned against Shared/SettingsDefs
	BagAction = "Function", -- (seq, action, id, qty): Sell/Use/Tablet/Equip/Unequip (Rules/Bag)
	Roll = "Function", -- (seq, pool, count): paid random dice (Rules/Roll); odds, prices and pity stay on the server
	LoadingDone = "Function", -- (seq): the client's loading screen is gone; the server spawns its character (Services/LoadingService)
	Buy = "Function", -- (seq, offerId): a Gold or Gems Shop offer (Rules/Shop); price and grant stay on the server
	BuyMarket = "Function", -- (seq, shop, offerId): one lobby market offer for Gold or Raid Tokens (Rules/Market); codes SoldOut, Insufficient, WrongPhase
	TradeAction = "Function", -- (seq, action, arg): Ask / Accept / Decline (userId), Add / Take (card id), Ready (the Rev on screen), Wait / Cancel (false) (Rules/Trade, Services/TradeService); codes Locked, NotLoaded, TradeUnavailable, TradeLevel, TradePolicy, WrongPhase, NotInServer, TradeCooldown, TheirLevel, TheyCannot, TheyAreBusy, InvitesOff, InviteExpired, TradePending, TradeOver, TradeFull, NotOwned, TradeChanged, TradeEmpty
	UpgradeDie = "Function", -- (seq, dieId): spend spare copies of that die for +1 level (Rules/Upgrade); the client never sends a level, copies or cost
	TraitSwap = "Function", -- swap active and stored traits on an owned die
	TraitReroll = "Function", -- (seq, dieId, expectedTrait, stops): spend Trait Crystals to reroll that die's trait (Rules/Traits.RerollMany); the reply is "Id,Id", every trait rolled
	Cast = "Function", -- (seq, dieId): tap-to-cast the pip-7 ultimate of one deck die type (Rules/Match.TryCast); cooldown, charge and target stay on the server; codes WrongPhase, NotCastable, Cooldown, NotReady, NoTarget
	EvolveDie = "Function", -- (seq, dieId): evolve an owned Legendary / Mythic / Secret die one stage for World materials (Rules/Evolution); lobby only, off until Balance.Evolution.Enabled; codes ComingSoon, WrongPhase, NotLoaded, UnknownDie, NotOwned, BadAmount, NotEvolvable, MaxEvolution, NoMaterials, NoGold
	RaiseMastery = "Function", -- (seq, dieId): spend spare copies of a die at its top level for +1 mastery level (Rules/Mastery); off until Balance.Masteries.Enabled; codes ComingSoon, WrongPhase, NotLoaded, UnknownDie, NotOwned, BadAmount, LevelTooLow, MaxMastery, Insufficient
	EquipTitle = "Function", -- (seq, titleId): equip an earned title ("" = none) (Rules/Titles); codes NotLoaded, UnknownTitle, Locked
	ClaimRefund = "Function", -- (seq): take the pending revamp refund once (Rules/Refund.Claim); amounts stay on the server; codes NotLoaded, NoRefund, AlreadyClaimed, Overflow
	FinishOnboarding = "Function", -- (seq): the first-match Spotlight steps were finished or skipped; sets profile.Onboarded once
	AdminAction = "Function", -- (seq, action, userId, kind, id, quantity)
	AdminGift = "Function", -- (seq, kind, id, quantity, thisServerOnly): admin only; a gift for every player on every server, or only those in this one (Rules/Gift); codes Forbidden, Cooldown, TooManyActive, Busy, Unavailable, BadGift
	AdminAnnounce = "Function", -- (seq, text): admin only; a banner for every player on every server (Services/AdminService); codes Forbidden, BadText, Unavailable
	AdminRoll = "Function", -- (seq, userId, rarity, count): admin only; the next `count` Roll results of a player in THIS server are `rarity` (0 clears); memory only, gone when they leave; codes Forbidden, NotInServer
	AdminBoss = "Function", -- (seq, userId, kind, variant, drop): admin only; spawns a Boss (variant "" = next in the run, or a Bosses.List id; drop = it drops its boss die) or Brute in that player's live match in THIS server; codes Forbidden, NotInServer, NoLiveMatch
	Spectate = "Function", -- (seq, userId): admin only; look on at the live match of a player in THIS server (0 = stop): State carries Watching = their name; codes Forbidden, NoLiveMatch, WrongPhase
	PartyAction = "Function", -- (seq, action, arg): Co-op party (Rules/Party.ACTIONS, Services/PartyService): Create/Leave (arg false), Join (code), Invite/Accept/Decline (userId), Search (boolean); codes WrongPhase, BadCode, OwnCode, PartyFull, NotLeader, NotInServer, AlreadyInParty, InviteExpired, Cooldown, Unavailable, FinishStarterRolls, BadDeck
	QueueDuel = "Function", -- (seq, on): search (true) or stop searching (false) for a ranked 1v1 Duel (Services/QueueService); codes NotLoaded, FinishStarterRolls, BadDeck, WrongPhase, Unavailable, Cooldown
	SetSpeed = "Function", -- (seq, speed): vote for 1, 2 or 3 x speed in the live match and save it as the default vote; code Unavailable (3 without the 3x Speed pass)
	Tap = "Function", -- (seq, kind "Boss" | "Object" | "Lock", id): a player tapped a boss or something he left behind (Match.Tap); Lock id = (seat - 1) * BoardCells + cell; codes NoLiveMatch, Cooldown, Gone
	PickRule = "Function", -- (seq, slot 1-3): take a rule card in a raid with score rounds (Rules/RaidScore); codes NoLiveMatch, Gone
	TurnBoard = "Function", -- (seq): swing the war wagon's board round by half a turn (Rules/RaidTravel.Turn); codes NoLiveMatch, Gone
	SendWave = "Function", -- (seq): send the next wave while this one is on the road; in Co-op both players have to ask (Match.TrySend); codes NoLiveMatch, Gone
	Surrender = "Function", -- (seq): give up the live Duel (Rules/Match.Surrender); codes WrongPhase, NotInDuel
	LeaveDuel = "Function", -- (seq): leave a Duel server back to the public lobby; codes NotInDuel, WrongPhase, Unavailable
	Trade = "Event", -- S -> C, that player only: { Kind = "Ask" | "Table" | "End", ... } (Services/TradeService)
	CoopInvite = "Event", -- S -> C, that player only: {FromUserId, FromName, Seconds}; a friend invited you to a Co-op party (answer with PartyAction Accept / Decline)
	State = "Event", -- S -> C snapshot
	Enemies = "Event", -- S -> C, match participants: {S, H, R, F, A}
	Meta = "Event", -- S -> C, that player only: lobby payload (docs/GDD.md)
	Catalog = "Event", -- S -> C, that player only, once on load before Meta: display catalogue
	Notice = "Event", -- S -> C, that player only: {Text}; display-only line for a toast (a claimed global gift)
	Broadcast = "Event", -- S -> C, every player: {Text}; an admin announcement, already filtered (the client shows a banner)
	Gifted = "Event", -- S -> C, that player only: {Text}; an admin gift without a reward card (a cosmetic) just landed in the profile (banner); the others come as PurchaseFx
	Teleporting = "Event", -- S -> C, that player only: {}; a server move is starting (before the reserve + teleport calls), so the client shows its moving screen at once
	Announce = "Event", -- S -> C, every player: {Id, Name = the roller's display name}; a Secret die was rolled on any server (Services/AnnounceService); the client builds the chat line
	PurchaseFx = "Event", -- S -> C, that player only, after a purchase or a claim: {Offer, Gold?, Gems?, TraitCrystals?, Dice = {id}, DiceCount = {[id] = n}, Items = {{Id, Amount}}, Xp?, Pass = Config/Passes key?, Gift = notice line of an admin gift?, Roll? = RollResult shape for a random-die bundle}
	RollResult = "Event", -- S -> C, that player only, after a successful Roll: {Pool, Results = {{Id, Rarity, New}}, Pity}
})

return table.freeze(Remotes)
