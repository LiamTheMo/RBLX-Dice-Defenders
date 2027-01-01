-- Game passes (Robux). Server-only. An Id of 0 means "not created yet": nobody owns it and no prompt is shown.
-- VIP (299 Robux): every roll costs VipDiscountPct (Config/Roll) less. Auto Roll (99 Robux): the Roll menu's AUTO toggle.
-- Display All (89 Robux): all 5 equipped dice follow the player in the lobby instead of 3 (Config/LobbyFollowers).
-- 3x Speed (99 Robux): the match speed vote may be 3x (Rules/Speed).
local Passes = {}

Passes.Vip = table.freeze({
	Id = 2092313367, -- created via Open Cloud 2026-11-21 (299 Robux, icon Assets/UI/new/shop menu/gamepasses/VIP.png)
	Name = "VIP",
	Robux = 299,
})

Passes.AutoRoll = table.freeze({
	Id = 2113632485, -- created via Open Cloud 2026-12-08 (99 Robux since 2026-12-24, was 199; icon Assets/UI/new/shop menu/gamepasses/AutoRoll.png)
	Name = "Auto Roll",
	Robux = 99,
})

Passes.DisplayAll = table.freeze({
	Id = 2130828779, -- created via Open Cloud 2026-12-22 (89 Robux, icon Assets/UI/icons/shop/DisplayAll.png)
	Name = "Display All",
	Robux = 89,
})

Passes.TripleSpeed = table.freeze({
	Id = 2132059253, -- created via Open Cloud 2026-12-22 (99 Robux since 2026-12-24, was 59; icon Assets/UI/icons/shop/3xSpeed.png)
	Name = "3x Speed",
	Robux = 99,
})

return table.freeze(Passes)
