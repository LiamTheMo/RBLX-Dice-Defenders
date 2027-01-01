-- Ruling O-032: distinct roles per beat by rarity (Common / Rare / Epic 3, Legendary 3 / 4 ultimate, Mythic 4 / 5, Secret 5 / 6) and the
-- ceiling DiceVfxLogic.validate enforces; every other cap (6 layers per beat, lifetime, rate, burst, live) is untouched.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)

local TABLE = {
	C = { 3, 3 },
	R = { 3, 3 },
	E = { 3, 3 },
	L = { 3, 4 },
	M = { 4, 5 },
	S = { 5, 6 },
}

local function deep(x)
	if type(x) ~= "table" then
		return x
	end
	local out = {}
	for k, v in x do
		out[k] = deep(v)
	end
	return out
end

test("roleCap returns the O-032 table for every rarity, regular and ultimate", function()
	for letter, want in TABLE do
		expectEq(Logic.roleCap(letter .. "01", false), want[1], letter .. " regular")
		expectEq(Logic.roleCap(letter .. "01", true), want[2], letter .. " ultimate")
		expectEq(Logic.roleCap(letter .. "01"), want[1], letter .. " default is the regular cap")
	end
end)

test("the layer cap stays 6 for every rarity and the Secret ultimate role cap does not exceed it", function()
	for letter, caps in Logic.CAPS do
		expectEq(caps.layers <= 6, true, letter .. " layers cap <= 6")
		expect(Logic.ROLE_CAPS[letter][2] <= 6, letter .. " roles fit in 6 layers")
	end
end)

test("roleCount counts distinct roles over all layer kinds", function()
	expectEq(
		Logic.roleCount({ layers = { { role = "CORE" }, { role = "CORE" }, { role = "GLOW" }, { role = "RING" } } }),
		3
	)
end)

test("validate refuses a Common beat with 4 distinct roles (ceiling 3) and accepts it at 3", function()
	local C01 = deep(require(Effects.Dice.Profiles.C01))
	local fire = C01.beats.fire
	local template = fire.layers[1]
	local function setRoles(roles)
		fire.layers = {}
		for i, role in roles do
			local l = deep(template)
			l.id = "pad" .. i
			l.role = role
			l.rate, l.hold, l.start_ms, l.dur_ms = nil, nil, 0, 200
			l.count, l.lifetime, l.tier = 2, 0.4, "full"
			table.insert(fire.layers, l)
		end
	end
	setRoles({ "CORE", "GLOW", "SPARKS" })
	expectEq(Logic.validate("C01", C01), nil, "3 roles pass")
	setRoles({ "CORE", "GLOW", "SPARKS", "SMOKE-DUST" })
	local err = Logic.validate("C01", C01)
	expect(err ~= nil and err:find("ceiling", 1, true) ~= nil, "4 roles refused: " .. tostring(err))
	expect(Logic.ROLE_CAP_DICE.C01 and not Logic.ROLE_CAP_DICE.E09, "the ceiling covers the W1 overhaul dice only")
end)
