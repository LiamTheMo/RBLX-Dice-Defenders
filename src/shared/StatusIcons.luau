-- Pure data: one entry per enemy status icon (ChatGPT art, Assets/UI/icons/status2). Image "rbxassetid://0" (or "") = art not uploaded yet: the strip draws a
-- flat colour chip with Glyph instead. The icon uploader fills the ids; never invent one here.
local StatusIcons = {
	slow = { Image = "rbxassetid://84220139759121", Name = "Slow", Color = "#5BC8FF", Glyph = "SL" },
	freeze = { Image = "rbxassetid://89025696074980", Name = "Freeze", Color = "#BFEFFF", Glyph = "FZ" },
	poison = { Image = "rbxassetid://84847892254390", Name = "Poison", Color = "#6BD14B", Glyph = "PO" },
	burn = { Image = "rbxassetid://107167656871445", Name = "Burn", Color = "#FF7A1A", Glyph = "BU" },
	bleed = { Image = "rbxassetid://135356881709105", Name = "Bleed", Color = "#D81F2D", Glyph = "BL" },
	vulnerable = { Image = "rbxassetid://97233416049030", Name = "Vulnerable", Color = "#FFC21A", Glyph = "VU" }, -- Wounded and Hex
	root = { Image = "rbxassetid://79008367881055", Name = "Root", Color = "#7A9B3A", Glyph = "RT" },
	pull = { Image = "rbxassetid://130115665470754", Name = "Pull", Color = "#8A5CFF", Glyph = "PL" },
	tether = { Image = "rbxassetid://132825638416213", Name = "Spirit Knot", Color = "#C77DFF", Glyph = "TE" },
	link = { Image = "rbxassetid://97968324209115", Name = "Link", Color = "#3FD0C9", Glyph = "LK" },
	weak = { Image = "rbxassetid://88340769386528", Name = "Weak", Color = "#FF8C42", Glyph = "WK" }, -- Moveset: takes more damage from every die
	stun = { Image = "rbxassetid://113388051447881", Name = "Stun", Color = "#FFE14D", Glyph = "ST" }, -- Moveset: held still (non-bosses)
}

return StatusIcons
