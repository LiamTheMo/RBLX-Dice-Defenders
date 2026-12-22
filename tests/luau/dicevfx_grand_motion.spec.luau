-- High rarity geometry is additive. Validate actual authored clips and their
-- reduced-cost particle paths separately from the live renderer.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Logic = require(Dice.DiceVfxLogic)
local Motion = require(Dice.GrandMotion)
local Sampler = require(Dice.FxAnimLogic)
local LayerFx = require(Dice.LayerFxLogic)
local Quality = require(Dice.Quality)

local highlights = {
	L01 = "apex_impact",
	L02 = "collapse_hellfire",
	L03 = "eclipse_rain",
	L04 = "fullbeam",
	L05 = "rampage_slam",
	L06 = "outofbody_orbit",
	L07 = "realm_close",
	L08 = "verdict_slam",
	M01 = "roar_crown",
	M02 = "dawn_corona",
	M03 = "overdrive",
	M04 = "collapse_crush",
	S01 = "abduct_beams",
	S02 = "shrine_cross",
	S03 = "muster_army",
	S04 = "crimsonvow_strike",
}

for id, highlight in highlights do
	test(id .. " motion tracks resolve, fade, fit their beat and keep the low-cost path", function()
		local profile = require(Dice.Profiles[id])
		local prefix = id .. "_grand_"
		local seen = {}
		for _, entry in Logic.beatList(profile) do
			local b = entry.beat
			if not b.clip or b.clip:sub(1, #prefix) ~= prefix then
				continue
			end
			local clip = Motion.get(b.clip)
			expect(clip and not b.loop and not clip.Loop, b.clip)
			expectEq(Sampler.validate(clip), nil, b.clip)
			expectEq(Sampler.duration(clip), b.dur_ms / 1000, b.clip)
			expect(not seen[b.clip], "duplicate " .. b.clip)
			seen[b.clip] = true
			local tracks = Logic.clipTracks(b, "Full", false)
			local first = b.dur_ms
			for _, l in b.layers do
				if not l.clip_track then
					first = math.min(first, l.start_ms)
				end
			end
			local count = 0
			for _, l in b.layers do
				if not l.clip_track then
					continue
				end
				count += 1
				expectEq(l.start_ms, first, "preserve the underlying attack onset")
				expectEq(l.tier, "full")
				local name = l.clip_track
				expect(tracks[name] and clip.Tracks[name], b.clip .. "." .. name)
				local start = Sampler.sample(clip, name, 0)
				local mid = Sampler.sample(clip, name, clip.Duration * 0.64)
				local finish = Sampler.sample(clip, name, clip.Duration)
				expectEq(start.alpha, 0)
				expect(mid.alpha > 0 and mid.alpha <= 1 and mid.sx > 0, b.clip)
				expectEq(finish.alpha, 0)
				expect(math.abs(mid.qw ^ 2 + mid.qx ^ 2 + mid.qy ^ 2 + mid.qz ^ 2 - 1) < 1e-4, "unit rotation")
			end
			expect(count > 0 and count <= 3, b.clip .. " part count")
			if entry.name == "flight" then
				expect(math.abs(LayerFx.clipSpeed(clip, 0.23) * 0.23 - clip.Duration) < 1e-6)
				expect(Logic.toTravel(b, "Low", true) ~= nil)
			else
				for _, q in Quality.TIERS do
					expect(#Logic.toPhase(b, q, true).timeline > 0, b.clip .. " has a particle fallback on " .. q)
				end
			end
		end
		for _, name in { "summon", "merge", "flight", "hit_normal", "hit_heavy", "hit_boss", highlight } do
			expect(seen[prefix .. name], "missing " .. name)
		end
		local flare = profile.beats.idle.flare
		if flare then
			for _, l in Logic.flareBeat(profile, flare).layers do
				expect(l.texture ~= "FxTex_SoftGlow" and l.texture ~= "FxTex_HardGlow", "no additive glow disc")
				expect(math.max(l.size_studs[1], l.size_start or 0) <= 8, "idle pulse within two die widths")
			end
		end
	end)
end

test("lane streaks follow local forward, through the caster's aimed frame", function()
	for _, key in
		{
			"L03_grand_reach",
			"L04_grand_train",
			"L04_grand_fullbeam",
			"M02_grand_step",
			"M03_grand_lane",
			"S02_grand_arrow",
			"S03_grand_chainbolt",
			"S04_grand_flyingblade",
		}
	do
		local clip = Motion.get(key)
		local a = Sampler.sample(clip, "accent_1", 0.20 * clip.Duration)
		local b = Sampler.sample(clip, "accent_1", 0.75 * clip.Duration)
		expect(math.abs(b.px) < 0.001 and b.pz < a.pz and a.pz < 0, key)
	end
end)
