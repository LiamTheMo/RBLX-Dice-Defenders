-- One overhead tag (equipped title, level, display name) above EVERY player's head, local and remote, lobby and match.
-- Level comes from the server's Player attribute (Services/PlayerLevelService); text, style and the draw cap from
-- Shared/NameTagLogic. The tag lives in the Head, so it leaves with the character (respawn, leave) and never leaks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local NameTagLogic = require(ReplicatedStorage.Shared.NameTagLogic)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local TitleFx = require(script.Parent.TitleFx)

local PlayerNameTags = {}

local TAG_NAME = "PlayerNameTag"
local REFRESH_SECONDS = 0.25
local STYLE = NameTagLogic.Style

local tags: { [Player]: BillboardGui } = {}

local function label(parent: Instance, name: string, color: Color3, y: number, height: number)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = STYLE.Font
	l.TextScaled = true
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Position = UDim2.fromScale(0, y / STYLE.Size.Y)
	l.Size = UDim2.fromScale(1, height / STYLE.Size.Y)
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = l
	return l
end

local function refreshText(player: Player, gui: BillboardGui)
	local levelLabel = gui:FindFirstChild("Level") :: TextLabel?
	local titleLabel = gui:FindFirstChild("Title") :: TextLabel?
	local nameLabel = gui:FindFirstChild("PlayerName") :: TextLabel?
	if levelLabel then
		levelLabel.Text = NameTagLogic.levelText(player:GetAttribute(NameTagLogic.LEVEL_ATTRIBUTE))
	end
	if titleLabel then
		local id = player:GetAttribute(NameTagLogic.TITLE_ATTRIBUTE)
		titleLabel.Text = NameTagLogic.titleText(id)
		TitleFx.apply(titleLabel, id)
	end
	if nameLabel then
		nameLabel.AutoLocalize = false -- a name is never translated
		nameLabel.Text = NameTagLogic.nameText(player.DisplayName, player.Name)
	end
end

local function build(player: Player, character: Model)
	local old = tags[player]
	if old then
		old:Destroy()
		tags[player] = nil
	end
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") or character.Parent == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = TAG_NAME
	gui.Adornee = head
	gui.Size = UDim2.fromScale(STYLE.StudSize.X, STYLE.StudSize.Y)
	gui.StudsOffset = STYLE.StudsOffset
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = NameTagLogic.MAX_DISTANCE
	gui.ResetOnSpawn = false
	label(gui, "Title", STYLE.NameColor, 0, STYLE.TitleHeight)
	label(gui, "Level", STYLE.LevelColor, STYLE.TitleHeight, STYLE.LevelHeight)
	local nameY = STYLE.TitleHeight + STYLE.LevelHeight
	label(gui, "PlayerName", STYLE.NameColor, nameY, STYLE.Size.Y - nameY)
	refreshText(player, gui)
	gui.Parent = head
	tags[player] = gui
end

local function track(player: Player)
	player.CharacterAdded:Connect(function(character)
		build(player, character)
	end)
	if player.Character then
		task.spawn(build, player, player.Character)
	end
end

function PlayerNameTags.Start()
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local gui = tags[player]
		if gui then
			gui:Destroy()
			tags[player] = nil
		end
	end)
	local sinceRefresh = 0
	RunService.Heartbeat:Connect(function(dt)
		sinceRefresh += dt
		if sinceRefresh < REFRESH_SECONDS then
			return
		end
		sinceRefresh = 0
		local showTags = SettingsLogic.get("nameTags")
		local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if bubbles then
			bubbles.VerticalStudsOffset = NameTagLogic.bubbleOffset(showTags) -- chat never covers the tag
		end
		local camera = workspace.CurrentCamera
		local owners, distances = {}, {}
		for player, gui in tags do
			if gui.Parent == nil then
				tags[player] = nil -- character was removed under us
			else
				refreshText(player, gui)
				table.insert(owners, gui)
				local head = gui.Adornee
				table.insert(
					distances,
					if camera and head then (head.Position - camera.CFrame.Position).Magnitude else 0
				)
			end
		end
		local keep = NameTagLogic.visibleSet(distances)
		for i, gui in owners do
			gui.Enabled = keep[i] == true and showTags
		end
	end)
end

return PlayerNameTags
