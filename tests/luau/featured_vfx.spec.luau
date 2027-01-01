-- @release XE12 XE13 XE14 XL07 XL08 XL09 XL10 XL11 XM02 XS01 XS02
-- Every projectile die (Common or FEATURED_VFX) stamps Distance and Flight on its shot records.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)

test("new non-Common dice and C14 carry Distance and Flight on their shots", function()
	for _, id in
		{
			"C14",
			"R01",
			"R02",
			"E11",
			"XE12",
			"XE13",
			"XE14",
			"XL07",
			"XL08",
			"XL09",
			"XL10",
			"XL11",
			"XM02",
			"XS01",
			"XS02",
		}
	do
		local state = Match.New(1, Random.new(11), 0, Dice.Deck)
		state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
			1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
		Board.Summon(state.board, 5, id, state.nextDieId)
		state.nextDieId += 1
		state.board[5].pip = 1
		local speed = Enemies.Kinds.Brute.speed
		table.insert(state.enemies, {
			id = state.nextEnemyId,
			kind = "Brute",
			hp = 1e9,
			maxHp = 1e9,
			speed = speed,
			spawnAt = state.lastNow - 1 / speed,
			dist = 1,
		})
		state.nextEnemyId += 1
		Match.Step(state, state.lastNow + 0.1)
		local shot -- skip Id 0 ability markers (Doomsday telegraph)
		for _, rec in Match.TakeOut(state).F do
			if rec.Id ~= 0 and shot == nil then
				shot = rec
			end
		end
		expect(shot ~= nil, id .. " fires")
		if shot then
			expect(shot.Distance ~= nil and shot.Flight ~= nil, id .. " shot carries Distance and Flight")
		end
	end
end)
