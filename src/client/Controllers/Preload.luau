-- Fetch every menu sprite once at join, so no menu opens blank (Roblox only fetches a hidden image when it is first shown).
-- Gathers each "rbxassetid://<digits>" from every ModuleScript under Controllers whose name ends in "Sprites" (a new menu's
-- sprite table is picked up automatically) and preloads them, then draws each once so its texture is decoded before any
-- menu shows it. Loads in order, one chunk after another: UI sprites first, then the dice models.
-- Preload.Done (boolean), Preload.Finished (Signal, fired once), Preload.Progress (Signal: stage name, done, total, overall 0-1).
-- Capped, so a broken asset can never lock a player out; LoadingScreen lets the player skip, and loading carries on behind it.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local CAP = 45 -- seconds (tune): download + warm-up; stop waiting even if either has not finished
local LABEL_BATCH = 75 -- throwaway ImageLabels created per frame
local CHUNK = { UI = 25, Models = 3 } -- items per PreloadAsync call: small, so the counter moves steadily

local Preload = { Done = false, Finished = Signal.new(), Progress = Signal.new() }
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

local function finish()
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

function Preload.Start()
	task.spawn(function()
		local tables = {}
		for _, module in script.Parent:GetDescendants() do
			if module:IsA("ModuleScript") and Preload.isSpriteModule(module.Name) then
				table.insert(tables, require(module))
			end
		end
		-- Throwaway ImageLabels: plain id strings report Failure in Studio.
		local labels, failed = {}, {}
		for _, id in Preload.collect(tables) do
			local l = Instance.new("ImageLabel")
			l.Image = id
			table.insert(labels, l)
			if #labels % LABEL_BATCH == 0 then
				task.wait() -- spread the creation spike over a few frames
			end
		end
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		-- Downloaded is not decoded: a texture is only decoded on its first draw, so each chunk is also drawn once, in a
		-- 4 px box in the corner (barely visible, so it stays harmless once the loading screen is skipped).
		warmup = Instance.new("ScreenGui")
		warmup.Name = "PreloadWarmup"
		warmup.DisplayOrder = -1
		warmup.ResetOnSpawn = false
		local box = Instance.new("Frame")
		box.BackgroundTransparency = 1
		box.Size = UDim2.fromOffset(4, 4)
		box.Parent = warmup
		warmup.Parent = playerGui

		local models = ReplicatedStorage:WaitForChild("DiceModels", 10)
		local list = if models then models:GetChildren() else {}
		local total = #labels + #list
		local finished = 0
		local function report(stage: string, done: number, count: number)
			Preload.Progress:Fire(stage, done, count, if total > 0 then finished / total else 1)
		end

		report("UI", 0, #labels)
		for from = 1, #labels, CHUNK.UI do
			if Preload.Done then
				return -- capped: the rest is skipped
			end
			local chunk = table.move(labels, from, math.min(from + CHUNK.UI - 1, #labels), 1, {})
			pcall(ContentProvider.PreloadAsync, ContentProvider, chunk, function(id, status)
				if status ~= Enum.AssetFetchStatus.Success then
					failed[id] = true -- never loads: don't wait for it
				end
			end)
			for _, l in chunk do
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromScale(1, 1)
				l.Parent = box
			end
			local waited = 0
			while waited < 3 and not Preload.Done do -- a chunk that will not decode must not stall the rest
				local ok = true
				for _, l in chunk do
					if not (l.IsLoaded or failed[l.Image]) then
						ok = false
						break
					end
				end
				if ok then
					break
				end
				waited += task.wait(0.05)
			end
			finished += #chunk
			report("UI", math.min(from + CHUNK.UI - 1, #labels), #labels)
		end

		report("Models", 0, #list)
		for from = 1, #list, CHUNK.Models do
			if Preload.Done then
				return
			end
			local last = math.min(from + CHUNK.Models - 1, #list)
			pcall(ContentProvider.PreloadAsync, ContentProvider, table.move(list, from, last, 1, {}))
			finished += last - from + 1
			report("Models", last, #list)
		end
		finish()
	end)
end

return Preload
