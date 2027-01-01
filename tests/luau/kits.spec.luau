-- Every die's kit (Shared/Movesets/<Rarity>): the slots are complete, the lines are short and true, every move fires, and merging pays.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Formulas = require(Server.Rules.Formulas)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Movesets = require(Shared.Movesets)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local PipTiers = require(Shared.PipTiers)

local DT, STILL, HUGE = 0.1, 0.001, 1e13
local IDS = {}
for id in Dice.Types do
	table.insert(IDS, id)
end
table.sort(IDS)

local function newState(partner)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck, partner)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	return state
end

local function place(state, cell, typeId, pip, quiet)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = pip
	state.board[cell].cd = if quiet then math.huge else state.lastNow
	return state.board[cell]
end

local function addEnemy(state, kind, hp, dist)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds, each)
	local t = state.lastNow
	for i = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		if each then
			each(i)
		end
		Match.Step(state, t)
	end
end

local function lost(list): number
	local sum = 0
	for _, e in list do
		sum += e.maxHp - e.hp
	end
	return sum
end

-- Merges a quiet pair of `id` at `pip` in front of `n` enemies; returns the state, the enemies and the merge's marker.
local function mergePair(id: string, pip: number, n: number?)
	local state = newState()
	place(state, 1, id, pip, true)
	place(state, 2, id, pip, true)
	place(state, 3, "C01", 1, true)
	local list = {}
	for i = 1, n or 8 do
		table.insert(list, addEnemy(state, "Grunt", HUGE, 60 - 4 * i))
	end
	runFor(state, DT)
	expect(Match.TryMerge(state, 1, 2), id .. " merges")
	local move, rec = Movesets.Dice[id].merge, nil
	for _, r in state.out.F do
		if move.id and r.Mv == id .. "." .. move.id then
			rec = r
		end
	end
	for _, die in state.board do
		if die then
			die.cd = math.huge
		end
	end
	runFor(state, 1) -- burns and ground zones tick
	return state, list, rec
end

