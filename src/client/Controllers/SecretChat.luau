-- Shows the server's Secret-roll announcement in the default chat. The server sends a die id and the roller's display name;
-- the line is built here with the catalogue name (an unknown id shows nothing). Handles TextChatService and the legacy chat; never throws.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local NetClient = require(script.Parent.NetClient)
local SecretAnnounce = require(ReplicatedStorage.Shared.SecretAnnounce)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

local SecretChat = {}

local function nameOf(id: string): string?
	local catalog = NetClient.LastCatalog
	if type(catalog) ~= "table" or type(catalog.Dice) ~= "table" then
		return nil
	end
	for _, row in catalog.Dice do
		if row.Id == id and type(row.Name) == "string" then
			return row.Name
		end
	end
	return nil
end

local function show(id: string, player: string?)
	local name = nameOf(id)
	if name == nil or not SettingsLogic.get("secretMessages") then
		return
	end
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = TextChatService:WaitForChild("TextChannels", 5)
			local channel = channels and channels:WaitForChild("RBXSystem", 5)
			if channel then
				(channel :: TextChannel):DisplaySystemMessage(SecretAnnounce.Rich(name, player))
			end
		else
			StarterGui:SetCore(
				"ChatMakeSystemMessage",
				{ Text = SecretAnnounce.Text(name, player), Color = SecretAnnounce.Color }
			)
		end
	end)
end

function SecretChat.Start()
	NetClient.SecretRoll:Connect(function(id, player)
		task.spawn(show, id, player) -- WaitForChild may yield
	end)
end

return SecretChat
