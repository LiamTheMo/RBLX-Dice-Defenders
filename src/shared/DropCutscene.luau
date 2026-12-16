-- Boss-die drop cutscene: shared timing so the client director and the server's Solo pause agree.
-- The cutscene plays when a boss wave's drop is a Mythic (Config/Dice XM03-XM05); see Assets/Models/Dice/reference/v1.00 Release/cutscene.
-- EVENTS is the single source of the 9 s timeline (ms, copy of _job/timeline.json); everything else derives from it.
local DropCutscene = {}

DropCutscene.IDS = table.freeze({ XM03 = true, XM04 = true, XM05 = true }) -- Cursed King (Gavel), Court Jester (Harlequin), Goblin King (Marauder)

-- start/end in ms on the cutscene clock (0 = Start); `only` limits an event to one drop id.
DropCutscene.EVENTS = table.freeze({
	table.freeze({ id = "black", start = 0, ["end"] = 600 }),
	table.freeze({ id = "gather", start = 600, ["end"] = 2000 }),
	table.freeze({ id = "boss_fade_in", start = 2000, ["end"] = 2350 }),
	table.freeze({ id = "boss_hold", start = 2350, ["end"] = 3500 }),
	table.freeze({ id = "die_rise_turn120", start = 3500, ["end"] = 4800 }),
	table.freeze({ id = "thin_near_silence", start = 4800, ["end"] = 5300 }),
	table.freeze({ id = "reveal", start = 5300, ["end"] = 5300 }),
	table.freeze({ id = "m04_second_burst", start = 5550, ["end"] = 5550, only = "XM04" }),
	table.freeze({ id = "boss_dissolve", start = 5900, ["end"] = 6400 }),
	table.freeze({ id = "hold_die_turn20", start = 6400, ["end"] = 8200 }),
	table.freeze({ id = "stop_emitting", start = 8200, ["end"] = 8200 }),
	table.freeze({ id = "fade_out", start = 8200, ["end"] = 8600 }),
	table.freeze({ id = "restore", start = 8600, ["end"] = 9000 }),
})

-- [start, end] of an event in seconds on the cutscene clock.
function DropCutscene.Window(id: string): (number, number)
	for _, e in DropCutscene.EVENTS do
		if e.id == id then
			return e.start / 1000, e["end"] / 1000
		end
	end
	error("DropCutscene: no event " .. id)
end

local function seconds(id: string, i: number): number
	return select(i, DropCutscene.Window(id))
end

DropCutscene.TOTAL = DropCutscene.EVENTS[#DropCutscene.EVENTS]["end"] / 1000 -- 9.0
DropCutscene.FADE_IN = 0.15 -- screen to full black (0.00-0.15), black until SHOW_START while the stage is prepared
DropCutscene.SHOW_START = seconds("black", 2) -- 0.6: the cut to the stage
DropCutscene.FADE_OUT = seconds("restore", 2) - seconds("restore", 1) -- 0.4: black lifts on the restored match
DropCutscene.BLACK_HOLD = DropCutscene.SHOW_START - DropCutscene.FADE_IN
DropCutscene.SHOW = DropCutscene.TOTAL - DropCutscene.SHOW_START - DropCutscene.FADE_OUT -- 8.0: t 0.6-8.6, restored at 8.6

return table.freeze(DropCutscene)
