-- Game passes (Robux). Server-only. An Id of 0 means "not created yet": nobody owns it and no prompt is shown.
-- VIP (299 Robux): every roll costs VipDiscountPct (Config/Roll) less. Auto Roll (199 Robux): the Roll menu's AUTO toggle.
-- Display All (89 Robux): all 5 equipped dice follow the player in the lobby instead of 3 (Config/LobbyFollowers).
local Passes = {}

Passes.Vip = table.freeze({
	Id = 2092313367, -- created via Open Cloud 2026-11-21 (299 Robux, icon Assets/UI/new/shop menu/gamepasses/VIP.png)
	Name = "VIP",
	Robux = 299,
})

Passes.AutoRoll = table.freeze({
	Id = 2113632485, -- created via Open Cloud 2026-12-08 (199 Robux, icon Assets/UI/new/shop menu/gamepasses/AutoRoll.png)
	Name = "Auto Roll",
	Robux = 199,
})

Passes.DisplayAll = table.freeze({
	Id = 2130828779, -- created via Open Cloud 2026-12-22 (89 Robux, icon Assets/UI/icons/shop/DisplayAll.png, OFF SALE until the update is published)
	Name = "Display All",
	Robux = 89,
})

return table.freeze(Passes)
