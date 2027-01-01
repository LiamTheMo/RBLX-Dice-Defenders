-- Match HUD pure logic: hearts, text, summon state, visibility. No Roblox APIs (unit-tested headless).
-- Display hints only: the server decides every Summon; affordability here just styles the button.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local TapConfig = require(Shared:WaitForChild("TapConfig"))
local RaidStops = require(Shared:WaitForChild("RaidStops"))
local Rules = require(Shared:WaitForChild("RaidRules"))

local HudLogic = {}

HudLogic.MAX_HEARTS = 10 -- drawing cap; the server's MaxLives is far below it
HudLogic.MAX_SHOWN = 999_999_999 -- text cap so a huge or infinite MP never overflows the number formatting
HudLogic.SUMMON_TEXT = "SUMMON"

local function whole(n: any): number -- finite integer >= 0, else 0
	if type(n) ~= "number" or n ~= n then
		return 0
	end
	return math.floor(math.clamp(n, 0, HudLogic.MAX_SHOWN))
end

-- Hearts to draw: full + empty = max (MaxLives, or Lives when the snapshot has none), capped at MAX_HEARTS.
function HudLogic.hearts(lives: number?, maxLives: number?): (number, number)
	local l = whole(lives)
	local m = math.min(HudLogic.MAX_HEARTS, if maxLives == nil then l else math.max(whole(maxLives), l))
	local full = math.min(l, m)
	return full, m - full
end

-- Real seconds until sim time `at`.
function HudLogic.secondsLeft(at: number, now: number, mult: number): number
	return math.max(0, math.ceil((at - now) / mult))
end

function HudLogic.waveText(wave: number?, total: number?): string
	return "WAVE " .. whole(wave) .. (if total then "/" .. whole(total) else "")
end

-- The raid's boss fight (snapshot.Fight) at sim time `now`: seconds until his patience ends and the one thing to do right now.
-- Kind: "Clash", "Open", "Dodge", "Task" (Fight.Play), "Ban" (a law that forbids something) or "Tap" (nothing else to do).
-- Several bosses: the medallion counts them, the clock takes its place for the last minute.
local TASKS = {}

function TASKS.Reels(play: any, secs: number): (string, string)
	local lit = 0
	for _, want in play.Wants do
		lit += if want.Lit then 1 else 0
	end
	if lit == #play.Wants then
		return "Task", `DONE! HELP YOUR PARTNER  {secs}s`
	end
	return "Task", `PUT MATCHING DICE ON THE DRUMS {lit}/{#play.Wants}  {secs}s`
end

function TASKS.Laws(play: any, secs: number): (string, string)
	local law = Rules.Laws[play.Law]
	local count = if (law.Need or 1) > 1 then ` {play.Have}/{law.Need}` else ""
	local verdict = if play.Reading and play.Verdict
		then (if play.Verdict == "Kept" then "WELL DONE!  " else "GUILTY!  ")
		else ""
	return if law.Ban then "Ban" else "Task",
		`{verdict}LAW {play.N}/{play.Of}: {law.Name}{count}  {if play.Reading and law.Ban
			then "GET READY"
			else secs .. "s"}`
end

function TASKS.Circuit(_play: any, secs: number): (string, string)
	return "Task", `CHAIN YOUR DICE FROM ROD TO ROD  {secs}s`
end

-- How many of `list` have `field` set.
local function counted(list: { any }, field: string): string
	local n = 0
	for _, row in list do
		n += if row[field] then 1 else 0
	end
	return `{n}/{#list}`
end

local WAIT = "DONE! HELP YOUR PARTNER  "

function TASKS.Auras(play: any, secs: number): (string, string)
	local n = counted(play.Lights, "Out")
	return "Task", if n == `{#play.Lights}/{#play.Lights}` then `{WAIT}{secs}s` else `MERGE THE LIT DICE {n}  {secs}s`
end

function TASKS.Scales(play: any, secs: number): (string, string)
	if math.min(play.Have[1], play.Have[2]) >= play.Need then
		return "Task", `{WAIT}{secs}s`
	end
	return "Task", `GET {play.Need} PIPS ON BOTH SIDES: {play.Have[1]} | {play.Have[2]}  {secs}s`
end

function TASKS.Charge(play: any, secs: number): (string, string)
	if play.Have >= play.Need then
		return "Task", `{WAIT}{secs}s`
	end
	return "Task", `STOP HIM! {play.Have}/{play.Need} PIPS IN THE COLUMN  {secs}s`
