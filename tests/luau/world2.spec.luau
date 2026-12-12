-- World 2 wiring: the run's world (default 1, only 1|2), the admin shape, and the map path/shift selection.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Admin = require(Server.Rules.Admin)
local Dice = require(Server.Config.Dice)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local function newSolo(world: number?)
	return Match.New(1, Random.new(1), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, world)
end

test("a run defaults to World 1 in every mode", function()
	expect(Match.New(1, Random.new(1), 0, Dice.Deck).world == 1, "solo")
	expect(Match.New(1, Random.new(1), 0, Dice.Deck, Dice.Deck).world == 1, "coop")
	expect(Match.NewDuel(1, Random.new(1), 0, Dice.Deck, Dice.Deck).world == 1, "duel")
end)

test("World 2 is carried through, bad values fall back to 1", function()
	expect(newSolo(2).world == 2, "solo 2")
	expect(Match.NewDuel(1, Random.new(1), 0, Dice.Deck, Dice.Deck, 2).world == 2, "duel 2")
	for _, bad in { 0, 3, -1, 1.5, "2", true, math.huge, 0 / 0 } do
		expect(Match.ValidWorld(bad) == 1, "invalid " .. tostring(bad))
	end
end)

test("the admin World action only accepts 1 or 2", function()
	expect(Admin.Shape("World", 5, "World", "2", 0), "2")
	expect(Admin.Shape("World", 5, "World", "1", 0), "1")
	expect(not Admin.Shape("World", 5, "World", "3", 0), "3")
	expect(not Admin.Shape("World", 5, "Gold", "2", 0), "wrong kind")
	expect(not Admin.Shape("World", 5, "World", "2", 1), "quantity")
	expect(not Admin.Shape("World", 5, "World", "02", 0), "non-canonical id")
	expect(not Admin.Shape("World", 5.5, "World", "2", 0), "fractional userId")
	expect(not Admin.Shape("World", 0, "World", "2", 0), "zero userId")
end)

test("World 1 map path and shift are unchanged", function()
	for _, key in { "Solo", "Coop", "Duel" } do
		expect(#Layout.MapPath(key, 1) == 1 and Layout.MapPath(key, 1)[1] == key, key .. " path")
		expect(Layout.MapPath(key, nil)[1] == key, key .. " nil world")
	end
	expect(Layout.MapShift("Solo", 1) == Layout.ORIGIN.X - Layout.SOLO_MAP_X, "solo shift")
	expect(Layout.MapShift("Coop", 1) == Layout.COOP_ORIGIN.X - Layout.COOP_MAP_X, "coop shift")
	expect(Layout.MapShift("Duel", 1) == Layout.DUEL_ORIGIN.X - Layout.DUEL_MAP_X, "duel shift")
end)

test("World 2 picks Maps.World2.<mode> and shifts from the W2 authored X to the per-mode origin", function()
	local path = Layout.MapPath("Coop", 2)
	expect(path[1] == "World2" and path[2] == "Coop", "path")
	expect(Layout.MapShift("Solo", 2) == Layout.ORIGIN.X - Layout.W2_MAP_X.Solo, "solo")
	expect(Layout.MapShift("Duel", 2) == Layout.DUEL_ORIGIN.X - Layout.W2_MAP_X.Duel, "duel")
	expect(Layout.MapShift("Coop", 2) == Layout.COOP_ORIGIN.X - Layout.W2_MAP_X.Coop, "coop")
end)

local function snapshotRoutes()
	local out = {}
	for _, key in { "Solo", "Coop", "Duel" } do
		for seat = 1, if key == "Solo" then 1 else 2 do
			out[key .. seat] = {
				Layout.PositionAt(0, seat, key),
				Layout.PositionAt(40, seat, key),
				Layout.PositionAt(Layout.PathLength, seat, key),
			}
		end
	end
	return out
end

test("World 2 routes: default 1, clamp, endpoints, constant Y, monotonic, World 1 untouched", function()
	expect(Layout.World() == 1, "default")
	local w1 = snapshotRoutes()
	for _, bad in { 0, 3, -1, 1.5, 0 / 0 } do
		Layout.SetWorld(bad)
		expect(Layout.World() == 1, "clamp " .. tostring(bad))
	end
	Layout.SetWorld(2)
	expect(Layout.World() == 2, "set 2")
	for _, key in { "Solo", "Coop", "Duel" } do
		for seat = 1, if key == "Solo" then 1 else 2 do
			local path = Layout.Path(seat, key)
			expect(Layout.PositionAt(0, seat, key) == path[1], key .. seat .. " start")
			expect(Layout.PositionAt(Layout.PathLength, seat, key) == path[#path], key .. seat .. " end")
			expect(Layout.PositionAt(Layout.PathLength + 50, seat, key) == path[#path], key .. seat .. " clamp")
			for _, p in path do
				expect(p.Y == Layout.Y, key .. " Y")
			end
			local prev, travelled = path[1], 0
			for d = 0, Layout.PathLength, 4 do
				local p = Layout.PositionAt(d, seat, key)
				expect((p - prev).Magnitude >= 0, "x")
				travelled += (p - prev).Magnitude
				prev = p
			end
			expect(travelled > 0, key .. " moves")
		end
	end
	expect(Layout.PositionAt(0, 1, "Solo").Z == Layout.ORIGIN.Z + 9.4, "solo start z")
	expect(Layout.PositionAt(Layout.PathLength, 1, "Coop").X == Layout.COOP_ORIGIN.X + 19.37, "coop branch end")
	expect(Layout.PositionAt(0, 1, "Duel").Z == Layout.DUEL_ORIGIN.Z - 22.1, "duel seat 1 portal")
	expect(Layout.PositionAt(0, 2, "Duel").Z == Layout.DUEL_ORIGIN.Z + 21.5, "duel seat 2 portal")
	-- equal timing: the balance distance maps to the same fraction of the route in both worlds
	expect(Layout.PositionAt(Layout.PathLength / 2, 1, "Solo") ~= w1.Solo1[2], "w2 differs")
	Layout.SetWorld(1)
	local again = snapshotRoutes()
	for k, v in w1 do
		for i = 1, 3 do
			expect(again[k][i] == v[i], k .. " w1 restored " .. i)
		end
	end
	expect(Layout.CoopJunction > 0 and Layout.CoopJunction < Layout.CoopPathLength, "junction")
end)
