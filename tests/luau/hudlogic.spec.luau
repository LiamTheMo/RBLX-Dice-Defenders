-- Match HUD logic: hearts, text, slot / summon states, visibility.

local HudLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.HudLogic)

local function hearts(lives, max)
	local f, e = HudLogic.hearts(lives, max)
	return f .. "/" .. e
end

test("hearts: full and empty from Lives and MaxLives", function()
	expectEq(hearts(3, 3), "3/0", "full")
	expectEq(hearts(2, 3), "2/1", "two")
	expectEq(hearts(1, 3), "1/2", "one")
	expectEq(hearts(0, 3), "0/3", "zero lives")
	expectEq(hearts(4, 5), "4/1", "other max")
	expectEq(hearts(1, 1), "1/0", "max one")
end)

test("hearts: clamp, nil, negative, NaN, above max", function()
	expectEq(hearts(5, 3), "5/0", "lives above max never lose a heart")
	expectEq(hearts(-2, 3), "0/3", "negative")
	expectEq(hearts(0 / 0, 3), "0/3", "NaN lives")
	expectEq(hearts(nil, 3), "0/3", "nil lives")
	expectEq(hearts(2, nil), "2/0", "nil max falls back to Lives")
	expectEq(hearts(nil, nil), "0/0", "both nil")
	expectEq(hearts(2, 0 / 0), "2/0", "NaN max")
	expectEq(hearts(2.7, 3), "2/1", "fractional floors")
	expectEq(hearts(1e300, 1e300), "10/0", "huge capped at MAX_HEARTS")
	expectEq(hearts(math.huge, 3), "10/0", "infinite lives")
end)

test("text: wave, MP with thousands separators", function()
	expectEq(HudLogic.waveText(7), "WAVE 7", "wave")
	expectEq(HudLogic.waveText(nil), "WAVE 0", "nil wave")
	expectEq(HudLogic.waveText(7, 30), "WAVE 7/30", "stage wave")
	expectEq(HudLogic.mpText(12480), "12,480", "separator")
	expectEq(HudLogic.mpText(999), "999", "no separator")
	expectEq(HudLogic.mpText(1000), "1,000", "exact thousand")
	expectEq(HudLogic.mpText(1234567), "1,234,567", "millions")
	expectEq(HudLogic.mpText(nil), "0", "nil")
	expectEq(HudLogic.mpText(-5), "0", "negative")
	expectEq(HudLogic.mpText(0 / 0), "0", "NaN")
	expectEq(HudLogic.mpText(1e300), "999,999,999", "huge MP capped")
	expectEq(HudLogic.mpText(math.huge), "999,999,999", "infinite MP capped")
	expectEq(HudLogic.levelText, nil, "no in-match level text (MP upgrade removed)")
	expectEq(HudLogic.slotInfo, nil, "no upgrade slot info")
end)

test("summon: state and strings", function()
	expectEq(HudLogic.summonState(40, 40), "idle", "exact")
	expectEq(HudLogic.summonState(40, 39), "insufficient", "short")
	expectEq(HudLogic.summonState(nil, 100), "insufficient", "nil cost")
	expectEq(HudLogic.summonState(40, nil), "insufficient", "nil MP")
	expectEq(HudLogic.summonState(40, 0 / 0), "insufficient", "NaN MP")
	expectEq(HudLogic.summonState(40, math.huge), "idle", "infinite MP")
	expectEq(HudLogic.SUMMON_TEXT, "SUMMON", "label")
	expectEq(HudLogic.summonCostText(40), "40", "cost")
	expectEq(HudLogic.summonCostText(nil), "0", "nil cost text")
end)

test("visibility: Playing only; hint by wave; slots need rows", function()
	local v = HudLogic.visibility("Playing", 1, 5)
	expectEq(v.Bar and v.Summon and v.Slots and v.Hint, true, "playing wave 1")
	expectEq(HudLogic.visibility("Playing", 3, 5).Hint, false, "hint gone after wave 2")
	expectEq(HudLogic.visibility("Playing", 2, 0).Slots, false, "no rows")
	expectEq(HudLogic.visibility("Playing", 2, nil).Slots, false, "nil rows")
	for _, phase in { "Lobby", "Ended", "Loading", "Failed", "NotOwner" } do
		local o = HudLogic.visibility(phase, 1, 5)
		expectEq(o.Bar or o.Summon or o.Slots or o.Hint, false, phase)
	end
	expectEq(HudLogic.visibility(nil, nil, nil).Bar, false, "nil phase")
end)

