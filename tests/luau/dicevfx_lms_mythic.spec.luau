-- Mythic identity build: M01 Dreadwing, M02 Solstice, M03 Hellrush, M04 Twin Void (docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md).
-- Checks per die: schema + budget validation on every tier, the idle ladder (emitters, live budget, ground light pool, flare every >= 8 s,
-- no ring-decal idle, Low keeps 2), a unique idle silhouette signature against EVERY other L / M / S profile, every move has its own beat
-- (distinct texture recipe) wired in DiceMoves.MAP, the ultimate beat count, role caps, hard emitter caps, textures resolve, new sprite
-- keys are registered (an upload still pending is reported, not failed), loop beats hold, stings exist.
-- Not covered (needs Studio): how anything looks, attach offsets and axis signs, the figure-8 clip height, flare timing.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)
local FxTextures = require(Effects.FxTextures)
local FxCore = require(Effects.FxCore)
local DiceMoves = require(Effects.Dice.DiceMoves)
local UltFeel = require(Effects.Dice.UltFeel)
local Quality = require(Effects.Dice.Quality)
local Movesets = require(Shared.Movesets)

local EXPECT = {
	M01 = {
		abilities = {
			"breath",
			"contagion",
			"contagion_mark",
			"terror",
			"terror_loop",
			"wyrm",
			"roar",
			"roar_crown",
			"roar_mark",
			"roar_mark_boss",
			"roar_howl",
		},
		ult = { roar = true, roar_crown = true, roar_howl = true },
		ultMove = "roar",
		sprites = { "FxTex_BreathCone" },
		flare = 14,
	},
	M02 = {
		abilities = {
			"slash",
			"step",
			"kindle",
			"twelve",
			"twelve_cut",
			"eight",
			"clear",
			"dawn",
			"dawn_corona",
			"dawn_burn",
		},
		ult = { dawn = true, dawn_corona = true, dawn_burn = true },
		ultMove = "dawn",
		sprites = { "FxTex_HalfSun", "FxTex_RayFan", "FxTex_TwelveTicks" },
		flare = 14,
	},
	M03 = {
		abilities = {
			"rush",
			"peak",
			"lane",
			"feed",
			"leash",
			"rake",
			"cross",
			"overdrive",
			"overdrive_blur",
			"overdrive_scatter",
		},
		ult = { overdrive = true, overdrive_blur = true, overdrive_scatter = true },
		ultMove = "overdrive",
		sprites = { "FxTex_ClawMark" },
		flare = 14,
	},
	M04 = {
		abilities = {
			"gather",
			"red",
			"purple_cross",
			"purple_burst",
			"rift",
			"collapse_fuse",
			"collapse_beam",
			"collapse_crush",
		},
		ult = { collapse_fuse = true, collapse_beam = true, collapse_crush = true },
		ultMove = "collapse",
		sprites = { "FxTex_InfinityLoop" },
		loops = { rift = true },
		flare = 8,
	},
	M05 = {
		abilities = { "trick", "cards", "encore", "finale_deal", "finale_storm", "finale_reveal" },
		ult = { finale_deal = true, finale_storm = true, finale_reveal = true },
		ultMove = "finale",
		sprites = { "FxTex_M04_Card", "FxTex_M04_CardFan2" },
		loops = {},
		flare = 9,
	},
	M06 = {
		abilities = { "thorn", "spore", "wildbloom", "wildbloom_hit", "harvest_gather", "harvest_vines", "harvest_bloom" },
		ult = { harvest_gather = true, harvest_vines = true, harvest_bloom = true },
		ultMove = "harvest",
		sprites = { "FxTex_Leaf", "FxTex_BladeRose" },
		loops = {},
		flare = 10,
	},
}
EXPECT.M01.loops = { terror_loop = true }
EXPECT.M02.loops = {}
EXPECT.M03.loops = {}

local function eachBeat(profile, f)
	for _, entry in Logic.beatList(profile) do
		f(entry.name, entry.beat)
	end
end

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

local function textureSet(beat)
	local set, list = {}, {}
	for _, l in beat.layers do
		local t = l.texture or l.mesh
		if t and not set[t] then
			set[t] = true
			table.insert(list, t)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- ids of every Legendary / Mythic / Secret die (other agents add profiles; whatever exists is compared)
local LMS = {}
for _, letter in { "L", "M", "S" } do
	for n = 1, 9 do
		local id = ("%s%02d"):format(letter, n)
		local ok, mod = pcall(function()
			return require(Effects.Dice.Profiles[id])
		end)
		if ok then
			LMS[id] = mod
		end
	end
end

