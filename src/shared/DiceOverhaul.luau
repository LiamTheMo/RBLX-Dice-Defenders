--!strict
-- Switch for the dice overhaul (v3) models and effects of the 17 World 1 dice (docs/DICE_OVERHAUL_WIRING.md).
-- Enabled = false (or removing an id from Dice) falls back to the old tier models in DiceAssets.luau, no floating
-- ornament, and the old per-record hooks in DiceWiring; the profiles / clips stay loaded either way.
local Assets = require(script.Parent.DiceOverhaulAssets)

local DiceOverhaul = {}

DiceOverhaul.Enabled = true
DiceOverhaul.Dice = table.freeze({
	C01 = true,
	C02 = true,
	C03 = true,
	C04 = true,
	C05 = true,
	R01 = true,
	R02 = true,
	R03 = true,
	R04 = true,
	E01 = true,
	E02 = true,
	E03 = true,
	L01 = true,
	L02 = true,
	M01 = true,
	S03 = true,
	S04 = true,
}) :: { [string]: boolean }

-- Dice that keep a floating charm (`<Id>_orn`). Owner rule (O-030): only a moveset that needs a readable object gets one
-- (a meter, counter, held resource or weapon); none of the 17 do (S04 oath blades are the OathBlades VFX, not the helm).
-- Charm-less dice load and attach no `<Id>_orn`; add an id here to bring its charm back.
DiceOverhaul.Charm = table.freeze({}) :: { [string]: boolean }

-- Dice that keep their old models but route their Mv markers through DiceMoves (profile authored on the die centre): LEG_A W2 Legendaries.
DiceOverhaul.MoveRouted = table.freeze({
	E04 = true,
	E05 = true,
	E06 = true,
	E07 = true,
	E08 = true,
	E09 = true,
	E10 = true,
	E11 = true,
	E12 = true,
	C06 = true, -- Ripple keeps its existing models
	C07 = true, -- Voltnap keeps its existing models
	C08 = true, -- Feral keeps its existing models
	C09 = true,
	C10 = true,
	C11 = true,
	C12 = true,
	C13 = true,
	C14 = true,
	C15 = true,
	C16 = true,
	C17 = true,
	C18 = true,
	C19 = true,
	C20 = true,
	R05 = true,
	R06 = true,
	R07 = true,
	R08 = true,
	R09 = true,
	R10 = true,
	R11 = true,
	R12 = true,
	R13 = true,
	R14 = true,
	R15 = true,
	R16 = true,
	L03 = true,
	L04 = true,
	L05 = true, -- LEG_B W3 / W4 Legendaries
	L06 = true,
	L07 = true,
	L08 = true,
	L09 = true, -- raid update
	L10 = true,
	L11 = true,
	M07 = true,
	M08 = true,
	S05 = true,
	L12 = true, -- Shibuya raid
	L13 = true,
	M09 = true,
	S06 = true,
	S07 = true,
	C21 = true,
	C22 = true,
	R17 = true,
	R18 = true,
	E13 = true,
	E14 = true,
	L14 = true,
	L15 = true,
	M10 = true,
	M11 = true,
	S08 = true,
	S09 = true,
	S10 = true,
	S11 = true, -- Legends of Uruk
	S12 = true, -- Exclusive: the Odyssey Pass
	S01 = true, -- Secret identity VFX (S01 Sarpon, S02 Sokuno)
	S02 = true,
	M02 = true, -- Mythic identity VFX (M01 is already overhauled)
	M03 = true,
	M04 = true,
	M05 = true,
	M06 = true,
}) :: { [string]: boolean }

function DiceOverhaul.Routes(typeId: string): boolean
	return DiceOverhaul.Active(typeId) or (DiceOverhaul.Enabled and DiceOverhaul.MoveRouted[typeId] == true)
end

function DiceOverhaul.Active(typeId: string): boolean
	return DiceOverhaul.Enabled and DiceOverhaul.Dice[typeId] == true and Assets.Models[typeId] ~= nil
end

-- 7 tier asset ids and part colours of an active die, else nil (the caller uses DiceAssets).
function DiceOverhaul.Models(typeId: string): { number }?
	return if DiceOverhaul.Active(typeId) then Assets.Models[typeId] else nil
end

function DiceOverhaul.Colors(typeId: string): { { [string]: string } }?
	return if DiceOverhaul.Active(typeId) then Assets.Colors[typeId] else nil
end

-- Floating charm asset id and colours (nil unless the die is in Charm; a die can have baked ornaments only, e.g. C01).
function DiceOverhaul.Orn(typeId: string): (number?, { [string]: string }?)
	if not DiceOverhaul.Active(typeId) or not DiceOverhaul.Charm[typeId] then
		return nil, nil
	end
	return Assets.Orn[typeId], Assets.OrnColors[typeId]
end

return DiceOverhaul
