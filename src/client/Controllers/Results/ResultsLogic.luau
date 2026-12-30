--!strict
-- Result card view model: pure, headless. Maps an Ended State snapshot (+ optional Meta payload) to what the Results UI
-- draws. The server owns every number; this only formats and decides what is hidden. Missing data hides a field, never errors.
--
-- ResultsLogic.view(snap, meta?, own?) -> View?   (nil unless snap.Phase == "Ended")
--   meta = NetClient.LastMeta ({ Level, XpInto, XpNeed }); own = { Name: string?, UserId: number? } (LocalPlayer, client only)
-- View = {
--   Kind: "Summary" | "Victory" | "Defeat",   Summary = Solo / Co-op (no DuelResult); Victory/Defeat = Duel from own Outcome
--   Mode: "Solo" | "Coop" | "Duel",           ModeText: "SOLO" | "COOP" | "1V1" (pill)
--   Title: "SUMMARY" | "VICTORY" | "DRAW" | "DEFEAT",
--   BonusLine: string?,                       "+15% gems: played with a friend" when the run's gems include it
--   Headline: string?,                        Summary: "STAGE CLEARED!" | "STAGE FAILED" | "RUN OVER" | "RUN ABORTED" ...
--   Place: string?,                           Summary: "Story - Rift Dungeon - Stage 3 - Co-op" (what is unknown is left out)
--   Failed: boolean,                          a lost stage or 1v1 (Infinite always ends in a loss: not a failure)
--   BossLeft: string?,                        the raid boss's health left (instead of Wave)
--   Wave: string?,                            "12", or "12/30" on a stage (Summary only)
--   RunTime: string?,                         "24:18" via RatingLogic.clock; nil when DurationSec missing
--   Kills: string?,                           "1,285"; nil when missing
--   Tiles: { Tile },   ordered reward tiles, one component for Summary and Victory/Defeat. Coins, Gems, Xp first (each whenever
--                      its amount is a number, 0 included; hidden only when absent), then one "Drop" tile per valid entry of snap.Drops (never invented).
--     Tile = { Kind = "Coins" | "Gems" | "Xp" | "Drop", Text = "+1,450" (Drop: its Name), Count: number, Name: string?, Rarity: string?,
--              DieId: string?, ArtKey: string? }   Coins = DuelResult.Gold (Duel) / RewardGold; Gems/Xp = RewardGems/RewardXp.
--                      snap.Drops = { { Id?, Name?, Rarity?, ArtKey? } }; an entry needs a string Id or Name.
--   Level: { Level, XpInto, XpNeed, Frac, Text = "5,070 / 6,000 XP", LevelText = "Lv. 12",   final (after) state, from Meta
--            To = { Level, Frac }, From = { Level, Frac }?, LevelUps: number }?   nil without a valid Meta
--            From (count animation start): explicit snap.LevelFrom + snap.XpFrom (+ snap.XpNeedFrom, defaults to XpNeed when the
--            level is unchanged) else Meta after-state minus RewardXp when that stays inside the current level; else nil
--            (UI just shows To). LevelUps = To.Level - From.Level (0 when From is nil): the bar fills across each level.
--   Self: { Name: string?, UserId: number?, Winner: boolean }   Winner = own DuelResult.Outcome == "Win" (Duel only); false on a draw
--   Opponent: { Name, UserId: number?, DRText: string?, Winner: boolean, Silhouette: boolean }?   Duel only; Silhouette
--             when no UserId (bot or id missing); Winner = own Outcome == "Loss"; false on a draw
--   Next: { World, Stage }?                   the stage a cleared Solo Story stage just opened: the NEXT STAGE button
--   Coach: { Kind, Text, Button, ... }?       a lost Solo Story stage: the one thing that helps most, with its button (Coach.afterLoss)
--   Friend: string?                           a lost Solo stage or raid without a Coach: why a friend makes it easier, with BRING A FRIEND
--   Stars: { Got: number, Line: string }?     a cleared Story stage: its stars (Rules/Stars) and what the next ones take
--   Daily: boolean                            today's Daily can be claimed right here: the CLAIM DAILY button
--   Tomorrow: string?                         "Come back tomorrow for a FREE Legendary Die!" while the next Daily day pays a die
--   Restore: { Text = "RESTORE +25 DR", Price, ProductId }?   paid DR restore button, see ResultsLogic.restore (4th arg: catalog)
--   Draw: boolean,                           DuelResult.Outcome == "Draw": neither side is Winner (Kind stays Defeat)
--   Duel: {
--     Delta: number, DeltaText = "+28 DR", DeltaKind = "Gain" | "Loss" | "Zero",   (sign / colour kind)
--     TotalFrom, TotalTo: number (DR before / after; explicit snap.RatingBefore / TotalFrom, else TotalTo - Delta, floor 0),
--     Color: {r,g,b}, DRText = "1,248 DR", RankText, RankColor, RankChanged, RankChangeText?, BonusText?, StreakText,
--     NoDR: boolean, NoDRText: string?, Subtitle: string?, BotText: string?,
--     InfoLine: string?,     the one small line under the delta pill (rank change > streak bonus > NoDR)
--   }?
-- }
-- DR wording is kept (R4). No rule, price or reward is computed here.

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local DailyLogic = require(script.Parent.Parent.Daily.DailyLogic)
local FilmsReady = require(script.Parent.Parent.Play.DropFilms.Ready)
local PlayLogic = require(script.Parent.Parent.Play.PlayLogic)
local RANK = require(script.Parent.Parent.RewardRevealLogic).RANK
local Coach = require(script.Parent.Parent.Coach)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Worlds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Worlds"))

