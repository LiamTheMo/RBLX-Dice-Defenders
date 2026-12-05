-- Schema-2 die profiles: every profile validates (schema, mesh/texture keys, caps on Full/Low/Reduced), layer ids match the
-- die's study.json (extra ids listed per die), clip keys and clip_track names exist in the generated ClipData.
-- Not covered (needs Studio): how the beats look.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxMeshes = require(Effects.FxMeshes)

-- die -> { study layer ids (study.json), extra ids }
local STUDY = {
	C01 = {
		ids = "idle_glow fire_crack fire_dust flight_core flight_dust_stream flight_shed hit_flash hit_core hit_sparks proc_chip proc_badge status_crack_mark merge_ring merge_sparks summon_smoke_dust summon_chip",
		extra = "fire_halo proc_chip_b hit_flash_heavy hit_core_heavy hit_sparks_heavy hit_flash_boss hit_core_boss hit_sparks_boss", -- chip b: own clip track; hit variants: ids are unique per die
	},
}

local function each(profile, f)
	for _, entry in Logic.beatList(profile) do
		f(entry.name, entry.beat)
	end
end

for id, study in STUDY do
	local profile = require(Effects.Dice.Profiles[id])
	local clips = require(Effects.Dice.ClipData[id])

	test(id .. ": validates on every tier", function()
		expectEq(Logic.validate(id, profile), nil)
	end)

	test(id .. ": layer ids = study ids (+ declared extras), none missing", function()
		local want = {}
		for w in (study.ids .. " " .. study.extra):gmatch("%S+") do
			want[w] = true
		end
		local seen = {}
		each(profile, function(_, beat)
			for _, l in beat.layers do
				expect(want[l.id], "unexpected layer id " .. l.id)
				seen[l.id] = true
			end
		end)
		for w in pairs(want) do
			expect(seen[w], "study layer missing: " .. w)
		end
	end)

	test(id .. ": mesh keys exist, clips and tracks exist", function()
		each(profile, function(name, beat)
			if beat.clip then
				expect(clips[beat.clip], name .. ": no clip " .. beat.clip)
			end
			for _, l in beat.layers do
				if l.mesh then
					expect(FxMeshes[l.mesh], name .. ": mesh " .. l.mesh)
				end
				if l.clip_track then
					expect(clips[beat.clip].Tracks[l.clip_track], name .. ": track " .. l.clip_track)
				end
			end
		end)
	end)
end
