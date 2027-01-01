-- The names and rings over the lobby's walk-up spots (the Trait altar, the Evolution shrine, the leaderboard's chest, the Rewards NPC),
-- and their proximity prompts opening the menus. The server places the spots and prompts (Services/TraitNpcService).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lobby = require(script.Parent.Lobby)
local LobbyBeacons = require(script.Parent.LobbyBeacons)
local LobbyBoss = require(script.Parent.LobbyBoss)
local EvolverDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EvolverDefs"))
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local TRAIT_RADIUS = Lobby.TRAIT_RADIUS
local PROMPT = "TraitPrompt"
local REWARDS_POSE = "rbxassetid://" .. 507770677 -- Roblox's R15 cheer emote (an animation, not an image: Preload's sprite-module rule does not apply)

local TraitNpc = {}

-- No key cap: the name and the ring mark the spot; E (or the prompt's own key) still opens the menu.
local function show(): () -> ()
	return function() end
end

local BOB = 0.25 -- studs
-- The signs, one look for all: a white line that says what the spot does, its name below in colour (top, bottom, outline).
-- Up = studs above the spot's root part.
local GOLD = { Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 160, 30), Color3.fromRGB(120, 60, 0) }
local SIGNS = {
	{
		Name = "TraitNpc",
		Line = "Reroll traits on your dice",
		Title = "TRAIT REROLL",
		Up = 13.5,
		Ring = Color3.fromRGB(255, 110, 70),
		Colours = { Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 70, 150), Color3.fromRGB(120, 20, 50) }, -- the Trait Crystal's
	},
	{
		Name = EvolverDefs.Name,
		Line = EvolverDefs.Subtitle,
		Title = EvolverDefs.Title,
		Up = 13.5,
		Ring = Color3.fromRGB(64, 226, 255),
		Colours = { Color3.fromRGB(190, 246, 255), Color3.fromRGB(56, 190, 255), Color3.fromRGB(0, 62, 120) },
	},
	{
		Name = "LeaderboardNpc",
		Line = "Top Waves placement",
		Title = "SEASON REWARDS!",
		Up = 9,
		Season = true, -- a third line counts down to the season's end
		Ring = Color3.fromRGB(120, 200, 255),
		Colours = GOLD,
	},
	{
		Name = "RewardsNpc",
		Line = "Like the game & Join group for",
		Title = "REWARDS!",
		Up = 4.6,
		Ring = Color3.fromRGB(255, 200, 60),
		Colours = GOLD,
	},
	{
		Name = "GoldMarketNpc",
		Line = "Spend your Gold",
		Title = "GOLD MARKET",
		Up = 7,
		Ring = Color3.fromRGB(255, 200, 60),
		Colours = GOLD,
	},
	{
		Name = "RaidMarketNpc",
		Line = "Spend your Raid Tokens",
		Title = "RAID SHOP",
		Up = 10.5, -- over the Hex Emperor's head
		Boss = { Model = "HexEmperor", Look = "RB1", Greet = "HexEmperor_Phase2" },
		Ring = Color3.fromRGB(255, 80, 60),
		Colours = { Color3.fromRGB(255, 190, 120), Color3.fromRGB(255, 52, 44), Color3.fromRGB(96, 8, 16) },
	},
	{
		Name = "UrukMarketNpc",
		Line = "Spend your Lapis",
		Title = "ODYSSEY SHOP",
		Up = 10.5,
		Boss = { Model = "Gilgamesh", Look = "RB10", Greet = "Gilgamesh_Phase2" },
		Ring = Color3.fromRGB(255, 200, 80),
		Colours = { Color3.fromRGB(255, 238, 170), Color3.fromRGB(255, 190, 64), Color3.fromRGB(18, 34, 96) }, -- gold on lapis: the island's living half
	},
	{
		Name = "UrukRollNpc",
		Line = "Roll the event dice",
		Title = "LEGENDS OF URUK",
		Up = 10.5,
		Boss = { Model = "Ishtar", Look = "RB11", Greet = "Ishtar_Phase2" },
		Ring = Color3.fromRGB(70, 226, 206),
		Colours = { Color3.fromRGB(214, 255, 244), Color3.fromRGB(56, 214, 196), Color3.fromRGB(4, 48, 62) }, -- silver to teal on deep water: its drowned half
	},
}
-- Studs. Wide enough for the longest line, so the row heights alone set the text sizes and every sign gets the same.
local SIGN_W, LINE_H, TITLE_H = 30, 1.5, 2.4

