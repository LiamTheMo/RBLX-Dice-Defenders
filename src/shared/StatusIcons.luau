-- Pure data: one entry per enemy status icon. Image "rbxassetid://0" (or "") = art not uploaded yet: the strip draws a
-- flat colour chip with Glyph instead. The icon uploader fills the ids; never invent one here.
local StatusIcons = {
	slow = { Image = "rbxassetid://84730719566657", Name = "Slow", Color = "#5BC8FF", Glyph = "SL" },
	freeze = { Image = "rbxassetid://140008114911678", Name = "Freeze", Color = "#BFEFFF", Glyph = "FZ" },
	poison = { Image = "rbxassetid://101877162460612", Name = "Poison", Color = "#6BD14B", Glyph = "PO" },
	burn = { Image = "rbxassetid://102768191083593", Name = "Burn", Color = "#FF7A1A", Glyph = "BU" },
	bleed = { Image = "rbxassetid://77273643778730", Name = "Bleed", Color = "#D81F2D", Glyph = "BL" },
	vulnerable = { Image = "rbxassetid://103977038091078", Name = "Vulnerable", Color = "#FFC21A", Glyph = "VU" }, -- Wounded and Hex
	root = { Image = "rbxassetid://114464119854397", Name = "Root", Color = "#7A9B3A", Glyph = "RT" },
	pull = { Image = "rbxassetid://75598935371548", Name = "Pull", Color = "#8A5CFF", Glyph = "PL" },
	tether = { Image = "rbxassetid://130734482420916", Name = "Spirit Knot", Color = "#C77DFF", Glyph = "TE" },
	link = { Image = "rbxassetid://124240112207654", Name = "Link", Color = "#3FD0C9", Glyph = "LK" },
	weak = { Image = "", Name = "Weak", Color = "#FF8C42", Glyph = "WK" }, -- Moveset: takes more damage from every die (art not uploaded: the strip draws the chip)
	stun = { Image = "", Name = "Stun", Color = "#FFE14D", Glyph = "ST" }, -- Moveset: held still (non-bosses)
}

return StatusIcons
