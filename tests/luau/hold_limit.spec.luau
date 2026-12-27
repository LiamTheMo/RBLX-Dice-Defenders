-- Balance.HoldLimit: no board can keep an enemy on the route for good with freezes, stuns or pulls.
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Balance = require(Server.Config.Balance)
local Enemies = require(Server.Config.Enemies)

-- One enemy that cannot be killed against eight strong dice of `id`: seconds until it breaches (nil: still there after `limit`).
local function walk(id: string, kind: string, limit: number)
	local deck = { id }
	for _, filler in { "C01", "C02", "C03", "C04", "C05" } do
		if filler ~= id and #deck < 5 then
			table.insert(deck, filler)
		end
	end
	local state = Match.New(7, Random.new(7), 0, deck, nil, 0, 0, nil, nil, nil, nil, 3)
	Match.SetEvo(state, 1, { [id] = 2 })
	state.nextWaveAt = math.huge
	for cell = 1, Balance.BoardCells do
		state.board[cell] = false
	end
	for cell = 1, 8 do
		Board.Summon(state.board, cell, id, cell)
		state.board[cell].pip = if cell <= 4 then 5 else 3
	end
	local speed = Enemies.Kinds[kind].speed
	local enemy =
		{ id = 9001, kind = kind, hp = 1e15, maxHp = 1e15, speed = speed, spawnAt = 0, bornAt = 0, dist = 0, seat = 1 }
	table.insert(state.enemies, enemy)
	local lives, t = state.lives, 0
	while state.enemies[1] do
		t += 0.25
		if t > limit then
			return nil, enemy
		end
		Match.Step(state, t)
		Match.TakeOut(state)
	end
	expectEq(state.lives, lives - Enemies.Kinds[kind].lives, id .. " " .. kind .. " costs its lives")
	return t, enemy
end

test("freeze, stun and pull boards delay an elite, but it always gets through and costs its lives", function()
	for _, id in { "C07", "L04", "E10", "C12", "L05", "S01" } do
		local t = walk(id, "Brute", 260)
		expect(t ~= nil, id .. " held it for good")
		if id == "C12" or id == "S01" then -- the two that push enemies back all the time
			expect(t == nil or t > 45, id .. " still holds it far longer than the plain walk")
		end
	end
end)

test("a boss cannot be pulled back for good either", function()
	for _, id in { "C12", "E10", "C14" } do
		expect(walk(id, "Boss", 400) ~= nil, id .. " held the boss for good")
	end
end)

test("an enemy nothing holds never becomes unstoppable", function()
	local t, enemy = walk("C01", "Brute", 60)
	expect(t ~= nil and enemy.unstoppable == nil, "walks through as before")
end)
