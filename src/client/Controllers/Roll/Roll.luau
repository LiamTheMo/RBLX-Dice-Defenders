-- Roll menu controller: one Shell (banner, close, STANDARD / EVENT tabs) hosting the Roll View.
-- Roll.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Renders the server's numbers only: odds, prices, pity max from Catalog.Roll, Gems / pity count /
-- RollAllowed from Meta. ROLL 1 / ROLL 10 send Roll(pool, count); ROLL MAX only above 10 affordable rolls; the draw arrives as RollResult (the
-- reveal popup, plus a toast; the featured-dice panel never changes with a roll). Not allowed (paid random items policy): buttons off and
-- "Not available in your region". The EVENT tab shows "No event right now"; no rotation timer exists (plan A8), so none is drawn and the tab row has no gap for one.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local NetClient = require(script.Parent.Parent.NetClient)
local RollFlow = require(script.Parent.RollFlow)
local RollCutscene = require(script.Parent.Cutscene.RollCutscene)
local RollCutsceneSounds = require(script.Parent.Cutscene.RollCutsceneSounds)
local RollLogic = require(script.Parent.RollLogic)
local RollMusicDuck = require(script.Parent.Cutscene.RollMusicDuck)
local RollRevealView = require(script.Parent.RollRevealView)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shell = require(script.Parent.Parent.Bag.Shell)
local View = require(script.Parent.View)

