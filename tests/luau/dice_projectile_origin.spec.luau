-- @release XL06 XM03 XM05
-- Projectile origin and size rule for all 36 new dice: one shared muzzle (top-face centre + MUZZLE_UP, no per-die or
-- creature-extent term) and one shared size band (Layers.travelScale pulls every travel head into 0.8-1.2 x TRAVEL_HEAD).
-- NOT covered (Studio): the real carrier / emitter look on the board.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Logic = require(Effects.Dice.DiceVfxLogic)
local Wiring = require(Effects.DiceWiring)

local IDS = {}
for id in Dice.profiles do
	table.insert(IDS, id)
end
table.sort(IDS)

local function travelOf(id: string): any
	local p: any = Dice.profiles[id]
	if p.schema == 2 then -- schema 2: the flight beat adapted exactly as the runtime does
		return Logic.toTravel(p.beats.flight, "Full", false)
	end
	return if p.travelFor then p.travelFor(0.3) else p.travel
end

test("every dice profile (the 36 launch dice plus the pending L04-XL06 / XM03-XM05) has a travel", function()
	expect(#IDS >= 36, #IDS .. " profiles, at least the 36 launch dice")
	for _, id in IDS do
		expect(travelOf(id) ~= nil, id .. " has a travel")
	end
end)

test("muzzle: top-face centre + MUZZLE_UP, the same lift whatever the die", function()
	expectEq(Wiring.MUZZLE_UP, 0.25, "muzzle clearance")
	expect(math.abs(Wiring.MuzzleLift(4, 3.4, 4) - 3.65) < 1e-9, "4-stud die on the pad top")
	expect(Wiring.MuzzleLift(4, 3.4, 4) < 4 + 0.5, "inside the die's own top, never above a creature")
end)

test("no profile moves its launch or travel origin (origin lives only in ctx.cf / ctx.from)", function()
	for _, id in IDS do
		local p: any = Dice.profiles[id]
		for name, layer in (if p.launch then p.launch.layers else {}) do -- schema 2 has no launch table
			expect(layer.offset == nil and layer.offsetX == nil, id .. ".launch." .. name .. " has no offset")
		end
		local t = travelOf(id)
		expect(t.from == nil and t.offset == nil and t.origin == nil, id .. " travel has no origin field")
		for i, e in t.emitters or {} do
			expect(e.offset == nil, id .. " travel emitter " .. i .. " has no offset")
		end
	end
end)

test("projectile size: every travel head lands in the 0.8-1.2 band", function()
	for _, id in IDS do
		local t = travelOf(id)
		local head = Layers.travelHead(t)
		expect(head > 0, id .. " has a head size")
		local eff = head * Layers.travelScale(t) / Layers.TRAVEL_HEAD
		expect(eff >= Layers.TRAVEL_BAND[1] - 1e-9 and eff <= Layers.TRAVEL_BAND[2] + 1e-9, id .. " effective " .. eff)
	end
end)
