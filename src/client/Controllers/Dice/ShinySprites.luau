-- The Shiny look (Assets/UI/shiny, Assets/Models/Dice/_shiny); images must be owned by the experience's group (33284082).
-- Frame is a mesh: the one frame every die shares, mapped for the rainbow. Kept as a number, Preload only fetches images.
return {
	Star = { Image = "rbxassetid://103011449750457", Size = Vector2.new(256, 256), Ink = Rect.new(9, 5, 247, 251) }, -- ShinyStar.png
	Rainbow = { Image = "rbxassetid://80671603338310", Size = Vector2.new(512, 512) }, -- ShinyOpal.png, on the frame
	Sparkle = { Image = "rbxassetid://70948465469830", Size = Vector2.new(256, 256) }, -- FxTex_Sparkle4
	Frame = 72273549823664,
}
