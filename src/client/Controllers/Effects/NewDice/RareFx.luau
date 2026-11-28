--!strict
-- Runtime for the new Rare dice effects that are not an impact profile (ND\reports\V2.md). Client-only garnish: damage, the
-- mark's +8%/stack and the Tithe MP are all server numbers (F.Hx, R.Tt/Ts); nothing here feeds back into the game.
--   R06 Hex   RareFx.HexMark(e, stacks, delay, reduced)  1-3 floating hexagon outlines over the enemy (boss: half-bright),
--             the n-th pops in 0.1 s with a +8% flash when the shot lands; removed with the enemy (ClearEnemy).
--             Low tier / over the 24-mark cap: ONE hexagon with the stack digit. Reduced motion: marks appear instantly.
--   R07 Tithe RareFx.Kill(e, record, localSeat, reduced) -> coins arc to the HUD MP meter (NewDice\MpFlight, shared) for the
--             paying seat only; the label shows the server amount Tt.
--   Merge     RareFx.Merge(id, cf, reduced, k)  emitter cue from StylesRares.Merge (no client merge signal exists yet).
-- `e` is EnemyView's entry: { part, size, rig, kind, dead }. Hexagons are UI bars on one pooled BillboardGui per enemy
-- (no parts, no new image or mesh): 12 boards at most, created once, returned on enemy removal, match end or cancel.
local FxCore = require(script.Parent.Parent.FxCore)
local StylesRares = require(script.Parent.StylesRares)

local Ease = FxCore.Easing

local RareFx = {}

RareFx.MARK_CAP = 24 -- hexagons alive across the game; past it new boards use the one-hexagon fallback
RareFx.BOARDS = 12
RareFx.MAX_STACKS = 3
RareFx.POP = 0.10 -- pop-in
RareFx.FLASH = 0.06 -- the +8% overshoot settling back
RareFx.OVERSHOOT = 1.08
RareFx.BOSS_BRIGHT = 0.5 -- bar transparency on a Boss ("half-bright")
RareFx.BOSS_SCALE = 1.4

local GLOW = Color3.fromHex("E0AAFF")

-- Pure rules ---------------------------------------------------------------------------------------------------------------

-- Pointy-top hexagon outline as 6 bars in a unit square: { x, y (centre, 0..1), rot (degrees, clockwise) }; each bar is
-- `HexBars.length` wide and `thickness` tall (fractions of the square). Circumradius 0.5 -> side 0.5, apothem 0.433.
function RareFx.HexBars(): { { x: number, y: number, rot: number } }
	local bars = {}
	for i = 0, 5 do
		local theta = math.rad(60 * i) -- edge-normal direction; i = 0 is the vertical right edge
		table.insert(bars, {
			x = 0.5 + 0.433 * math.cos(theta),
			y = 0.5 - 0.433 * math.sin(theta),
			rot = 90 - 60 * i,
		})
	end
	return bars
end
RareFx.BAR_LENGTH, RareFx.BAR_THICKNESS = 0.56, 0.11

-- Where the n marks sit in the board (fractions): 1 centred, 2 side by side, 3 left / top / right.
function RareFx.SlotCenters(n: number): { { x: number, y: number } }
	if n <= 1 then
		return { { x = 0.5, y = 0.5 } }
	elseif n == 2 then
		return { { x = 0.33, y = 0.5 }, { x = 0.67, y = 0.5 } }
	end
	return { { x = 0.2, y = 0.62 }, { x = 0.5, y = 0.38 }, { x = 0.8, y = 0.62 } }
end

-- Pop-in `t` seconds after the shot lands: scale 0.5 -> 1.08 (ease-out, 0.1 s) -> 1.0 (0.06 s); flash 1 -> 0 over both.
function RareFx.Pop(t: number): (number, number)
	if t >= RareFx.POP + RareFx.FLASH then
		return 1, 0
	end
	local scale
	if t < RareFx.POP then
		scale = 0.5 + (RareFx.OVERSHOOT - 0.5) * Ease.quadOut(t / RareFx.POP)
	else
		scale = RareFx.OVERSHOOT - (RareFx.OVERSHOOT - 1) * ((t - RareFx.POP) / RareFx.FLASH)
	end
	return scale, 1 - t / (RareFx.POP + RareFx.FLASH)
