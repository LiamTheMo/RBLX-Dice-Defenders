local ES = require(game:GetService("ReplicatedStorage").Shared.EnemyStatus)
local Icons = require(game:GetService("ReplicatedStorage").Shared.StatusIcons)

local function ids(list)
	local t = {}
	for i, s in list do
		t[i] = s.id
	end
	return table.concat(t, ",")
end

test("nothing active when no field or all expired", function()
	expectEq(#ES.Active({}, 10), 0)
	expectEq(#ES.Active({ SlowUntil = 9, Wd = 10 }, 10), 0)
end)

test("F fields merge without clearing, H clears ended weapon statuses", function()
	local st = {}
	ES.Apply(st, { SlowUntil = 12, PoisonUntil = 14, PoisonStacks = 3 })
	ES.Apply(st, { Wd = 15 }, true)
	ES.Apply(st, { Bd = 16 }, true)
	expectEq(st.PoisonUntil, 14)
	expectEq(st.Wd, nil)
	expectEq(st.Bd, 16)
end)

test("ordering, stack text and slow takes the later of dice and weapon", function()
	local st = { SlowUntil = 12, Ws = 20, PoisonUntil = 14, PoisonStacks = 3, Wd = 15, Hx = 2 }
	local list = ES.Active(st, 10)
	expectEq(ids(list), "vulnerable,poison,slow")
	expectEq(list[1].n, 2)
	expectEq(list[2].n, 3)
	expectEq(list[3].left, 10)
	expectEq(ES.Sig(list), "vulnerablex2,poisonx3,slow")
end)

test("hex alone has no timer; cap keeps the strongest", function()
	local st = { Hx = 1, FrozenUntil = 11, Rt = 11, PoisonUntil = 11, BurnUntil = 11, Bd = 11 }
	local list = ES.Active(st, 10, 4)
	expectEq(ids(list), "freeze,root,vulnerable,poison")
	expectEq(list[3].left, nil)
end)

test("every icon id has art-or-chip data", function()
	for _, id in { "slow", "freeze", "poison", "burn", "bleed", "vulnerable", "root", "pull", "tether", "link" } do
		expect(Icons[id] and Icons[id].Glyph and Icons[id].Color, id)
	end
end)

test("dice H stamps: burn, poison, slow, pull, tether, link show while active and vanish after expiry", function()
	local cases = {
		{ "Bu", "burn" },
		{ "Pu", "poison" },
		{ "Su", "slow" },
		{ "Pl", "pull" },
		{ "Tu", "tether" },
		{ "Lu", "link" },
		{ "Hu", "vulnerable" },
	}
	for _, c in cases do
		local st = {}
		ES.Apply(st, { [c[1]] = 12 }, c[1] ~= "Hu")
		expectEq(ids(ES.Active(st, 10)), c[2], c[1] .. " active")
		expectEq(ES.Active(st, 10)[1].left, 2, c[1] .. " left")
		expectEq(#ES.Active(st, 12), 0, c[1] .. " expired")
	end
end)

test("an H record without the dice stamps clears them, F stamps stay", function()
	local st = {}
	ES.Apply(st, { Bu = 12, Ps = 2, Pu = 12 }, true)
	ES.Apply(st, { BurnUntil = 13 })
	ES.Apply(st, { Wd = 11 }, true) -- a later H record: the server stopped sending Bu / Pu
	expectEq(st.Bu, nil)
	expectEq(ids(ES.Active(st, 10)), "vulnerable,burn")
end)

test("poison stacks come from the H stamp too; the 4-icon cap keeps control effects over tether and link", function()
	local st = { Pu = 12, Ps = 3, Tu = 12, Lu = 12, Su = 12, BurnUntil = 12, Rt = 12 }
	local list = ES.Active(st, 10)
	expectEq(ids(list), "root,poison,burn,slow")
	expectEq(list[2].n, 3)
	expectEq(ids(ES.Active({ Tu = 12, Lu = 12 }, 10)), "tether,link")
end)
