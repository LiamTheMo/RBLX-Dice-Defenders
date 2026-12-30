--!strict
-- The map half of the "Performance Mode" setting (SettingsLogic.LOW has the other half): while it is on, the lobby and the arena map lose
-- their mesh textures (each mesh takes its flat colour from PerformanceColors), sea ripples, particles, beams and lights.
-- Switching it off restores exactly what was there. Presentation only, client only.
local PerformanceColors = require(script.Parent.PerformanceColors) :: { [string]: string }
local SettingsLogic = require(script.Parent.Settings.SettingsLogic) :: any

local PerformanceMode = {}

local roots: { [Instance]: { [Instance]: { [string]: any } } } = {} -- map -> instance -> the properties it had before

local function strip(root: Instance, saved: { [Instance]: { [string]: any } })
	local function set(i: Instance, props: { [string]: any })
		local before = {}
		for k, v in props do
			before[k] = (i :: any)[k];
			(i :: any)[k] = v
		end
		saved[i] = before
	end
	for _, i in root:GetDescendants() do
		if i:IsA("MeshPart") and i.TextureID ~= "" then
			local colour = PerformanceColors[string.match(i.TextureID, "%d+") or ""]
				or PerformanceColors[string.match(i.MeshId, "%d+") or ""]
			if colour then
				set(i, { TextureID = "", Color = Color3.fromHex(colour) })
			end
		elseif i:IsA("Texture") then
			set(i, { Texture = "" })
		elseif
			(i:IsA("ParticleEmitter") or i:IsA("Beam") or i:IsA("Light"))
			and i.Enabled
			and not i:FindFirstAncestor("RollingStation") -- RollStation switches its own effects
		then
			set(i, { Enabled = false })
		end
	end
end

-- Keeps a map in step with the setting until it is destroyed. Call before parenting it, so its textures never load.
function PerformanceMode.Watch(root: Instance)
	roots[root] = {}
	root.Destroying:Once(function()
		roots[root] = nil
	end)
	if SettingsLogic.get("performanceMode") then
		strip(root, roots[root])
	end
end

function PerformanceMode.Start()
	SettingsLogic.onChanged(function(id: string, on: any)
		if id ~= "performanceMode" then
			return
		end
		for root, saved in roots do
			if on then
				strip(root, saved)
			else
				for i, props in saved do
					for k, v in props do
						(i :: any)[k] = v
					end
				end
				table.clear(saved)
			end
		end
	end)
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		if not game:IsLoaded() then
			game.Loaded:Wait() -- the lobby model is persistent: it is complete by then
		end
		if lobby then
			PerformanceMode.Watch(lobby)
		end
	end)
end

return PerformanceMode
