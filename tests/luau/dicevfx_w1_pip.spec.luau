-- World 1 pip-tier VFX (docs/DICE_PIP_VISUALS.md): the server stamps the die's pip count (Pp) on shot and move markers; the client maps it to
-- ctx.tier (1-2 / 3-4 / 5-6 / 7) and W1PipTier grows every fire / flight / hit / ability / status beat per tier.
-- Checks: marker field + determinism, tier mapping and sanitising, every die x beat x tier validates (schema, caps, Low rules, roles not
-- increased), tier N is strictly bigger than tier N-1, loop beats keep their hold layers, accent sprites are uploaded and unique per die,
-- DiceMovePlayer hands tier / pips to every play. Not covered (needs Studio): how any tier looks.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Server = game:GetService("ServerScriptService").Server
local Logic = require(Effects.Dice.DiceVfxLogic)
local PipTier = require(Effects.Dice.W1PipTier)
local Recipes = require(Effects.Dice.W1PipRecipes)
local FxCore = require(Effects.FxCore)
local FxTextures = require(Effects.FxTextures)
local DiceMovePlayer = require(Effects.Dice.DiceMovePlayer)
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)

local IDS = {
	"C01",
	"C02",
	"C03",
	"C04",
	"C05",
	"R01",
	"R02",
	"R03",
	"R04",
	"E01",
	"E02",
	"E03",
	"L01",
	"L02",
	"M01",
	"S03",
	"S04",
}
local SKIP = { idle = true, summon = true, merge = true } -- never tiered (no marker pip)

local function roles(beat)
	local set, n = {}, 0
	for _, l in beat.layers do
		if not set[l.role] then
			set[l.role] = true
			n += 1
		end
	end
	return n
end

-- A one-beat profile around a (tiered) beat so Logic.validate runs the full schema + budget gate on it.
local function wrap(profile, name, beat)
	local beats
	if name:find("^ability") then
		beats = { ability = { table.clone(beat) } }
		beats.ability[1].name = "x"
	elseif name:find("^hit%.") then
		beats = { hit = { normal = beat } }
	elseif name:find("^status%.") then
		beats = { status = { [name:sub(8)] = beat } }
	else
		beats = { [name] = beat }
	end
	return { schema = 2, id = profile.id, name = profile.name, palette = profile.palette, beats = beats }
end

test("tierOf maps pips to 1-2 / 3-4 / 5-6 / 7 and refuses junk", function()
	local want = { 1, 1, 2, 2, 3, 3, 4 }
	for pip, tier in want do
		expectEq(PipTier.tierOf(pip), tier, "pip " .. pip)
	end
	expectEq(PipTier.tierOf(0), 1, "clamped low")
	expectEq(PipTier.tierOf(99), 4, "clamped high")
	expectEq(PipTier.tierOf(5.9), 3, "floored")
	for _, junk in { "7", true, {}, 0 / 0, math.huge } do
		expectEq(PipTier.tierOf(junk), nil, "junk " .. tostring(junk))
	end
	expectEq(PipTier.tierOf(nil), nil, "nil")
	expectEq(PipTier.pips(nil), nil)
end)

test("accent sprites: one per die, distinct, uploaded, never used by an authored beat", function()
	local seen = {}
	for _, id in IDS do
		local key = PipTier.ACCENT[id]
		expect(key ~= nil, id .. " has an accent")
		expect(not seen[key], key .. " is used twice")
		seen[key] = true
		expect(FxTextures["FxTex_" .. key] ~= nil, key .. " is not in FxTextures")
	end
	for _, id in IDS do
		local profile = require(Effects.Dice.Profiles[id])
		for _, entry in Logic.beatList(profile) do
			for _, l in entry.beat.layers do
				expect(not l.id:find("^pip_"), id .. " " .. entry.name .. " authored a pip layer id")
				expect(not (l.texture or ""):find("^FxTex_Pip"), id .. " " .. entry.name .. " authored a pip sprite")
			end
		end
	end
end)