test("bottomBox: desktop keeps the mockup box, phones spread tiles and Summon to the corners", function()
	local w, x, g = HudLogic.bottomBox(1672, 0.8, false, 0.8, 1152)
	expect(w == 1152 and x == 12 and g == 28, "desktop box unchanged")
	for _, size in { { 844, 390 }, { 667, 375 } } do
		local s = 0.5 -- PHONE_FLOOR
		local pw, px, pg = HudLogic.bottomBox(size[1], s, true, 0.8, 1152)
		expect(pw >= 1152 and px == 0 and pg < 28, "phone box " .. size[1])
		expect(math.abs(pw * 0.8 * s - (size[1] - 24 * s)) < 1 or pw == 1152, "spans the screen minus 12 px margins")
		expect(pw * 0.8 <= size[1] / s, "never wider than the screen")
		expect(pw >= 5 * 144.5 + 72 + 347, "tiles and Summon never overlap")
	end
end)

test("castInfo: none, cooling, charging, ready; Fill follows the ring", function()
	local function info(row, now)
		return HudLogic.castInfo(row, now)
	end
	expectEq(info(nil, 0).State, "none", "no row")
	expectEq(info({ Tap = false, Pip = 7 }, 0).State, "none", "a die without a tap move")
	local base = { Tap = true, TapPip = 7, Pip = 5, ReadyAt = 0, CdTotal = 10, Charge = 0, Need = 5 }
	expectEq(info(base, 0).State, "none", "below the tap pip: no button")
	expect(not info(base, 0).CanTap, "nor tappable")
	base.Pip = 7
	expectEq(info(base, 0).State, "charging", "meter below Need")
	expectEq(info(base, 0).Fill, 0, "empty ring")
	base.Charge = 2.5
	expectEq(info(base, 0).Fill, 0.5, "half charged")
	base.Charge = 5
	local ready = info(base, 0)
	expect(ready.State == "ready" and ready.CanTap and ready.Fill == 1, "ready")
	base.ReadyAt = 20
	local cooling = info(base, 15)
	expect(cooling.State == "cooling" and not cooling.CanTap and cooling.Fill == 0.5, "cooling is half done")
	expectEq(cooling.Left, 5, "seconds left")
	expectEq(info(base, 20).State, "ready", "the cooldown ends exactly at ReadyAt")
	expectEq(info(base, 25).State, "ready", "past ReadyAt")
	local noMeter = { Tap = true, TapPip = 7, Pip = 7, ReadyAt = 0, CdTotal = 45 }
	expectEq(info(noMeter, 0).State, "ready", "a tap move with no meter is ready off cooldown")
	expectEq(info({ Tap = true, Pip = "x", ReadyAt = 0 / 0, CdTotal = -5 }, 0 / 0).State, "none", "junk never throws")
	local junk = info({ Tap = true, Pip = 7, ReadyAt = 1e9, CdTotal = 0 }, 0)
	expect(junk.Fill >= 0 and junk.Fill <= 1, "the ring stays in range")
end)

test("tierDots: Pip 3+ / 5+ / 7 rows lit by the highest copy, evolution stage clamped", function()
	local function on(pip)
		local d = HudLogic.tierDots({ Pip = pip })
		return (if d.On[1] then "1" else "0") .. (if d.On[2] then "1" else "0") .. (if d.On[3] then "1" else "0")
	end
	expectEq(
		on(0) .. on(2) .. on(3) .. on(4) .. on(5) .. on(6) .. on(7),
		"000" .. "000" .. "100" .. "100" .. "110" .. "110" .. "111",
		"rows"
	)
	expectEq(HudLogic.tierDots({ Pip = 7, Evo = 2 }).Evo, 2, "evo 2")
	expectEq(HudLogic.tierDots({ Pip = 7, Evo = 9 }).Evo, 2, "clamped")
	expectEq(HudLogic.tierDots(nil).Evo, 0, "nil row")
end)

