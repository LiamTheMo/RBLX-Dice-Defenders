-- @release XL07 XL08 XL09 XL10 XL11 XM02 XS02
-- New Legendary dice (Rules/NewDice/Legendaries): XL07 Sunder, XL08 Overgrowth, XL09 Nexus, XL10 Prism, XL11 Vault; numbers,
-- Brute/Boss rules, caps, the shared timer registry, Eclipse's re-fire lock and the MP dividend / Power Up discount.
-- Server only: no remote or client input is involved.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Economy = require(Server.Rules.Economy)
local Formulas = require(Server.Rules.Formulas)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Enemies = require(Server.Config.Enemies)
local Registry = require(Server.Rules.NewDice).TimerRegistry

local DT = 0.1
local IDS = { "XL07", "XL08", "XL09", "XL10", "XL11" }

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.critChance = 0
	return state
end

local function place(state, cell, typeId)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = 1
	state.board[cell].cd = state.lastNow
	return state.board[cell]
end

local function openWave(state)
	state.wave = 1
	state.waveState = "Active"
	state.queue = { { kind = "Grunt", hp = 20 } }
	state.qi = 1
	state.nextSpawnAt = math.huge
end

local function addEnemy(state, kind, hp, dist)
	local speed = Enemies.Kinds[kind].speed
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow - dist / speed,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function records(state, typeId)
	local list = {}
	for _, rec in state.out.F do
		if rec.Type == typeId then
			table.insert(list, rec)
		end
	end
	return list
end

local function lost(e)
	return e.maxHp - e.hp
end

