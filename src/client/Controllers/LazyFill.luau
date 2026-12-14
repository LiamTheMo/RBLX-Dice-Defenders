-- Builds the cells of a long ScrollingFrame list without a freeze: the first screenful at once, the rest in small
-- time-budgeted batches on Heartbeat, nearest the scroll window first (re-ranked when the user scrolls).
--   LazyFill.run(scroll, items, build, opts?) -> handle
--     scroll   the ScrollingFrame that holds (or will hold) the cells
--     items    the entries still to build; `build(item, index)` creates one real cell (index = position in `items`)
--     opts.placeholder  (item, index) -> Instance: an invisible stand-in with the cell's LayoutOrder, parented to `scroll` here so
--                       the layout and canvas keep their final size from the first frame; destroyed once its cell is built
--     opts.sync         how many cells (nearest the window) are built before run returns (default 0)
--     opts.budget       seconds of building per frame (default 0.004)
--     opts.onDone       called once when everything is built (not after Cancel)
--   handle:Cancel()     stops, destroys the placeholders that are still waiting; safe to call twice
--   handle:IsDone()     true when all built, or cancelled
-- Cancel it before rebuilding the list; it also cancels itself if `scroll` is destroyed.
local RunService = game:GetService("RunService")

local LazyFill = {}

local DEFAULT_BUDGET = 0.004

function LazyFill.run(scroll: ScrollingFrame, items: { any }, build: (any, number) -> (), opts: any?)
	opts = opts or {}
	local budget = opts.budget or DEFAULT_BUDGET
	local holders: { [number]: Instance } = {}
	local order: { number } = {} -- indices still to build, nearest first
	local conns: { RBXScriptConnection } = {}
	local done, dirty, head = false, true, 1

	local make = opts.placeholder
	for i, item in items do
		if make then
			local ph = make(item, i)
			ph.Parent = scroll
			holders[i] = ph
		end
		order[i] = i
	end

	-- Distance (px) of a cell from the visible window; cells the layout has not sized yet rank last, in list order.
	local function rank()
		local winTop, winH = scroll.AbsolutePosition.Y, scroll.AbsoluteWindowSize.Y
		local dist = {}
		for i = head, #order do
			local idx = order[i]
			local ph = holders[idx]
			local d = 1e6
			if ph and ph.Parent and (ph :: any).AbsoluteSize.Y > 0 then
				local y = (ph :: any).AbsolutePosition.Y - winTop
				d = math.max(-(y + (ph :: any).AbsoluteSize.Y), y - winH, 0)
			end
			dist[idx] = d
		end
		local rest = table.move(order, head, #order, 1, {})
		table.sort(rest, function(a, b)
			if dist[a] ~= dist[b] then
				return dist[a] < dist[b]
			end
			return a < b
		end)
		order, head = rest, 1
		dirty = false
	end

	local handle = {}

	local function stop()
		done = true
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		for _, ph in holders do
			ph:Destroy()
		end
		table.clear(holders)
	end

	local function buildOne()
		local idx = order[head]
		head += 1
		local ok, err = pcall(build, items[idx], idx)
		if not ok then
			warn(("[LazyFill] build failed: %s"):format(tostring(err)))
		end
		local ph = holders[idx]
		if ph then
			holders[idx] = nil
			ph:Destroy()
		end
	end

	local function finish()
		stop()
		if opts.onDone then
			opts.onDone()
		end
	end

	function handle:Cancel()
		if not done then
			stop()
		end
	end
	function handle:IsDone(): boolean
		return done
	end

	if #order == 0 then
		done = true
		if opts.onDone then
			opts.onDone()
		end
		return handle
	end

	rank()
	for _ = 1, math.min(opts.sync or 0, #order) do
		buildOne()
	end
	if head > #order then
		finish()
		return handle
	end

	table.insert(
		conns,
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			dirty = true
		end)
	)
	table.insert(conns, scroll.Destroying:Connect(stop))
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if done then
				return
			end
			if dirty then
				rank()
			end
			local t0 = os.clock()
			repeat -- at least one cell per frame, so the list always completes
				buildOne()
			until head > #order or os.clock() - t0 >= budget or done
			if head > #order and not done then
				finish()
			end
		end)
	)
	return handle
end

return LazyFill
