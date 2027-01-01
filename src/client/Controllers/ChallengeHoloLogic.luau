-- Pure layout and wording of the lobby's challenge holograms (ChallengeHolos draws them).
local Logic = {}

Logic.W, Logic.H = 506, 874 -- canvas: 100 px per stud of the 5.06 x 8.74 screen
Logic.PAD, Logic.FOOT, Logic.GAP = 34, 44, 14 -- PAD / FOOT keep the content inside the frame's cut corners
Logic.COLS, Logic.ROWS = 3, 3
Logic.CELL = math.floor((Logic.W - 2 * Logic.PAD - (Logic.COLS - 1) * Logic.GAP) / Logic.COLS)
Logic.CELLS_Y = Logic.H - Logic.FOOT - Logic.ROWS * Logic.CELL - (Logic.ROWS - 1) * Logic.GAP

-- Top left of reward cell `i` of `n`; a last row that is not full is centred.
function Logic.cellAt(i: number, n: number): (number, number)
	local r, c = (i - 1) // Logic.COLS, (i - 1) % Logic.COLS
	local inRow = math.min(Logic.COLS, n - r * Logic.COLS)
	local step = Logic.CELL + Logic.GAP
	local left = (Logic.W - inRow * step + Logic.GAP) / 2
	return left + c * step, Logic.CELLS_Y + r * step
end

-- What the panel's badge says, nil when the challenge can be played.
function Logic.badge(data, row): string?
	return if row.State == "Done"
		then "DONE"
		elseif data.Soon then "COMING SOON"
		elseif data.Locked then "LOCKED"
		else nil
end

return Logic
