-- Odyssey Pass menu controller: one Shell hosting the Pass View.
-- Pass.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Renders Catalog.Pass + Meta.Pass. A press claims everything that waits (ClaimQuest "PASS"); PREMIUM and SKIP only prompt their developer
-- products. It also keeps the HUD tile and tells about a new level or a bought Premium, wherever the player is.

local ContextActionService = game:GetService("ContextActionService")

local DiceFx = require(script.Parent.Parent.Effects.Dice)
local NetClient = require(script.Parent.Parent.NetClient)
local PassLogic = require(script.Parent.PassLogic)
local Purchase = require(script.Parent.Parent.Shop.Purchase)
local Shell = require(script.Parent.Parent.Bag.Shell)
local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)
local UiSounds = require(script.Parent.Parent.UiSounds)
local View = require(script.Parent.View)

local ACTION = "PassClose"
local PRESS_COOLDOWN = 0.1 -- UX throttle only (10 presses per second)

local Pass = {}
Pass.__index = Pass

function Pass.new(parent, deps)
	local self = setmetatable({}, Pass)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Pass",
		free = true,
		banner = { text = "ODYSSEY PASS" },
	})
	local flight = ShopLogic.guard()
	local view
	local function render()
		view:Render(PassLogic.state(NetClient.LastCatalog, NetClient.LastMeta, workspace:GetServerTimeNow()))
	end
	local function itemName(id: string): string?
		for _, item in NetClient.LastCatalog.Items do
			if item.Id == id then
				return item.Name
			end
		end
		return nil
	end
	view = View.new(shell.Slots.Content, {
		claim = function()
			if PassLogic.claimable(NetClient.LastMeta and NetClient.LastMeta.Pass) == 0 then
				toast("Nothing to claim yet. Clear waves for Pass XP!")
			elseif flight.begin() then
				task.spawn(function()
					NetClient.Request("ClaimQuest", "PASS") -- the next Meta redraws; Lobby toasts a refusal
					task.delay(PRESS_COOLDOWN, flight.finish)
				end)
			end
		end,
		buy = function(id: string)
			Purchase.Press(id, toast)
		end,
		say = function(level: number, paid: boolean)
			local row = NetClient.LastCatalog.Pass.Levels[level]
			toast(`Level {level}: {PassLogic.words(if paid then row.Paid else row.Free, itemName)}`)
		end,
		item = itemName,
	})

	local seen -- the pass of the last Meta
	local function onData()
		local meta = NetClient.LastMeta
		local pass = meta and meta.Pass
		local shown = PassLogic.shown(NetClient.LastCatalog, meta, NetClient.Last, workspace:GetServerTimeNow())
		hud:SetPass(shown, shown and PassLogic.claimable(pass) > 0)
		if shown then
			DiceFx.WarmIdle(View.PRIZE) -- its horns and water are there when the menu opens
		end
		if shown and seen then
			if pass.Premium and not seen.Premium then
				UiSounds.PassPremium()
				toast("PREMIUM ACTIVE! Claim your rewards")
			elseif pass.Level > seen.Level then
				UiSounds.PassLevel()
				toast(`ODYSSEY PASS LEVEL {pass.Level}!`)
			end
		end
		local moved = seen and pass and pass.Level ~= seen.Level
		seen = pass or seen
		if shell:IsOpen() then
			render()
			if moved then
				view:Focus()
			end
		end
	end
	local conns = {
		NetClient.Catalog:Connect(onData),
		NetClient.Meta:Connect(onData),
		NetClient.State:Connect(onData), -- FeatureAccess comes with it
	}

	shell:AutoClose(conns)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
		view:SetActive(false)
	end)

	self.Shell, self.View, self._conns = shell, view, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		render()
		view:SetActive(true)
		shell:Open()
		hud:SetBagMode(true, "Pass")
		task.defer(view.Focus, view) -- once the window has its size
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Pass:Open()
	self._open()
end

function Pass:Close()
	self.Shell:Close()
end

function Pass:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Pass:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Pass:Destroy()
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

return Pass
