-- Bag controller: one Shell, three tabs (DICE, ITEMS, COSMETICS), per-tab view state until close. Reads NetClient, sends intents only
-- (EquipDeck, BagAction); the deck and inventory change when the server pushes Meta, never optimistically.
-- Bag.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> bag :Open(tab: number?) :Close() :Toggle() :IsOpen() :Destroy()

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Shell)
local Parts = require(script.Parent.Parts)
local TeamsPopup = require(script.Parent.TeamsPopup)
local QtyPopup = require(script.Parent.QtyPopup)
local EvolvePopup = require(script.Parent.EvolvePopup)
local EvolveLogic = require(script.Parent.EvolveLogic)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Sprites = require(script.Parent.BagSprites)
local DieSprites = require(script.Parent.Parent.Sprites)
local BagLogic = require(script.Parent.BagLogic)
local Dice = require(script.Parent.Tabs.Dice)
local Items = require(script.Parent.Tabs.Items)
local Cosmetics = require(script.Parent.Tabs.Cosmetics)

local ACTION = "BagClose"
local SEND_GAP = 0.1 -- server rate is 10/s: stay at or under it

local TABS = { Dice, Items, Cosmetics }

-- BagAction replies (NetClient refusals included) and successes, shown through the Bag's toast.
local REPLIES = {
	UnknownItem = "Unknown item",
	NotOwned = "You don't own that",
	Insufficient = "You don't have that many",
	NotSellable = "Can't be sold",
	NotUsable = "Can't be used",
	Overflow = "You can't hold that much",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Network = "Connection problem",
}
local UPGRADE_REPLIES = { -- UpgradeDie refusals; anything unlisted reads "Something went wrong", never a raw code
	MaxLevel = "Already max level",
	UnknownDie = "Unknown die",
	NotOwned = "You don't own that",
	WrongPhase = "Not during a match",
	RateLimited = "Too fast, try again",
	Insufficient = "Not enough copies",
	NoGold = "Not enough gold",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Network = "Connection problem",
}
local MASTERY_REPLIES = { -- RaiseMastery refusals
	ComingSoon = "Coming soon",
	LevelTooLow = "Reach the top level first",
	MaxMastery = "Already max mastery",
	UnknownDie = "Unknown die",
	NotOwned = "You don't own that",
	WrongPhase = "Not during a match",
	RateLimited = "Too fast, try again",
	Insufficient = "Not enough copies",
	NotLoaded = "Still loading",
	NotOwner = "This server is in use",
	Network = "Connection problem",
}
local DONE = {
	Sell = "Sold",
	Use = "Used",
	Equip = "Equipped",
	Unequip = "Unequipped",
	Tablet = "+1 copy",
}

local Bag = {}
Bag.__index = Bag

