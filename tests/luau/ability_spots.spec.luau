-- Where an ability shows and what it reports: every enemy a move damaged gets an effect on it, big lane effects land on the enemies, and the
-- damage the marker carries is the damage that was done (docs/DICE_PROPS.md, "Where a beat plays").
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Config = require(Server.Config.Dice)
local Movesets = require(Shared.Movesets)
local Layout = require(Shared.Layout)
local DiceMoves = require(Dice.DiceMoves)
local DiceMovePlayer = require(Dice.DiceMovePlayer)
local FxAnimPlayer = require(Dice.FxAnimPlayer)
local PropBuild = require(Dice.PropBuild)

local CELL, SPREAD = 8, { 85, 75, 64, 54, 44, 34, 24, 14 } -- one enemy about every ten studs of the lane

local function world()
	local enemies = {}
	for id, dist in SPREAD do
		enemies[id] = {
			kind = if id == 1 then "Boss" else "Grunt",
			part = { Parent = {}, Position = Layout.PositionAt(dist, 1, 1) },
		}
	end
	return enemies
end

-- Plays a marker of `move` that hit `ids`; returns every play with its place.
local function run(id, move, ids, enemies)
	local plays, laters = {}, {}
	local profile = require(Dice.Profiles[id])
	local at = Layout.CellPosition(CELL, 1, 1)
	DiceMovePlayer.clear()
	local host = {
		play = function(_, phase, ctx)
			table.insert(plays, { phase = phase, ctx = ctx })
			return function() end
		end,
		later = function(d, fn)
			table.insert(laters, fn)
		end,
		clock = function()
			return 0
		end,
		impact = function(_, name)
			return DiceMoves.impact(profile, DiceMoves.steps(id, name) or {})
		end,
		dieCf = function()
			return { Position = at }
		end,
		size = function()
			return 4
		end,
		key = function()
			return "k"
		end,
		holdAttach = function() end,
		setStatus = function() end,
		world = {
			enemy = function(i)
				return enemies[i]
			end,
			atPart = function(p)
				return { Position = p.Position }
			end,
			ground = function(p)
				return { Position = p.Position }
			end,
			lookAt = function()
				return { Position = at }
			end,
			apart = function(_, b)
				return (b.Position - at).Magnitude
			end,
			centroid = function(parts)
				local sum = Vector3.zero
				for _, p in parts do
					sum += p.Position
				end
				return { Position = sum / #parts }
			end,
			zoneCf = function(_, _, d)
				return { Position = Layout.PositionAt(d, 1, 1) }
			end,
			dieAt = function()
				return "die"
			end,
			lane = function()
				return { centre = { Position = at } }
			end,
		},
	}
	local rec = {
		Id = 0,
		Mv = id .. "." .. move,
		Type = id,
		Cell = CELL,
		Seat = 1,
		Arena = 1,
		Ids = ids,
		Tg = ids[1],
		Hi = ids,
	}
	expect(DiceMovePlayer.run(host, rec, id, move), rec.Mv)
	for _, fn in laters do
		fn()
	end
	return plays, profile
end

local function damages(move): boolean
	for _, e in move.effects do
		if e.fx == "Dmg" or e.fx == "PctCur" then
			return true
		end
	end
	return false
end

test("every ability shows on the enemies it damages, whatever its own effect does", function()
	local checked = 0
	for id, def in Movesets.Dice do
		for _, move in def.moves do
			local steps = DiceMoves.steps(id, move.id)
			if not steps or not damages(move) then
				continue
			end
			checked += 1
			local enemies = world()
			for _, ids in { { 3 }, { 2, 3, 4 }, { 1, 2, 3, 4, 5, 6, 7, 8 } } do
				local plays, profile = run(id, move.id, ids, enemies)
				local on = {}
				for _, p in plays do
					for _, i in ids do
						local place = p.ctx.cf.Position
						if
							p.ctx.enemy == enemies[i].part
							or (place and (place - enemies[i].part.Position).Magnitude < 14)
						then
							on[i] = true
						end
					end
				end
				local n = 0
				for _ in on do
					n += 1
				end
				expect(
					n >= math.min(#ids, DiceMoves.EACH_MAX),
					("%s.%s: %d of %d enemies show it"):format(id, move.id, n, #ids)
				)
				local s = DiceMoves.impact(profile, steps)
				expect(s >= 0 and s <= 2.8, ("%s.%s lands after %.2f s"):format(id, move.id, s))
			end
		end
	end
	expect(checked > 100, "moves checked: " .. checked)
end)

test("an effect for the whole lane lands on the thickest group, never on the dice", function()
	for id, moves in DiceMoves.MAP do
		for move, steps in moves do
			for _, step in steps do
				if step.at == "centre" then
					local enemies = world()
					local plays = run(id, move, { 1, 2, 3, 4, 5, 6, 7, 8 }, enemies)
					for _, p in plays do
						if p.phase == "ability" and p.ctx.abilityIndex == step.idx then
							local near = math.huge
							for _, e in enemies do
								near = math.min(near, (e.part.Position - p.ctx.cf.Position).Magnitude)
							end
							expect(near < 14, ("%s.%s: %.0f studs from the next enemy"):format(id, move, near))
						end
					end
				end
			end
		end
	end
end)

test("a clip that runs down the lane is stretched to end at its target", function()
	local clip = PropBuild.get(require(Dice.Profiles.L12).beats.ability[8].clip)
	local tracks = {}
	for name in clip.Tracks do
		tracks[name] = { mesh = "x", size = Vector3.new(4, 4, if name == "beam" then 20 else 1) }
	end
	local far, long = FxAnimPlayer.reachOf(clip, tracks)
	expect(far > 10, "the beam reaches out: " .. far)
	expect(long.beam and not long.flash, "only the beam stretches")
end)

test("Tonkuma's hammer falls on each of the three enemies", function()
	local enemies = world()
	local plays = run("C03", "slam", { 2, 3, 4 }, enemies)
	local hammers = 0
	for _, p in plays do
		if p.ctx.abilityIndex == 5 then
			hammers += 1
			expectEq(p.ctx.cf.Position, enemies[1 + hammers].part.Position)
		end
	end
	expectEq(hammers, 3)
end)

test("the marker reports exactly the damage that was done", function()
	local state = Match.New(1, Random.new(11), 0, Config.Deck)
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	state.critChance = 0
	Board.Summon(state.board, 1, "C01", state.nextDieId)
	Board.Summon(state.board, 2, "C01", state.nextDieId + 1)
	state.nextDieId += 2
	Match.Step(state, 0)
	for i, hp in { 1e9, 1e9, 5 } do
		table.insert(state.enemies, {
			id = 900 + i,
			kind = "Grunt",
			hp = hp,
			maxHp = hp,
			speed = 0.001,
			spawnAt = -40000 - i * 9000,
			dist = 40 + i * 9,
			seat = 1,
		})
	end
	local before = {}
	for _, e in state.enemies do
		before[e.id] = e.hp
	end
	state.out.F = {}
	expect(Match.TryMerge(state, 1, 2), "merge")
	local rec
	for _, r in state.out.F do
		rec = if r.Mv == "C01.overflow" then r else rec
	end
	expect(rec and rec.Hi, "C01.overflow marker with its damage")
	local total = 0
	for i, id in rec.Hi do
		total += rec.Ha[i]
		for _, e in state.enemies do
			if e.id == id then
				expectEq(before[id] - e.hp, rec.Ha[i], "enemy " .. id .. " (overkill counts, like a shot)")
			end
		end
	end
	expectEq(rec.Hd, total, "total")
	expectEq(rec.Hn, 3, "enemies hit")
	expectEq(rec.Hk, 1, "defeated")
end)
