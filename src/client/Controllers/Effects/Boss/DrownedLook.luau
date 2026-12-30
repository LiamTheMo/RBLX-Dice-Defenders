-- What the black water does to the scenes of a living figure (raid "The Black Flood": GilgameshDrownedFx, IshtarDrownedFx): the props' palette in silver, slate
-- and jade (tools/dice_props/drowned.py), tar where a blow lands, tar running out of what players can break. Props: tools/dice_props/FER.py.
local Motion = require(script.Parent.Parent.Dice.PropMotion)

local up = Vector3.yAxis

return {
	texture = require(script.Parent.Parent.Parent.SharedSprites).DrownedPalette,
	soak = function(K, target, k)
		K.prop(
			K.view(target),
			"FerBurst",
			Motion.keys({
				{ 0, { s = 0.35 * k, sy = 0.4 } },
				{ 0.2, { s = 0.85 * k, sy = 1.15 }, "back" },
				{ 0.5, { s = 0.9 * k } },
				{ 1, { s = 1 * k, sy = 0.2, y = -2 }, "in" },
			}, 0.02, 0.94),
			0.9
		)
		K.fling(target + up, "FerDrop", 6, 10, 14, 0.7 * k)
	end,
	-- fall = the height it runs from, reach = how far towards the players it lands
	pour = function(fall, reach)
		return function(K, s, foot)
			local drops, ring, foam = s:stream("FerDrop", 9), s:prop("FerRing"), s:prop("FerFoam")
			local from, to = foot + up * fall, foot + up * 0.3 + Vector3.zAxis * reach
			return function(t, pulse)
				local time = if K.still() then 0 else t
				drops(from, to, 0.6, t * 1.5, 1.25, t * 3)
				ring(CFrame.new(to), { s = 0.42 * pulse, yaw = -time }, t * 3)
				foam(CFrame.new(to), { s = 0.4 * pulse * (1 + 0.06 * math.sin(time * 5)), yaw = time * 0.7 }, t * 3)
			end
		end
	end,
}