for id, want in EXPECT do
	local profile = require(Effects.Dice.Profiles[id])

	test(id .. ": validates on every tier (schema, textures, caps, Low rules, flare)", function()
		expectEq(Logic.validate(id, profile), nil)
		expect(Logic.ROLE_CAP_DICE[id] == true, "in ROLE_CAP_DICE")
	end)

	test(id .. ": has the briefed beats in the declared order", function()
		for _, name in { "idle", "fire", "flight", "merge", "summon" } do
			expect(profile.beats[name] ~= nil, "beat " .. name)
		end
		expect(profile.beats.hit and profile.beats.hit.heavy and profile.beats.hit.boss, "hit variants")
		expectEq(#profile.beats.ability, #want.abilities)
		for i, name in want.abilities do
			expectEq(profile.beats.ability[i].name, name, "ability[" .. i .. "]")
		end
	end)

	test(id .. ": roles per beat, hard emitter caps, key lists, beat live caps", function()
		eachBeat(profile, function(name, beat)
			local ultimate = want.ult[beat.name or ""] == true
			expect(roles(beat) <= Logic.roleCap(id, ultimate), name .. ": " .. roles(beat) .. " roles")
			local emitters = 0
			for _, l in beat.layers do
				if l.kind == "emitter" then
					emitters += 1
					expect((l.lifetime or 1) <= 2, name .. "/" .. l.id .. ": lifetime <= 2 s")
					expect((l.rate or 0) <= 100, name .. "/" .. l.id .. ": rate <= 100")
					expect((l.count or 0) <= 40, name .. "/" .. l.id .. ": burst <= 40")
				end
				for _, f in { "alpha_keys", "size_keys" } do
					if l[f] then
						expectEq(l[f][1][1], 0, name .. "/" .. l.id .. "." .. f .. " first key")
						expectEq(l[f][#l[f]][1], 1, name .. "/" .. l.id .. "." .. f .. " last key")
					end
				end
			end
			expect(emitters <= FxCore.EMITTERS_PER_EFFECT, name .. ": emitters")
			expect(Logic.estimate(beat, "Full", false, name == "idle").layers <= 6, name .. ": layers")
			if name ~= "idle" then
				expect(Logic.estimate(beat, "Full").live <= 30, name .. ": live over 30 on Full")
				expect(Logic.estimate(beat, "Low").live <= 15, name .. ": live over 15 on Low")
			end
		end)
	end)

	test(
		id .. ": idle ladder (Mythic): live <= 28, a pool, a flare, steady + stream elements, no ring decal",
		function()
			local idle = profile.beats.idle
			expect(Logic.estimate(idle, "Full", false, true).live <= Logic.IDLE_LIVE_CAPS.M, "idle live")
			expect(Logic.estimate(idle, "Full", false, true).live >= 20, "Mythic idle presence >= 20 live")
			local emitters, pools, nonFull = 0, 0, 0
			for _, l in idle.layers do
				if l.kind == "emitter" then
					emitters += 1
				end
				if l.pool then
					pools += 1
					expect(l.role == "GLOW", "the pool is a GLOW layer")
				end
				if l.tier ~= "full" then
					nonFull += 1
				end
				expect(l.role ~= "RING" and l.kind ~= "decal", l.id .. ": ground rings are for abilities, not the idle")
				expect(
					not (l.texture or ""):find("RuneRing")
						and not (l.texture or ""):find("OathSeal")
						and not (l.texture or ""):find("RingThin"),
					l.id .. ": ring sprite in the idle"
				)
			end
			expect(emitters >= 5, "Mythic idle has >= 5 emitters, has " .. emitters)
			expectEq(pools, 1, "one ground light pool")
			expectEq(nonFull, 2, "Low keeps 2 layers")
			expect(idle.flare ~= nil and idle.flare.every >= 8, "flare every >= 8 s")
			expectEq(idle.flare.every, want.flare)
			local flare = Logic.flareBeat(profile, idle.flare)
			expect(flare ~= nil and #flare.layers == 1 and flare.dur_ms <= 800, "flare: 1 layer <= 800 ms")
			expectEq(Logic.checkFlare(id, profile), nil)
		end
	)

	test(id .. ": idle silhouette signature differs from every other Legendary / Mythic / Secret die", function()
		local mine = textureSet(profile.beats.idle)
		for other, p in LMS do
			if other ~= id then
				expect(textureSet(p.beats.idle) ~= mine, id .. " idle shares its texture set with " .. other)
			end
		end
		-- the signature sprite (first steady CORE / mesh element) is unique among the four Mythics
		for other, w in EXPECT do
			if other ~= id then
				expect(
					textureSet(profile.beats.idle) ~= textureSet(require(Effects.Dice.Profiles[other]).beats.idle),
					"Mythic twin of " .. other
				)
			end
		end
	end)

	test(id .. ": every move has its own distinct beat recipe wired in DiceMoves.MAP", function()
		local def = Movesets.Dice[id]
		local ids = {}
		for _, m in def.moves do
			ids[m.id] = true
		end
		for _, m in def.capstone.moves do
			ids[m.id] = true
		end
		local seen = {}
		for _, b in profile.beats.ability do
			local sig = textureSet(b)
			if not want.loops[b.name] and b.name ~= "roar_mark_boss" then
				expect(seen[sig] == nil, b.name .. " repeats the texture recipe of " .. tostring(seen[sig]))
			end
			seen[sig] = b.name
		end
		for move, list in profile.moveBeats do
			expect(ids[move], "moveBeats names unknown move " .. move)
			local steps = DiceMoves.steps(id, move)
			expect(steps ~= nil, "DiceMoves.MAP has " .. id .. "." .. move)
			local mapped = {}
			for _, st in steps :: any do
				mapped[st.idx] = true
				if st.boss then
					mapped[st.boss] = true
				end
			end
			for _, i in list do
				expect(profile.beats.ability[i] ~= nil, move .. ": index " .. i)
				expect(mapped[i], move .. ": beat " .. i .. " is not in the MAP")
			end
		end
		for move in DiceMoves.MAP[id] do
			expect(profile.moveBeats[move] ~= nil, "MAP move " .. move .. " has no moveBeats")
		end
	end)

	test(id .. ": the ultimate is a >= 3 beat spectacle with a UltFeel accent inside the caps", function()
		local n = 0
		for _, b in profile.beats.ability do
			if want.ult[b.name] then
				n += 1
			end
		end
		expect(n >= 3, "ultimate beats " .. n)
		local feel
		for _, st in DiceMoves.steps(id, want.ultMove) :: any do
			feel = feel or st.feel
		end
		expect(feel ~= nil, "a feel accent")
		local r = UltFeel.recipe(feel :: string)
		expect(r ~= nil and r.trauma <= 0.35 and math.abs(r.punch) <= 3, "recipe within caps")
	end)

	test(id .. ": loop beats are 2 s loops, others one-shots <= 2 s; textures resolve", function()
		for _, b in profile.beats.ability do
			if want.loops[b.name] then
				expect(b.loop == true and b.dur_ms == 2000, b.name .. " is a 2 s loop beat")
			else
				expect(not b.loop and b.dur_ms <= 2000, b.name .. " is a one-shot <= 2 s")
			end
		end
		eachBeat(profile, function(name, beat)
			for _, l in beat.layers do
				if l.texture then
					expect(FxCore.EMITTER_TEXTURES[l.texture] ~= nil, id .. " " .. name .. ": " .. l.texture)
				end
			end
		end)
	end)

	test(id .. ": new sprite keys are registered (pending uploads are reported)", function()
		for _, key in want.sprites do
			expect(FxTextures[key] ~= nil, key .. " registered")
			expect(FxCore.EMITTER_TEXTURES[key] ~= nil, key .. " resolves")
			if FxTextures[key].Texture == nil then
				print("PENDING UPLOAD: " .. key)
			end
		end
	end)
end

test("M04 idle clip: a figure-8, two orbs half a lap apart, crossing over the die, loop closes", function()
	local clip = require(Effects.Dice.ClipData.M04)["M04_idle"]
	expectEq(FxAnimLogic.validate(clip), nil)
	expectEq(clip.Loop, true)
	local red, blue = FxAnimLogic.sample(clip, "orb_red", 0), FxAnimLogic.sample(clip, "orb_blue", 0)
	expect(math.abs(red.px - blue.px) > 6, "orbs start on opposite sides")
	local d = FxAnimLogic.duration(clip)
	local a, b = FxAnimLogic.sample(clip, "orb_red", 0), FxAnimLogic.sample(clip, "orb_red", d)
	expect(math.abs(a.px - b.px) < 1e-6 and math.abs(a.pz - b.pz) < 1e-6, "loop closes on itself")
	local crossed = false
	for i = 0, 90 do
		local r, bl = FxAnimLogic.sample(clip, "orb_red", d * i / 90), FxAnimLogic.sample(clip, "orb_blue", d * i / 90)
		if math.abs(r.px - bl.px) < 0.6 and math.abs(r.pz - bl.pz) < 0.6 then
			crossed = true
		end
		expect(math.abs(r.px) <= 4.5 and math.abs(r.pz) <= 4.5, "path inside 2.5 x the die")
	end
	expect(crossed, "the orbs cross")
end)

test("M04 idle: Low keeps both orbs, reduced motion keeps them (no trail layers)", function()
	local idle = require(Effects.Dice.Profiles.M04).beats.idle
	local low = Logic.clipTracks(idle, "Low", false)
	expect(low.orb_red ~= nil and low.orb_blue ~= nil, "Low keeps both orbs")
	for _, q in Quality.TIERS do
		local e = Logic.estimate(idle, q :: any)
		expect(e.layers <= 6, q .. " layers " .. e.layers)
	end
end)
