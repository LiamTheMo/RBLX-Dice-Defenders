-- Sprites of the level-up and unlock shows. Source: Assets/UI/shows/<Name>.png (tools/ui/make_show_sprites.py, cut_lock_shards.py), 512 px frames.
return {
	LockBody = "rbxassetid://114094648221642",
	LockShackle = "rbxassetid://79194270335306", -- the same frame as LockBody: drawn on top of each other they are one padlock
	LockShards = "rbxassetid://92954147246529", -- the body in six pieces: 3 x 2 cells, each cell = LOCK_BOX of the body's frame
	LOCK_BOX = Rect.new(77, 192, 436, 474),
	Chain = "rbxassetid://120845195886576", -- 512 x 256, tiles sideways
	MedalRim = "rbxassetid://122206450121100", -- gold hexagon
	MedalFace = "rbxassetid://100164982602600", -- the white die inside it, tinted per level band
	Blade = "rbxassetid://102746761763690", -- one wing feather, pointing up
}