end

-- How one enemy's marks are drawn: mode "stack" (1-3 hexagons) or "digit" (one hexagon + the count, Low tier or over the
-- cap). `counted` = hexagons this enemy adds to the global tally. cap check uses the tally WITHOUT this enemy's old count.
function RareFx.Mode(stacks: number, low: boolean, othersCounted: number): (string, number)
	if low or othersCounted + stacks > RareFx.MARK_CAP then
		return "digit", 1
	end
	return "stack", stacks
end

-- Board backend (BillboardGui + UI bars) ------------------------------------------------------------------------------------
-- ui.acquire(part, offsetY, boss) -> board | nil;  ui.layout(board, mode, stacks);  ui.setMark(board, i, scale, flash);
-- ui.release(board). Specs swap it with RareFx.setUi.
local ui: any = nil
local host: any = nil
local marks: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- enemy entry -> { board, stacks, counted, runs }
local tally = 0

function RareFx.setUi(u: any)
	ui = u
end

function RareFx.setHost(h: any)
	host = h
	table.clear(marks)
	tally = 0
end

local function getHost(): any
	if host == nil then
		RareFx.setHost(require(script.Parent.Parent.FxLib))
	end
	return host
end

local function buildUi(): any
	local folder: Folder? = nil
	local function parent(): Instance
		if folder == nil or folder.Parent == nil then
			local f = Instance.new("Folder")
			f.Name = "RareFxMarks"
			f.Parent = workspace
			folder = f
		end
		return folder :: Folder
	end

	local function create(): any
		local gui = Instance.new("BillboardGui")
		gui.Name = "HexMarks"
		gui.Size = UDim2.fromScale(3.4, 1.2) -- studs
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.Active = false
		local board = { gui = gui, slots = {}, bars = {}, digit = nil }
		for i = 1, RareFx.MAX_STACKS do
			local slot = Instance.new("Frame")
			slot.Name = "Mark" .. i
			slot.AnchorPoint = Vector2.new(0.5, 0.5)
			slot.BackgroundTransparency = 1
			slot.Size = UDim2.fromScale(0.3, 0.9)
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.AspectRatio = 1
			ratio.Parent = slot
			local scale = Instance.new("UIScale")
			scale.Parent = slot
			local bars = {}
			for _, b in RareFx.HexBars() do
				local bar = Instance.new("Frame")
				bar.AnchorPoint = Vector2.new(0.5, 0.5)
				bar.Position = UDim2.fromScale(b.x, b.y)
				bar.Size = UDim2.fromScale(RareFx.BAR_LENGTH, RareFx.BAR_THICKNESS)
				bar.Rotation = b.rot
				bar.BackgroundColor3 = GLOW
				bar.BorderSizePixel = 0
				bar.Parent = slot
				table.insert(bars, bar)
			end
			slot.Visible = false
			slot.Parent = gui
			board.slots[i] = { frame = slot, scale = scale }
			board.bars[i] = bars
		end
		local digit = Instance.new("TextLabel")
		digit.Name = "Digit"
		digit.AnchorPoint = Vector2.new(0.5, 0.5)
		digit.Position = UDim2.fromScale(0.5, 0.5)
		digit.Size = UDim2.fromScale(0.3, 0.9)
		digit.BackgroundTransparency = 1
		digit.Font = Enum.Font.GothamBold
		digit.TextScaled = true
		digit.TextColor3 = GLOW
		digit.Visible = false
		digit.Parent = gui
		board.digit = digit
		return board
	end

	local function reset(board: any)
		board.gui.Adornee = nil
		board.gui.Parent = nil
		for i, slot in board.slots do
			slot.frame.Visible = false
			slot.scale.Scale = 1
			for _, bar in board.bars[i] do
				bar.BackgroundColor3 = GLOW
				bar.BackgroundTransparency = 0
			end
		end
		board.digit.Visible = false
	end
	local pool = FxCore.newPool(create, reset, RareFx.BOARDS)

	local u = {}
	function u.acquire(part: BasePart, offsetY: number, boss: boolean)
		local board = pool.borrow()
		if board == nil then
			return nil
		end
		local k = if boss then RareFx.BOSS_SCALE else 1
		board.gui.Size = UDim2.fromScale(3.4 * k, 1.2 * k)
		board.gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
		board.gui.Adornee = part
		board.gui.Parent = parent()
		board.boss = boss
		for i = 1, RareFx.MAX_STACKS do
			for _, bar in board.bars[i] do
				bar.BackgroundTransparency = if boss then RareFx.BOSS_BRIGHT else 0
			end
		end
		return board
	end
	function u.layout(board: any, mode: string, stacks: number)
		if mode == "digit" then
			for _, slot in board.slots do
				slot.frame.Visible = false
			end
			local first = board.slots[1].frame
			first.Position = UDim2.fromScale(0.5, 0.5)
			first.Visible = true
			board.digit.Text = tostring(stacks)
			board.digit.Visible = true
			return
		end
		board.digit.Visible = false
		local centers = RareFx.SlotCenters(stacks)
		for i, slot in board.slots do
			local c = centers[i]
			slot.frame.Visible = c ~= nil
			if c then
				slot.frame.Position = UDim2.fromScale(c.x, c.y)
			end
		end
	end
	function u.setMark(board: any, i: number, scale: number, flash: number)
		local slot = board.slots[i]
		if slot == nil then
			return
		end
		slot.scale.Scale = scale
		local color = GLOW:Lerp(Color3.new(1, 1, 1), flash)
		for _, bar in board.bars[i] do
			bar.BackgroundColor3 = color
		end
	end
	function u.release(board: any)
		pool.release(board)
	end
	return u
