-- Every die's effect profile (Dice/Profiles/<ID>.luau, built by PropBuild from modelled props): schema and budgets, clips, meshes, routing.
-- Not covered (needs Studio): how a prop looks and where it sits.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Dice = Client.Controllers.Effects.Dice
local DiceMoves = require(Dice.DiceMoves)
local FxTextures = require(Client.Controllers.Effects.FxTextures)
local IdleRegistry = require(Dice.IdleRegistry)
local Logic = require(Dice.DiceVfxLogic)
local Movesets = require(game:GetService("ReplicatedStorage").Shared.Movesets)
local PropMeshes = require(Dice.PropMeshes)
local PropMotion = require(Dice.PropMotion)
local Quality = require(Dice.Quality)
local Sampler = require(Dice.FxAnimLogic)
local PropBuild = require(Dice.PropBuild)

test("PropMotion.keys: holds missing fields, eases between keys, invisible outside its window", function()
	local f = PropMotion.keys({ { 0.2, { x = 1, s = 2 } }, { 0.6, { y = 4 }, "line" }, { 1, { s = 4 }, "line" } })
	expect(f(0).a == 0 and f(1).a == 0, "hidden before the first and after the last key")
	expect(math.abs(f(0.4).y - 2) < 1e-6 and f(0.4).x == 1 and f(0.4).s == 2, "halfway to the second key")
	expect(math.abs(f(0.8).s - 3) < 1e-6 and f(0.8).y == 4, "third segment")
	expect(math.abs(PropMotion.scaled(f, 2)(0.8).s - 6) < 1e-6, "scaled motion")
end)

test("PropMotion.hover: an orbit closes on itself", function()
	local f = PropMotion.hover({ y = 1 }, { orbit = 3, laps = 2, bob = 0.5, tilt = 0.4, phase = 0.25 })
	local a, b = f(0), f(1)
	expect(math.abs(a.x - b.x) + math.abs(a.y - b.y) + math.abs(a.z - b.z) < 1e-6, "loop closes")
	expect(math.abs(math.sqrt(a.x ^ 2 + a.z ^ 2) - 3) < 1e-6, "on the circle")
end)

local COUNT = { C = 20, R = 16, E = 12, L = 13, M = 9, S = 7 }
local usedMesh = {}
for class, count in COUNT do
	for n = 1, count do
		local id = ("%s%02d"):format(class, n)
		local profile = require(Dice.Profiles[id])
		local own = id ~= "M05" and id ~= "M06" -- the first two prop dice keep their own hand-timed clips (ClipData)

		test(id .. ": valid on every quality tier, idle inside the board budget, held layers run on", function()
			expectEq(Logic.validate(id, profile), nil)
			for _, q in Quality.TIERS do
				local live = Logic.estimate(profile.beats.idle, q :: any, false, true).live
				expect(live <= Logic.IDLE_LIVE_CAPS[class], ("%s idle: %d live"):format(q, live))
			end
			local ids = {}
			for _, entry in Logic.beatList(profile) do
				for _, l in entry.beat.layers do
					expect(not ids[l.id], "layer id twice: " .. l.id)
					ids[l.id] = true
					if l.texture then
						expect(FxTextures[l.texture], "unknown sprite " .. l.texture)
					end
					if entry.beat.loop then
						expect(
							l.hold or l.clip_track or l.kind == "trail",
							entry.name .. "/" .. l.id .. " stops inside a loop"
						)
					end
				end
			end
		end)

		test(
			id .. ": every beat shows a modelled prop, clips as long as their beat, nothing pops out of sight",
			function()
				local clips = {}
				for _, entry in Logic.beatList(profile) do
					local beat = entry.beat
					for _, l in beat.layers do
						if l.kind == "mesh" then
							usedMesh[l.mesh] = true
						end
					end
					if entry.name == "fire" or not own then
						continue
					end
					expect(beat.clip and not clips[beat.clip], entry.name .. " has its own clip")
					clips[beat.clip] = true
					local clip = PropBuild.get(beat.clip)
					expectEq(Sampler.validate(clip), nil, beat.clip)
					if not beat.loop and entry.name ~= "flight" then
						expect(Sampler.duration(clip) <= beat.dur_ms / 1000 + 1e-3, beat.clip .. " outlives its beat")
					end
					expect(next(Logic.clipTracks(beat, "Low", false)) ~= nil, beat.clip .. " shows a prop on Low")
					for _, l in beat.layers do
						if l.kind ~= "mesh" then
							continue
						end
						expect(PropMeshes[l.mesh], l.mesh .. " is a prop mesh")
						local last = Sampler.sample(clip, l.clip_track, Sampler.duration(clip))
						if clip.Loop then
							local px, py, pz = last.px, last.py, last.pz
							local first = Sampler.sample(clip, l.clip_track, 0)
							expect(
								math.abs(first.px - px) + math.abs(first.py - py) + math.abs(first.pz - pz) < 1e-6,
								beat.clip .. "." .. l.clip_track .. " loop closes"
							)
						elseif entry.name ~= "flight" then
							expect(last.alpha < 1e-6, beat.clip .. "." .. l.clip_track .. " fades out")
						end
					end
				end
			end
		)

		test(id .. ": every move beat exists and is routed", function()
			local def, moves = Movesets.Dice[id], {}
			for _, list in { def.moves, def.capstone.moves } do
				for _, m in list do
					moves[m.id] = true
				end
			end
			local routed = {}
			for move, steps in DiceMoves.MAP[id] do
				expect(moves[move], "DiceMoves names the unknown move " .. move)
				for _, step in steps do
					routed[step.idx] = true
					if step.boss then
						routed[step.boss] = true
					end
				end
			end
			for move, list in profile.moveBeats do
				expect(moves[move], "unknown move " .. move)
				for _, i in list do
					expect(profile.beats.ability[i], move .. ": no ability beat " .. i)
					expect(
						routed[i] or (DiceMoves.SKIPPED[id] and DiceMoves.SKIPPED[id][i]),
						("%s: beat %d is never played"):format(move, i)
					)
				end
			end
		end)
	end
end

test("every uploaded prop mesh is used by a die, a boss or a drop cutscene", function()
	local bosses = ""
	for path, source in __sources do
		if path:find("/Effects/Boss/", 1, true) or path:find("RaidDropData", 1, true) then
			bosses ..= source
		end
	end
	for mesh in PropMeshes do
		expect(usedMesh[mesh] or bosses:find(`"{mesh}"`, 1, true), mesh .. " is never shown")
	end
end)

test("only Mythic and Secret light the floor", function()
	expect(IdleRegistry.POOL_MULT.M and IdleRegistry.POOL_MULT.S and not IdleRegistry.POOL_MULT.L)
end)
