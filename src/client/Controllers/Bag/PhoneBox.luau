-- Pure phone window placement for Shell.fit: the window box (W x H design px) is scaled to fit the free region and centred in it.
-- The region starts below Roblox's top band (topBand real px) and the window's overhang above its own top edge (close X, title
-- ribbon: `over` design px) is reserved too, so nothing the shell draws can reach the band.
-- PhoneBox.fit(availW, regionTop, regionBottom, W, H, over, maxScale) -> scale (real px per design px), top (real px of the window's top edge)

local PhoneBox = {}

PhoneBox.TOP_PAD = 4 -- real px kept clear of the band
PhoneBox.OVER = 46 -- design px the close X (92 tall, 8 below the edge) and the ribbon reach above the window

function PhoneBox.fit(
	availW: number,
	regionTop: number,
	regionBottom: number,
	W: number,
	H: number,
	over: number,
	maxScale: number
)
	local regionH = math.max(1, regionBottom - regionTop)
	local bs = math.min(availW / W, regionH / (H + over), maxScale)
	local top = regionTop + over * bs + (regionH - (H + over) * bs) / 2
	return bs, top
end

return PhoneBox
