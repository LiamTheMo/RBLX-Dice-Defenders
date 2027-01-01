-- Server: the dice statuses an enemy's H record carries (Rules/StatusStamps) and the client reading of them.

local Server = game:GetService("ServerScriptService").Server
local Stamps = require(Server.Rules.StatusStamps)
local ES = require(game:GetService("ReplicatedStorage").Shared.EnemyStatus)

test("a clean enemy adds no field", function()
	expectEq(next(Stamps.Build({}, 10, 0)), nil)
	expectEq(
		next(Stamps.Build({ dots = { burn = { dps = 1, endsAt = 9, burn = true } }, slowUntil = 9 }, 10, 0)),
		nil,
		"all expired"
	)
end)

test("XS01 lane burn and E04 burn both become Bu (the latest end)", function()
	local e = { dots = { w3 = { dps = 5, endsAt = 15, burn = true }, burn = { dps = 5, endsAt = 13, burn = true } } }
	expectEq(Stamps.Build(e, 10, 0).Bu, 15)
	expectEq(Stamps.Build(e, 10, 2).Bu, 17, "the pause offset is added like Wd")
end)

test("poison reports its end and the highest stack; non-status dots are ignored", function()
	local e = { dots = { p1 = { dps = 75, endsAt = 14, stacks = 3, poison = true }, x = { dps = 1, endsAt = 20 } } }
	local out = Stamps.Build(e, 10, 0)
	expectEq(out.Pu, 14)
	expectEq(out.Ps, 3)
	expectEq(out.Bu, nil)
end)

test("slow, pull, tether and link stamps carry through and render as icons", function()
	local e = {
		slowUntil = 13,
		pullUntil = 11.5,
		tetherUntil = 12.5,
		linkUntil = 15,
		dots = { w1 = { endsAt = 14, burn = true } },
	}
	local out = Stamps.Build(e, 10, 0)
	expectEq(out.Su, 13)
	expectEq(out.Pl, 11.5)
	expectEq(out.Tu, 12.5)
	expectEq(out.Lu, 15)
	local st = {}
	ES.Apply(st, out, true)
	local list = ES.Active(st, 10, 8)
	local names = {}
	for i, s in list do
		names[i] = s.id
	end
	expectEq(table.concat(names, ","), "burn,slow,pull,tether,link")
	expectEq(#ES.Active(st, 16, 8), 0, "everything ends")
end)