function Bag.new(parent, deps)
	local self = setmetatable({}, Bag)
	local hud, toast, fly = deps.hud, deps.toast, deps.fly -- fly(groups): the reward icon scatter and collect (RewardFx)
	local conns = {}
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		banner = {
			text = "DICE",
			textW = 0.525,
			emblems = {
				{
					sprite = Sprites.BannerEmblem,
					box = { full = { 0, 0, 0.1116, 0.805 }, compact = { 0, 0, 0.0868, 0.6266 } }, -- as tall as the Quest seal; the compact one clears the gem pin
					side = true,
				},
			},
		},
	})
	local toolbar, grid = Parts.Toolbar(shell.Slots.Toolbar), Parts.Grid(shell.Slots.Grid)
	local detail = Parts.Detail(shell.Slots.Detail)
	local comingSoon = Parts.comingSoon(shell.GridFrame, shell.Slots.Grid.ZIndex + 10) -- Items categories that are not built yet
	detail:OnPreview(function(gain: string?)
		toolbar:SetGain(gain)
	end)
	-- Action row above the detail panel (Dice tab): UNEQUIP ALL. The loadout itself lives on the lobby hotbar.
	local TOP_BTN_W = 180 -- two buttons side by side over the 368 px detail panel
	local TOP_TEXT = Parts.fitSize("UNEQUIP ALL", TOP_BTN_W - 22, 34, 12) -- one label size for the row, as on the detail action row
	local unequipAll = Parts.button(shell.Slots.TopBar, {
		Name = "UnequipAll",
		Style = "Red",
		Label = "UNEQUIP ALL",
		TextSize = 34,
		Size = UDim2.fromOffset(TOP_BTN_W, 42),
	})
	unequipAll:SetAttribute("TextFixed", TOP_TEXT)
	local teamsButton = Parts.button(shell.Slots.TopBar, {
		Name = "Teams",
		Style = "Purple",
		Label = "TEAMS",
		TextSize = 34,
		Size = UDim2.fromOffset(TOP_BTN_W, 42),
	})
	unequipAll.Position = UDim2.fromOffset(TOP_BTN_W + 8, 0) -- TEAMS left, UNEQUIP ALL right
	teamsButton:SetAttribute("TextFixed", TOP_TEXT)
	Parts.setButton(unequipAll, { Label = "UNEQUIP ALL" })
	Parts.setButton(teamsButton, { Label = "TEAMS" })
	-- The bar's size follows the shell (desktop 368 x 42, phones a thin strip): two equal buttons filling it.
	local topSlot = shell.Slots.TopBar
	local function fitTop()
		local w, h = topSlot.Size.X.Offset, topSlot.Size.Y.Offset
		if w <= 0 or h <= 0 then
			return
		end
		local bw = math.floor((w - 8) / 2)
		unequipAll.Size, teamsButton.Size = UDim2.fromOffset(bw, h), UDim2.fromOffset(bw, h)
		unequipAll.Position = UDim2.fromOffset(bw + 8, 0)
		local fixed = Parts.fitSize("UNEQUIP ALL", bw - 22, 34, 10)
		unequipAll:SetAttribute("TextFixed", fixed)
		teamsButton:SetAttribute("TextFixed", fixed)
		Parts.setButton(unequipAll, {})
		Parts.setButton(teamsButton, {})
	end
	topSlot:GetPropertyChangedSignal("Size"):Connect(fitTop)
	local teamsPopup = TeamsPopup.new(shell.Window, 60)
	local qtyPopup = QtyPopup.new(shell.Window, 70)
	local evolvePopup = EvolvePopup.new(shell.Window, 75)
	local evolveSoon = false -- the server answered ComingSoon: the panel says so even if the catalogue said otherwise

	local meta -- latest Meta payload (NetClient.LastMeta)
	local catalog -- display catalogue (NetClient.LastCatalog)
	local state = {} -- per tab: query, sort, selected, scroll, qty (the stepper's pick)
	local cur = 1 -- tab index being shown
	local view = {} -- visible items (filtered + sorted)
	local model -- current detail model
	local topButton -- current UNEQUIP ALL model (DICE tab)
	local pending -- die id waiting for a hotbar slot to replace
	local lastSend, inFlight = -math.huge, false
	local pickSlot

	local function resetState()
		for i, tab in TABS do
			state[i] = { query = "", sort = tab.DefaultSort, cat = tab.Tabs and tab.Tabs[1].Id, selected = nil, scroll = 0, qty = 1 }
		end
		pending = nil
	end
	resetState()

	local function safe(label: string, fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn(("[Bag] %s failed: %s"):format(label, tostring(err)))
		end
		return ok
	end

	-- Top action row (tabs with HasTopBar) + the hotbar's replace-a-slot mode while a die waits in `pending`.
	local function renderFooter()
		local tab = TABS[cur]
		local has = tab.HasTopBar == true
		shell:SetTopBar(has)
		shell:SetWideBar(tab.Tabs ~= nil)
		if not has then
			hud:SetPickMode(nil)
			grid:SetPickTargets(nil)
			teamsPopup:Hide()
			return
		end
		teamsPopup:Set(meta)
		local t = tab.TopBar(meta)
		topButton = t.UnequipAll
		Parts.setButton(unequipAll, { Label = t.UnequipAll.Label, Enabled = t.UnequipAll.Enabled })
		hud:SetPickMode(if pending then pickSlot else nil)
		local equipped
		if pending and meta and meta.Deck then
			equipped = {}
			for _, id in meta.Deck do
				equipped[id] = true
			end
		end
		grid:SetPickTargets(equipped) -- the equipped dice shake: tap one to swap the waiting die in
	end

	-- Evolve panel data: the die's EvolveLogic state (ComingSoon once the server has said so) and its display context.
	local function evolveView(item)
		local ev = item.Evolve
		if evolveSoon and (ev.State == "Ready" or ev.State == "NeedMaterials") then
			ev = table.clone(ev)
			ev.State = "ComingSoon"
		end
		return ev
	end
	local function evolveCtx(item)
		local mats = {}
		for _, c in catalog and catalog.Items or {} do
			if c.Kind == "Material" then
				mats[c.Id] = c
			end
		end
		return { Id = item.Id, Name = item.Name, Materials = mats }
	end

	local function renderDetail()
		local tab, st = TABS[cur], state[cur]
		model = nil
		local item
		for _, it in view do
			if it.Id == st.selected then
				item = it
			end
		end
		if item and tab.Detail then
			st.qty = BagLogic.stepQty(st.qty, 0, item.Quantity) -- a smaller stack (after a sale) clamps the pick
			model = tab.Detail(item, st.qty)
		end
		detail:Show(model)
		if evolvePopup:IsOpen() then -- a Meta refresh: the stars, counts and button follow (closes if the die can no longer evolve)
			if item and item.Evolve and (item.Evolve.Show or item.Evolve.State == "Maxed") then
				evolvePopup:Set(evolveView(item), evolveCtx(item))
			else
				evolvePopup:Hide()
			end
		end
	end

	-- Rebuilds the visible tab from state + meta. keepScroll: data refresh keeps the offset, filters reset it.
	local function render(keepScroll: boolean?)
		local tab, st = TABS[cur], state[cur]
		safe("render", function()
			local items = tab.GetItems(meta, catalog, Sprites, st.cat)
			view = BagLogic.sort(BagLogic.filter(items, st.query), st.sort)
			local found = false
			for _, it in view do
				found = found or it.Id == st.selected
			end
			if not found then
				st.selected = if view[1] then view[1].Id else nil
				st.qty = 1
				pending = nil
			end
			grid:SetKind(tab.Grid)
			toolbar:SetKind(tab.Grid)
			grid:SetFallback(tab.Fallback)
			detail:SetFallback(tab.Fallback)
			toolbar:SetPlaceholder(tab.Placeholder)
			toolbar:SetQuery(st.query)
			toolbar:SetTabs(tab.Tabs, st.cat)
			local soon = false
			for _, t in tab.Tabs or {} do
				soon = soon or (t.Id == st.cat and t.Soon == true)
			end
			comingSoon.Visible = soon
			if toolbar.SetCount then -- Parts.Toolbar shows it once it has the slot (open request in notes)
				toolbar:SetCount(if tab.Count then tab.Count(meta, catalog) else nil, tab.CountGain == true)
			end
			grid:SetEmptyText(if st.query ~= "" then "No results" else (tab.EmptyTexts and tab.EmptyTexts[st.cat]) or tab.EmptyText)
			grid:SetItems(view)
			grid:SetSelected(st.selected)
			renderDetail()
			renderFooter()
		end)
		if keepScroll then
			task.defer(function()
				if shell:IsOpen() and TABS[cur] == tab then
					grid:SetScroll(st.scroll)
				end
			end)
		else
			grid:ResetScroll()
			st.scroll = 0
		end
	end

	local function sendDeck(ids)
		if inFlight or os.clock() - lastSend < SEND_GAP then
			return -- a send is still in flight: nothing to say
		end
		inFlight, lastSend = true, os.clock()
		task.spawn(function()
			-- A rejection is toasted by Lobby's NetClient.Rejected handler; success arrives as Meta.
			NetClient.Request("EquipDeck", ids)
			inFlight = false
		end)
	end

	-- One BagAction; the reply (or NetClient's own refusal) is toasted, the change itself arrives as Meta.
	local function sendBag(action: string, id: string, qty: number)
		task.spawn(function()
			local ok, code = NetClient.Request("BagAction", action, id, qty)
			if code == "Throttled" then
				return -- the HUD already says "Too fast, try again"
			end
			if not (ok and action == "Tablet") then -- a used shard needs no "+1 copy": the die flying into the Bag says it
				toast(if ok then DONE[action] else REPLIES[code] or tostring(code))
			end
			if ok and action == "Tablet" and fly then
				fly({ { Kind = "Die", Id = id, Scatter = true } }) -- the die that got the copies scatters and flies into the Bag
			end
		end)
	end

	-- Owned dice of one rarity (Meta order) for the shard picker.
	local function ownedDice(rarity: string)
		local list = {}
		for _, d in meta and meta.Dice or {} do
			local info = Display.Dice[d.Id]
			if info and info.Rarity == rarity then
				local art = DieSprites.Dice[DieSprites.DieArt[d.Id] or ""]
				table.insert(list, {
					Id = d.Id,
					Name = info.Name,
					Level = d.Level,
					Trait = d.Trait,
					Icon = art or DieSprites.Icon.Roll, -- no art: the tinted fallback glyph
					Tint = if art then nil else info.Color,
				})
			end
		end
		return list
	end

	-- One UpgradeDie intent (the server decides level, copies and cost); the new level comes back through Meta.
	local function sendUpgrade(id: string) -- NetClient throttles to 10 per second with a few in flight, so a held-down press keeps pace
		task.spawn(function()
			local ok, code = NetClient.Request("UpgradeDie", id)
			if not ok then
				if code ~= "Throttled" then -- the HUD already says "Too fast, try again"
					toast(UPGRADE_REPLIES[code] or "Something went wrong")
				end
				return
			end
		end)
	end

	-- One RaiseMastery intent (the server decides the cost and the level); the new level comes back through Meta.
	local function sendMastery(id: string)
		task.spawn(function()
			local ok, code = NetClient.Request("RaiseMastery", id)
			if not ok and code ~= "Throttled" then
				toast(MASTERY_REPLIES[code] or "Something went wrong")
			end
		end)
	end

	-- One EvolveDie intent (the server decides everything); the new stage and the materials left come back through Meta.
	local function sendEvolve(id: string)
		task.spawn(function()
			local ok, code = NetClient.Request("EvolveDie", id)
			if ok then
				evolvePopup:Celebrate()
				if fly then
					fly({ { Kind = "Die", Id = id, Scatter = true } })
				end
			elseif code ~= "Throttled" then -- the HUD already says "Too fast, try again"
				if code == "ComingSoon" then
					evolveSoon = true
					for _, it in view do
						if it.Id == id and it.Evolve and evolvePopup:IsOpen() then
							evolvePopup:Set(evolveView(it), evolveCtx(it))
						end
					end
				end
				toast(EvolveLogic.REPLIES[code] or "Something went wrong")
			end
		end)
	end

	function pickSlot(i: number)
		if not pending then
			return
		end
		local owned = {}
		for _, d in if meta then meta.Dice else {} do
			table.insert(owned, d.Id)
		end
		local ids = BagLogic.replaceSlot(meta and meta.Deck, owned, pending, i)
		pending = nil
		if not ids then
			render(true)
			return
		end
		renderFooter()
		sendDeck(ids)
	end

	-- Callbacks -----------------------------------------------------------------------------------------
	toolbar:OnSearch(function(q)
		if q == state[cur].query then -- SetQuery echoes our own write back
			return
		end
		state[cur].query = q
		render(false)
	end)
	toolbar:OnTab(function(id)
		state[cur].cat = id
		state[cur].selected = nil
		render(false)
	end)
	grid:OnSelect(function(item)
		safe("select", function()
			if pending and item.Equipped == true and meta and meta.Deck then
				local slot = table.find(meta.Deck, item.Id)
				if slot then
					pickSlot(slot) -- replace mode: tapping an equipped die swaps the waiting one into its slot
					return
				end
			end
			if state[cur].selected ~= item.Id then
				state[cur].qty = 1
			end
			state[cur].selected = item.Id
			pending = nil
			grid:SetSelected(item.Id)
			renderDetail()
			renderFooter()
		end)
	end)
	detail:OnAction(function(id, hint)
		safe("action", function()
			local btn
			for _, b in if model then model.Buttons else {} do
				if b.Id == id then
					btn = b
				end
			end
			if not btn or not btn.Enabled then
				toast(hint or "Not available")
				return
			end
			local st = state[cur]
			if cur == 2 and (id == "Sell" or id == "Use") then -- Items: ask how many (and which die, for a shard)
				local item = st.selected
				if id == "Use" and model.TabletRarity then
					qtyPopup:OnConfirm(function(qty, die)
						sendBag("Tablet", die, qty)
					end)
					qtyPopup:Open({
						Title = model.Name,
						Max = model.Quantity,
						Confirm = "CONFIRM",
						Rarity = model.TabletRarity,
						Dice = ownedDice(model.TabletRarity),
						Empty = ("You own no %s dice"):format(model.TabletRarity),
					})
				else
					qtyPopup:OnConfirm(function(qty)
						sendBag(id, item, qty)
					end)
					qtyPopup:Open({ Title = model.Name, Max = model.Quantity, Confirm = string.upper(id) })
				end
				return
			end
			if btn.Send then
				sendBag(id, st.selected, 1)
			elseif id == "Upgrade" then
				sendUpgrade(st.selected)
			elseif id == "Mastery" then
				sendMastery(st.selected)
			elseif id == "Evolve" then
				for _, it in view do
					if it.Id == st.selected and it.Evolve then
						evolvePopup:Open(evolveView(it), evolveCtx(it))
					end
				end
			elseif id == "Equip" then
				local deck = meta and meta.Deck
				if deck and #deck < 5 then
					pending = st.selected
					pickSlot(#deck + 1)
				elseif deck then
					pending = st.selected -- the equipped dice are sorted first and highlighted for replacement
					st.query = "" -- a search may otherwise hide every equipped choice
					render(false) -- reveal the equipped row at the top of the grid
					toast("Tap an equipped die to replace it")
				end
			elseif id == "Unequip" and meta and meta.Deck then
				local slot = table.find(meta.Deck, st.selected)
				if slot then
					local ids = table.clone(meta.Deck)
					table.remove(ids, slot)
					pending = nil
					renderFooter()
					sendDeck(ids)
				end
			end
		end)
	end)
	detail:OnStep(function(delta)
		safe("step", function()
			local st = model and model.Stepper
			if not st then
				return
			end
			if not st.Enabled then
				toast(st.Hint or "Not available")
				return
			end
			state[cur].qty = BagLogic.stepQty(state[cur].qty, delta, st.Max)
			renderDetail()
		end)
	end)
	evolvePopup:OnConfirm(function()
		safe("evolve", function()
			if state[cur].selected then
				sendEvolve(state[cur].selected)
			end
		end)
	end)
	evolvePopup:OnHint(toast)
	evolvePopup:OnMaterial(function(ids) -- where the material drops: both worlds pay, so name both
		local names = {}
		for _, mid in ids do
			for _, c in catalog and catalog.Items or {} do
				if c.Id == mid then
					table.insert(names, c.Name)
				end
			end
		end
		toast(if #names > 0 then table.concat(names, " or ") .. ": Story stages" else "Dropped by Story stages")
	end)
	teamsButton.Activated:Connect(function()
		teamsPopup:Set(meta)
		teamsPopup:Show()
	end)
	teamsPopup:OnAction(function(action: string, slot: number)
		task.spawn(function()
			-- A refusal is toasted by Lobby's NetClient.Rejected handler; the rows redraw from the next Meta.
			NetClient.Request("TeamAction", action, slot)
		end)
	end)
	unequipAll.Activated:Connect(function()
		safe("unequipAll", function()
			if topButton and topButton.Enabled then
				pending = nil
				renderFooter()
				sendDeck({})
			else
				toast(topButton and topButton.Hint or "Not available")
			end
		end)
	end)

	local function showTab()
		cur = shell:GetTab()
		pending = nil
		shell:SetDetailWidth(TABS[cur].DetailW)
		shell:SetTitle(TABS[cur].Label)
		render(true)
	end
	shell:SetTabs((function()
		local list = {}
		for i, t in TABS do
			list[i] = { Id = t.Id, Label = t.Label }
		end
		return list
	end)())
	shell:HideTabs()
	shell:OnTab(function()
		state[cur].scroll = grid:GetScroll() -- leaving: remember the offset
		showTab()
	end)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		resetState()
		grid:ResetScroll()
		hud:SetPickMode(nil)
		grid:SetPickTargets(nil)
		teamsPopup:Hide()
		qtyPopup:Hide() -- the shard's "Select Dice" must not outlive the menu
		evolvePopup:Hide()
		hud:SetBagMode(false)
	end)

	-- Preload: the first time the data is in, build the first tab's cards while the menu is still hidden (SetItems keeps
	-- them on open while the cards would look the same), so opening the Bag does not stall to build every die card.
	local warmed = false
	local function refresh()
		if shell:IsOpen() then
			state[cur].scroll = grid:GetScroll()
			render(true)
		elseif not warmed and meta and catalog then
			warmed = true
			render(false)
			-- then the other tabs, one per beat while the menu is closed (their cards stay cached in the grid)
			task.spawn(function()
				for i = 1, #TABS do
					if i ~= cur then
						task.wait(0.3)
						if shell:IsOpen() then
							return
						end
						local shown = cur
						cur = i
						render(false)
						cur = shown
					end
				end
				if not shell:IsOpen() then
					render(false) -- back to the shown tab: a cache hit
				end
			end)
		end
	end
	table.insert(
		conns,
		NetClient.Meta:Connect(function(m)
			meta = m
			refresh()
		end)
	)
	table.insert(
		conns,
		NetClient.Catalog:Connect(function(c)
			catalog = c
			refresh()
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
	table.insert(
		conns,
		shell.Bag:GetAttributeChangedSignal("DebugTab"):Connect(function()
			local n = shell.Bag:GetAttribute("DebugTab")
			if type(n) == "number" then
				shell:SetTab(n)
			end
		end)
	)

	self._shell, self._hud, self._conns = shell, hud, conns
	self._parts = { toolbar, grid, detail }
	self._open = function(tab)
		local idx = tab or 1
		meta, catalog = NetClient.LastMeta, NetClient.LastCatalog
		if shell:IsOpen() then
			shell:SetTab(idx)
			return
		end
		shell:Open()
		hud:SetBagMode(true, "Bag")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
		if shell:GetTab() == idx then
			showTab()
		else
			shell:SetTab(idx)
		end
	end
	return self
end

function Bag:Open(tab: number?)
	self._open(tab)
end

function Bag:Close()
	self._shell:Close()
end

-- Closes when open (on `tab`, or on any tab when none is given); otherwise opens or switches to `tab`.
function Bag:Toggle(tab: number?)
	if self._shell:IsOpen() and (tab == nil or self._shell:GetTab() == tab) then
		self._shell:Close()
	else
		self._open(tab)
	end
end

function Bag:IsOpen(): boolean
	return self._shell:IsOpen()
end

function Bag:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self._shell:IsOpen() then
		self._shell:Close() -- unbinds ButtonB and restores the HUD
	end
	for _, p in self._parts do
		p:Destroy()
	end
	self._shell:Destroy()
end

return Bag
