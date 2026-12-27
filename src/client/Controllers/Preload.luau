-- Fetch every menu sprite once at join, so no menu opens blank (Roblox only fetches a hidden image when it is first shown).
-- Gathers each "rbxassetid://<digits>" from every ModuleScript under Controllers whose name ends in "Sprites" (a new menu's
-- sprite table is picked up automatically) and preloads them, then draws each once so its texture is decoded before any
-- menu shows it. The loading screen waits for the essentials only: the lobby (its meshes, textures and effect sprites), the
-- interface and feedback sounds and the main screen's art, all requested at once (one after another took several times as long).
-- The other menus' art, the dice icons and the dice models follow in the background.
-- Arena maps, enemies and combat effects are not loaded here: all of them at once would sit in a phone's memory for nothing.
-- Preload.Ready / Preload.Essentials (boolean / Signal, fired once): the essentials are in. Preload.Done / Preload.Finished: everything is.
-- Preload.Progress (Signal: stage name, done, total, overall 0-1 of the essentials).
-- Capped, so a broken asset can never lock a player out; LoadingScreen lets the player skip, and loading carries on behind it.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local CAP = 45 -- seconds (tune): download + warm-up; stop waiting even if either has not finished
local LABEL_BATCH = 75 -- throwaway ImageLabels created per frame
local MODEL_CHUNK = 3 -- dice models per PreloadAsync call: they load during play, so a few at a time
local DECODE_WAIT = 3 -- seconds to wait for downloaded art to be decoded
local HUD = { Sprites = true, SharedSprites = true, RankSprites = true, ShowSprites = true } -- the main screen, and shows due at join

local Preload =
	{ Ready = false, Essentials = Signal.new(), Done = false, Finished = Signal.new(), Progress = Signal.new() }
local warmup = nil -- ScreenGui of warm-up labels; destroyed when loading finishes

function Preload.isSpriteModule(name: string): boolean
	return name:sub(-7) == "Sprites"
end

-- Every distinct asset id string in the given tables, nested at any depth; anything else is ignored.
function Preload.collect(tables: { any }): { string }
	local ids, seen = {}, {}
	local function walk(t)
		for _, v in t do
			if type(v) == "table" then
				walk(v)
			elseif type(v) == "string" and v:match("^rbxassetid://%d+$") and not seen[v] then
				seen[v] = true
				table.insert(ids, v)
			end
		end
	end
	walk(tables)
	return ids
end

local CONTENT = { -- class -> the properties that name what it downloads
	MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" },
	ImageLabel = { "Image" },
	ParticleEmitter = { "Texture" },
	Decal = { "Texture" },
	Texture = { "Texture" },
	Beam = { "Texture" },
	Sound = { "SoundId" },
}

-- One instance per distinct mesh / texture (a lobby of 800 parts shares under a hundred).
function Preload.distinct(instances: { any }): { any }
	local out, seen = {}, {}
	for _, inst in instances do
		local props = CONTENT[inst.ClassName]
		if props then
			local key = ""
			for _, prop in props do
				key ..= tostring(inst[prop]) .. "|"
			end
			if key:find("%w") and not seen[key] then
				seen[key] = true
				table.insert(out, inst)
			end
		end
	end
	return out
end

-- How many different files the instances download: what the counter counts to.
function Preload.files(instances: { any }): number
	local n, seen = 0, {}
	for _, inst in instances do
		for _, prop in CONTENT[inst.ClassName] or {} do
			local id = tostring(inst[prop])
			if id ~= "" and not seen[id] then
				seen[id] = true
				n += 1
			end
		end
	end
	return n
end

local function essentials()
	if not Preload.Ready then
		Preload.Ready = true
		Preload.Essentials:Fire()
	end
end

local function finish()
	essentials()
	if warmup then
		warmup:Destroy()
	end
	if not Preload.Done then
		Preload.Done = true
		Preload.Finished:Fire()
	end
end

function Preload.Init()
	task.delay(CAP, finish) -- in Init: the Loader runs every Init before any Start, so a stalled Start cannot hold the cap
end

-- Downloads all the labels at once and draws them in `box` until they are decoded. each: called per file.
local function art(labels: { ImageLabel }, box: Frame, each: (() -> ())?)
	local failed = {}
	for i, l in labels do
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Parent = box
		if i % LABEL_BATCH == 0 then
			task.wait() -- spread the creation spike over a few frames
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, labels, function(id, status)
		if status ~= Enum.AssetFetchStatus.Success then
			failed[id] = true -- never loads: don't wait for it
		end
		if each then
			each()
		end
	end)
	local waited = 0
	for _, l in labels do
		while not (l.IsLoaded or failed[l.Image]) and waited < DECODE_WAIT and not Preload.Done do
			waited += task.wait()
		end
	end