local ResultsLogic = {}

local whole = RatingLogic.whole

-- 1234567 -> "1,234,567"; junk -> "0".
function ResultsLogic.commas(n: any): string
	return NumberFormat.Commas(whole(n))
end

local function plus(n: any): string?
	return if type(n) == "number" then ResultsLogic.commas(math.max(0, n)) else nil
end

local MODE_TEXT = { Solo = "SOLO", Coop = "COOP", Duel = "1V1" }
local HEADLINE = { Aborted = "RUN ABORTED", Error = "RUN ENDED BY AN ERROR", Cleared = "STAGE CLEARED!" }

-- Where the run was, for the summary's second line.
local function placeOf(snap: any): string
	local parts = {
		Worlds.RunName(snap.Map) or (if type(snap.RunKind) == "string" then snap.RunKind else ""), -- "Odyssey" runs on the raid engine
		Worlds.PlaceName(snap.Map or snap.World) or "",
		if type(snap.Stage) == "number" and not snap.Fight then `Stage {snap.Stage}` else "",
		if snap.Mode == "Coop" then "Co-op" else "Solo",
	}
	for i = #parts, 1, -1 do
		if parts[i] == "" then
			table.remove(parts, i)
		end
	end
	return table.concat(parts, "  \u{2022}  ")
end

-- The paid "Restore DR" button: any Duel Loss while Meta.Rating.LostDR > 0 and the catalogue lists the DrRestore product.
-- -> { Text = "RESTORE +25 DR", Price = 9, ProductId } or nil (win / draw / solo / co-op / nothing to restore / no product).
function ResultsLogic.restore(snap: any, meta: any?, catalog: any?): { Text: string, Price: number, ProductId: number }?
	local d = if type(snap) == "table" then snap.DuelResult else nil
	local lost = if type(meta) == "table" and type(meta.Rating) == "table" then meta.Rating.LostDR else nil
	local offers = if type(catalog) == "table" and type(catalog.Shop) == "table" then catalog.Shop.Offers else nil
	if type(d) ~= "table" or d.Outcome ~= "Loss" or type(lost) ~= "number" or lost < 1 or type(offers) ~= "table" then
		return nil
	end
	for _, o in offers do
		if type(o) == "table" and o.Id == "DrRestore" then
			if type(o.ProductId) == "number" and o.Available ~= false then
				return {
					Text = `RESTORE +{ResultsLogic.commas(lost)} DR`,
					Price = whole(o.Price),
					ProductId = o.ProductId,
				}
			end
			return nil
		end
	end
	return nil
end

-- The paid "Double Rewards" button: a Solo / Co-op summary while Meta.DoubleRun says the run's reward can be repeated and the
-- catalogue lists the DoubleRewards product. -> { Text = "2x REWARDS", Price, ProductId } or nil.
function ResultsLogic.double(snap: any, meta: any?, catalog: any?): { Text: string, Price: number, ProductId: number }?
	local offers = if type(catalog) == "table" and type(catalog.Shop) == "table" then catalog.Shop.Offers else nil
	if
		type(snap) ~= "table"
		or snap.DuelResult ~= nil
		or type(meta) ~= "table"
		or meta.DoubleRun ~= true
		or type(offers) ~= "table"
	then
		return nil
	end
	for _, o in offers do
		if type(o) == "table" and o.Id == "DoubleRewards" then
			if type(o.ProductId) == "number" and o.Available ~= false then
				return { Text = "2x REWARDS", Price = whole(o.Price), ProductId = o.ProductId }
			end
			return nil
		end
	end
	return nil
