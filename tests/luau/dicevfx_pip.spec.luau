-- Pip-tier growth of the dice effects (docs/DICE_PIP_VISUALS.md): the server stamps the die's pip count (Pp) on shot and move markers, the
-- client maps it to ctx.tier and W1PipTier scales the beat. Not covered (needs Studio): how a tier looks.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Server = game:GetService("ServerScriptService").Server
local Logic = require(Effects.Dice.DiceVfxLogic)
local PipTier = require(Effects.Dice.W1PipTier)
local DiceMovePlayer = require(Effects.Dice.DiceMovePlayer)
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)

test("tierOf maps pips to 1-2 / 3-4 / 5-6 / 7 and refuses junk", function()
	local want = { 1, 1, 2, 2, 3, 3, 4 }
	for pip, tier in want do
		expectEq(PipTier.tierOf(pip), tier, "pip " .. pip)
	end
	expectEq(PipTier.tierOf(0), 1, "clamped low")
	expectEq(PipTier.tierOf(99), 4, "clamped high")
	expectEq(PipTier.tierOf(5.9), 3, "floored")
	for _, junk in { "7", true, {}, 0 / 0, math.huge } do
		expectEq(PipTier.tierOf(junk), nil, "junk " .. tostring(junk))
	end
	expectEq(PipTier.tierOf(nil), nil, "nil")
	expectEq(PipTier.pips(nil), nil)
end)

test("every die: each tier is bigger than the last, valid, and leaves the authored beat alone", function()
	for class, count in { C = 20, R = 16, E = 12, L = 8, M = 6, S = 4 } do
		for n = 1, count do
			local id = ("%s%02d"):format(class, n)
			local profile = require(Effects.Dice.Profiles[id])
			for tier = 1, 4 do
				local grown = table.clone(profile)
				grown.beats = table.clone(profile.beats)
				grown.beats.ability = {}
				for i, beat in profile.beats.ability do
					local before = PipTier.score(beat)
					local out = PipTier.apply(id, beat, tier)
					grown.beats.ability[i] = out
					expectEq(PipTier.score(beat), before, id .. " authored beat changed")
					expectEq(#out.layers, #beat.layers, id .. "." .. beat.name .. " layer count")
					if tier > 1 then
						expect(
							PipTier.score(out) > PipTier.score(PipTier.apply(id, beat, tier - 1)),
							id .. "." .. beat.name .. " tier " .. tier
						)
					end
				end
				expectEq(Logic.validate(id, grown), nil, id .. " tier " .. tier)
			end
		end
	end
end)

test("apply: out-of-range tiers return the beat untouched, results are cached", function()
	local beat = require(Effects.Dice.Profiles.C01).beats.fire
	for _, tier in { 0, 5, 2.5 } do
		expect(PipTier.apply("C01", beat, tier) == beat)
	end
	expect(PipTier.apply("C01", beat, 3) == PipTier.apply("C01", beat, 3), "cached")
end)

-- DiceMovePlayer passes pips / tier into every play (marker Pp) -------------------------------------------------------------------------

test("DiceMovePlayer: ctx carries the marker's pips and tier; no Pp means no tier", function()
	DiceMovePlayer.clear()
	local seen = {}
	local env = {
		clock = function()
			return os.clock()
		end,
		key = function(side, cell)
			return side .. ":" .. cell
		end,
		size = function()
			return 4
		end,
		dieCf = function()
			return {}
		end,
		later = function(_, fn)
			fn()
		end,
		holdAttach = function() end,
		setStatus = function() end,
		world = {},
		play = function(_, _, ctx)
			table.insert(seen, ctx)
		end,
	}
	expect(
		DiceMovePlayer.run(
			env,
			{ Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.splash", Pp = 5, Ids = {} },
			"C01",
			"splash"
		)
	)
	expectEq(seen[1].pips, 5)
	expectEq(seen[1].tier, 3)
	DiceMovePlayer.clear()
	seen = {}
	expect(
		DiceMovePlayer.run(env, { Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.splash", Ids = {} }, "C01", "splash")
	)
	expectEq(seen[1].tier, nil, "no Pp: authored beat")
	DiceMovePlayer.clear()
	seen = {}
	DiceMovePlayer.run(
		env,
		{ Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.splash", Pp = "evil", Ids = {} },
		"C01",
		"splash"
	)
	expectEq(seen[1].tier, nil, "junk Pp is dropped")
end)

-- Server: the marker carries Pp, and presentation never changes the simulation -----------------------------------------------------------

local DT = 0.1
local function scenario(pip)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Match.Seat(state, 1).autoUlt = "Off"
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, 5, "C16", seat.nextDieId)
	seat.nextDieId += 1
	seat.board[5].pip = pip
	seat.board[5].cd = 0
	local enemies = {}
	for i = 1, 3 do
		local e = {
			id = state.nextEnemyId,
			kind = "Grunt",
			hp = 1e12,
			maxHp = 1e12,
			speed = 0.001,
			spawnAt = state.lastNow - 90000 + i * 10000,
			dist = 90 - i * 10,
			seat = 1,
		}
		state.nextEnemyId += 1
		table.insert(state.enemies, e)
		table.insert(enemies, e)
	end
	local t = state.lastNow
	for _ = 1, 80 do
		t += DT
		Match.Step(state, t)
	end
	return state, enemies
end

test("server: shot and move markers carry the die's pip count (Pp)", function()
	for _, pip in { 3, 5, 7 } do
		local state = scenario(pip)
		local shots, moves = 0, 0
		for _, rec in state.out.F do
			if rec.Type == "C16" then
				expectEq(rec.Pp, pip, "Pp on " .. tostring(rec.Mv or "shot"))
				if rec.Mv then
					moves += 1
				elseif rec.Distance then
					shots += 1
				end
			end
		end
		expect(shots > 0, "pip " .. pip .. ": the die shot")
		expect(moves > 0, "pip " .. pip .. ": a move fired")
	end
end)

test("server: the marker field is presentation only (two identical runs agree, hp included)", function()
	local a, ea = scenario(5)
	local b, eb = scenario(5)
	expectEq(#a.out.F, #b.out.F)
	for i = 1, #ea do
		expectEq(ea[i].hp, eb[i].hp, "enemy " .. i)
	end
end)
