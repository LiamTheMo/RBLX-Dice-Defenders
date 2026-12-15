-- Match HUD pure logic: hearts, text, slot / summon states, visibility. No Roblox APIs (unit-tested headless).
-- Display hints only: the server decides every Summon / PowerUp; affordability here just styles the buttons.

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

local function thousands(n: number): string
	local s = tostring(n)
	while true do
		local out, count = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = out
		if count == 0 then
			return s
		end
	end
end

-- Hearts to draw: full + empty = max (MaxLives, or Lives when the snapshot has none), capped at MAX_HEARTS.
function HudLogic.hearts(lives: number?, maxLives: number?): (number, number)
	local l = whole(lives)
	local m = math.min(HudLogic.MAX_HEARTS, if maxLives == nil then l else math.max(whole(maxLives), l))
	local full = math.min(l, m)
	return full, m - full
end

function HudLogic.waveText(wave: number?, total: number?): string
	return "WAVE " .. whole(wave) .. (if total then "/" .. whole(total) else "")
end

function HudLogic.mpText(mp: number?): string
	return thousands(whole(mp)) .. " MP"
end

-- Gems earned so far this run ("1,240") and the gems the current wave pays when cleared ("+30"); "" when the server sent none.
function HudLogic.gemsText(gems: number?): string
	return if gems then thousands(whole(gems)) else ""
end

function HudLogic.waveGemsText(gems: number?): string
	return if gems and gems > 0 then thousands(whole(gems)) else ""
end

function HudLogic.levelText(tier: number?): string
	return "Lv " .. whole(tier)
end

function HudLogic.costText(cost: number?): string
	return if cost == nil then "MAX" else thousands(whole(cost)) .. " MP"
end

-- "maxed" (Cost nil), "insufficient" (MP below Cost or MP unknown), else "idle".
function HudLogic.slotState(cost: number?, mp: number?): string
	if cost == nil then
		return "maxed"
	end
	if type(cost) ~= "number" or cost ~= cost or (mp or 0) < cost or mp ~= mp then
		return "insufficient"
	end
	return "idle"
end

-- Convenience over a snapshot Tiers row.
function HudLogic.slotInfo(row, mp: number?)
	return {
		State = HudLogic.slotState(row.Cost, mp),
		LevelText = HudLogic.levelText(row.Tier),
		CostText = HudLogic.costText(row.Cost),
	}
end

-- "idle" when MP covers SummonCost, else "insufficient" (also when SummonCost is unknown).
function HudLogic.summonState(summonCost: number?, mp: number?): string
	if type(summonCost) ~= "number" or summonCost ~= summonCost or (mp or 0) < summonCost or mp ~= mp then
		return "insufficient"
	end
	return "idle"
end

function HudLogic.summonCostText(summonCost: number?): string
	return thousands(whole(summonCost)) .. " MP"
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
-- decides every Cast. States: "none" (the die has no tap move: no button), "locked" (no copy at the tap pip yet), "cooling" (ring
-- fills as the cooldown runs out), "charging" (meter below Need: ring = Charge / Need), "ready" (glow, tappable). Fill is 0..1.
function HudLogic.castInfo(row: any, now: number?): { State: string, Fill: number, CanTap: boolean }
	if type(row) ~= "table" or row.Tap ~= true then
		return { State = "none", Fill = 0, CanTap = false }
	end
	local t = if type(now) == "number" and now == now then now else 0
	if (tonumber(row.Pip) or 0) < (tonumber(row.TapPip) or 7) then
		return { State = "locked", Fill = 0, CanTap = false }
	end
	local left = math.max(0, (tonumber(row.ReadyAt) or 0) - t)
	if left > 0 then
		local total = math.max(tonumber(row.CdTotal) or 1, 0.001)
		return { State = "cooling", Fill = math.clamp(1 - left / total, 0, 1), CanTap = false }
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

-- Bottom group (upgrade tiles left, Summon right) box in design px: desktop keeps the mockup's centred 1152 box 28 px up; phones stretch it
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

return HudLogic