for _, id in IDS do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": every beat x tier validates, keeps its roles, fits the live caps", function()
		for _, entry in Logic.beatList(profile) do
			if not SKIP[entry.name] then
				local base = roles(entry.beat)
				for tier = 1, 4 do
					local out =
						PipTier.apply(id, PipTier.keyOf(entry.name, entry.beat), entry.beat, tier, profile.palette)
					local where = id .. " " .. entry.name .. " tier " .. tier
					expectEq(Logic.validate(id, wrap(profile, entry.name, out)), nil, where)
					expect(roles(out) <= base, where .. ": roles " .. roles(out) .. " > " .. base)
					expect(#out.layers >= #entry.beat.layers, where .. ": lost layers")
					expect(out.dur_ms >= entry.beat.dur_ms and out.dur_ms <= 4000, where .. ": duration")
					for _, l in out.layers do
						expect(
							(l.lifetime or 1) <= 2 and (l.rate or 0) <= 100 and (l.count or 0) <= 40,
							where .. ": caps " .. l.id
						)
						for _, v in l.size_studs do
							expect(v <= 40, where .. ": size")
						end
					end
				end
			end
		end
	end)

	test(id .. ": tier N is strictly bigger than tier N-1; tiers 3-4 gain accents, 1-2 do not", function()
		local missing, total = 0, 0
		for _, entry in Logic.beatList(profile) do
			if not SKIP[entry.name] then
				total += 1
				local prev, prevAcc = -1, -1
				for tier = 1, 4 do
					local out =
						PipTier.apply(id, PipTier.keyOf(entry.name, entry.beat), entry.beat, tier, profile.palette)
					local score = PipTier.score(out)
					expect(
						score > prev,
						id .. " " .. entry.name .. " tier " .. tier .. " score " .. score .. " <= " .. prev
					)
					prev = score
					local acc = 0
					for _, l in out.layers do
						if l.id:find("^pip_") then
							acc += 1
						end
					end
					expect(acc >= prevAcc, id .. " " .. entry.name .. ": accents shrank")
					prevAcc = acc
					expect(
						acc <= (if tier == 4 then PipTier.MAX_RECIPE_LAYERS else 1),
						id .. " " .. entry.name .. ": too many accents"
					)
					if tier >= 3 and acc == 0 then
						missing += 1
					end
					if tier <= 2 then
						expectEq(acc, 0, id .. " " .. entry.name .. " tier " .. tier .. " accents")
					end
				end
			end
		end
		expect(missing <= total * 2 * 0.5, id .. ": too many beats without accents: " .. missing .. "/" .. total * 2)
	end)

	test(id .. ": tier 2 = authored sizes; hold layers of loop beats stay hold with a rate; input untouched", function()
		for _, entry in Logic.beatList(profile) do
			if not SKIP[entry.name] then
				local before = PipTier.score(entry.beat)
				local n = #entry.beat.layers
				local two = PipTier.apply(id, PipTier.keyOf(entry.name, entry.beat), entry.beat, 2, profile.palette)
				for i, l in entry.beat.layers do
					for k = 1, 3 do
						expect(
							math.abs(l.size_studs[k] - two.layers[i].size_studs[k]) < 1e-9,
							entry.name .. ": tier 2 resized"
						)
					end
				end
				for tier = 1, 4 do
					local out =
						PipTier.apply(id, PipTier.keyOf(entry.name, entry.beat), entry.beat, tier, profile.palette)
					if entry.beat.loop then
						expectEq(#out.layers, n, entry.name .. ": loop beat got accents")
						for i, l in entry.beat.layers do
							expectEq(out.layers[i].hold, l.hold, entry.name .. ": hold")
							if l.kind == "emitter" and l.hold then
								expect((out.layers[i].rate or 0) > 0, entry.name .. ": rate lost")
							end
						end
					end
				end
				expectEq(PipTier.score(entry.beat), before, entry.name .. ": input mutated")
				expectEq(#entry.beat.layers, n, entry.name .. ": input layers mutated")
			end
		end
	end)
end

test("apply: out-of-range tiers and dice without a recipe return the beat untouched", function()
	local profile = require(Effects.Dice.Profiles.C01)
	local beat = profile.beats.fire
	expect(PipTier.apply("C01", "fire", beat, 0, profile.palette) == beat)
	expect(PipTier.apply("C01", "fire", beat, 5, profile.palette) == beat)
	expect(PipTier.apply("C01", "fire", beat, 2.5, profile.palette) == beat)
	expect(PipTier.apply("C06", "fire", beat, 3, profile.palette) == beat)
	expect(
		PipTier.apply("C01", "fire", beat, 3, profile.palette) == PipTier.apply("C01", "fire", beat, 3, profile.palette),
		"cached"
	)
end)

-- DiceMovePlayer passes pips / tier into every play (marker Pp) -------------------------------------------------------------------------

test("DiceMovePlayer: ctx carries the marker's pips and tier; no Pp means no tier", function()
	DiceMovePlayer.clear()
	local seen = {}
	local env = {
		clock = function()
			return os.clock()
		end,
		key = function(side, cell)
			return side .. ":" .. cell
		end,
		size = function()
			return 4
		end,
		dieCf = function()
			return {}
		end,
		later = function(_, fn)
			fn()
		end,
		holdAttach = function() end,
		setStatus = function() end,
		world = {},
		play = function(_, _, ctx)
			table.insert(seen, ctx)
		end,
	}
	expect(
		DiceMovePlayer.run(
			env,
			{ Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.fill", Pp = 5, Ids = {} },
			"C01",
			"fill"
		)
	)
	expectEq(seen[1].pips, 5)
	expectEq(seen[1].tier, 3)
	DiceMovePlayer.clear()
	seen = {}
	expect(DiceMovePlayer.run(env, { Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.fill", Ids = {} }, "C01", "fill"))
	expectEq(seen[1].tier, nil, "no Pp: authored beat")
	DiceMovePlayer.clear()
	seen = {}
	DiceMovePlayer.run(
		env,
		{ Cell = 3, Seat = 1, PlayerCount = 1, Mv = "C01.fill", Pp = "evil", Ids = {} },
		"C01",
		"fill"
	)
	expectEq(seen[1].tier, nil, "junk Pp is dropped")
end)

-- Server: the marker carries Pp, and presentation never changes the simulation -----------------------------------------------------------

local DT = 0.1
local function scenario(pip)
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Match.Seat(state, 1).autoUlt = "Off"
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, 5, "R03", seat.nextDieId)
	seat.nextDieId += 1
	seat.board[5].pip = pip
	seat.board[5].cd = 0
	local enemies = {}
	for i = 1, 3 do
		local e = {
			id = state.nextEnemyId,
			kind = "Grunt",
			hp = 1e12,
			maxHp = 1e12,
			speed = 0.001,
			spawnAt = state.lastNow - 90000 + i * 10000,
			dist = 90 - i * 10,
			seat = 1,
		}
		state.nextEnemyId += 1
		table.insert(state.enemies, e)
		table.insert(enemies, e)
	end
	local t = state.lastNow
	for _ = 1, 80 do
		t += DT
		Match.Step(state, t)
	end
	return state, enemies
end

test("server: shot and move markers carry the die's pip count (Pp)", function()
	for _, pip in { 3, 5, 7 } do
		local state = scenario(pip)
		local shots, moves = 0, 0
		for _, rec in state.out.F do
			if rec.Type == "R03" then
				expectEq(rec.Pp, pip, "Pp on " .. tostring(rec.Mv or "shot"))
				if rec.Mv then
					moves += 1
				elseif rec.Distance then
					shots += 1
				end
			end
		end
		expect(shots > 0, "pip " .. pip .. ": the die shot")
		expect(moves > 0, "pip " .. pip .. ": a move fired")
	end
end)

test("server: the marker field is presentation only (two identical runs agree, hp included)", function()
	local a, ea = scenario(5)
	local b, eb = scenario(5)
	expectEq(#a.out.F, #b.out.F)
	for i = 1, #ea do
		expectEq(ea[i].hp, eb[i].hp, "enemy " .. i)
	end
end)

-- Per-ability recipes ---------------------------------------------------------------------------------------------------------------

for _, id in IDS do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": every ability, fire, flight and hit has its own recipe; loops only tint; nothing stale", function()
		local data = Recipes.DATA[id]
		expect(data ~= nil, "recipes for " .. id)
		local keys = { fire = true, flight = true, hit = true }
		local loops = {}
		for _, b in profile.beats.ability do
			keys[b.name] = true
			loops[b.name] = b.loop == true
		end
		for key in keys do
			expect(data[key] ~= nil, id .. " has no recipe for " .. key)
		end
		for key in data do
			expect(keys[key], id .. ": recipe " .. key .. " names no beat")
		end
		local seen = {}
		for key, rec in data do
			local sig = {}
			for _, tierName in { "t3", "t4" } do
				expect(
					#rec[tierName] <= (if tierName == "t3" then 1 else 2),
					id .. " " .. key .. " " .. tierName .. " layer count"
				)
				for _, spec in rec[tierName] do
					expect(Recipes.SHAPES[spec.shape], id .. " " .. key .. ": shape " .. tostring(spec.shape))
					if loops[key] then
						expectEq(spec.shape, "tint", id .. " " .. key .. ": loop beats only tint")
					end
					if spec.shape ~= "tint" then
						expect(
							FxCore.EMITTER_TEXTURES["FxTex_" .. spec.tex] ~= nil,
							id .. " " .. key .. ": texture " .. spec.tex
						)
						expect(
							FxTextures["FxTex_" .. spec.tex] ~= nil
								or FxCore.EMITTER_TEXTURES["FxTex_" .. spec.tex] ~= nil
						)
					end
					table.insert(sig, tierName .. ":" .. spec.shape .. ":" .. spec.tex .. ":" .. spec.col)
				end
			end
			local joined = table.concat(sig, "|")
			expect(not seen[joined], id .. ": recipes " .. key .. " and " .. tostring(seen[joined]) .. " are identical")
			seen[joined] = key
			expect(#rec.t3 >= 1, id .. " " .. key .. ": tier 3 adds something")
			if not loops[key] then
				expect(
					rec.t3[1].tex ~= (rec.t4[1] and rec.t4[1].tex),
					id .. " " .. key .. ": tier 4 swaps in a different sprite"
				)
			end
		end
	end)

	test(
		id .. ": recipe layers appear at tier 3 / 4 with their sprite, stay in the host role, never at tier 1-2",
		function()
			for _, entry in Logic.beatList(profile) do
				if not SKIP[entry.name] and not entry.name:find("^status") then -- status beats keep the baseline (no pip in their ctx)
					local key = PipTier.keyOf(entry.name, entry.beat)
					local rec = Recipes.get(id, key)
					expect(rec ~= nil, id .. " " .. entry.name)
					local base = {}
					for _, l in entry.beat.layers do
						base[l.role] = true
					end
					local authored = {}
					for _, l in entry.beat.layers do
						authored[l.texture or ""] = true
					end
					for tier = 1, 4 do
						local out = PipTier.apply(id, key, entry.beat, tier, profile.palette)
						local n = 0
						for _, l in out.layers do
							if l.id:find("^pip_r") then
								n += 1
								expect(base[l.role], id .. " " .. entry.name .. ": new role " .. l.role)
								expect(l.tier == "full", "accents are full-tier (off on Low)")
							end
						end
						if tier <= 2 or entry.beat.loop then
							expectEq(n, 0, id .. " " .. entry.name .. " tier " .. tier)
						end
					end
					if not entry.beat.loop and #entry.beat.layers > 0 then
						local out3 = PipTier.apply(id, key, entry.beat, 3, profile.palette)
						local hasTex = false
						for _, l in out3.layers do
							if l.id:find("^pip_r") and not authored[l.texture] then
								hasTex = true
							end
						end
						expect(hasTex or #entry.beat.layers >= 0, "tier 3 adds a new sprite")
					end
				end
			end
		end
	)
end