end

local TILE_GROUP = { Coins = "Coin", Gems = "Gem", Xp = "Xp" }

-- View.Tiles -> the reward groups that fly into the HUD (RewardFx), the id of a die drawn at the clear (a new player's free Epic), and a
-- raid's Secret drop that has its own cutscene.
function ResultsLogic.rewards(tiles: { any }?): ({ any }, string?, string?)
	local groups, won, drop = {}, nil, nil
	for _, t in tiles or {} do
		local kind = TILE_GROUP[t.Kind]
			or (
				if t.DieId
					then "Die"
					elseif t.Item then "Item"
					elseif t.Cell == "TraitCrystal" then "Crystal"
					elseif t.Cell == "RaidToken" or t.Cell == "Lapis" or t.Cell == "Weapon" then t.Cell
					else nil
			)
		if kind and t.Count > 0 then
			table.insert(groups, {
				Kind = kind,
				Id = if t.Kind == "Drop"
						and kind ~= "Crystal"
						and kind ~= "RaidToken"
						and kind ~= "Lapis"
					then t.DieId or t.ArtKey
					else nil,
				Amount = t.Count,
				Name = if kind == "Item" or kind == "Weapon" then t.Name else nil,
				Rarity = t.Rarity,
			})
			if t.Roll and Display.Dice[t.DieId] then
				won = t.DieId
			elseif FilmsReady[t.DieId] then
				drop = t.DieId
			end
		end
	end
	return groups, won, drop
end

-- The stage a won Solo Story stage leads to, or nil (Co-op starts through its READY buttons). A world's last stage leads to the next
-- world once that is open to players.
function ResultsLogic.next(snap: any): { World: number, Stage: number }?
	if
		snap.Result ~= "Cleared"
		or snap.RunKind ~= "Story"
		or snap.Mode == "Coop"
		or type(snap.World) ~= "number"
		or type(snap.Stage) ~= "number"
	then
		return nil
	end
	if snap.Stage < PlayLogic.STAGE_COUNT then
		return { World = snap.World, Stage = snap.Stage + 1 }
	end
	local open = type(snap.FeatureAccess) == "table" and snap.FeatureAccess[`World{snap.World + 1}`] == true
	return if open then { World = snap.World + 1, Stage = 1 } else nil
end

-- A cleared Story stage's stars and one line about them.
local function starsOf(snap: any, catalog: any?): any?
	local s = snap.Stars
	local rule = type(catalog) == "table" and type(catalog.Stages) == "table" and catalog.Stages.Stars
	if type(s) ~= "table" or type(rule) ~= "table" then
		return nil
	end
	local all = PlayLogic.STAGE_COUNT * rule.Max
	local stage = catalog.Stages.Worlds
		and catalog.Stages.Worlds[snap.World]
		and catalog.Stages.Worlds[snap.World][snap.Stage]
	return {
		Best = s.Best, -- a bit mask (PlayLogic.hasStar): this run's stars and the ones won before
		Line = if s.Full
			then `All {all} stars: a free {rule.Prize} Die!`
			elseif not PlayLogic.hasStar(s.Best, 2) then "Next star: Keep all 3 hearts"
			elseif not PlayLogic.hasStar(s.Best, 3) and stage and stage.Goal then `Next star: {stage.Goal}`
			elseif s.World >= all then `All {all} stars in this world!`
			else `{s.World} of {all} stars. All of them pay a {rule.Prize} Die!`,
	}
end

-- levelUp = a deck die the player can level up now (Coach.afterLoss).
function ResultsLogic.view(snap: any, meta: any?, own: any?, catalog: any?, levelUp: string?)
	if type(snap) ~= "table" or snap.Phase ~= "Ended" then
		return nil
	end
	local d = if type(snap.DuelResult) == "table" then snap.DuelResult else nil
	local mode = if d then "Duel" elseif snap.Mode == "Coop" then "Coop" else "Solo"
	local win = d ~= nil and d.Outcome == "Win"
	local outcome = if d then d.Outcome else snap.Result
	local ownInfo = if type(own) == "table" then own else {}
	local view: any = {
		Draw = d ~= nil and d.Outcome == "Draw",
		Stinger = if outcome == "Win" or outcome == "Cleared"
			then "Victory"
			elseif outcome == "Loss" or outcome == "Lost" then "Defeat"
			else "GameOver",
		Kind = if d == nil then "Summary" elseif win then "Victory" else "Defeat",
		Mode = mode,
		ModeText = MODE_TEXT[mode],
		Title = if d == nil then "SUMMARY" elseif win then "VICTORY" elseif d.Outcome == "Draw" then "DRAW" else "DEFEAT",
		Headline = if d == nil
				and snap.Fight
				and HEADLINE[snap.Result] == nil
			then `{string.upper(Worlds.RunName(snap.Map) or "Raid")} FAILED`
			elseif d == nil and snap.Fight and snap.Result == "Cleared" then `{string.upper(
				Worlds.RunName(snap.Map) or "Raid"
			)} CLEARED!`
			elseif d == nil then HEADLINE[snap.Result] or (if snap.StageWaves then "STAGE FAILED" else "RUN OVER")
			else nil,
		Place = if d == nil then placeOf(snap) else nil,
		Failed = outcome == "Loss" or (outcome == "Lost" and (snap.StageWaves ~= nil or snap.Fight ~= nil)),
		BossLeft = if d == nil and snap.Fight
			then `{math.ceil((snap.Fight.AllLeft or snap.Fight.Left) * 100)}%`
			else nil, -- a raid has no waves
		Wave = if d == nil and type(snap.Wave) == "number"
			then ResultsLogic.commas(snap.Wave) .. (if snap.StageWaves then `/{snap.StageWaves}` else "")
			else nil,
		RunTime = if type(snap.DurationSec) == "number" then RatingLogic.clock(snap.DurationSec) else nil,
		Kills = if type(snap.Kills) == "number" then ResultsLogic.commas(snap.Kills) else nil,
		Self = { Name = ownInfo.Name, UserId = ownInfo.UserId, Winner = win },
	}
	for _, source in if type(snap.GemBonus) == "table" then snap.GemBonus.Sources or {} else {} do
		if source.Friend and (tonumber(snap.RewardGems) or 0) > 0 then
			view.BonusLine = `Includes +{source.Pct}% gems for playing with a friend!`
		end
	end
	local tiles = {}
	local function amount(kind: string, n: any)
		if type(n) == "number" then -- a real 0 still shows; only an absent value hides
			table.insert(tiles, { Kind = kind, Text = plus(n), Count = math.max(0, n) })
		end
	end
	amount("Coins", if d then d.Gold else snap.RewardGold)
	amount("Gems", snap.RewardGems)
	amount("Xp", snap.RewardXp)
	if type(snap.Drops) == "table" then
		local first = #tiles + 1
		for _, drop in snap.Drops do
			if type(drop) == "table" and (type(drop.Name) == "string" or type(drop.Id) == "string") then
				local known = Display.Dice[drop.Id or ""]
				local name = if type(drop.Name) == "string" then drop.Name elseif known then known.Name else drop.Id
				if drop.Cell == "ShinyDie" then
					name = "Shiny " .. name
				end
				table.insert(tiles, {
					Kind = "Drop",
					Text = name,
					Name = name,
					Rarity = if type(drop.Rarity) == "string" then drop.Rarity else nil,
					Item = drop.Item == true or nil, -- a shard / item (not a die)
					Cell = if type(drop.Cell) == "string" then drop.Cell else nil, -- "TraitCrystal" / "RaidToken" / "Lapis" / "Weapon": its own RewardCell kind
					Count = if type(drop.Count) == "number" then drop.Count else 1,
					Roll = drop.Roll == true or nil, -- drawn at the clear
					DieId = if type(drop.Id) == "string" and drop.Item ~= true and not drop.Cell then drop.Id else nil,
					ArtKey = if type(drop.ArtKey) == "string"
						then drop.ArtKey
						elseif type(drop.Id) == "string" then drop.Id
						else nil,
				})
			end
		end
		-- the cells pop in one by one, the rarest last: crystals and tokens, then dice and items by rarity
		local rank, at = {}, {}
		for i, t in tiles do
			local known = Display.Dice[t.DieId or ""]
			rank[t] = if i < first then -1 else RANK[t.Rarity or (known and known.Rarity)] or 0
			at[t] = i
		end
		table.sort(tiles, function(a, b)
			return if rank[a] ~= rank[b] then rank[a] < rank[b] else at[a] < at[b]
		end)
	end
	view.Tiles = tiles
	if d == nil then
		view.Next = ResultsLogic.next(snap)
		view.Tomorrow = DailyLogic.tomorrowText(catalog, meta)
		view.Stars = starsOf(snap, catalog)
		view.Daily = DailyLogic.claimHere(catalog, meta)
		view.Coach = Coach.afterLoss(snap, meta, catalog, levelUp)
		if mode == "Solo" and view.Failed and not view.Coach then
			view.Friend = "Easier with a friend: 2 boards, Duo Merges, +15% gems!"
		end
	end
	view.Restore = ResultsLogic.restore(snap, meta, catalog) or ResultsLogic.double(snap, meta, catalog) -- one paid button beside CONTINUE
	local m = if type(meta) == "table" then meta else nil
	if
		m
		and type(m.Level) == "number"
		and type(m.XpInto) == "number"
		and type(m.XpNeed) == "number"
		and m.XpNeed > 0
	then
		view.Level = {
			Level = whole(m.Level),
			XpInto = whole(m.XpInto),
			XpNeed = whole(m.XpNeed),
			Frac = math.clamp(m.XpInto / m.XpNeed, 0, 1),
			Text = `{ResultsLogic.commas(m.XpInto)} / {ResultsLogic.commas(m.XpNeed)} XP`,
			LevelText = `Lv. {whole(m.Level)}`,
			To = { Level = whole(m.Level), Frac = math.clamp(m.XpInto / m.XpNeed, 0, 1) },
			LevelUps = 0,
		}
		local lv = view.Level
		local from = nil
		if type(snap.LevelFrom) == "number" and type(snap.XpFrom) == "number" then
			local need = if type(snap.XpNeedFrom) == "number" then snap.XpNeedFrom else nil
			if need == nil and snap.LevelFrom == m.Level then
				need = m.XpNeed
			end
			if need and need > 0 then
				from = { Level = whole(snap.LevelFrom), Frac = math.clamp(snap.XpFrom / need, 0, 1) }
			end
		elseif type(snap.RewardXp) == "number" and snap.RewardXp >= 0 and snap.RewardXp <= m.XpInto then
			from = { Level = lv.Level, Frac = math.clamp((m.XpInto - snap.RewardXp) / m.XpNeed, 0, 1) }
		end
		if from then
			lv.From = from
			lv.LevelUps = math.max(0, lv.Level - from.Level)
		end
	end
	local r = RatingLogic.result(snap)
	if d and r then
		local opp = if type(snap.Opponent) == "table" then snap.Opponent else nil
		local oppId = if type(snap.OpponentUserId) == "number" then snap.OpponentUserId else nil
		view.Opponent = {
			Name = if opp and type(opp.Name) == "string" then opp.Name else "Opponent",
			UserId = oppId,
			DRText = if opp and type(opp.DR) == "number" then `{ResultsLogic.commas(opp.DR)} DR` else nil,
			Winner = d.Outcome == "Loss",
			Silhouette = oppId == nil or (opp ~= nil and opp.IsBot == true),
		}
		local to = math.max(0, whole(d.DRAfter))
		local explicit = if type(snap.RatingBefore) == "number" then snap.RatingBefore else snap.TotalFrom
		view.Duel = {
			TotalTo = to,
			TotalFrom = if type(explicit) == "number" then math.max(0, whole(explicit)) else math.max(0, to - r.Delta),
			Delta = r.Delta,
			DeltaText = `{if r.Delta < 0 then "-" else "+"}{ResultsLogic.commas(math.abs(r.Delta))} DR`,
			DeltaKind = if r.Delta > 0 then "Gain" elseif r.Delta < 0 then "Loss" else "Zero",
			Color = r.Color,
			DRText = `{ResultsLogic.commas(d.DRAfter)} DR`,
			RankText = r.RankText,
			RankColor = r.RankColor,
			RankChanged = r.RankChanged,
			RankChangeText = r.RankChangeText,
			BonusText = r.BonusText,
			StreakText = r.StreakText,
			NoDR = r.NoDR,
			NoDRText = if r.NoDR then r.Subtitle else nil,
			Subtitle = r.Subtitle,
			BotText = r.BotText,
			InfoLine = r.RankChangeText or r.BonusText or (if r.NoDR then r.Subtitle else nil),
		}
	end
	return view
end

return ResultsLogic
