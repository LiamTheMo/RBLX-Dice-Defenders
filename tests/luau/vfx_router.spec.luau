-- Schema-2 generic router: DiceRouter decisions (heavy / boss, status stamps), the 8-light scene cap, and DiceWiring
-- routing with a fake host (summon / idle / merge / status / hit scale). NOT covered (Studio): real beats and lights.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Router = require(Effects.Dice.DiceRouter)
local Logic = require(Effects.Dice.DiceVfxLogic)
local Wiring = require(Effects.DiceWiring)

test("hitScale: Brute heavy, Boss boss, C14 Hv heavy, others normal", function()
	local boss, heavy = Router.hitScale("Brute", "C01", nil)
	expectEq(heavy, true)
	expectEq(boss, false)
	boss, heavy = Router.hitScale("Boss", "C01", true)
	expectEq(boss, true)
	expectEq(heavy, false, "boss wins")
	boss, heavy = Router.hitScale("Grunt", "C14", true)
	expectEq(heavy, true, "C14 Hv")
	boss, heavy = Router.hitScale("Grunt", "C01", true)
	expectEq(heavy, false, "Hv only counts for C14")
	boss, heavy = Router.hitScale("Grunt", "C14", nil)
	expectEq(heavy or boss, false)
end)

test("statusPlan: start on first sight, extend on a later stamp, nothing when expired or unchanged", function()
	expectEq(Router.statusPlan(nil, nil, 10), nil)
	expectEq(Router.statusPlan(nil, 9, 10), nil, "expired")
	expectEq(Router.statusPlan(nil, 12, 10), "start")
	expectEq(Router.statusPlan(12, 12, 10), nil, "same stamp")
	expectEq(Router.statusPlan(12, 12.01, 10), nil, "jitter")
	expectEq(Router.statusPlan(12, 13, 10), "extend")
end)

test("handles: only schema 2 profiles map old cue names to beats", function()
	local p = { schema = 2, beats = { fire = {}, ability = {} } }
	expectEq(Router.handles(p, "launch"), true)
	expectEq(Router.handles(p, "proc"), true)
	expectEq(Router.handles(p, "pre"), false)
	expectEq(Router.isV2({ schema = 1 }), false)
	expectEq(Router.isV2({}), false)
end)

test("scene light cap: 8 across all dice, grants free at their end", function()
	local b = Logic.newBudget()
	expectEq(b.claimLights(4, 0, 10), 4)
	expectEq(b.claimLights(3, 1, 10), 3)
	expectEq(b.claimLights(3, 2, 10), 1, "only one slot left")
	expectEq(b.claimLights(2, 3, 10), 0)
	expectEq(b.claimLights(2, 10.5, 12), 2, "ended grants are free again")
end)

test("dropLights keeps the first N light layers and every other layer", function()
	local layers = { a = { kind = "light" }, b = { kind = "light" }, c = { kind = "mesh" } }
	local phase = {
		layers = layers,
		timeline = { { t = 0, layer = "a" }, { t = 0, layer = "c" }, { t = 10, layer = "b" } },
	}
	local out = Logic.dropLights(phase, 1)
	expectEq(#out.timeline, 2)
	expectEq(out.timeline[1].layer, "a")
	expectEq(out.timeline[2].layer, "c")
	expectEq(#Logic.dropLights(phase, 0).timeline, 1)
	expectEq(#Logic.dropLights(phase, 2).timeline, 3)
end)

-- Wiring with a fake host --------------------------------------------------------------------------------------
local now, calls = 100, {}
local profiles = {
	V201 = { schema = 2, beats = { idle = {}, summon = {}, merge = {} } },
	OLD1 = {},
}
local function setup()
	Wiring.Clear()
	table.clear(calls)
	now = 100
	Wiring.setWorld({
		enemy = function() end,
		dieAt = function() end,
		cellCf = function()
			return "cell"
		end,
		size = function()
			return 4
		end,
	})
	Wiring.setHost({
		Get = function(id)
			return profiles[id]
		end,
		Play = function(id, phase, ctx)
			table.insert(calls, { id = id, phase = phase, ctx = ctx })
			return true, function()
				table.insert(calls, { id = id, phase = "cancel:" .. phase })
			end
		end,
		Run = function()
			return function() end
		end,
		Travel = function()
			return function() end
		end,
		Low = function()
			return false
		end,
		Now = function()
			return now
		end,
		Clock = function()
			return 0
		end,
	})
end
local function names()
	local out = {}
	for _, c in calls do
		table.insert(out, c.id .. "." .. c.phase .. (c.ctx and c.ctx.statusStage and ("/" .. c.ctx.statusStage) or ""))
	end
	return table.concat(out, ",")
end

test("board: summon on spawn (not the first sync), idle held until the die leaves", function()
	setup()
	Wiring.Board(1, {}, { arena = "a" }) -- first sync, empty
	Wiring.Board(1, { [3] = { T = "V201" }, [4] = { T = "OLD1" } }, { arena = "a" })
	expectEq(names(), "V201.summon,V201.idle", "old die untouched")
	expectEq(Wiring.counts().idles, 1, "one persistent idle")
	Wiring.Board(1, { [3] = { T = "V201" }, [4] = { T = "OLD1" } }, { arena = "a" }) -- a resync never restarts it
	expectEq(names(), "V201.summon,V201.idle", "idle is created once")
	Wiring.Board(1, {}, { arena = "a" })
	expectEq(names(), "V201.summon,V201.idle,V201.cancel:idle", "idle stops on remove")
	expectEq(Wiring.counts().idles, 0)
	setup()
	Wiring.Board(1, { [3] = { T = "V201" } }, { arena = "a" }) -- joining a running board
	expectEq(names(), "V201.idle", "no summon on the first sync")
end)

test("merge: schema 2 plays without the MERGE_OWNED list, old dice without a profile do not", function()
	setup()
	expectEq(Wiring.Merge("V201", "cf", false, 4, nil), true)
	expectEq(names(), "V201.merge")
	expectEq(Wiring.Merge("C99", "cf", false, 4, nil), false)
	expectEq(Wiring.Merge("OLD1", "cf", false, 4, nil), false, "old profile, not owned: old cue stays")
end)

test("shot: schema 2 hit carries heavy / boss; *Until stamps drive start, loop and stop", function()
	setup()
	local part = { Parent = {} }
	local function go(kind, rec)
		rec.Type, rec.Id, rec.Distance, rec.Flight = "V201", 5, 10, 0.1
		return Wiring.Shot(rec, {
			enemy = { part = part, kind = kind },
			flight = 0.1,
			dieSize = 4,
			parent = {},
		})
	end
	go("Brute", {})
	Wiring.Step(0.2)
	local hit
	for _, c in calls do
		if c.phase == "impact" then
			hit = c.ctx
		end
	end
	expectEq(hit.heavy, true)
	expectEq(hit.boss, false)
	table.clear(calls)
	go("Boss", { SlowUntil = now + 2 })
	Wiring.Step(0.2)
	expect(names():find("V201.status/start,V201.status/loop", 1, true) ~= nil, names())
	expectEq(Wiring.counts().statuses, 1)
	table.clear(calls)
	go("Boss", { SlowUntil = now + 2 }) -- same stamp: nothing new
	Wiring.Step(0.2)
	expectEq(names():find("status", 1, true), nil, "no replay for the same stamp")
	Wiring.Step(2.5)
	expect(names():find("V201.status/stop", 1, true) ~= nil, "stop at the stamp: " .. names())
	expectEq(Wiring.counts().statuses, 0)
	Wiring.CancelEnemy(part)
	expectEq(Wiring.counts().pending, 0)
end)