end

local function labelsFor(tables: { any }, taken: { [string]: boolean }): { ImageLabel }
	local labels = {}
	for _, id in Preload.collect(tables) do
		if not taken[id] then
			taken[id] = true
			local l = Instance.new("ImageLabel") -- plain id strings report Failure in Studio
			l.Image = id
			table.insert(labels, l)
		end
	end
	return labels
end

function Preload.Start()
	task.spawn(function()
		local taken = {}
		-- 1024 px each: decoded all at once they fill 400 MB, so they are only downloaded, never drawn here
		local icons = labelsFor({ require(script.Parent.Sprites).Dice }, taken)
		local hud, menus = {}, {}
		for _, module in script.Parent:GetDescendants() do
			if module:IsA("ModuleScript") and Preload.isSpriteModule(module.Name) then
				table.insert(if HUD[module.Name] then hud else menus, require(module))
			end
		end
		local hudLabels = labelsFor(hud, taken)
		local menuLabels = labelsFor(menus, taken)
		-- Downloaded is not decoded: a texture is only decoded on its first draw, so the art is also drawn once, in a
		-- 4 px box in the corner (barely visible, so it stays harmless once the loading screen is gone).
		warmup = Instance.new("ScreenGui")
		warmup.Name = "PreloadWarmup"
		warmup.DisplayOrder = -1
		warmup.ResetOnSpawn = false
		local box = Instance.new("Frame")
		box.BackgroundTransparency = 1
		box.Size = UDim2.fromOffset(4, 4)
		box.Parent = warmup
		warmup.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

		local sounds, heard = {}, {}
		for _, cue in require(script.Parent.Effects.GameFeedbackAudioAssets) :: any do
			if not heard[cue.id] then
				heard[cue.id] = true
				local sound = Instance.new("Sound")
				sound.SoundId = "rbxassetid://" .. cue.id
				table.insert(sounds, sound)
			end
		end

		-- The essentials, all at once. The counter shows the first stage that is not in yet.
		local stages = {
			{ name = "Lobby", done = 0, total = 1 }, -- counted once the lobby has replicated
			{ name = "Sounds", done = 0, total = Preload.files(sounds) },
			{ name = "UI", done = 0, total = Preload.files(hudLabels) },
		}
		local function report()
			local shown, done, total = nil, 0, 0
			for _, s in stages do
				if shown == nil and s.done < s.total then
					shown = s
				end
				done += s.done
				total += s.total
			end
			shown = shown or stages[#stages]
			Preload.Progress:Fire(shown.name, shown.done, shown.total, if total > 0 then done / total else 1)
		end
		local left = #stages
		local function run(stage, load)
			task.spawn(function()
				load(function()
					stage.done = math.min(stage.done + 1, stage.total - 1) -- the last one counts when the stage has ended
					report()
				end)
				stage.done = stage.total
				left -= 1
				report()
			end)
		end
		run(stages[2], function(each)
			pcall(ContentProvider.PreloadAsync, ContentProvider, sounds, each)
		end)
		run(stages[3], function(each)
			art(hudLabels, box, each)
		end)
		run(stages[1], function(each)
			if not game:IsLoaded() then
				game.Loaded:Wait() -- the lobby model is persistent: it is complete by then
			end
			local lobbyModel = workspace:FindFirstChild("Lobby_v3")
			local scene = if lobbyModel then Preload.distinct(lobbyModel:GetDescendants()) else {}
			stages[1].total = math.max(Preload.files(scene), 1)
			pcall(ContentProvider.PreloadAsync, ContentProvider, scene, each)
		end)
		while left > 0 and not Preload.Done do
			task.wait()
		end
		essentials()

		-- Behind the game: the dice icons first (the deck bar shows five), then the menus, then the models.
		pcall(ContentProvider.PreloadAsync, ContentProvider, icons)
		if not Preload.Done then
			art(menuLabels, box)
		end
		local models = ReplicatedStorage:WaitForChild("DiceModels", 10)
		local list = if models then models:GetChildren() else {}
		for from = 1, #list, MODEL_CHUNK do
			if Preload.Done then
				return -- capped: the rest is skipped
			end
			local chunk = table.move(list, from, math.min(from + MODEL_CHUNK - 1, #list), 1, {})
			pcall(ContentProvider.PreloadAsync, ContentProvider, chunk)
		end
		finish()
	end)
end

return Preload