test("fight: the raid's clock and the one thing to do now", function()
	local f: any = { EndsAt = 500, OpenMul = 3 }
	expectEq(HudLogic.fight(f, 38, 1).Clock, "7:42", "clock")
	expectEq(HudLogic.fight(f, 38, 1).Kind, "Tap", "nothing else to do")
	f.Cuts = { { Id = 1, Cells = { 1 }, At = 40 } }
	expectEq(HudLogic.fight(f, 38, 1).Kind, "Dodge")
	f.OpenUntil = 41
	expectEq(HudLogic.fight(f, 38, 1).Text, "STUNNED! x3 DAMAGE  3s")
	expectEq(HudLogic.fight(f, 42, 1).Kind, "Dodge", "the opening is over")
	f.Left = 0
	expectEq(HudLogic.fight(f, 42, 1).Text, "BOSS DEFEATED!", "nothing to do while the last one falls")
	f.Left = nil
	f.Clash = { At = 50, Have = 2, Need = 6 }
	expectEq(HudLogic.fight(f, 40, 1).Text, "DOMAIN CLASH! MERGE TOGETHER 2/6  10s")
	expectEq(HudLogic.fight(f, 600, 1).Clock, "0:00", "never below zero")
	f = { EndsAt = 500, Index = 2, Count = 3, NextAt = 44 }
	expectEq(HudLogic.fight(f, 38, 2).Clock, "BOSS 2/3", "a raid with several bosses counts them")
	expectEq(HudLogic.fight(f, 38, 2).Text, "NEXT BOSS IN 3s")
	expectEq(HudLogic.fight(f, 440, 1).Clock, "1:00", "the last minute shows the clock")
end)

test("fight: a travelling raid says where it goes and what is new", function()
	local fight = { EndsAt = 100, Travel = { Kind = "Wagon", Stop = "Forest", N = 1 } }
	local function said(change): string
		for key, value in change or {} do
			fight.Travel[key] = value
		end
		return HudLogic.fight(fight, 0, 1).Text :: string
	end
	expect(string.find(said(), "GOLD", 1, true), "the rule of the first stop")
	expect(string.find(said({ Next = { At = 2 } }), "CHANGES ROADS!  2s", 1, true), "a hop")
	expect(string.find(said({ RideUntil = 5, RideTo = "Market" }), "THE RIVER MARKET  5s", 1, true), "a ride")
	fight.Travel = { Kind = "Barge", Stop = "Canal", N = 2, Water = 0.7 }
	expect(string.find(said(), "MERGE", 1, true), "water")
	fight.Cuts = {}
	expect(string.find(said({ Leak = true }), "GATE", 1, true), "his gate")
	expect(string.find(said({ Plug = true }), "BREAK THE PALE STAR", 1, true), "her star")
end)

test("the stage's third star is followed during a run", function()
	local snap: any = { Phase = "Playing", World = 1, Stage = 2, StagesCleared = {}, StageStars = {} }
	snap.StarGoal = { Kind = "Merges", Have = 4, N = 10, Ok = true }
	expectEq(HudLogic.starGoal(snap), nil, "a player's first stage: merge freely")
	snap.StagesCleared.W1S1 = true
	local g = HudLogic.starGoal(snap)
	expect(g.Text == "Merges 4/10" and g.Lit and not g.Lost, "still theirs")
	snap.StarGoal = { Kind = "Merges", Have = 11, N = 10, Ok = false }
	expect(HudLogic.starGoal(snap).Lost, "one too many")
	snap.StarGoal = { Kind = "Pips", Have = 3, N = 5, Ok = false }
	g = HudLogic.starGoal(snap)
	expect(g.Text == "Best die 3/5 pips" and not g.Lit and not g.Lost, "not yet")
	snap.StarGoal = { Kind = "Rarity", Have = 0, N = "Rare", Ok = true }
	expectEq(HudLogic.starGoal(snap), nil, "a deck rule that is met")
	snap.StarGoal.Ok = false
	expect(HudLogic.starGoal(snap).Lost, "a deck rule that is not")
	snap.StageStars.W1S2 = 5
	expectEq(HudLogic.starGoal(snap), nil, "already won")
end)

test("SKIP WAVE? asks once per wave", function()
	local send = { Mp = 20, Mine = false, Votes = 0 }
	expectEq(HudLogic.sendAsk(nil, 3, nil), nil, "not allowed now")
	expectEq(HudLogic.sendAsk(send, 3, nil), "SKIP WAVE?", "a new wave asks")
	expectEq(HudLogic.sendAsk(send, 3, 3), nil, "answered")
	expectEq(HudLogic.sendAsk(send, 4, 3), "SKIP WAVE?", "the next wave asks again")
	send.Votes = 1
	expectEq(HudLogic.sendAsk(send, 4, nil), "SKIP? 1/2", "the teammate said yes")
	send.Mine = true
	expectEq(HudLogic.sendAsk(send, 4, 4), "WAITING 1/2", "mine is in")
end)
