-- World 1 grand dice: every continuously-live layer of an idle / loop beat must carry hold = true (mesh / beam / highlight layers
-- stop after their window otherwise) and every emitter needs a rate (the persistent idle, Dice/IdleRegistry, turns decal-type
-- emitters - ground rings, plates, seals, pools, halos - into ONE steady particle and keeps stream emitters running until the die is
-- removed: no 30 s restart). Holdable kinds are emitter, mesh, beam, highlight (Layers.validate); decals are not holdable.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)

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
local HOLDABLE = { emitter = true, mesh = true, beam = true, highlight = true }

for _, id in IDS do
	test(id .. ": every holdable layer of an idle / loop beat carries hold = true", function()
		local profile = require(Effects.Dice.Profiles[id])
		local bad = {}
		for _, entry in Logic.beatList(profile) do
			local beat = entry.beat
			if entry.name == "idle" or beat.loop == true then
				for _, l in beat.layers do
					if HOLDABLE[l.kind] and l.hold ~= true then
						table.insert(bad, entry.name .. "/" .. tostring(l.id))
					elseif l.kind == "emitter" and (l.rate or 0) <= 0 then
						table.insert(
							bad,
							entry.name .. "/" .. tostring(l.id) .. "(no rate: a held emitter needs a rate window)"
						)
					end
				end
			end
		end
		expectEq(table.concat(bad, ", "), "", id .. ": layers without hold")
	end)
end

-- O-031 per-die idle caps by rarity; a steady (decal) layer counts as ONE live particle.
local IDLE_CAP = Logic.IDLE_LIVE_CAPS -- O-031
test(
	"persistent idle: the steady-aware live estimate of every W1 die stays under its O-031 cap (Full and Low)",
	function()
		local Quality = require(Effects.Dice.Quality)
		for _, id in IDS do
			local idle = require(Effects.Dice.Profiles[id]).beats.idle
			for _, q in Quality.TIERS do
				local live = Logic.estimate(idle, q :: any, false, true).live
				expect(live <= IDLE_CAP[id:sub(1, 1)], id .. " " .. q .. ": " .. live .. " live over the cap")
			end
		end
	end
)
