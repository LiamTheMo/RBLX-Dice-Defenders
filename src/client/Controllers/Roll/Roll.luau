-- Roll menu controller: one Shell hosting the Roll View, for one pool: "Standard" (the lobby's rolling station) or "Event" (Ashtara on the
-- Odyssey island; Lobby.OpenEvent keeps it shut while the event is closed).
-- Roll.new(parent, { name, pool, hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Renders the server's numbers only: odds, prices, pity max from Catalog.Roll, Gems / pity count /
-- RollAllowed from Meta. ROLL 1 and the big button (ten, or with the Roll Max setting as many as the Gems cover) send Roll(pool, count); AUTO ROLL
-- is a switch (its pass) that makes a press repeat itself; the draw arrives as RollResult (the reveal popup, plus a toast; the featured dice never change with a roll). Not allowed (paid random items policy): buttons off and
-- "Not available in your region". The Event pool has its own currency and pity, and no rotation timer.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local DiceFx = require(script.Parent.Parent.Effects.Dice)
local NetClient = require(script.Parent.Parent.NetClient)
local RaidDropShow = require(script.Parent.Parent.Play.RaidDropShow)
local OddsPopup = require(script.Parent.OddsPopup)
local RollFlow = require(script.Parent.RollFlow)
local EventRoll = require(script.Parent.Cutscene.EventRoll)
local RollCutscene = require(script.Parent.Cutscene.RollCutscene)
local RollLogic = require(script.Parent.RollLogic)
local RollRevealView = require(script.Parent.RollRevealView)
local RollSettings = require(script.Parent.RollSettings)
local RollSprites = require(script.Parent.RollSprites)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Purchase = require(script.Parent.Parent.Shop.Purchase)
local Shell = require(script.Parent.Parent.Bag.Shell)
local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)
local View = require(script.Parent.View)

local BOOSTS = { "RollPot1", "SuperPot1", ShopLogic.VIP_ID, ShopLogic.AUTO_ID }
local LOOK = {
	Standard = {
		Title = "ROLL",
		Back = RollSprites.Back.Image,
		Spots = { { X = 138, Y = 226, Edge = 114 }, { X = 336, Y = 212, Edge = 150 }, { X = 528, Y = 226, Edge = 114 } }, -- the Secret stands fourth
		Tiles = { "Gems1200", "Gems3500", "Gems8000", "Gems16000", table.unpack(BOOSTS) },
	},
	Event = { -- Ashtara dances behind them
		Title = "LEGENDS OF URUK",
		Back = RollSprites.BackEvent.Image,
		Spots = { { X = 112, Y = 240, Edge = 112 }, { X = 336, Y = 234, Edge = 140 }, { X = 560, Y = 240, Edge = 112 } },
		Tiles = { "Lapis200", "Lapis500", "Lapis1200", "Lapis3000", table.unpack(BOOSTS) },
	},
}
local REPLIES = RollFlow.REPLIES
local PRESS_COOLDOWN = 0.1 -- UX throttle only (10 presses per second)

local Roll = {}
Roll.__index = Roll

function Roll.new(parent, deps)
	local self = setmetatable({}, Roll)
	local hud = deps.hud
	local conns = {}
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = deps.name,
		free = true,
		banner = { text = LOOK[deps.pool].Title },
	})
	local view = View.new(shell.Slots.Content, LOOK[deps.pool])
	local odds = OddsPopup.new(shell)

	local POOL = deps.pool -- its Catalog pool
	local Cut: any = if POOL == "Event" then EventRoll else RollCutscene -- Ashtara has her own
	local ACTION = deps.name .. "Close"
	local function currency(
		pool: any
	): string -- the Meta key the pool is paid with ("Gems", "Lapis"); it is also its name
		return pool and pool.Currency or "Gems"
	end

	local shown -- the Catalog / Meta fields the last render drew
	local function discount() -- the server's VIP roll discount percent (0 when none)
		local meta = NetClient.LastMeta
		return if meta and type(meta.RollDiscountPct) == "number" then meta.RollDiscountPct else 0
	end
	local function maxCap() -- most rolls the big button buys: ten, or the server's cap with Roll Max on
		if not SettingsLogic.get("rollMax") then
			return RollLogic.BIG
		end
		local catalog = NetClient.LastCatalog
		local roll = type(catalog) == "table" and catalog.Roll
		return if type(roll) == "table" and type(roll.MaxCount) == "number" then roll.MaxCount else 50
	end
	-- AUTO ROLL needs its pass. Skip Roll Animation decides whether it plays the cutscene.
	local function owns(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.AutoRollOwned == true
	end
	local autoOn = false -- the AUTO ROLL switch: while it is on, a roll press repeats itself until a tap on the popup, a refusal or a closed menu
	local turn = 0 -- counts the rolls: a repeat that was waiting gives way to a roll pressed by hand
	local function autoActive(): boolean
		return owns() and autoOn
	end
	local function luck() -- the Roll Potion's boost while it runs
		return RollLogic.luck(NetClient.LastCatalog, NetClient.LastMeta, os.time())
	end
	local function shop() -- what the shop tiles read
		return ShopLogic.data(NetClient.LastCatalog, NetClient.LastMeta, NetClient.Last)
	end
	-- (pool, gems, allowed, pity bars, key of those) from the latest Catalog and Meta
	local function inputs()
		local pool = RollLogic.pool(NetClient.LastCatalog, POOL)
		local meta = NetClient.LastMeta
		local gems = if meta and type(meta[currency(pool)]) == "number" then meta[currency(pool)] else nil
		local allowed = meta ~= nil and meta.RollAllowed == true
		local pity = if pool then RollLogic.pityBars(pool, meta) else {}
		local counts = ""
		for _, bar in pity do
			counts ..= bar.Count .. ","
		end
		return pool,
			gems,
			allowed,
			pity,
			`{pool ~= nil}|{pool and table.concat(pool.Featured, ",")}|{gems}|{allowed}|{counts}|{discount()}|{maxCap()}|{(
				luck() or {}
			).Mul}|{ShopLogic.key(shop())}`
	end
	local function render()
		local pool, gems, allowed, pity, key = inputs()
		shown = key
		local catalog, meta = NetClient.LastCatalog, NetClient.LastMeta
		local autoOffer = if meta then meta.AutoRollOffer else nil
		view:Render({
			Featured = RollLogic.featured(pool, luck()),
			Period = if POOL == "Standard" and catalog and catalog.Roll then catalog.Roll.FeaturedPeriod else nil, -- the event's three stay
			Secret = POOL == "Standard" and pool ~= nil, -- the event's Secret is a featured one
			Pity = pity,
			Buttons = RollLogic.buttons(pool, gems, allowed, discount(), maxCap()),
			Currency = currency(pool),
			Tiles = RollLogic.tiles(shop(), pool, LOOK[POOL].Tiles, discount()),
			Auto = { On = autoActive(), Price = if autoOffer and not owns() then autoOffer.Robux else nil },
			Region = not allowed,
		})
	end

	-- ROLL 1 / ROLL 10: RollFlow gates (one request, 0.6 s spin, 10 s timeout); the server checks everything again.
	local flow = RollFlow.new()
	local cooling = false -- short press cooldown (UX only)
	local pressed, pressedMax = 1, false
	local wake -- the pending flow tick
	local apply
	local refused = false -- the last press failed for a real reason (not loaded, region, gems), not because a roll was still settling
	local press -- (count, isMax) -> started?; both roll buttons and the Auto Roll loop (declared before apply, which calls it)
	local function endCut() -- every exit path of a cutscene (done, abort, error, timeout, stale, no station)
		Cut.Abort() -- also fades the score out
	end
	local function startCut()
		Cut.Start({
			reduced = SettingsLogic.get("reducedMotion") == true,
			hideUi = function(hidden)
				local scaled = shell.Bag:FindFirstChild("Scaled")
				if scaled then
					scaled.Visible = not hidden
				end
				hud.Hud.Visible = not hidden
			end,
			onDone = function()
				apply(flow:Done(os.clock())) -- nil unless the flow is still Playing
			end,
		})
	end
	local function schedule()
		if wake then
			task.cancel(wake)
			wake = nil
		end
		local t = flow:Next()
		if t then
			wake = task.delay(math.max(0, t - os.clock()), function()
				wake = nil
				apply(flow:Tick(os.clock()))
			end)
		end
	end
	function apply(a)
		if a then
			if a.toast then
				deps.toast(
					if a.toast == REPLIES.Insufficient
						then `Not enough {currency(RollLogic.pool(NetClient.LastCatalog, POOL))}`
						else a.toast
				)
			end
			if a.late then -- paid for after the flow moved on: always toast, show it only in an open, idle menu
				deps.toast(RollLogic.resultToast(a.late.Results))
				if shell:IsOpen() and flow:IsIdle() then
					render()
				end
			elseif a.show == "playing" then
				if Cut.IsActive() then
					RaidDropShow.Warm(a.result.Results)
					local rem = Cut.Known(a.result)
					apply(flow:Deadline(os.clock() + rem + 2))
				else -- the director ended before the result: show it at once
					endCut()
					apply(flow:Done(os.clock()))
					return
				end
			elseif a.show == "rolling" then
				if a.cut then
					startCut()
				end
				view:SetRolling({ Max = pressedMax })
			elseif a.show == "reveal" then
				if a.abort then
					endCut() -- watchdog
				end
				local results = a.result.Results
				local skip = SettingsLogic.get("skipRollAnimation")
				RaidDropShow.Rolled(results, skip, endCut) -- yields
				if not shell:IsOpen() then -- the menu closed behind the film
					deps.toast(RollLogic.resultToast(results))
					return
				end
				view:SetRolling(nil) -- the reveal popup is the feedback: no "+N dice" toast over it
				render()
				local auto = autoActive()
				local keep = auto and skip -- skipping: the popup stays, its cells are wiped and refilled; else it closes for the cutscene
				RollRevealView.Show(shell.Bag, results, {
					reduced = SettingsLogic.get("reducedMotion") == true,
					auto = auto,
					keep = keep,
					onStop = function() -- a tap on the popup ends the loop
						autoOn = false
						render() -- the button says OFF
					end,
					onClose = function(kept) -- every rolled die scatters over the screen and floats into the Bag
						if auto then -- roll again; a refusal (gems, region, closed menu) ends the loop and closes a kept popup
							local mine = turn
							local function again(tries: number) -- waits out a flow or cooldown that is still settling; only a real refusal ends it
								if turn ~= mine then
									return
								elseif not autoActive() or not shell:IsOpen() then
									if kept then
										RollRevealView.Close()
									end
								elseif not flow:IsIdle() or cooling or Cut.IsActive() then -- a cutscene still fading back in ends first
									if tries > 0 then
										task.delay(0.1, again, tries - 1)
									elseif kept then
										RollRevealView.Close()
									end
								elseif not press(pressed, pressedMax) then
									if refused then
										RollRevealView.Close() -- not enough gems / region: the loop ends, the switch stays
									elseif tries > 0 then
										task.delay(0.1, again, tries - 1) -- a press that was only blocked for the moment: try again
									end
								end
							end
							task.delay(0.1, again, 30)
						end
						if deps.fly then
							local groups = {}
							for _, r in results do
								table.insert(groups, { Kind = "Die", Id = r.Id, Scatter = true })
							end
							deps.fly(groups)
						end
					end,
				})
			elseif a.show == "idle" then
				if not a.settle then -- a settle follows the reveal: the director is still fading back in
					endCut() -- error / timeout / stale: restore under the existing toast
				end
				view:SetRolling(nil)
				render() -- buttons back to the current Meta's state
			end
		end
		schedule()
	end
	function press(count, isMax)
		refused = false
		local blocked = flow:Blocked()
		if blocked then
			apply(blocked)
			return false
		elseif cooling then
			return false
		end
		local meta = NetClient.LastMeta
		local pool = RollLogic.pool(NetClient.LastCatalog, POOL)
		if isMax and meta and pool then -- the big button: what the Gems cover right now (the server re-prices it)
			count = RollLogic.maxCount(pool, meta[currency(pool)] or 0, discount(), maxCap())
		end
		refused = true -- every refusal from here on is a real one
		if meta == nil or pool == nil then
			deps.toast(REPLIES.NotLoaded)
			return false
		elseif meta.RollAllowed ~= true then
			deps.toast(REPLIES.Restricted)
			return false
		elseif isMax and not RollLogic.maxUsable(count) then
			deps.toast(`Need {currency(pool)} for {RollLogic.MAX_MIN + 1}+ rolls`)
			return false
		elseif not RollLogic.canAfford(meta[currency(pool)], RollLogic.price(pool, count, discount())) then
			deps.toast(`Not enough {currency(pool)}`)
			return false
		end
		refused = false
		cooling = true
		task.delay(PRESS_COOLDOWN, function()
			cooling = false
		end)
		turn += 1
		pressed, pressedMax = count, isMax == true
		local instant = SettingsLogic.get("skipRollAnimation")
		local cut = not instant and Cut.Available(NetClient.Last and NetClient.Last.Phase or nil)
		local a = flow:Press(os.clock(), instant or SettingsLogic.get("reducedMotion") == true, cut)
		apply(a)
		task.spawn(function()
			local ok, code
			ok, code = NetClient.Request("Roll", POOL, count)
			apply(flow:Reply(a.gen, ok, code, os.clock()))
		end)
		return true
	end
	view:OnRoll(press) -- once, or again and again while AUTO ROLL is on
	view:OnAuto(function() -- only the switch: it never rolls by itself
		if not owns() then
			Purchase.Press(ShopLogic.AUTO_ID, deps.toast)
			return
		end
		autoOn = not autoOn
		render()
	end)
	view:OnOdds(function()
		local pool, boost = RollLogic.pool(NetClient.LastCatalog, POOL), luck()
		if pool then
			odds:Open({
				Groups = RollLogic.diceOdds(pool, boost),
				Featured = RollLogic.featured(pool, boost),
				Pity = pool.Pity,
				Luck = boost and boost.Mul,
				ShinyPct = NetClient.LastCatalog.Roll.ShinyPct,
			})
		end
	end)
	view:OnGear(function()
		RollSettings.Show(shell.Slots.Content)
	end)
	view:OnBuy(function(id)
		Purchase.Press(id, deps.toast)
	end)
	local function refresh()
		if shell:IsOpen() and flow:IsIdle() and select(5, inputs()) ~= shown then -- only on a visible change, never mid-roll (settle renders)
			render()
		end
	end
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if not shell:IsOpen() then
				return
			end
			if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close()
			else
				refresh()
			end
		end)
	)
	if POOL == "Event" then
		local function warm(snap) -- as soon as this player may roll there
			if snap and snap.FeatureAccess and snap.FeatureAccess.EventUruk == true then
				Cut.Warm()
			end
		end
		warm(NetClient.Last)
		table.insert(conns, NetClient.State:Connect(warm))
	end
	table.insert(conns, { Disconnect = SettingsLogic.onChanged(refresh) }) -- Roll Max
	table.insert(conns, NetClient.Meta:Connect(refresh))
	table.insert(conns, NetClient.Catalog:Connect(refresh))
	local function warmFeatured()
		for _, die in RollLogic.featured(RollLogic.pool(NetClient.LastCatalog, POOL)) do
			DiceFx.WarmIdle(die.Id)
		end
	end
	if POOL == "Standard" then
		warmFeatured()
		table.insert(conns, NetClient.Catalog:Connect(warmFeatured))
	end
	table.insert(
		conns,
		NetClient.RollResult:Connect(function(r)
			if type(r) ~= "table" or r.Pool ~= POOL or type(r.Results) ~= "table" or #r.Results == 0 then
				return
			end
			apply(flow:Result(r, os.clock()))
		end)
	)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
		view:SetActive(false)
		local closed = flow:Close(os.clock())
		if wake then
			task.cancel(wake)
			wake = nil
		end
		endCut()
		view:SetRolling(nil)
		RollRevealView.Close()
		RollSettings.Close(shell.Slots.Content)
		if closed and closed.late then -- paid for but closed before the reveal: still tell the player
			deps.toast(RollLogic.resultToast(closed.late.Results))
		end
	end)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)

	self.Shell, self.View, self._conns = shell, view, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		render()
		view:SetActive(true)
		shell:Open()
		hud:SetBagMode(true, "Roll")
		local meta = NetClient.LastMeta
		if meta and meta.RollAllowed ~= true then
			deps.toast(REPLIES.Restricted)
		end
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Roll:Open()
	self._open()
end

function Roll:Close()
	self.Shell:Close()
end

function Roll:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Roll:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Roll:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close() -- unbinds ButtonB and restores the HUD
	end
	self.View:Destroy()
	self.Shell:Destroy()
end

return Roll
