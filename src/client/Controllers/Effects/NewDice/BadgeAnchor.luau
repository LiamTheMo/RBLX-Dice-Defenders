--!strict
-- Pure placement of the Vault "-15%" badge on the Power Up strip (no Instances; spec: badgeanchor.spec).
-- rects are { x, y, w, h } in screen pixels (AbsolutePosition / AbsoluteSize). Returns the badge centre or nil when
-- the strip is not on screen (hidden, zero size, no tiles): the badge then hides instead of floating anywhere.
local BadgeAnchor = {}

local INSET_X, INSET_Y = 18, 6

function BadgeAnchor.place(tiles: { { number } }, strip: { number }?, view: { number }): { number }?
	local l, t, r = math.huge, math.huge, -math.huge
	for _, k in tiles do
		if k[3] > 0 and k[4] > 0 then
			l, t, r = math.min(l, k[1]), math.min(t, k[2]), math.max(r, k[1] + k[3])
		end
	end
	if r == -math.huge then -- no tile yet: the strip itself, else nothing
		if strip == nil or strip[3] <= 0 or strip[4] <= 0 then
			return nil
		end
		l, t, r = strip[1], strip[2], strip[1] + strip[3]
	end
	local x, y = r - INSET_X, t + INSET_Y
	if x < 0 or y < 0 or x > view[1] or y > view[2] then
		return nil
	end
	return { x, y }
end

-- Hud-space point (AbsolutePosition of a Hud element, origin below the top bar) -> a root whose own AbsolutePosition is
-- rootPos (an IgnoreGuiInset ScreenGui root sits at (0, -inset)): Position = point - rootPos.
function BadgeAnchor.toRoot(x: number, y: number, rootPos: { number }): { number }
	return { x - rootPos[1], y - rootPos[2] }
end

return BadgeAnchor