test("every entry is sound and has its slots: hit, skill, merge, then ult and evolutions by rarity", function()
	expectEq(table.concat(Moveset.Validate(), "\n"), "")
	for _, id in IDS do
		local def, high = Movesets.Dice[id], PipTiers.EvoRarities[Dice.Types[id].rarity] == true
		expect(def.hit and def.skill and def.merge, id .. " slots")
		expectEq(def.ult ~= nil, high, id .. " ult")
		expectEq(def.evo1 ~= nil, high, id .. " evo 1")
		expectEq(def.evo2 ~= nil, PipTiers.SecondEvo[id] == true, id .. " evo 2")
		expect(def.merge.name and #def.merge.name <= 18, id .. " names its merge")
		expectEq(Dice.Types[id].description, PipAbilities.rows(id)[1].Text, id .. " card text is the HIT line")
	end
end)

local NO_VALUE = { ["M05.merge"] = true } -- "becomes its copy" has no number to show

test("every line is short, filled in, and shows its values (four at most)", function()
	for _, id in IDS do
		for _, row in PipAbilities.rows(id) do
			local where, text = id .. " " .. row.Key .. ": ", row.Text
			expect(#text:split(" ") <= PipText.MaxWords, where .. text)
			expect(#text <= 58, where .. "too wide: " .. text)
			expect(not text:find("[?{}]") or text:find("board?", 1, true) or text:find("row?", 1, true), where .. text)
			expect(text:match("[%.!]$") ~= nil, where .. "ends a sentence: " .. text)
			local n = 0
			for _ in text:gmatch("%d[%d%.]*") do
				n += 1
			end
			expect(n <= 4, where .. "too many numbers: " .. text)
			expect(n > 0 or NO_VALUE[`{id}.{row.Key}`], where .. "shows no value: " .. text)
			local move = Movesets.Dice[id][row.Key]
			if move.effects then
				expect(
					not move.txt:gsub("{.-}", ""):find("%d")
						or move.txt:find("^Holds %d dice")
						or move.txt:find("^Grows every %d+s"),
					where .. "typed number: " .. move.txt
				)
			end
		end
	end
end)

test("what you press is a skill, what works by itself is a passive", function()
	for _, id in IDS do
		for _, row in PipAbilities.rows(id) do
			local move = Movesets.Dice[id][row.Key]
			local kind = if move.on == "Tap" then "skill" elseif row.Key == "merge" then "merge" else "passive"
			expectEq(row.Kind, kind, id .. " " .. row.Key)
			expectEq(row.Cooldown ~= nil, kind == "skill", id .. " " .. row.Key .. " cooldown")
			expect((row.Label == "SKILL" or row.Label == "ULT") == (kind == "skill"), id .. " label " .. row.Label)
		end
	end
end)

test("rich text colours the values and nothing else", function()
	local function plain(text)
		return (text:gsub("<.->", ""))
	end
	expectEq(
		PipText.rich("Every 5th hit: +20% damage, 1.5s stun. Holds 2.", "#0F0"),
		'Every <font color="#0F0">5th</font> hit: <font color="#0F0">+20%</font> damage, <font color="#0F0">1.5s</font> stun. Holds <font color="#0F0">2</font>.'
	)
	for _, id in IDS do
		for _, row in PipAbilities.rows(id) do
			expectEq(plain(PipText.rich(row.Text)), row.Text, id)
		end
	end
end)

test("lines typed by hand (rules of Config/Dice) state the real numbers", function()
	local T, M = Dice.Types, Movesets.Dice
	local BASE = { Common = 150, Rare = 500, Epic = 2800 } -- the plain die of the rarity: "+90% damage" compares with it
	local function pct(x)
		return `{math.floor(x * 100 + 0.5)}%`
	end
	local function says(id, slot, ...)
		local text = PipText.render(M[id][slot].txt, M[id][slot])
		for _, part in { ... } do
			expect(text:find(part, 1, true) ~= nil, `{id} {slot} "{text}" lacks {part}`)
		end
	end
	for id, t in T do
		local text = M[id].hit.txt
		if text:find("faster", 1, true) then
			says(id, "hit", `{pct(t.rate - 1)} faster`)
		end
		if text:find("% slower", 1, true) then
			says(id, "hit", `{pct(1 - t.rate)} slower`)
		end
		if text:find("^[^:]+: %+%d+%% damage, %d+%% slower") then
			says(id, "hit", `+{pct(t.base / BASE[t.rarity] - 1)} damage`)
		end
		if t.slow then
			says(id, "hit", if t.slowChance then pct(t.slowChance) else `{t.slowDuration}s`, `by {pct(t.slow)}`)
		end
		if t.shots then
			says(id, "hit", `{t.shots} `, "enemies")
		end
		if t.cascade then
			says(id, "hit", `{#t.cascade} enemies`, pct(t.cascade[#t.cascade]))
		end
	end
	says("C07", "skill", `{T.C07.chainEvery}th`, `{T.C07.chainCount} more`, pct(T.C07.chainMul))
	says("C14", "hit", pct(T.C14.vsKind.Boss - 1))
	says("C15", "hit", pct(T.C15.wager.min), pct(T.C15.wager.max))
	says("C19", "hit", `{pct(1 - T.C19.base / BASE.Common)} weaker`)
	says("R01", "hit", `+{pct(T.R01.mark.perStack)}`, `{T.R01.mark.maxStacks} times`)
	says("R02", "hit", pct(T.R02.killMp))
	says("R03", "hit", `{T.R03.chainEvery}rd`, `{T.R03.chainCount} more`, pct(T.R03.chainMul))
	says("R05", "skill", `{T.R05.freezeEvery}th`, `{T.R05.freezeFor}s`)
	says("R06", "hit", `{pct(T.R06.poison.dps / T.R06.base)} damage/s`, `{T.R06.poison.maxStacks} times`)
	says("E01", "hit", `minus {T.E01.mirror.under}`)
	says("E04", "hit", `{pct(T.E04.burn.dps / T.E04.base)} damage/s`, `{T.E04.burn.duration}s`)
	says("E04", "skill", `{T.E04.detonate.every}s`)
	says("E07", "skill", `{T.E07.pull.every}s`, `{T.E07.pull.count} enemies`, pct(T.E07.pull.back))
	says("E11", "skill", `{T.E11.pctHit.every}th`, pct(T.E11.pctHit.pct))
	says("L04", "skill", pct(T.L04.rowFill.bonus))
	says("L07", "skill", `{T.L07.rift.every}s`, pct(T.L07.rift.slow), `{T.L07.rift.duration}s`)
	says("L08", "hit", `{M.L08.meters.adapt.max} times`)
	says("M04", "hit", `{T.M04.singularity.damage}x`)
	says("M06", "skill", `{M.M06.sprout[1]}s`)
	says("M06", "evo1", `{M.M06.sprout[2]}s`)
	says("M06", "evo2", `{M.M06.sprout[3]}s`)
	says("M07", "hit", pct(M.M07.extra[1].vs.Boss))
	says("M08", "hit", `{M.M08.meters.spirits.max} times`)
	says("S07", "merge", pct(M.S07.extra[1].dmg))
	says("S07", "evo1", `{M.S07.sews[2]} dice`)
	says("S07", "evo2", `{M.S07.sews[3]} dice`)
end)

test("enough area dice, and merging does something for every die", function()
	local aoe, merges = 0, 0
	for _, id in IDS do
		local def = Movesets.Dice[id]
		aoe += if Movesets.IsAoe(def.hit) or Movesets.IsAoe(def.skill) then 1 else 0 -- before counting merges and ults
		merges += if def.merge.effects
				or def.merge.copyNeighbour
				or Dice.Types[id].joker
				or Dice.Types[id].sews
			then 1
			else 0
	end
	expect(aoe >= 0.2 * #IDS, `{aoe} of {#IDS} dice hit an area by themselves`)
	expectEq(merges, #IDS, "merge abilities")
end)

test("every move of every die fires (evolved, pip 7, with a crowd, a boss and things to kill)", function()
	for _, id in IDS do
		local def, state = Movesets.Dice[id], newState()
		Match.SetEvo(state, 1, { [id] = 2 })
		state.deck = { id, "C01" }
		state.autoUlt = "On"
		place(state, 5, id, 7)
		place(state, 6, "C01", 2, true)
		for i = 1, 5 do
			addEnemy(state, if i == 1 then "Boss" else "Brute", HUGE, 70 - 5 * i)
		end
		runFor(state, 45, function(i)
			if i % 5 == 0 then
				addEnemy(state, "Grunt", 1, 72)
				local weak = addEnemy(state, "Grunt", HUGE, 71)
				weak.hp *= 0.05 -- for an execute
			end
			if i % 50 == 0 then
				state.mp = 1e6
				Match.TrySummon(state)
			end
		end)
		for _, move in def.moves do
			if move.on ~= "Passive" and move.on ~= "Merged" and move.on ~= "Wave" then
				local s = (state.mvStats or {})[id .. "." .. move.id]
				expect(s ~= nil and s.n > 0, id .. "." .. move.id .. " fired")
			end
		end
	end
end)

test("merging a pair fires its merge ability, grows with the pips spent, and never in a Duel", function()
	for _, id in IDS do
		local move = Movesets.Dice[id].merge
		if move.effects then
			local _, low, rec = mergePair(id, 1)
			expect(rec ~= nil, id .. " marker")
			expectEq(rec.Cell, if id == "R15" then 3 else 2, id .. " on the merged cell (R15 swaps places)")
			local grows
			for _, e in move.effects do
				grows = grows or e.perPip == "dmg"
			end
			if grows then
				local _, high = mergePair(id, 4)
				expect(lost(low) > 0, id .. " hurts")
				expect(lost(high) > 3.9 * lost(low), `{id} at pip 4 deals {lost(high) / lost(low)}x of pip 1`)
			end
			local duel = Match.NewDuel(1, Random.new(5), 0, Dice.Deck, Dice.Deck)
			duel.phase = "Playing"
			place(duel, 1, id, 1, true)
			place(duel, 2, id, 1, true)
			expect(Match.TryMerge(duel, 1, 2, 1), id .. " merges in a Duel")
			for _, r in duel.out.F do
				expect(r.Mv ~= id .. "." .. move.id, id .. " merge ability in a Duel")
			end
		end
	end
end)

test("`spread` hits different enemies, plain `count` may hit one twice", function()
	local _, list = mergePair("C08", 1, 6)
	local hurt = 0
	for _, e in list do
		hurt += if e.hp < e.maxHp then 1 else 0
	end
	expectEq(hurt, 4, "the 4 front enemies")
end)

test("Yoo Janhu's bonus MP comes with every wave", function()
	local state = Match.New(1, Random.new(3), 0, Dice.Deck)
	place(state, 1, "R02", 1, true)
	runFor(state, 6)
	expectEq(state.wave, 1)
	expectEq(((state.mvStats or {})["R02.stipend"] or {}).n, 1)
end)

test("a merged die outdamages the two dice it was made of (outside a Duel)", function()
	for pip = 1, 6 do
		local function dps(n)
			return Balance.PipRate[n] * Formulas.PipDamage({}, n)
		end
		expect(dps(pip + 1) >= 2 * dps(pip), `pip {pip} -> {pip + 1}`)
		expectEq(Formulas.PipDamage({ mode = "Duel" }, pip), 1, "Duel")
	end
end)

test("an on-hit execute shows nothing until it fires", function()
	for _, share in { 1, 0.05 } do
		local state = newState()
		place(state, 5, "R01", 1)
		local enemy = addEnemy(state, "Grunt", HUGE, 60)
		enemy.hp *= share
		runFor(state, 3)
		expectEq((state.mvStats or {})["R01.pass"] ~= nil, share < 1, "at " .. share .. " of its health")
	end
end)
