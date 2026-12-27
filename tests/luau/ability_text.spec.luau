-- Client AbilityText: the one line that says what a merge, an ultimate or a proc did.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local AbilityText =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.AbilityText)
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Config = require(Server.Config.Dice)
local Movesets = require(Shared.Movesets)

local function rec(mv, extra)
	local r = { Id = 0, Mv = mv, Type = mv:sub(1, 3), Pp = 2, Cell = 4, Seat = 1, Ids = {} }
	for k, v in extra or {} do
		r[k] = v
	end
	return r
end
local function say(r, kind)
	return AbilityText.of(r, function()
		return kind or "Grunt"
	end)
end

test("a merge says its name and its result", function()
	local t = say(rec("C03.quake", { Hi = { 1, 2, 3 }, Ha = { 1, 1, 1 }, Hn = 3, Hd = 1234567, Hk = 1 }))
	expectEq(t.kind, "merge")
	expectEq(t.name, "Earthquake")
	expectEq(t.line, "1.2M DAMAGE · 3 HIT · 1 KO · STUN 1.2s")
	expectEq(say(rec("C10.heartstring", { Pp = 3 })).line, "+25% DAMAGE 9s", "the time grows with the pips")
	expectEq(say(rec("C14.jackpot")).line, "FREE SUMMON")
	expectEq(say(rec("C19.stitch", { Cl = { 4 } })).line, "+1 PIP")
	expectEq(say(rec("C19.stitch", { Cl = {} })).line, "NO DIE TO RAISE")
	expectEq(say(rec("C03.quake", { Hn = 0, Hd = 0, Hk = 0 })).line, "NO ENEMIES TO HIT", "merged on an empty road")
end)

test("a stun is not claimed when only a boss was hit", function()
	local hit = { Hi = { 1 }, Ha = { 500 }, Hn = 1, Hd = 500, Hk = 0 }
	expectEq(say(rec("C03.quake", hit), "Boss").line, "500 DAMAGE")
	expectEq(say(rec("C03.quake", hit)).line, "500 DAMAGE · STUN 1.2s")
end)

test("ultimates and procs name the kind of blow; what happens on every hit stays silent", function()
	local two = { Hi = { 1, 2 }, Ha = { 1, 1 }, Hn = 2, Hd = 2400, Hk = 0 }
	expectEq(say(rec("C01.splash", two)).line, "BLAST  2.4K DAMAGE · 2 HIT")
	expectEq(say(rec("C01.splash", two)).kind, "proc")
	expectEq(say(rec("L03.eclipse", two)).kind, "ult")
	expectEq(say(rec("E12.flash", { Hi = { 1 }, Ha = { 9 }, Hn = 1, Hd = 9, Hk = 0 })).line, "BLACK FLASH  9 DAMAGE")
	expectEq(say(rec("C14.lucky", { Mg = 12 })).line, "+12 MP")
	expectEq(say(rec("C01.splash", { Hn = 0, Hd = 0 })), nil, "its target was already gone")
	expectEq(say(rec("C04.rend")), nil)
	expectEq(say(rec("C16.echo", two)), nil)
end)

test("built-in and trait procs", function()
	local shot = { Id = 5, Type = "C07", Damage = 100, Did = "Chain", Hi = { 1, 2 }, Ha = { 70, 70 } }
	expectEq(say(shot).line, "CHAIN  140 DAMAGE · 2 HIT")
	expectEq(say({ Id = 5, Type = "C01", Damage = 8000, Did = "Jackpot" }).line, "JACKPOT  8K DAMAGE")
	expectEq(say({ Id = 5, Type = "R05", Damage = 80, Did = "Slow", Sl = 25 }).line, "SLOW 25%")
	expectEq(say({ Id = 5, Type = "E11", Damage = 80, Chunk = 5000 }).line, "HEALTH CUT  5K DAMAGE")
	expectEq(say({ Id = 0, Type = "E07", Did = "Pull", PullIds = { 1, 2, 3 } }).line, "PULLED BACK  3 HIT")
	expectEq(say({ Id = 5, Type = "C01", Damage = 80 }), nil, "a plain shot")
end)

test("every merge, ultimate and proc in the game has something to say, short enough to read", function()
	local n = 0
	for id, def in Movesets.Dice do
		for _, move in def.moves do
			local r = rec(id .. "." .. move.id, {
				Hi = { 1, 2 },
				Ha = { 1, 1 },
				Hn = 2,
				Hd = 123456789,
				Hk = 1,
				Ids = { 1, 2 },
				Cl = { 3 },
				Sh = {},
				Mg = 9,
			})
			local t = say(r)
			if move.on == "Merged" or move.on == "Tap" or move.on == "Nth" or move.on == "Cd" then
				expect(t and #t.line > 0, r.Mv)
				expect(#t.line <= 75, r.Mv .. ": " .. t.line)
				n += 1
			end
		end
	end
	expect(n > 120, "moves: " .. n)
end)

test("procs never flood the board", function()
	local last = {}
	expect(AbilityText.due(last, "a", 0, "1K DAMAGE"))
	expect(not AbilityText.due(last, "b", 0.1, "STUN 1s"), "too close to the last one")
	expect(AbilityText.due(last, "b", 0.5, "STUN 1s"))
	expect(not AbilityText.due(last, "a", 2, "2K DAMAGE"), "the same proc again")
	expect(AbilityText.due(last, "a", 2.6, "2K DAMAGE"))
	expect(not AbilityText.due(last, "a", 6, "2K DAMAGE"), "the very same words wait longer")
	expect(AbilityText.due(last, "a", 10.7, "2K DAMAGE"))
end)

test("the server names its built-in procs", function()
	local state = Match.New(1, Random.new(11), 0, Config.Deck)
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	for cell, id in { "C07", "R05", "E07", "L07", "E04" } do
		Board.Summon(state.board, cell, id, state.nextDieId)
		state.nextDieId += 1
	end
	Match.Step(state, 0)
	for i = 1, 4 do
		table.insert(state.enemies, {
			id = 900 + i,
			kind = "Grunt",
			hp = 1e9,
			maxHp = 1e9,
			speed = 0.001,
			spawnAt = -40000 - i * 3000,
			dist = 40 + i * 3,
			seat = 1,
		})
	end
	local seen = {}
	for i = 1, 160 do
		state.out.F = {}
		Match.Step(state, i * 0.1)
		for _, r in state.out.F do
			if r.Did then
				seen[r.Did] = r
			end
		end
	end
	for _, did in { "Chain", "Freeze", "Pull", "Barrier", "Burst" } do
		expect(seen[did], did)
	end
	expectEq(#seen.Chain.Hi, #seen.Chain.Ha)
	expect(seen.Burst.Ha[1] > 0, "the burn blast reports its damage")
end)