end

local function getUi(): any
	if ui == nil then
		ui = buildUi()
	end
	return ui
end

-- Hex marks -----------------------------------------------------------------------------------------------------------------

local function isBoss(e: any): boolean
	return e.kind == "Boss"
end

-- Marks hover 0.8 studs over the health bar (which sits size/2 + 1.0 (rig) or 1.5 above the part centre).
local function offsetY(e: any): number
	return e.size / 2 + (if e.rig then 1.0 else 1.5) + 1.3
end

-- Shows `stacks` marks on enemy entry `e` once the shot lands (`delay` s from now, nil = now). Stacks only ever rise
-- (several Hex dice share one count, so records may arrive in any order). Dropped silently over a cap; never gameplay.
function RareFx.HexMark(e: any, stacks: number, delay: number?, reduced: boolean): boolean
	stacks = math.clamp(math.floor(stacks), 0, RareFx.MAX_STACKS)
	if stacks <= 0 then
		return false
	end
	local fx = getHost()
	local function apply()
		if e.dead or e.part == nil or e.part.Parent == nil then
			return
		end
		local st = marks[e]
		if st and stacks <= st.stacks then
			return
		end
		local backend = getUi()
		local low = fx.Tier(false) == "Low" -- device tier only: reduced motion keeps the stack, just no pop
		local others = tally - (if st then st.counted else 0)
		local mode, counted = RareFx.Mode(stacks, low, others)
		if st == nil then
			local board = backend.acquire(e.part, offsetY(e), isBoss(e))
			if board == nil then
				return -- all boards busy: no marks, the damage bonus is the server's
			end
			st = { board = board, stacks = 0, counted = 0, run = nil }
			marks[e] = st
		end
		local first = st.stacks
		tally += counted - st.counted
		st.counted, st.stacks = counted, stacks
		backend.layout(st.board, mode, stacks)
		-- pop only the new hexagon(s); in digit mode the one hexagon pops
		local from = if mode == "digit" then 1 else first + 1
		local to = if mode == "digit" then 1 else stacks
		if reduced then
			for i = from, to do
				backend.setMark(st.board, i, 1, 0)
			end
			return
		end
		if st.run then
			st.run.cancel()
		end
		local t = 0
		local board = st.board
		for i = from, to do
			backend.setMark(board, i, 0.5, 1) -- hidden-small until the first frame, never a full-size flash
		end
		local function settle()
			for i = from, to do
				backend.setMark(board, i, 1, 0)
			end
		end
		st.run = fx.Run(function(dt: number): boolean
			t += dt
			local scale, flash = RareFx.Pop(t)
			for i = from, to do
				backend.setMark(board, i, scale, flash)
			end
			return t >= RareFx.POP + RareFx.FLASH
		end, function()
			settle()
			if st.run then
				st.run = nil
			end
		end)
		if st.run == nil then
			settle() -- over the global cap: marks appear without the pop
		end
	end
	if delay and delay > 0 then
		local t = 0
		local handle = fx.Run(function(dt: number): boolean
			t += dt
			if t >= delay then
				apply()
				return true
			end
			return false
		end)
		if handle then
			return true
		end
	end
	apply()
	return true
