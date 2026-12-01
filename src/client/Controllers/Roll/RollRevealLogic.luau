-- Roll reveal popup, pure logic: grid layout, per-cell stagger and the click state machine. No Roblox calls.
-- Layout(count, maxW, maxH, gap?) -> { Cols, Rows, Cell, GridW, GridH, Scroll }: the biggest square cells that fit; under MIN_CELL the
-- cells stay MIN_CELL and the grid scrolls. Stagger: Delay(count) seconds per cell (50 dice finish in about 2.5 s).
-- State = RollRevealLogic.new(count, now, reduced?): :Revealed(now) cells shown, :Click(now) -> "ignore" | "skip" | "close".

local RollRevealLogic = {}

RollRevealLogic.GAP = 12 -- desktop gap; GapFor scales it down on phones
RollRevealLogic.MIN_CELL = 40
RollRevealLogic.MAX_CELL = 132
RollRevealLogic.IGNORE = 0.15 -- clicks this soon after opening are the ROLL press, not a skip
RollRevealLogic.STEP = 0.09
RollRevealLogic.TOTAL = 2.5

function RollRevealLogic.Delay(count: number): number
	return math.min(RollRevealLogic.STEP, RollRevealLogic.TOTAL / math.max(count, 1))
end

-- Gap between cells for a viewport height: 7 px at 375, 8 at 390, 12 from ~580 up.
function RollRevealLogic.GapFor(viewH: number): number
	return math.clamp(math.floor(viewH / 48), 6, RollRevealLogic.GAP)
end

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }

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

function RollRevealLogic.Layout(count: number, maxW: number, maxH: number, gapOverride: number?)
	local gap, minCell = gapOverride or RollRevealLogic.GAP, RollRevealLogic.MIN_CELL
	count = math.max(count, 1)
	local bestCols, bestCell = 1, -1
	for cols = 1, count do
		local rows = math.ceil(count / cols)
		local cell = math.min((maxW - (cols - 1) * gap) / cols, (maxH - (rows - 1) * gap) / rows)
		if cell > bestCell then
			bestCols, bestCell = cols, cell
		end
	end
	local scroll = bestCell < minCell
	local cols = bestCols
	if scroll then
		bestCell = minCell
		cols = math.max(1, math.floor((maxW + gap) / (minCell + gap)))
	end
	local cell = math.floor(math.min(bestCell, RollRevealLogic.MAX_CELL))
	cols = math.min(cols, count)
	local rows = math.ceil(count / cols)
	local fullH = rows * cell + (rows - 1) * gap
	return {
		Cols = cols,
		Rows = rows,
		Cell = cell,
		GridW = cols * cell + (cols - 1) * gap,
		GridH = if scroll then math.floor(maxH) else fullH,
		Scroll = scroll,
	}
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
		self.skipped = true
		return "skip"
	end
	return "close"
end

return RollRevealLogic
