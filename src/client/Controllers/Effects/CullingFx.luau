--!strict
-- The two score boards that hang over The Culling's arena (ReplicatedStorage.Maps.World6, part ScoreScreen): they show the points of the
-- running score round (snapshot.Fight.Score) and light up when the bar fills.
local TweenService = game:GetService("TweenService")

local CullingFx = {}

local DARK, LIT = Color3.fromRGB(8, 62, 42), Color3.fromRGB(255, 226, 120)
local labels: { TextLabel } = {}
local shown: string? = nil
local round = 0

function CullingFx.Bind(map: Instance)
	table.clear(labels)
	shown, round = nil, 0
	for _, item in map:GetDescendants() do
		if item.Name == "Score" and item:IsA("TextLabel") then
			table.insert(labels, item)
		end
	end
end

function CullingFx.Sync(score: any)
	if score == nil or #labels == 0 then
		return
	end
	local text = `{score.Have}`
	if text == shown and round == score.Round then
		return
	end
	local won = round > 0 and score.Round > round
	shown, round = text, score.Round
	for _, label in labels do
		label.Text = text
		if won then
			label.TextColor3 = LIT
			TweenService
				:Create(
					label,
					TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ TextColor3 = DARK }
				)
				:Play()
		end
	end
end

return CullingFx