end

function TASKS.Flood(play: any, secs: number): (string, string)
	return "Task", `HOLD THE LAMPS WITH {play.Need}+ PIPS {counted(play.Lamps, "Lit")}  {secs}s`
end

function TASKS.Twins(play: any, secs: number): (string, string)
	local n = counted(play.Twins, "Lit")
	return "Task",
		if n == `{#play.Twins}/{#play.Twins}`
			then `{WAIT}{secs}s`
			else `SAME PIPS UNDER LINKED STARS{if play.Low then ` ({play.Low}+)` else ""} {n}  {secs}s`
end

function TASKS.Herd(play: any, secs: number, hop: number): (string, string)
	local n = counted(play.Herd, "Lit")
	return "Task",
		if n == `{#play.Herd}/{#play.Herd}` then `{WAIT}{secs}s` else `CLEAR THE CELL IT JUMPS TO! {hop}s   CAUGHT {n}`
end

function TASKS.Gates(play: any, secs: number): (string, string)
	local before = if play.Reading and play.Verdict
		then (if play.Verdict == "Kept" then "SHE KEEPS IT!  " else "SHUT!  ")
		else ""
	return "Task",
		if play.Paid
			then `{WAIT}{secs}s`
			else `{before}GATE {play.N}/{play.Of}: BRING A DIE WITH {play.Need}+ PIPS  {secs}s`
end

