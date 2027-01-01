-- Roll reveal popup, pure logic: grid layout, per-cell stagger and the click state machine. No Roblox calls.
-- Layout(count, maxW, maxH, gap?) -> { Cols, Rows, Cell, GridW, GridH, FullH, Scroll }: up to ten dice stand in rows of five that always fit the
-- screen, more in rows of eight that scroll. Stagger: Delay(count) seconds per cell (50 dice finish in about 1.7 s).
-- State = RollRevealLogic.new(count, now, reduced?): :Revealed(now) cells shown, :Click(now) -> "ignore" | "close" (never "skip": a roll cannot be sped up).

local RollRevealLogic = {}

RollRevealLogic.GAP = 12 -- desktop gap; GapFor scales it down on phones
RollRevealLogic.COLS = 8 -- cells per row of a big roll
RollRevealLogic.FEW, RollRevealLogic.FEW_COLS = 10, 5 -- up to this many dice, and their cells per row
RollRevealLogic.MIN_CELL = 24 -- guard only: cells never get smaller than this
RollRevealLogic.MAX_CELL = 152
RollRevealLogic.IGNORE = 0.15 -- clicks this soon after opening are the ROLL press, not a skip
RollRevealLogic.STEP = 0.06
RollRevealLogic.TOTAL = 1.667

function RollRevealLogic.Delay(count: number): number
	return math.min(RollRevealLogic.STEP, RollRevealLogic.TOTAL / math.max(count, 1))
end

-- Gap between cells for a viewport height: 7 px at 375, 8 at 390, 12 from ~580 up.
function RollRevealLogic.GapFor(viewH: number): number
	return math.clamp(math.floor(viewH / 48), 6, RollRevealLogic.GAP)
end

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Exclusive = 6, Secret = 7 }

-- Rolled dice in descending rarity (Secret first); ties by die id, then original order. Returns a new array.
function RollRevealLogic.Sort(results: { any }): { any }
	local keyed = {}
	for i, r in results do
		keyed[i] = { r = r, rank = RANK[r.Rarity] or 0, id = tostring(r.Id), i = i }
	end
	table.sort(keyed, function(a, b)
		if a.rank ~= b.rank then
			return a.rank > b.rank
		elseif a.id ~= b.id then
			return a.id < b.id
		end
		return a.i < b.i
	end)
	local out = table.create(#keyed)
	for i, k in keyed do
		out[i] = k.r
	end
	return out
end

-- Duplicate dice collapse into one cell with a Count: { { Id, Rarity, New, Shiny, Count } } in first-seen order (a sorted list stays sorted).
function RollRevealLogic.Stack(results: { any }): { any }
	local out, at = {}, {}
	for _, r in results do
		local i = at[r.Id]
		if i then
			out[i].Count += 1
			out[i].New = out[i].New or r.New
			out[i].Shiny = out[i].Shiny or r.Shiny
		else
			at[r.Id] = #out + 1
			table.insert(out, { Id = r.Id, Rarity = r.Rarity, New = r.New, Shiny = r.Shiny, Count = 1 })
		end
	end
	return out
end

-- A few dice: the cell is the biggest square of which two rows of FEW_COLS fit, so one die is as big as one of ten. More: the biggest of which COLS fit
-- across, never shrunk for more rows (Scroll = they are taller than maxH; GridH is then maxH). The grid layout centres a partial row.
function RollRevealLogic.Layout(count: number, maxW: number, maxH: number, gapOverride: number?)
	local gap, few = gapOverride or RollRevealLogic.GAP, count <= RollRevealLogic.FEW
	local cols = if few then RollRevealLogic.FEW_COLS else RollRevealLogic.COLS
	local cell = math.min((maxW - (cols - 1) * gap) / cols, RollRevealLogic.MAX_CELL)
	if few then
		cell = math.min(cell, (maxH - gap) / 2)
	end
	cell = math.max(math.floor(cell), RollRevealLogic.MIN_CELL)
	local rows = math.ceil(math.max(count, 1) / cols)
	local fullH = rows * cell + (rows - 1) * gap
	local scroll = fullH > maxH
	return {
		Cols = cols,
		Rows = rows,
		Cell = cell,
		GridW = math.min(math.max(count, 1), cols) * cell + (math.min(math.max(count, 1), cols) - 1) * gap, -- the popup grows with the dice, up to COLS across
		GridH = if scroll then math.floor(maxH) else fullH,
		FullH = fullH,
		Scroll = scroll,
	}
end

-- Canvas Y to scroll to so row `row` (0-based) is fully visible in a window `winH` tall; `y` when it already is.
function RollRevealLogic.ScrollTo(
	row: number,
	cell: number,
	gap: number,
	inset: number,
	winH: number,
	y: number
): number
	local top = inset + row * (cell + gap)
	local bottom = top + cell + inset
	if bottom > y + winH then
		return bottom - winH
	elseif top - inset < y then
		return math.max(0, top - inset)
	end
	return y
end

RollRevealLogic.DRAG = 8 -- px: a press that moved this far is a scroll drag, not a tap

function RollRevealLogic.IsTap(dx: number, dy: number): boolean
	return dx * dx + dy * dy < RollRevealLogic.DRAG * RollRevealLogic.DRAG
end

local State = {}
State.__index = State

function RollRevealLogic.new(count: number, now: number, reduced: boolean?)
	return setmetatable({
		count = count,
		t0 = now,
		delay = if reduced then 0 else RollRevealLogic.Delay(count),
		skipped = false,
	}, State)
end

function State:Revealed(now: number): number
	if self.skipped or self.delay <= 0 then
		return self.count
	end
	return math.clamp(math.floor((now - self.t0) / self.delay) + 1, 0, self.count)
end

function State:Click(now: number): string
	if now - self.t0 < RollRevealLogic.IGNORE then
		return "ignore"
	elseif self:Revealed(now) < self.count then
		return "ignore" -- the reveal cannot be skipped
	end
	return "close"
end

return RollRevealLogic