-- "Season ends in 29d 23h 59m 59s"; the server (LeaderboardService) sets when and starts the next season by itself.
local function seasonText(): string
	local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
	local ends = folder and folder:GetAttribute("SeasonEnds")
	if type(ends) ~= "number" then
		return ""
	end
	local left = math.floor(ends - workspace:GetServerTimeNow())
	if left <= 0 then
		return "New season starting..."
	end
	return `Season ends in {left // 86400}d {left % 86400 // 3600}h {left % 3600 // 60}m {left % 60}s`
end

-- The ring on the floor that marks where the menu opens.
local function addRing(rig: Instance, root: BasePart, colour: Color3)
	local radius = root:GetAttribute("Radius")
	local floor = root.Position.Y - 3
	if radius == nil then -- an NPC: the floor under its own legs
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { rig }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), params)
		floor = if hit then hit.Position.Y else floor
	end
	LobbyBeacons.AddRing(Vector3.new(root.Position.X, floor + 0.1, root.Position.Z), radius or TRAIT_RADIUS, colour)
end

local function addSign(sign)
	local rig = workspace:WaitForChild(sign.Name, 90)
	local root = rig and rig:WaitForChild("HumanoidRootPart", 30)
	if root == nil then
		return
	end
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if humanoid then -- a looping cheer (Roblox's R15 emote) instead of the stiff T-pose, played locally on every client
		local animator = humanoid:FindFirstChildOfClass("Animator") or make("Animator", {}, humanoid)
		local cheer = make("Animation", { AnimationId = REWARDS_POSE }, rig)
		local track = animator:LoadAnimation(cheer)
		track.Looped = true
		track:Play()
	end
	addRing(rig, root, sign.Ring)
	if sign.Boss then
		task.spawn(LobbyBoss.Stand, sign.Boss, root)
	end
	local extra = if sign.Season then LINE_H else 0
	local signH = LINE_H + TITLE_H + extra
	local board = make("BillboardGui", {
		Name = sign.Name .. "Hologram",
		Adornee = root,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 120,
		Size = UDim2.fromScale(SIGN_W, signH),
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local function row(text: string, y: number, height: number, outline: Color3, thickness: number): TextLabel
		local label = make("TextLabel", {
			Text = text,
			TextColor3 = Color3.new(1, 1, 1),
			Position = UDim2.fromScale(0, y / signH),
			Size = UDim2.fromScale(1, height / signH),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextScaled = true,
			TextTransparency = 0.05,
		}, board)
		make("UIStroke", { Color = outline, Thickness = thickness, Transparency = 0.15 }, label)
		return label
	end
	row(sign.Line, 0, LINE_H, Color3.new(0, 0, 0), 1.5)
	local title = row(sign.Title, LINE_H, TITLE_H, sign.Colours[3], 2)
	make("UIGradient", { Color = ColorSequence.new(sign.Colours[1], sign.Colours[2]), Rotation = 90 }, title)
	local timer = if sign.Season then row(seasonText(), LINE_H + TITLE_H, LINE_H, Color3.new(0, 0, 0), 1.5) else nil
	local phase = math.random() * 6
	-- Shared lobby ~30 Hz loop; skipped past the billboard's MaxDistance (120) where it cannot be seen.
	LobbyBeacons.OnTick(function(player, now)
		if player and (player.Position - root.Position).Magnitude > 130 then
			return
		end
		if timer then
			timer.Text = seasonText()
		end
		-- the extra line pushes the sign up, so its bottom edge stays where it was
		board.StudsOffsetWorldSpace = Vector3.new(0, sign.Up + extra / 2 + math.sin(now * 2 + phase) * BOB, 0)
	end, function() end)
end

function TraitNpc.Start()
	for _, sign in SIGNS do
		task.spawn(addSign, sign)
	end
	local hide: { [ProximityPrompt]: () -> () } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Name == PROMPT and hide[prompt] == nil then
			hide[prompt] = show()
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		local destroy = hide[prompt]
		if destroy then
			hide[prompt] = nil
			destroy()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == PROMPT then
			Lobby.OpenTrait()
		elseif prompt.Name == "CommunityPrompt" then
			Lobby.OpenCommunity()
		elseif prompt.Name == EvolverDefs.Prompt then
			Lobby.OpenEvolve()
		elseif prompt.Name == "BoardPrompt" then
			Lobby.OpenBoardRewards()
		elseif prompt.Name == "GoldMarketPrompt" then
			Lobby.OpenMarket("GoldMarket")
		elseif prompt.Name == "RaidMarketPrompt" then
			Lobby.OpenMarket("RaidMarket")
		elseif prompt.Name == "UrukMarketPrompt" then
			Lobby.OpenEvent("UrukMarket")
		elseif prompt.Name == "UrukRollPrompt" then
			Lobby.OpenEvent("UrukRoll")
		end
	end)
end

return TraitNpc
