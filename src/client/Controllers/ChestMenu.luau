-- The away chest (lobby HUD "Chest"): what it holds right now, how full it is, and CLAIM. It fills on its own, online or not; the
-- numbers come from Shared/AwayRewards and the server pays (ClaimChest).
-- ChestMenu.new(parent, { hud = LobbyHud, toast }) -> a SimpleMenu; ChestMenu.Full(meta) -> is it worth a badge?

local AwayRewards = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AwayRewards"))
local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Parts = require(script.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.QuestLog.QuestLogic)
local RewardCell = require(script.Parent.RewardCell)
local SimpleMenu = require(script.Parent.SimpleMenu)

local W, H = 656, 436
local CELL, GAP = 150, 30
local CHIPS = {
	{ Kind = "Gem", Pay = "Gems" },
	{ Kind = "TraitCrystal", Pay = "TraitCrystals" },
	{ Kind = "Coin", Pay = "Gold" },
}

local ChestMenu = {}

function ChestMenu.Full(meta: any): boolean
	return meta ~= nil
		and type(meta.ChestAt) == "number"
		and AwayRewards.Chest(meta.ChestAt, workspace:GetServerTimeNow()) >= 1
end

function ChestMenu.new(parent, deps)
	return SimpleMenu.new(parent, {
		hud = deps.hud,
		name = "Chest",
		title = "AWAY CHEST",
		W = W,
		H = H,
		window = { W = W + 44, H = H + 84 },
		build = function(root, Z, shell)
			local function line(name: string, y: number, h: number, size: number, stroke: number)
				return Parts.text(root, {
					Name = name,
					Text = "",
					TextSize = size,
					Position = UDim2.fromOffset(10, y),
					Size = UDim2.fromOffset(W - 20, h),
					ZIndex = Z + 2,
				}, stroke)
			end
			line("Heading", 6, 36, 27, 3).Text = "Fills up while you are away!"
			local x0, amounts = (W - #CHIPS * CELL - (#CHIPS - 1) * GAP) / 2, {}
			for i, c in CHIPS do
				local chip = { Kind = c.Kind, Text = "0" }
				local _, amount = RewardCell.Build(root, chip, x0 + (i - 1) * (CELL + GAP), 58, CELL, Z + 1, i, true)
				local most = NumberFormat.Commas(AwayRewards.ChestPays[c.Pay])
				amount.TextSize = Parts.fitSize(`{most}/{most}`, CELL * 0.88, 24, 12)
				amounts[c.Pay] = amount
			end
			local track, fill = Chrome.track(root, {
				Name = "Bar",
				Position = UDim2.fromOffset(58, 238),
				Size = UDim2.fromOffset(W - 116, 34),
				ZIndex = Z + 1,
			}, Color3.fromRGB(255, 190, 20))
			local count = Parts.text(track, {
				Name = "Count",
				Text = "",
				TextSize = 22,
				Size = UDim2.fromScale(1, 1),
				ZIndex = Z + 4,
			}, 2)
			local status = line("Status", 280, 32, 23, 2)
			local button = Parts.button(root, {
				Name = "Claim",
				Style = "Green",
				Label = "CLAIM",
				TextSize = 34,
				Size = UDim2.fromOffset(300, 68),
			})
			button.Position, button.ZIndex = UDim2.fromOffset((W - 300) / 2, 334), Z + 2

			local waiting = false
			local function render()
				local at = NetClient.LastMeta and NetClient.LastMeta.ChestAt
				if type(at) ~= "number" then
					return
				end
				local now = workspace:GetServerTimeNow()
				local full, holds = AwayRewards.Chest(at, now)
				for pay, amount in amounts do
					local most = NumberFormat.Commas(AwayRewards.ChestPays[pay])
					amount.Text = if full >= 1 then most else `{NumberFormat.Commas(holds[pay])}/{most}`
				end
				fill.Size = UDim2.fromScale(math.max(full, 0.06), 1) -- shorter than this the round end pokes out
				count.Text = `{math.floor(full * 100)}%`
				local ready = now - at >= AwayRewards.ChestMin
				status.Text = if full >= 1
					then "Your chest is full!"
					elseif ready then `Full in {QuestLogic.resetText(at + AwayRewards.ChestSeconds - now)}`
					else `You can open it in {QuestLogic.resetText(at + AwayRewards.ChestMin - now)}`
				Parts.setButton(button, {
					Style = if ready then "Green" else "Grey",
					Label = "CLAIM",
					Enabled = ready and not waiting,
				})
			end
			button.Activated:Connect(function()
				if waiting or button:GetAttribute("Enabled") == false then
					return
				end
				waiting = true
				render()
				task.spawn(function()
					local ok, code = NetClient.Request("ClaimChest")
					waiting = false
					if not ok and code ~= "Throttled" then
						deps.toast("Can't open the chest right now")
					end
					render()
				end)
			end)
			task.spawn(function() -- the amounts and the timer move on their own
				while root.Parent do
					task.wait(1)
					if shell:IsOpen() then
						render()
					end
				end
			end)
			return render
		end,
	})
end

return ChestMenu