end

-- Enemy left (death, leak, match end): marks go back to the pool at once.
function RareFx.ClearEnemy(e: any)
	local st = marks[e]
	if st == nil then
		return
	end
	marks[e] = nil
	if st.run then
		st.run.cancel()
		st.run = nil
	end
	tally -= st.counted
	getUi().release(st.board)
end

function RareFx.Marked(): number
	return tally
end

-- Tithe payout ---------------------------------------------------------------------------------------------------------------
-- Reuses the shared MpFlight helper (NewDice\MpFlight.luau: Send = coins arc to the HUD MP meter, Tag = label floating up from
-- it). Kills within 0.25 s of an unlanded payout merge into it (one burst, summed label); at most 6 payouts fly at once.
RareFx.COALESCE = 0.25
RareFx.MAX_PAYOUTS = 6
RareFx.FLIGHT = 0.45
RareFx.BONUS_PX, RareFx.SMALL_PX = 22, 14 -- the bonus coin is 1.6x
local GOLD = Color3.fromHex("FFD700")

local flight: any = nil
local clock: () -> number = os.clock
local open: any = nil -- the newest payout that has not landed: { at, amount }
local payouts = 0

function RareFx.setFlight(f: any, c: (() -> number)?)
	flight = f
	clock = c or os.clock
	open, payouts = nil, 0
end

local function getFlight(): any
	if flight == nil then
		flight = require(script.Parent.MpFlight)
	end
	return flight
end

-- Coin sizes of one payout: first = the bonus coin. Low tier: bonus + one small coin.
function RareFx.CoinSizes(low: boolean): { number }
	local sizes = { RareFx.BONUS_PX }
	for _ = 1, if low then 1 else 5 do
		table.insert(sizes, RareFx.SMALL_PX)
	end
	return sizes
end

-- R Kill record: Tt = extra MP the server paid, Ts = the paying seat. Coins play only for the local player's seat; the
-- label shows the server's Tt. Reduced motion: no coins, just the label. Returns true when a payout started or merged.
function RareFx.Kill(e: any, record: { [string]: any }, localSeat: number, reduced: boolean): boolean
	local amount = record.Tt
	if type(amount) ~= "number" or amount <= 0 or record.Ts ~= localSeat then
		return false
	end
	local mp = getFlight()
	if reduced then
		mp.Tag("+" .. tostring(amount), GOLD)
		return true
	end
	local now = clock()
	if open and now - open.at < RareFx.COALESCE then
		open.amount += amount
		return true
	end
	if payouts >= RareFx.MAX_PAYOUTS then
		return false
	end
	local p = { at = now, amount = amount }
	open = p
	payouts += 1
	local sizes = RareFx.CoinSizes(getHost().Tier(false) == "Low")
	local colors = {}
	for i = 1, #sizes do
		colors[i] = GOLD
	end
	local done = false
	mp.Send(if e and e.part then e.part.Position else Vector3.zero, {
		count = #sizes,
		dur = RareFx.FLIGHT,
		icon = "coin",
		colors = colors,
		sizes = sizes,
		onArrive = function()
			if done then
				return
			end
			done = true
			payouts -= 1
			if open == p then
				open = nil
			end
			mp.Tag("+" .. tostring(p.amount), GOLD)
		end,
	})
	return true
end

-- Merge cue ------------------------------------------------------------------------------------------------------------------

function RareFx.Merge(id: string, cf: CFrame, reduced: boolean, k: number?): any
	local spec = StylesRares.Merge[id]
	if spec == nil then
		return nil
	end
	return require(script.Parent.Parent.EmitterLayers).Play(spec, cf, reduced, k)
end

return RareFx
