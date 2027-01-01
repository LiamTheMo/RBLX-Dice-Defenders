-- Roll menu sprite asset ids. Chrome (window, panels, bars) is code-drawn (Bag/Chrome); close X, rarity pills and money are shared
-- (Shell, Parts, Sprites). Size = Ink = export px. Images must be owned by the experience's group (33284082).

return {
	Back = { Image = "rbxassetid://94019356355952" }, -- Assets/UI/roll menu/RollBack.png: the whole window's picture
	BackEvent = { Image = "rbxassetid://138665150364733" }, -- Assets/UI/roll menu/RollBackEvent.png
	Die1 = { Image = "rbxassetid://138236550582668", Size = Vector2.new(95, 102), Ink = Rect.new(0, 0, 95, 102) }, -- Roll_Die1.png
	Dice3 = { Image = "rbxassetid://90274755357017", Size = Vector2.new(147, 133), Ink = Rect.new(0, 0, 147, 133) }, -- Roll_Dice3.png
	Dice6 = { Image = "rbxassetid://113043428458460", Size = Vector2.new(297, 300), Ink = Rect.new(0, 0, 297, 300) }, -- Roll_Dice6.png
	StarCommon = { -- CastButton and the results' stage stars
		Image = "rbxassetid://140147945031577",
		Size = Vector2.new(157, 152),
		Ink = Rect.new(11, 10, 146, 141),
	},
}