test("released ids moved from Pending to Types with class rows, bag stats and a Display entry", function()
	for _, id in IDS do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released")
		expectEq(DiceClasses.View(id, 7).base, Dice.Types[id].base, id .. " class 7 is the plain entry")
		expect(#DiceClasses.Stats(id, 10) > 0, id .. " bag stats")
	end
	expect(DiceClasses.View("XL07", 15).pctHit.pct > Dice.Types.XL07.pctHit.pct, "Sunder grows")
	expect(DiceClasses.View("XL11", 15).vault.interest > Dice.Types.XL11.vault.interest, "Vault grows")
	expectEq(DiceClasses.View("XL10", 15).relay.eclipseGap, 10, "the Eclipse gap never shrinks")
end)

test("Sunder: every 5th hit adds 2% of current health (Brute too), counter Sk, chunk capped at 30x the hit", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XL07")
	local e = addEnemy(state, "Brute", 1e7, 40)
	runFor(state, 5.2)
	local recs = records(state, "XL07")
	expect(#recs >= 5, "five attacks")
	for i = 1, 5 do
		expectEq(recs[i].Sk, i, "counter " .. i)
	end
	expectEq(recs[1].Damage, 16000, "plain hit")
	local before = e.maxHp - 4 * 16000
	expectEq(recs[5].Chunk, math.floor(before * 0.02 + 1e-9), "2% of the health before the 5th hit")
	expectEq(recs[5].Damage, 16000 + recs[5].Chunk, "base plus chunk")
	local huge = newState()
	openWave(huge)
	place(huge, 5, "XL07")
	addEnemy(huge, "Grunt", 1e12, 40)
	runFor(huge, 5.2)
	expectEq(records(huge, "XL07")[5].Chunk, 30 * 16000, "late giants lose at most 30x the hit")
end)

test("Sunder: a Boss takes 0.5%, and Reaper's counter is untouched by a Sunder", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XL07")
	local boss = addEnemy(state, "Boss", 1e6, 40)
	runFor(state, 5.2)
	expectEq(records(state, "XL07")[5].Chunk, math.floor((boss.maxHp - 4 * 16000) * 0.005 + 1e-9), "boss chunk")
	local s = newState()
	openWave(s)
	place(s, 5, "E11")
	addEnemy(s, "Grunt", 1e7, 40)
	runFor(s, 4.2)
	expectEq(records(s, "E11")[1].Sk, nil, "no Sunder field on another die")
end)

test("Overgrowth: +2% per cleared wave this match, capped at +200%, Gw on the record", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XL08")
	local e = addEnemy(state, "Brute", 1e9, 40)
	runFor(state, 0.1)
	expectEq(lost(e), 13000, "wave 0: base")
	state.wavesCompleted = 10
	runFor(state, 1.0)
	expectEq(records(state, "XL08")[2].Damage, 15600, "+20% after 10 waves")
	expectEq(records(state, "XL08")[2].Gw, 1.2, "Gw")
	state.wavesCompleted = 400
	runFor(state, 1.0)
	expectEq(records(state, "XL08")[3].Damage, 39000, "capped at x3")
	expectEq(records(state, "XL08")[3].Gw, 3, "Gw at the cap")
end)

local function nexusField()
	local state = newState()
	openWave(state)
	local die = place(state, 5, "XL09")
	local target = addEnemy(state, "Grunt", 1e9, 40)
	local boss = addEnemy(state, "Boss", 1e9, 39.9) -- right behind the target, never linked
	local others = {}
	for i = 1, 6 do
		others[i] = addEnemy(state, "Grunt", 1e9, 40 - 2 * i)
	end
	others[2].kind = "Brute"
	return state, die, target, boss, others
end

test(
	"Nexus: links the target and its 5 nearest non-bosses, shares 15% (Brutes half), no boss, no relay of a relay",
	function()
		local state, die, target, boss, others = nexusField()
		runFor(state, 0.1)
		expectEq(lost(target), 17000, "target full")
		for i = 1, 5 do
			expectEq(lost(others[i]), if i == 2 then 1275 else 2550, "member " .. i)
		end
		expectEq(lost(others[6]), 0, "the 6th other is out of reach of the web")
		expectEq(lost(boss), 0, "a boss is never linked")
		local rec = records(state, "XL09")[1]
		expectEq(#rec.Nx, 6, "web ids")
		expectEq(rec.Nx[1], target.id, "target first")
		expectEq(#rec.Nr, 5, "relayed ids")
		expectEq(#die.web.list, 6, "web held on the die")
		runFor(state, 1.0)
		expectEq(records(state, "XL09")[2].Nx, nil, "an unchanged web is not re-sent")
		expectEq(#records(state, "XL09")[2].Nr, 5, "but it relays every hit")
	end
)

test(
	"Nexus: no web on a Boss or a lone enemy; the web expires 5 s after the last shot; a sold die leaves nothing",
	function()
		local state = newState()
		openWave(state)
		local die = place(state, 5, "XL09")
		local boss = addEnemy(state, "Boss", 1e9, 40)
		local grunt = addEnemy(state, "Grunt", 1e9, 30)
		runFor(state, 0.1)
		expectEq(lost(boss), 17000, "the boss is hit normally")
		expectEq(lost(grunt), 0, "and nothing is relayed")
		expectEq(die.web, nil, "no web")
		local s, d, target, _, others = nexusField()
		runFor(s, 0.1)
		d.web.at = s.lastNow - 0.1 -- expired
		runFor(s, 1.0)
		expect(records(s, "XL09")[2].Nx ~= nil, "an expired web re-forms")
		local hp = others[1].hp
		s.board[5] = false -- sold
		runFor(s, 6)
		expectEq(others[1].hp, hp, "no relay after the die is gone")
		expect(target.web == nil and others[1].web == nil, "no state stranded on enemies")
	end
)

test("Nexus: a dead member is replaced; an enemy belongs to at most 2 webs", function()
	local state, die, _, _, others = nexusField()
	others[1].hp = 10 -- dies from the first relay
	runFor(state, 0.1)
	expect(others[1].hp <= 0, "relay can kill")
	expect(not die.web.set[others[1]], "dead member dropped")
	expectEq(#die.web.list, 6, "topped up from the nearest unlinked enemy")
	local s = newState()
	openWave(s)
	for cell = 5, 7 do
		place(s, cell, "XL09")
	end
	addEnemy(s, "Grunt", 1e9, 40)
	for i = 1, 5 do
		addEnemy(s, "Grunt", 1e9, 40 - 2 * i)
	end
	runFor(s, 0.1)
	expect(s.board[5].web and s.board[6].web, "two webs form")
	expectEq(s.board[7].web, nil, "the third finds no enemy that is in fewer than 2 webs")
end)

local function prismBoard()
	local state = newState()
	openWave(state)
	place(state, 7, "XL10")
	place(state, 8, "E07") -- Gravity: pull every 7 s
	place(state, 6, "XL10") -- a Prism neighbour is never re-fired
	place(state, 2, "XS02") -- Doomsday is never re-fired
	place(state, 12, "E04") -- Emberstorm: detonate every 6 s
	return state
end

test("Prism: every 12 s re-fires adjacent timer dice 0.55 s later, not Prism or Doomsday, with markers", function()
	local state = prismBoard()
	runFor(state, 12.0)
	local pull = state.board[8].nextAt.pull
	expect(pull < 14.2, "Gravity on its own clock before the Prism")
	runFor(state, 1.2)
	expect(state.board[8].nextAt.pull > 19, "Gravity re-fired at ~12.65 and rearmed a full period")
	expect(state.board[12].nextAt.detonate > 18.4, "Emberstorm re-fired too")
	expectEq(state.board[2].nextAt, nil, "Doomsday untouched")
	expectEq(state.board[6].nextAt.relayAt, nil, "a Prism neighbour untouched")
	local marks = {}
	for _, rec in records(state, "XL10") do
		if rec.Cell == 7 then
			table.insert(marks, rec)
		end
	end
	expectEq(marks[1].Id, 0, "markers carry no target")
	expectEq(marks[1].Damage, 0, "and no damage")
	expectNear(marks[1].Pq, 12.1 + 0.55, 0.11, "Pq is the re-fire time")
	local cells = marks[2].Pr.cells
	expect(table.find(cells, 8) and table.find(cells, 12), "re-fired cells")
	expect(not table.find(cells, 6) and not table.find(cells, 2), "excluded cells")
end)

test(
	"Prism re-fire restarts Eclipse's clock; its own 10 s gap refuses the second Prism; unarmed Eclipse refuses",
	function()
		local state = newState()
		openWave(state)
		place(state, 7, "XL10")
		place(state, 11, "XL10")
		local eclipse = place(state, 12, "XM02")
		runFor(state, 13.3)
		local started = {}
		for _, rec in records(state, "XM02") do
			if rec.Ec0 then
				table.insert(started, rec.Ec0)
			end
		end
		expectEq(#started, 1, "exactly one Eclipse cycle began (the second Prism was locked out)")
		expectNear(started[1], 12.7, 0.25, "it began at the Prism re-fire, not at its own 15 s")
		expect(eclipse.eclNext > 27, "and waited a full period again")
		local locked
		for _, rec in records(state, "XL10") do
			if rec.Pr and rec.Pr.lk then
				locked = rec.Pr.lk
			end
		end
		expect(locked ~= nil and locked[1] == 12 and locked[2] > state.lastNow, "the second Prism reports the lock")
		local ab = DiceClasses.View("XM02", 1)
		expect(Registry.eclipse({}, ab, 1) == false, "an Eclipse whose first cycle is not armed is refused")
		expect(Registry.eclipse({ eclNext = 9 }, {}, 1) == false, "a non-Eclipse is refused")
		expect(Registry.doom == nil and Registry.prism == nil, "Prism and Doomsday are never registered")
	end
)

test("Vault: pays 5% of the MP earned per 2 s window (at least 1), none for zero income, never on the bank", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XL11")
	runFor(state, 0.1) -- starts the window
	state.mp = 1_000_000 -- a big bank earns nothing
	local base = state.mp
	runFor(state, 2.1)
	expectEq(state.mp, base, "no income, no payout")
	Economy.TryChange(state, "mp", 100)
	Economy.TryChange(state, "mp", -40) -- spending does not reduce income
	local at = state.mp
	runFor(state, 2.1)
	expectEq(state.mp, at + 5, "5% of 100")
	local marks = records(state, "XL11")
	expectEq(marks[#marks].Va, 5, "Va marker")
	runFor(state, 4.2)
	expectEq(state.mp, at + 5, "the dividend is not income: nothing compounds")
	Economy.TryChange(state, "mp", 3)
	local now = state.mp
	runFor(state, 2.1)
	expectEq(state.mp, now + 1, "rounded up to 1")
	expectEq(Economy.TryChange({ Gold = 0 }, "Gold", 5), true, "other keys still work")
end)

test(
	"Vault: Power Up costs 85/170/340/595 with one or two Vaults, priced at purchase, back to normal when gone",
	function()
		for tier, want in { 85, 170, 340, 595 } do
			expectEq(Formulas.PowerUpCost(tier, 0.15), want, "tier " .. tier)
		end
		expectEq(Formulas.PowerUpCost(5, 0.15), nil, "none at the maximum tier")
		expectEq(Formulas.PowerUpCost(1), 100, "no discount by default")
		local state = newState()
		place(state, 5, "XL11")
		place(state, 6, "XL11")
		expectEq(Match.TiersView(state)[1].Cost, 85, "snapshot shows the discounted price")
		local ok = Match.TryPowerUp(state, "C01")
		expect(ok and state.mp == 15, "charged 85")
		state.board[5], state.board[6] = false, false
		expectEq(Match.TiersView(state)[1].Cost, 200, "full price without a Vault")
		state.mp = 100
		local fail, code = Match.TryPowerUp(state, "C01")
		expect(not fail and code == "NoMP", "re-evaluated at purchase: 100 MP no longer buys tier 3")
	end
)
