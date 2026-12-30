-- Shop menu controller: the window, its data and what a press does; the pages are Shop/View.
-- Shop.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Renders the server's Catalog.Shop offers with the Gems (Meta) and Gold (State) balances; Shop/Purchase handles a price
-- press. An offer without a ProductId shows "Not available yet"; GAMEPASSES reads "Coming soon" while the server offers no pass.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Purchase = require(script.Parent.Purchase)
local ShopLogic = require(script.Parent.ShopLogic)
local View = require(script.Parent.View)

local ACTION = "ShopClose"

local Shop = {}
Shop.__index = Shop

function Shop.new(parent, deps)
	local self = setmetatable({}, Shop)
	local hud = deps.hud
	local conns = {}
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Shop",
		free = true,
		banner = { text = "SHOP" },
		rainbow = true,
		window = { W = View.W, H = View.H },
	})
	local view = View.new(shell.Slots.Content, shell)

	local shown -- ShopLogic.key of the last render
	local function data()
		return ShopLogic.data(NetClient.LastCatalog, NetClient.LastMeta, NetClient.Last)
	end
	local function render(keepPage: boolean)
		local d = data()
		shown = ShopLogic.key(d)
		view:SetSections(ShopLogic.sections(d), keepPage)
	end
	local function refresh()
		if shell:IsOpen() and ShopLogic.key(data()) ~= shown then -- redraw only on a visible change
			render(true)
		end
	end

	view:OnAction(function(offerId)
		Purchase.Press(offerId, deps.toast)
	end)
	table.insert(conns, NetClient.Meta:Connect(refresh))
	table.insert(conns, NetClient.Catalog:Connect(refresh))

	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
			else
				refresh() -- Gold lives in State
			end
		end)
	)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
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
		render(false) -- the balances and offers as of now
		shell:Open()
		hud:SetBagMode(true, "Shop")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Shop:Open()
	self._open()
end

function Shop:Close()
	self.Shell:Close()
end

function Shop:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Shop:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Shop:Destroy()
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

return Shop
