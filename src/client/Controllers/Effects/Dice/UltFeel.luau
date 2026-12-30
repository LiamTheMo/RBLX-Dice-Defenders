--!strict
-- Restrained game-feel accent for the ULTIMATE moves of the World 1 Legendary / Mythic dice (a short trauma shake and a small
-- FOV punch through the shared Feel module, the way the boss kits use it). No hit stop, no flash, no slow-mo. Feel gates
-- screenShake and reducedMotion itself, so this is a no-op where the player turned shaking off. Presentation only.
-- A MAP step carries `feel = "<name>"` (DiceMoves); DiceWiring's moveEnv.feel hands the names it does not own to UltFeel.play(name).

export type Recipe = { trauma: number, decay: number, punch: number, punchMs: number }

local UltFeel = {}

-- step feel name -> recipe. Trauma <= 0.35, punch <= 3 degrees: smaller than the boss SlamLight.
UltFeel.RECIPES = table.freeze({
	M01roar = table.freeze({ trauma = 0.3, decay = 1.8, punch = -2, punchMs = 160 }),
	L02collapse = table.freeze({ trauma = 0.32, decay = 1.6, punch = -3, punchMs = 220 }),
	L05rampage = table.freeze({ trauma = 0.26, decay = 1.8, punch = -2, punchMs = 150 }),
	L06outofbody = table.freeze({ trauma = 0.2, decay = 2.0, punch = -2, punchMs = 140 }),
	L07realm = table.freeze({ trauma = 0.26, decay = 1.8, punch = -2, punchMs = 180 }),
	L08verdict = table.freeze({ trauma = 0.26, decay = 1.8, punch = -2, punchMs = 160 }),
	M02dawn = table.freeze({ trauma = 0.3, decay = 1.7, punch = -2, punchMs = 180 }),
	M03overdrive = table.freeze({ trauma = 0.3, decay = 1.8, punch = -2, punchMs = 150 }),
	M04collapse = table.freeze({ trauma = 0.3, decay = 1.7, punch = -3, punchMs = 220 }),
	M05finale = table.freeze({ trauma = 0.3, decay = 1.8, punch = -2, punchMs = 180 }),
	M06harvest = table.freeze({ trauma = 0.3, decay = 1.7, punch = -2, punchMs = 180 }),
	M07heavenfall = table.freeze({ trauma = 0.34, decay = 1.7, punch = -3, punchMs = 170 }),
	M08spiral = table.freeze({ trauma = 0.32, decay = 1.6, punch = -3, punchMs = 230 }),
	L09sentence = table.freeze({ trauma = 0.3, decay = 1.8, punch = -2, punchMs = 160 }),
	L10collapse = table.freeze({ trauma = 0.32, decay = 1.6, punch = -3, punchMs = 220 }),
	L11freeze = table.freeze({ trauma = 0.24, decay = 2.0, punch = -2, punchMs = 140 }),
	L12absolute = table.freeze({ trauma = 0.3, decay = 1.7, punch = -3, punchMs = 200 }),
	L13swallow = table.freeze({ trauma = 0.3, decay = 1.7, punch = -2, punchMs = 200 }),
	M09closing = table.freeze({ trauma = 0.32, decay = 1.7, punch = -3, punchMs = 200 }),
	S06skyfall = table.freeze({ trauma = 0.35, decay = 1.5, punch = -3, punchMs = 240 }),
	S07unravel = table.freeze({ trauma = 0.33, decay = 1.6, punch = -3, punchMs = 220 }),
	L14forest = table.freeze({ trauma = 0.3, decay = 1.6, punch = -3, punchMs = 220 }),
	L15guardian = table.freeze({ trauma = 0.32, decay = 1.7, punch = -3, punchMs = 200 }),
	M10chasm = table.freeze({ trauma = 0.34, decay = 1.6, punch = -3, punchMs = 220 }),
	M11noon = table.freeze({ trauma = 0.28, decay = 1.6, punch = -2, punchMs = 240 }),
	S08redstorm = table.freeze({ trauma = 0.35, decay = 1.5, punch = -3, punchMs = 240 }),
	S09starfall = table.freeze({ trauma = 0.35, decay = 1.5, punch = -3, punchMs = 240 }),
	S10mountain = table.freeze({ trauma = 0.35, decay = 1.5, punch = -3, punchMs = 240 }),
	S11sevenlocks = table.freeze({ trauma = 0.33, decay = 1.6, punch = -3, punchMs = 240 }),
	S12deluge = table.freeze({ trauma = 0.35, decay = 1.5, punch = -3, punchMs = 240 }),
	S05queen = table.freeze({ trauma = 0.35, decay = 1.6, punch = -3, punchMs = 220 }),
	S05purelove = table.freeze({ trauma = 0.3, decay = 1.7, punch = -2, punchMs = 220 }),
	L01apex = table.freeze({ trauma = 0.26, decay = 2.0, punch = -2, punchMs = 140 }),
	S01abduct = table.freeze({ trauma = 0.35, decay = 1.6, punch = -3, punchMs = 240 }),
	S02shrine = table.freeze({ trauma = 0.35, decay = 1.6, punch = -3, punchMs = 240 }),
	L03eclipse = table.freeze({ trauma = 0.26, decay = 2.0, punch = -2, punchMs = 140 }),
	L04beam = table.freeze({ trauma = 0.2, decay = 2.0, punch = -1, punchMs = 120 }),
}) :: { [string]: Recipe }

function UltFeel.recipe(name: string): Recipe?
	return UltFeel.RECIPES[name]
end

function UltFeel.play(name: string)
	local r = UltFeel.recipe(name)
	if r == nil then
		return
	end
	local Feel = require(script.Parent.Parent.Feel)
	Feel.Shake(r.trauma, { Decay = r.decay })
	Feel.Punch(r.punch, r.punchMs)
end

return UltFeel
