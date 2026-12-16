-- The Trait Master's proximity prompt, drawn in the menus' look (a vivid key cap with a halo, no text) instead of Roblox's default,
-- and its trigger opening the Trait Reroll menu. The server makes the NPC and the prompt (Services/TraitNpcService, name "TraitPrompt").

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Lobby = require(script.Parent.Lobby)
local LobbyBeacons = require(script.Parent.LobbyBeacons)
local EvolverDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("EvolverDefs"))
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local TRAIT_RADIUS = Lobby.TRAIT_RADIUS
local PROMPT = "TraitPrompt"
local REWARDS_POSE = "rbxassetid://" .. 507770677 -- Roblox's R15 cheer emote (an animation, not an image: Preload's sprite-module rule does not apply)

local TraitNpc = {}

-- No key cap: the hologram name and the purple ring mark the NPC; E (or the prompt's own key) still opens the menu.
local function show(): () -> ()
	return function() end
end

-- Above the NPC: the name text (low) and, higher up, the Roll / Play style hologram icon (world-sized, fades near, bobs, click walks you over).
local HOLO_UP, HOLO_BOB = 4.6, 0.25 -- text: studs above the root part; bob height
local ICON_UP = 14 -- the icon board is 15 studs tall and centred here, so it clears the text
local function addHologram()
	local rig = workspace:WaitForChild("TraitNpc", 90)
	local root = rig and rig:WaitForChild("HumanoidRootPart", 30)
	if root == nil then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { rig } -- the floor, not the NPC's own legs
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), params)
	LobbyBeacons.AddRing(
		Vector3.new(root.Position.X, (if hit then hit.Position.Y else root.Position.Y - 3) + 0.1, root.Position.Z),
		TRAIT_RADIUS,
		Color3.fromRGB(255, 110, 70)
	)
	LobbyBeacons.AddBeacon("Trait", Sprites.Beacon.Trait, root.Position + Vector3.yAxis * ICON_UP, function()
		local character = Players.LocalPlayer.Character
		local me = character and character:FindFirstChild("HumanoidRootPart")
		if me and me:IsA("BasePart") then -- walk-up: stand in front of the NPC, facing it
			local at = root.Position + root.CFrame.LookVector * 6
			character:PivotTo(
				CFrame.lookAt(
					Vector3.new(at.X, me.Position.Y, at.Z),
					Vector3.new(root.Position.X, me.Position.Y, root.Position.Z)
				)
			)
		end
	end, "Trait Reroll")
	local board = make("BillboardGui", {
		Name = "TraitHologram",
		Adornee = root,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 120,
		Size = UDim2.fromScale(11, 3.6), -- studs
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local title = make("TextLabel", {
		Text = "TRAIT REROLL",
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 0.6),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextTransparency = 0.12,
	}, board)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.12 }, title)
	local sub = make("TextLabel", {
		Text = "Reroll traits on your dice",
		TextColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromScale(0, 0.62),
		Size = UDim2.fromScale(1, 0.36),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextTransparency = 0.12,
	}, board)
	make("UIGradient", { -- the Trait Crystal counter's colours: yellow top, pink bottom
		Color = ColorSequence.new(Color3.fromRGB(255, 232, 110), Color3.fromRGB(255, 70, 150)),
		Rotation = 90,
	}, sub)
	make("UIStroke", { Color = Color3.fromRGB(255, 120, 60), Thickness = 1.5, Transparency = 0.5 }, sub)
	local phase = math.random() * 6
	-- Shared lobby ~30 Hz loop; skipped past the billboard's MaxDistance (120) where it cannot be seen.
	LobbyBeacons.OnTick(function(player, now)
		if player and (player.Position - root.Position).Magnitude > 130 then
			return
		end
		board.StudsOffsetWorldSpace = Vector3.new(0, HOLO_UP + math.sin(now * 2 + phase) * HOLO_BOB, 0)
	end, function() end)
end

-- The Rewards NPC's floating text between the leaderboards: a gold bobbing line that fades out past the billboard's distance.
local function addRewardsHologram(npc: string, small: string, bigText: string, ring: Color3)
	local rig = workspace:WaitForChild(npc, 90)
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
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { rig }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), params)
	LobbyBeacons.AddRing(
		Vector3.new(root.Position.X, (if hit then hit.Position.Y else root.Position.Y - 3) + 0.1, root.Position.Z),
		TRAIT_RADIUS,
		ring
	)
	local board = make("BillboardGui", {
		Name = npc .. "Hologram",
		Adornee = root,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 120,
		Size = UDim2.fromScale(14, 4.4), -- studs
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local line = make("TextLabel", {
		Text = small,
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 0.4),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextTransparency = 0.12,
	}, board)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.12 }, line)
	local big = make("TextLabel", {
		Text = bigText,
		Position = UDim2.fromScale(0, 0.42),
		Size = UDim2.fromScale(1, 0.58),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextTransparency = 0.05,
	}, board)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 160, 30)),
		Rotation = 90,
	}, big)
	make("UIStroke", { Color = Color3.fromRGB(120, 60, 0), Thickness = 2, Transparency = 0.2 }, big)
	local phase = math.random() * 6
	LobbyBeacons.OnTick(function(player, now)
		if player and (player.Position - root.Position).Magnitude > 130 then
			return
		end
		board.StudsOffsetWorldSpace = Vector3.new(0, HOLO_UP + math.sin(now * 2 + phase) * HOLO_BOB, 0)
	end, function() end)
end

function TraitNpc.Start()
	task.spawn(addHologram)
	task.spawn(
		addRewardsHologram,
		"RewardsNpc",
		"Like the game & Join group for",
		"REWARDS!",
		Color3.fromRGB(255, 200, 60)
	)
	task.spawn(
		addRewardsHologram,
		"LeaderboardNpc",
		"Top Waves placement",
		"SEASON REWARDS!",
		Color3.fromRGB(120, 200, 255)
	)
	task.spawn(
		addRewardsHologram,
		EvolverDefs.Name,
		EvolverDefs.Subtitle,
		EvolverDefs.Title,
		Color3.fromRGB(255, 190, 40)
	)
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
		end
	end)
end

return TraitNpc