function HudLogic.fight(fight: any, now: number, mult: number): { Clock: string, Kind: string?, Text: string? }
	local function left(at: number): number
		return HudLogic.secondsLeft(at, now, mult)
	end
	local secs = left(fight.EndsAt)
	local clock = if (fight.Count or 1) > 1 and secs > 60
		then `BOSS {fight.Index}/{fight.Count}`
		else string.format("%d:%02d", secs // 60, secs % 60)
	local clash, travel = fight.Clash, fight.Travel
	if travel and travel.RideUntil then
		return {
			Clock = clock,
			Kind = "Open",
			Text = `NEXT STOP: {RaidStops.List[travel.RideTo].Name}  {left(travel.RideUntil)}s`,
		}
	elseif fight.NextAt then
		return { Clock = clock, Kind = "Open", Text = `NEXT BOSS IN {left(fight.NextAt)}s` }
	elseif fight.Left == 0 then -- the last one is falling
		return { Clock = clock, Kind = "Open", Text = "BOSS DEFEATED!" }
	elseif clash then
		local who = if clash.Need > 3 then "MERGE TOGETHER" else "MERGE"
		return {
			Clock = clock,
			Kind = "Clash",
			Text = `DOMAIN CLASH! {who} {clash.Have}/{clash.Need}  {left(clash.At)}s`,
		}
	elseif fight.Play then
		local kind, words =
			TASKS[fight.Play.Kind](fight.Play, left(fight.Play.At), left(fight.Play.Hop or fight.Play.At))
		return { Clock = clock, Kind = kind, Text = words }
	elseif fight.OpenUntil and fight.OpenUntil > now then
		return { Clock = clock, Kind = "Open", Text = `STUNNED! x{fight.OpenMul} DAMAGE  {left(fight.OpenUntil)}s` }
	elseif fight.Near and fight.Near > 0.6 then
		return { Clock = clock, Kind = "Dodge", Text = "THE BOSS IS AT YOUR BASE!" }
	elseif travel and travel.Next then
		return { Clock = clock, Kind = "Dodge", Text = `THE BOSS CHANGES ROADS!  {left(travel.Next.At)}s` }
	elseif travel and (travel.Leak or travel.Plug) then
		return {
			Clock = clock,
			Kind = "Dodge",
			Text = if travel.Plug
				then "THE PALE STAR SHINES! MERGES BAIL NOTHING"
				else "THE GATE LETS THE WATER IN! KEEP MERGING",
		}
	elseif fight.Cuts then
		return { Clock = clock, Kind = "Dodge", Text = "MOVE YOUR DICE OUT OF THE RED!" }
	elseif travel and (travel.Water or 0) > 0.55 then
		return { Clock = clock, Kind = "Dodge", Text = "THE WATER IS RISING! MERGE!" }
	elseif travel and travel.N == 1 then -- the one new rule of this raid, while its first stop lasts
		return {
			Clock = clock,
			Kind = "Task",
			Text = if travel.Kind == "Wagon"
				then "ONLY DICE ON GOLD REACH THE BOSS. MOVE OR TURN!"
				else "EVERY MERGE BAILS WATER OUT",
		}
	end
	return if TapConfig.On
		then { Clock = clock, Kind = "Tap", Text = "TAP THE BOSS! FILL THE YELLOW BAR" }
		else { Clock = clock }
end

-- The HUD draws the MP crystal beside both numbers.
function HudLogic.mpText(mp: number?): string
	return NumberFormat.Commas(whole(mp))
end

-- "idle" when MP covers SummonCost, else "insufficient" (also when SummonCost is unknown).
function HudLogic.summonState(summonCost: number?, mp: number?): string
	if type(summonCost) ~= "number" or summonCost ~= summonCost or (mp or 0) < summonCost or mp ~= mp then
		return "insufficient"
	end
	return "idle"
end

function HudLogic.summonCostText(summonCost: number?): string
	return NumberFormat.Commas(whole(summonCost))
end

-- Which parts show per snapshot phase (mirrors the old Hud.render): everything is Playing-only; the hint also
-- needs wave <= 2, the slot row needs at least one Tiers row.
function HudLogic.visibility(phase: string?, wave: number?, tierRows: number?)
	local playing = phase == "Playing"
	return {
		Bar = playing,
		Summon = playing,
		Slots = playing and whole(tierRows) > 0,
		Hint = playing and whole(wave) <= 2,
	}
end

-- Tap-to-cast button of one deck slot (a State snapshot Moves row, Moveset.View) at sim time `now`. Display hints only: the server
-- decides every Cast. States: "none" (no button: the die has no tap move, or no copy at the tap pip yet), "cooling" (ring
-- fills as the cooldown runs out, Left = its seconds), "charging" (meter below Need: ring = Charge / Need), "ready" (glow, tappable). Fill is 0..1.
function HudLogic.castInfo(row: any, now: number?): { State: string, Fill: number, CanTap: boolean, Left: number? }
	if type(row) ~= "table" or row.Tap ~= true or (tonumber(row.Pip) or 0) < (tonumber(row.TapPip) or 7) then
		return { State = "none", Fill = 0, CanTap = false }
	end
	local t = if type(now) == "number" and now == now then now else 0
	local left = math.max(0, (tonumber(row.ReadyAt) or 0) - t)
	if left > 0 then
		local total = math.max(tonumber(row.CdTotal) or 1, 0.001)
		return { State = "cooling", Fill = math.clamp(1 - left / total, 0, 1), CanTap = false, Left = left }
	end
	local need = tonumber(row.Need)
	if need and need > 0 and (tonumber(row.Charge) or 0) < need then
		return { State = "charging", Fill = math.clamp((tonumber(row.Charge) or 0) / need, 0, 1), CanTap = false }
	end
	return { State = "ready", Fill = 1, CanTap = true }
end

-- Pip tier dots of one deck slot (a Moves row): which of the Pip 3+ / 5+ / 7 rows are on for the highest copy, and whether the die is
-- evolved. Icons only, no text: { On = {bool, bool, bool}, Evo = 0..2 }.
function HudLogic.tierDots(row: any): { On: { boolean }, Evo: number }
	local pip = if type(row) == "table" then tonumber(row.Pip) or 0 else 0
	local evo = if type(row) == "table" then math.clamp(math.floor(tonumber(row.Evo) or 0), 0, 2) else 0
	return { On = { pip >= 3, pip >= 5, pip >= 7 }, Evo = evo }
end

-- Bottom group (die tiles left, Summon right) box in design px: desktop keeps the mockup's centred 1152 box 28 px up; phones stretch it
-- over the full screen width (screenX / s design px, 12 px margins, groupK = the group's own UIScale) and drop it to 12 px, so the tiles sit
-- in the left corner and Summon in the right one and the board's middle stays clear. Returns width (unscaled by groupK), x offset, bottom gap.
function HudLogic.bottomBox(
	screenX: number,
	s: number,
	phone: boolean,
	groupK: number,
	baseW: number
): (number, number, number)
	if not phone then
		return baseW, 12, 28
	end
	return math.max(baseW, (screenX / s - 24) / groupK), 0, 12
end

-- What the SKIP WAVE? card says, or nil = no card: the server does not allow it now (`send` = snapshot.Send), or the player has answered
-- during this wave. Co-op: a wave goes once both said yes, so the first one waits and the other sees 1/2.
function HudLogic.sendAsk(send: any, wave: number?, answered: number?): string?
	if send == nil or (answered ~= nil and answered == wave and not send.Mine) then
		return nil
	end
	return if send.Mine then "WAITING 1/2" elseif send.Votes > 0 then "SKIP? 1/2" else "SKIP WAVE?"
end

-- The bottom group's parts in design px, and the scale the group has inside the HUD.
HudLogic.SLOT = table.freeze({ W = 128 * 158 / 140, H = 140, Gap = 18 }) -- die tile art (128x140) scaled uniformly
HudLogic.SUMMON = table.freeze({ W = 347, H = 136 })
HudLogic.GROUP_K = 0.8 -- bar, slots and summon sit 10-20% over the lobby equivalents (hotbar slot 104x106 -> 115x126); owner: unify with the lobby
HudLogic.DESIGN = Vector2.new(1672, 941)
HudLogic.PHONE_FLOOR = 0.5 -- same floor as the lobby HUD
HudLogic.PHONE_COLS = 2 -- phones stack the tiles in the corner: in one row they ran under the board and kept it small

function HudLogic.isPhone(screenY: number): boolean
	return screenY < 500 -- UiKit.PHONE_H
end

-- The HUD's uniform scale on a w x h px screen, before the player's own UI Scale setting.
function HudLogic.scale(w: number, h: number): number
	local s = math.min(w / HudLogic.DESIGN.X, h / HudLogic.DESIGN.Y)
	return if HudLogic.isPhone(h) then math.max(s, HudLogic.PHONE_FLOOR) else s
end

-- Size (design px) of the die tiles laid out in `cols` columns.
function HudLogic.slotsSize(cols: number): (number, number)
	local S, rows = HudLogic.SLOT, math.ceil(5 / cols)
	return cols * S.W + (cols - 1) * S.Gap, rows * S.H + (rows - 1) * S.Gap
end

-- What the match HUD covers, in screen px (CameraFit keeps the board out of it): everything over Top (RaidTop in a raid, whose boss
-- plate and call-out ribbon hang lower) and under Bottom, and Corners.
function HudLogic.blocks(w: number, h: number, left: number, right: number)
	local s = HudLogic.scale(w - left - right, h)
	local top, raidTop, k = 200 * s, 212 * s, s * HudLogic.GROUP_K
	if not HudLogic.isPhone(h) then
		return { Top = top, RaidTop = raidTop, Bottom = h - 28 * s - (HudLogic.SLOT.H + 24) * k, Corners = {} }
	end
	local tilesW, tilesH = HudLogic.slotsSize(HudLogic.PHONE_COLS)
	return {
		Top = top,
		RaidTop = raidTop,
		Bottom = h - 6,
		Corners = {
			{ X0 = -math.huge, X1 = left + 18 * s + tilesW * k, Y0 = h - 18 * s - tilesH * k },
			{
				X0 = w - right - 18 * s - HudLogic.SUMMON.W * k,
				X1 = math.huge,
				Y0 = h - 18 * s - HudLogic.SUMMON.H * k,
			},
		},
	}
end

-- The stage's third star during a run: { Text, Lit = theirs so far, Lost = out of reach this run }, or nil. Hidden once it is won, in a player's first stage (they should summon and merge
-- freely) and for a deck rule that is met (nothing can change it).
function HudLogic.starGoal(snap: any): any?
	local g = snap.StarGoal
	if type(g) ~= "table" or snap.Phase ~= "Playing" or next(snap.StagesCleared or {}) == nil then
		return nil
	end
	local mask = (snap.StageStars or {})[`W{snap.World}S{snap.Stage}`]
	if (type(mask) == "number" and bit32.btest(mask, 4)) or (g.Kind == "Rarity" and g.Ok) then
		return nil
	end
	return {
		Lit = g.Ok,
		Lost = not g.Ok and g.Kind ~= "Pips",
		Text = if g.Kind == "Summons" or g.Kind == "Merges"
			then `{g.Kind} {g.Have}/{g.N}`
			elseif g.Kind == "Pips" then `Best die {math.min(g.Have, g.N)}/{g.N} pips`
			elseif g.Kind == "Taps" then `Boss hits {g.Have}`
			else `No die above {g.N}`,
	}
end

return HudLogic
