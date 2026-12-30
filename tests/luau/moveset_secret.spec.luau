-- Secret dice S01 Sarpon / S02 Sokuno (docs/DICE_ROSTER_V3.md): the old Secret movesets belonged to dice that were retired with the
-- v22 roster, so their specs went with them. The new movesets land with their own agent; until then both stay on the placeholder.
local Server = game:GetService("ServerScriptService").Server
local Dice = require(Server.Config.Dice)
local Data = require(Server.Config.Movesets)

test("S01 and S02 exist as Secret dice with no moveset yet", function()
	for _, id in { "S01", "S02" } do
		expectEq(Dice.Types[id].rarity, "Secret", id)
		expectEq(Data[id], nil, id .. " has no moveset until the Secret movesets are written")
	end
end)

test("S03 and S04 buff only themselves, and only while the other is on the board", function()
	local Moveset = require(Server.Rules.Moveset)
	local function die(id, pip)
		return { type = id, pip = pip }
	end
	for _, pair in { { "S03", "S04" }, { "S04", "S03" } } do
		local function bonus(pip, mate)
			local own = die(pair[1], pip)
			local dmg, spd = Moveset.Bonus({ board = { own, false, die(mate, 1) } }, own, 0, 1)
			return dmg, spd
		end
		local dmg, spd = bonus(3, pair[2])
		expect(dmg > 0 and spd > 0, pair[1] .. " is stronger beside " .. pair[2])
		expectEq(bonus(3, "C01"), 0, pair[1] .. " gets nothing without its partner")
		expectEq(bonus(1, pair[2]), 0, pair[1] .. " needs pip 3")
	end
end)

test("Abductor's tug moves one enemy at most once every 3 seconds, whichever Abductor hits", function()
	local Fx = require(Server.Rules.MovesetFx)
	local enemy = { hp = 1, kind = "Grunt", speed = 1, spawnAt = 0, dist = 0 }
	local tug
	for _, move in require(game:GetService("ReplicatedStorage").Shared.Movesets).Dice.S01.moves do
		tug = if move.id == "tug" then move.effects[1] else tug
	end
	local function pullAt(now)
		local ctx = {
			now = now,
			victims = {},
			env = {
				pathLength = function()
					return 100
				end,
				updateEnemy = function() end,
			},
		}
		Fx.FX.Pull(ctx, tug, {
			recipients = function()
				return { enemy }
			end,
			T = function(_, _, v)
				return v
			end,
		})
		return #ctx.victims
	end
	expectEq(pullAt(50), 1, "first pull")
	expectEq(pullAt(52), 0, "still immune")
	expectEq(pullAt(53), 1, "again after 3s")
end)
