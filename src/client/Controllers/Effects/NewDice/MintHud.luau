-- Mint (XE13) HUD garnish, kept out of the owner's Hud.luau: after the 0.15 s pop the coin flies to the MP meter
-- (shared MpFlight, 0.5 s), the "+N MP" tag shows on arrival, the meter number lags the server credit by pop + flight
-- (0.65 s), and three cap slots sit under the meter. Every number shown is the server's (marker Mp, snapshot MP).
-- The MP label is found by name (PlayerGui.Hud.StatusBar, the TextLabel ending in " MP") and skipped when absent.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Controllers = script.Parent.Parent.Parent
local HudLogic = require(Controllers.HudLogic)
local NetClient = require(Controllers.NetClient)
local MpFlight = require(script.Parent.MpFlight)
local BadgeAnchor = require(script.Parent.BadgeAnchor)
local Styles = require(script.Parent.StylesEpics)

local C = Styles.Cues.XE13

local MintHud = {}

local mpLabel: TextLabel? = nil
local flights = {} -- { t0, from, amount, reduced }
local holdList = {} -- { amount, untilAt, armed }: credits the meter number does not show yet
local gui: ScreenGui? = nil
local slotFrame: Frame? = nil
local slots = {}
local capCount = 0

local function findLabel(): TextLabel?
	if mpLabel and mpLabel.Parent then
		return mpLabel
	end
	mpLabel = nil
	local player = Players.LocalPlayer
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("Hud")
	local bar = hud and hud:FindFirstChild("StatusBar", true)
	for _, child in if bar then bar:GetChildren() else {} do
		if child:IsA("TextLabel") and string.match(child.Text, " MP$") then
			mpLabel = child
		end
	end
	return mpLabel
end

local function make(class: string, props, parent: Instance?)
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

-- Three round slots under the meter, built once.
local function buildSlots()
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui or pg == nil then
		return
	end
	gui = make("ScreenGui", { Name = "MintCap", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8 }, pg)
	slotFrame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(C.slots * 20, 16),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 4),
	}, slotFrame)
	for i = 1, C.slots do
		local slot = make("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.coin }, slotFrame)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot)
		make("UIStroke", { Color = C.rim, Thickness = 2 }, slot)
		slots[i] = slot
	end
end

local function realMp(): number
	local last = NetClient.Last
	return if last and type(last.MP) == "number" then last.MP else 0
end

local function tag(amount: number)
	MpFlight.Tag("+" .. tostring(amount) .. " MP", C.coin)
end

local function step()
	local now = os.clock()
	for i = #flights, 1, -1 do
		local f = flights[i]
		local phase = Styles.mintPhase(now - f.t0)
		-- flight starts after the pop; reduced motion has no flight, its tag waits for the number to tick
		if if f.reduced then phase == "label" or phase == "done" else phase ~= "pop" then
			table.remove(flights, i)
			if f.reduced then
				tag(f.amount)
			else
				local amount = f.amount
				MpFlight.Send(f.from, {
					count = 1,
					dur = C.flight,
					icon = "coin",
					colors = { C.coin },
					sizes = { 22 },
					onArrive = function()
						tag(amount)
					end,
				})
			end
		end
	end
	local label = findLabel()
	local pending = 0
	for i = #holdList, 1, -1 do
		local h = holdList[i]
		if now >= h.untilAt then
			table.remove(holdList, i)
			if #holdList == 0 and label then
				label.Text = HudLogic.mpText(realMp()) -- caught up: the server's number
			end
		elseif h.armed then
			pending += h.amount
		end
	end
	if pending > 0 and label then
		label.Text = HudLogic.mpText(math.max(0, realMp() - pending))
	end
	if slotFrame then
		local bar = label and label.Parent :: any
		slotFrame.Visible = capCount > 0 and label ~= nil and bar.Visible == true
		if slotFrame.Visible and label then
			local abs, size = label.AbsolutePosition, label.AbsoluteSize
			local q = BadgeAnchor.toRoot(abs.X + size.X / 2, abs.Y + size.Y, { 0, -GuiService:GetGuiInset().Y })
			slotFrame.Position = UDim2.fromOffset(q[1], q[2])
		end
	end
end

-- worldFrom: die top; amount: the marker's Mp (already credited by the server).
function MintHud.Payout(worldFrom: Vector3, amount: number, reduced: boolean)
	local now = os.clock()
	table.insert(flights, { t0 = now, from = worldFrom, amount = amount, reduced = reduced })
	-- Enemies batches go out before State, so the credit lands in the NEXT snapshot: the hold arms there.
	table.insert(holdList, { amount = amount, untilAt = now + Styles.mintLag(), armed = false })
end

-- Mints on the local board; slots light min(n, 3) (the server pays only the first 3 by cell).
function MintHud.SetCap(n: number)
	capCount = n
	if n > 0 then
		buildSlots()
	end
	for i, slot in slots do
		slot.BackgroundTransparency = if i <= n then 0 else 1
	end
end

function MintHud.Clear()
	table.clear(flights)
	local hadHold = #holdList > 0
	table.clear(holdList)
	local label = findLabel()
	if hadHold and label then
		label.Text = HudLogic.mpText(realMp())
	end
	MintHud.SetCap(0)
end

function MintHud.Start()
	NetClient.State:Connect(function()
		for _, h in holdList do
			h.armed = true
		end
	end)
	RunService.RenderStepped:Connect(function() -- runs before the frame draws, so it wins over Hud's write
		if #flights > 0 or #holdList > 0 or capCount > 0 then
			step()
		elseif slotFrame and slotFrame.Visible then
			slotFrame.Visible = false
		end
	end)
end

return MintHud
