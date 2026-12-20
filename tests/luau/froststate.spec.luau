local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Frost = require(Effects.FrostState)
local Data = require(Effects.BossFxData)
local Shared = game:GetService("ReplicatedStorage").Shared
local Layout = require(Shared.Layout)
local Bosses = require(Shared.Bosses)
local BossAbilityLib = require(Shared.BossAbilityLib)

test("legacy frost playback retains its one-second windup and accepted phases", function()
	for variant, id in
		{ AvalancheKing = "GlacialArmor", BlizzardShaman = "WhiteoutPillars", IceDragon = "WhiteoutDive" }
	do
		local cfg = BossAbilityLib.Abilities[id]
		expectEq(cfg.Id, id, variant)
		expectEq(Bosses.Info[variant].Abilities[1], id, variant)
		expectEq(cfg.CastAt, 1, variant)
		expectEq(cfg.ClipSeconds, 1.8, variant)
	end
	expect(Frost.accept(nil, nil, 9, "windup"), "first")
	expect(not Frost.accept(9, false, 9, "windup"), "duplicate")
	expect(Frost.accept(9, false, 9, "cast"), "confirm")
	expect(not Frost.accept(9, true, 9, "cast"), "duplicate impact")
	expect(not Frost.accept(9, true, 8, "cast"), "stale")
	expect(not Frost.accept(9, true, 10, "state"), "state has separate routing")
	expect(Frost.accept(9, true, 25, "cast"), "missed windup")
end)

test("shield stages follow cap fractions through break and reinforcement", function()
	for _, pair in { { 1, 0 }, { 0.75, 1 }, { 0.5, 2 }, { 0.25, 3 }, { 0, 3 }, { 0.5, 2 }, { 1, 0 } } do
		local hp, stage = Frost.shield(pair[1])
		expectEq(hp, pair[1], "fraction")
		expectEq(stage, pair[2], "cracks")
	end
	expectEq(Frost.shield(nil), 1, "fallback")
end)

test("dive samples the baked arc and handles server and lab endpoints", function()
	local len = Layout.PathLength
	expectEq(Frost.landing(1, {}), 1, "hop")
	expectEq(Frost.landing(1, { Distance = 2 }), 2, "server")
	expectEq(Frost.landing(1, { LandDistance = 2 }), 2, "lab")
	local adv = BossAbilityLib.Abilities.WhiteoutDive.Ops[1].Advance
	expectEq(adv, 0.25, "double the original 0.12 leap")
	expectEq(Frost.landing(0, { Distance = len }), adv * len, "advance cap")
	expectEq(Frost.landing(0.89 * len, { Distance = len }), 0.9 * len, "exit cap")
	expectEq(Frost.landing(0.91 * len, {}), nil, "past cap")
	expectEq(Frost.landing(0, { NoJump = true }), nil, "skip")
	-- server rule: min(dist + Advance * len, 0.9 * len) lands where the host puts ctx.landing
	for _, d in { 0, 0.5 * len, 0.85 * len } do
		local want = math.min(d + adv * len, 0.9 * len)
		local got = Frost.landing(d, { LandDistance = want })
		expectEq(got, want, "R8 landing")
		expectEq(
			Layout.PositionAt(got :: number, 1, Layout.ArenaOf(1)),
			Layout.PositionAt(want, 1, "Solo"),
			"same lane point"
		)
	end
	local data = { root_dy = table.create(55, 3), root_forward = table.create(55, 0.25) }
	local d, h = Frost.root(data, 1.15, 2, 10)
	expectEq(d, 4, "baked travel")
	expectEq(h, 3, "baked height")
	expectEq(Frost.root(nil, 1, 2, 10), 2, "launch")
	local _, y = Frost.root(nil, 1.15, 2, 10)
	expect(y > 0, "fallback arc")
	local finish, height = Frost.root(data, 1.35, 2, 10)
	expectEq(finish, 10, "contact")
	expectEq(height, 0, "ground")
	local _, mid = Frost.root(nil, 1.175, 0, adv * len)
	expect(mid > 4.8 and mid <= 9, "longer leap arcs higher, capped: " .. mid)
	local _, far = Frost.root(nil, 1.175, 0, 1000)
	expect(far <= 9, "cap")
end)

test("pillar sockets and cells are exclusive per seat", function()
	for arena, count in { Solo = 1, Coop = 2, Duel = 2 } do
		for seat = 1, count do
			for i = 1, 3 do
				expect(Data.Socket(arena, seat, i) ~= nil, "socket")
			end
			expectEq(Data.Socket(arena, seat, 4), nil, "cap")
		end
	end
	local state = Frost.targets({ Socket = 1, Cells = { 1, 1, 0, 2, 3, 4 } }, 1, "Coop", {}, nil)
	expectEq(table.concat(state.Cells, ","), "1,2,3", "distinct")
	local hosts = { { seat = 1, state = state } }
	local info = { Socket = 1, Cells = { 2, 4 } }
	expectEq(Frost.targets(info, 1, "Coop", hosts, nil).Socket, nil, "slot taken")
	expectEq(Frost.targets(info, 2, "Coop", hosts, nil).Socket, 1, "other seat")
	info.Socket = 2
	expectEq(table.concat(Frost.targets(info, 1, "Coop", hosts, nil).Cells, ","), "4", "unmarked only")
	expectEq(Frost.targets(info, 1, "Coop", hosts, {}).Socket, nil, "fizzle")
end)

test("pillar hits preserve links until shatter and marks never migrate", function()
	local cells = { 1, 2, 3 }
	local hits = 10
	for i = 9, 0, -1 do
		hits = Frost.hits(i, hits)
		expectEq(hits, i, "remaining")
		expectEq(Frost.hits(10, hits), i, "stale count")
		expectEq(#Frost.links(cells, { Hits = i, Socket = 1, Cells = {} }), 3, "hold links")
	end
	local old = { { T = "a", P = 1 }, { T = "b", DieId = 10 }, { T = "c" } }
	local board = { { T = "a", P = 2 }, { T = "b", DieId = 11 }, false }
	expectEq(table.concat(Frost.prune(cells, board, old, nil), ","), "1", "pip change survives")
	expectEq(#Frost.links(cells, { Cells = { 2 } }), 1, "retain one")
	expectEq(#Frost.links(cells, { Cells = {} }), 0, "remove last")
end)
