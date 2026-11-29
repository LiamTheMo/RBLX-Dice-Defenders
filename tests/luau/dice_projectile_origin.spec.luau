local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local ids = {}
for id in Dice.profiles do table.insert(ids, id) end
table.sort(ids)
for _, id in ids do
	local t = Dice.profiles[id].travel
	local tf = Dice.profiles[id].travelFor
	if tf then t = tf(0.3) end
	local peak, head, n = 0, 0, 0
	if t and t.emitters then
		for i, e in t.emitters do
			n += 1
			local m = 0
			local s = e.size
			if type(s) == "number" then m = s else for _, k in s do m = math.max(m, k[2]) end end
			local sq = e.squash
			peak = math.max(peak, m)
			if i == 1 then head = m end
		end
	end
	print(id, "emitters", n, "peak", peak, "first", head, "core", t and t.core and t.core.size, "glow", t and t.glow and t.glow.size)
end
test("x", function() end)