local ACTION = "RollClose"
local POOLS = { "Standard", "Event" }
local POOL = "Standard" -- the Catalog pool the STANDARD tab shows and rolls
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
		name = "Roll",
		free = true,
		banner = { text = "ROLL" },
	})
	shell:SetTabs({ { Id = "Standard", Label = "STANDARD" }, { Id = "Event", Label = "EVENT" } })
	local view = View.new(shell.Slots.Content)

	local shown -- the Catalog / Meta fields the last render drew
	local autoKey
	local function starterRoll(meta)
		local tutorial = meta and meta.Tutorial
		return if tutorial and tutorial.Stage == "Roll" then tutorial else nil
	end
	local function discount() -- the server's VIP roll discount percent (0 when none)
		local meta = NetClient.LastMeta
		return if meta and type(meta.RollDiscountPct) == "number" then meta.RollDiscountPct else 0
	end
	local function vipOffer() -- the VIP pass for sale { PassId, Robux, Pct }, or nil (owned / not created)
		local meta = NetClient.LastMeta
		local o = meta and meta.VipOffer
		return if type(o) == "table" and type(o.PassId) == "number" and type(o.Robux) == "number" then o else nil
	end
	local function maxCap() -- most rolls one ROLL MAX buys (server Catalog)
		local catalog = NetClient.LastCatalog
		local roll = type(catalog) == "table" and catalog.Roll
		return if type(roll) == "table" and type(roll.MaxCount) == "number" then roll.MaxCount else 50
	end
	-- Auto Roll and Skip animation are saved settings (SettingsDefs tab ROLL) and only act for owners of the pass.
	local function owns(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.AutoRollOwned == true
	end
	local function autoActive(): boolean
		return owns() and SettingsLogic.get("autoRoll") == true
	end
	local function skipActive(): boolean
		return owns() and SettingsLogic.get("skipRollAnimation") == true
	end
	local function autoState() -- { Owned, On, Robux } for the AUTO bar, or nil (no pass to sell or own)
		local meta = NetClient.LastMeta
		if meta and meta.AutoRollOwned == true then
			return {
				Owned = true,
				On = SettingsLogic.get("autoRoll") == true,
				Skip = SettingsLogic.get("skipRollAnimation") == true,
			}
		end
		local o = meta and meta.AutoRollOffer
		return if type(o) == "table" and type(o.PassId) == "number"
			then { Owned = false, Robux = o.Robux, PassId = o.PassId }
			else nil
	end
	function autoKey()
		local a = autoState()
		return if a then `{a.Owned}{a.On}{a.Skip}` else "-"
	end
	-- (pool, gems, allowed, pity count, key of those) from the latest Catalog and Meta
	local function inputs()
		local pool = RollLogic.pool(NetClient.LastCatalog, POOL)
		local meta = NetClient.LastMeta
		local gems = if meta and type(meta.Gems) == "number" then meta.Gems else nil
		local allowed = meta ~= nil and meta.RollAllowed == true
		local pity = RollLogic.pityCount(meta, POOL)
		local starter = starterRoll(meta)
		return pool,
			gems,
			allowed,
			pity,
			`{pool ~= nil}|{pool and table.concat(pool.Featured, ",")}|{gems}|{allowed}|{pity}|{starter and starter.Rolls}|{discount()}|{vipOffer() ~= nil}|{autoKey()}`
	end
	local function render()
		local pool, gems, allowed, pity, key = inputs()
		shown = key
		local starter = starterRoll(NetClient.LastMeta)
		if starter then
			view:SetFeatured(RollLogic.featured(pool), `STARTER DICE {starter.Rolls}/{starter.RollCount}`)
			view:SetOdds({ { Rarity = "Common", Pct = 100, Text = "100%" } })
			view:SetPity({ Count = starter.Rolls, Max = starter.RollCount, Rarity = "Starter" })
			local left = starter.RollCount - starter.Rolls -- ROLL MAX draws every starter still missing
			view:SetButtons({
				{ Count = 1, Price = "-", Enabled = false },
				{ Count = 10, Price = "-", Enabled = false },
				{ Count = left, Price = left * starter.RollCost, Enabled = true, Max = true },
			})
			view:SetVip(nil)
			view:SetAuto(nil)
			view:SetNotice("starter")
			return
		end
		local catalog = NetClient.LastCatalog
		view:SetBannerPeriod(catalog and catalog.Roll and catalog.Roll.FeaturedPeriod)
		view:SetFeatured(RollLogic.featured(pool))
		view:SetOdds(RollLogic.oddsRows(pool))
		view:SetPity(if pool then { Count = pity, Max = pool.Pity.Max, Rarity = pool.Pity.Rarity } else nil)
		view:SetButtons(RollLogic.buttons(pool, gems, allowed, discount(), maxCap()))
		local offer = vipOffer()
		view:SetVip(if offer and allowed then { Pct = offer.Pct, Robux = offer.Robux } else nil)
		view:SetAuto(if allowed then autoState() else nil)
		view:SetNotice(if not allowed then "region" else nil) -- region lock shows in the chip; too few gems still shows the price (the click toasts why)
	end

	-- ROLL 1 / ROLL 10: RollFlow gates (one request, 0.6 s spin, 10 s timeout); the server checks everything again.
	local flow = RollFlow.new()
	local cooling = false -- short press cooldown (UX only)
	local pressed, pressedMax = 1, false
	local wake -- the pending flow tick
	local apply
	local refused = false -- the last press failed for a real reason (not loaded, region, gems), not because a roll was still settling
	local press -- (count, isMax) -> started?; ROLL 1 / 10 / MAX and the Auto Roll loop (declared before apply, which calls it)
	local function endCut() -- every exit path of a cutscene (done, abort, error, timeout, stale, no station)
		RollMusicDuck.Restore()
		RollCutscene.Abort() -- also fades the score out
	end
	local function startCut()
		RollMusicDuck.Duck()
		RollCutscene.Start({
			reduced = SettingsLogic.get("reducedMotion") == true,
			hideUi = function(hidden)
				local scaled = shell.Bag:FindFirstChild("Scaled")
				if scaled then
					scaled.Visible = not hidden
				end
				hud.Hud.Visible = not hidden
			end,
			onDone = function()
				RollMusicDuck.Restore()
				apply(flow:Done(os.clock())) -- nil unless the flow is still Playing
			end,
			onCue = function(name, pitch, volume)
				if name ~= "Duck" and name ~= "Unduck" then
					RollCutsceneSounds.Play(name, pitch, volume)
				end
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
				deps.toast(a.toast)
			end
			if a.late then -- paid for after the flow moved on: always toast, show it only in an open, idle menu
				deps.toast(RollLogic.resultToast(a.late.Results))
				if shell:IsOpen() and flow:IsIdle() then
					render()
				end
			elseif a.show == "playing" then
				if RollCutscene.IsActive() then
					local rem = RollCutscene.Known(a.result)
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
				view:SetRolling({
					Count = pressed,
					Max = pressedMax,
				})
			elseif a.show == "reveal" then
				if a.abort then
					endCut() -- watchdog
				end
				view:SetRolling(nil) -- the reveal popup is the feedback: no "+N dice" toast over it
				render()
				local results = a.result.Results
				local auto = autoActive()
				local keep = auto and skipActive() -- Auto Roll + Skip animation: the popup stays, its cells are wiped and refilled
				RollRevealView.Show(shell.Bag, results, {
					reduced = SettingsLogic.get("reducedMotion") == true, -- Skip animation still pops each cell
					auto = auto,
					keep = keep,
					onStop = function() -- a tap on the kept popup ends Auto Roll
						SettingsLogic.set("autoRoll", false)
						render()
					end,
					onClose = function(kept) -- every rolled die scatters over the screen and floats into the Bag
						if auto then -- roll again; a refusal (gems, region, closed menu) ends the loop and closes a kept popup
							local function again(tries: number) -- waits out a flow or cooldown that is still settling; only a real refusal ends it
								if not autoActive() or not shell:IsOpen() then
									if kept then
										RollRevealView.Close()
									end
								elseif not flow:IsIdle() or cooling then
									if tries > 0 then
										task.delay(0.1, again, tries - 1)
									elseif kept then
										RollRevealView.Close()
									end
								elseif not press(pressed, pressedMax) then
									if refused then
										SettingsLogic.set("autoRoll", false) -- not enough gems / region: Auto Roll switches itself off
										render()
										RollRevealView.Close()
									elseif tries > 0 then
										task.delay(0.1, again, tries - 1) -- a press that was only blocked for the moment: try again
									end
								end
							end
							task.delay(0.1, again, 30)
						end
						if a.result.Pool == "Tutorial" then
							NetClient.Report("TutorialRevealClosed")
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
		local starter = starterRoll(meta)
		local pool = RollLogic.pool(NetClient.LastCatalog, POOL)
		if isMax and meta and pool and not starter then -- ROLL MAX: every roll the Gems cover right now (the server re-prices it)
			count = RollLogic.maxCount(pool, meta.Gems, discount(), maxCap())
		end
		refused = true -- every refusal from here on is a real one
		if meta == nil or pool == nil then
			deps.toast(REPLIES.NotLoaded)
			return false
		elseif starter and not isMax then
			deps.toast("Tap ROLL MAX to roll your starter dice.")
			return false
		elseif not starter and meta.RollAllowed ~= true then
			deps.toast(REPLIES.Restricted)
			return false
		elseif isMax and not starter and not RollLogic.maxUsable(count) then -- ROLL MAX needs gems for more than MAX_MIN rolls
			deps.toast(`Need gems for {RollLogic.MAX_MIN + 1}+ rolls`)
			return false
		elseif not starter and not RollLogic.canAfford(meta.Gems, RollLogic.price(pool, count, discount())) then
			deps.toast(REPLIES.Insufficient)
			return false
		end
		refused = false
		cooling = true
		task.delay(PRESS_COOLDOWN, function()
			cooling = false
		end)
		pressed, pressedMax = count, isMax == true
		local cut = not skipActive() and RollCutscene.Available(NetClient.Last and NetClient.Last.Phase or nil)
		local a = flow:Press(os.clock(), SettingsLogic.get("reducedMotion") == true or skipActive(), cut)
		apply(a)
		task.spawn(function()
			local ok, code
			if starter then
				ok, code = NetClient.Request("TutorialAction", "RollAll", "")
			else
				ok, code = NetClient.Request("Roll", POOL, count)
			end
			apply(flow:Reply(a.gen, ok, code, os.clock()))
		end)
		return true
	end
	view:OnRoll(press)
	view:OnAuto(function()
		local a = autoState()
		if a and a.Owned then
			SettingsLogic.set("autoRoll", SettingsLogic.get("autoRoll") ~= true)
			render()
		elseif a then -- the server learns of the purchase from PromptGamePassPurchaseFinished and pushes AutoRollOwned
			pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, Players.LocalPlayer, a.PassId)
		end
	end)
	view:OnSkip(function()
		local a = autoState()
		if a and a.Owned then
			SettingsLogic.set("skipRollAnimation", SettingsLogic.get("skipRollAnimation") ~= true)
			render()
		elseif a then -- no pass: the same purchase prompt as AUTO ROLL
			pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, Players.LocalPlayer, a.PassId)
		end
	end)
	view:OnVip(function()
		local offer = vipOffer()
		if offer then -- the server learns of the purchase from PromptGamePassPurchaseFinished and pushes the discount
			pcall(MarketplaceService.PromptGamePassPurchase, MarketplaceService, Players.LocalPlayer, offer.PassId)
		end
	end)
	view:OnInfo(function()
		if starterRoll(NetClient.LastMeta) then
			deps.toast("ROLL MAX uses your free tutorial Gems and gives five different dice.")
			return
		end
		local pool = RollLogic.pool(NetClient.LastCatalog, POOL)
		deps.toast(
			if pool
				then `Base odds per roll; pity gives a {pool.Pity.Rarity} die by roll {pool.Pity.Max}`
				else REPLIES.NotLoaded
		)
	end)
	shell:OnTab(function(i)
		view:SetPool(POOLS[i])
	end)
	shell:SetTab(1)

	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if not shell:IsOpen() then
				return
			end
			if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close()
			end
		end)
	)
	local function refresh()
		if shell:IsOpen() and flow:IsIdle() and select(5, inputs()) ~= shown then -- only on a visible change, never mid-roll (settle renders)
			render()
		end
	end
	table.insert(conns, NetClient.Meta:Connect(refresh))
	table.insert(conns, NetClient.Catalog:Connect(refresh))
	table.insert(
		conns,
		NetClient.RollResult:Connect(function(r)
			if
				type(r) ~= "table"
				or (r.Pool ~= POOL and r.Pool ~= "Tutorial")
				or type(r.Results) ~= "table"
				or #r.Results == 0
			then
				return
			end
			apply(flow:Result(r, os.clock()))
		end)
	)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
		local closed = flow:Close(os.clock())
		if wake then
			task.cancel(wake)
			wake = nil
		end
		endCut()
		view:SetRolling(nil)
		RollRevealView.Close()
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
		shell:Open()
		NetClient.Report("RollOpened")
		hud:SetBagMode(true, "Roll")
		local meta = NetClient.LastMeta
		if meta and not starterRoll(meta) and meta.RollAllowed ~= true then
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
