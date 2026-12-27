-- The cutscene of a Secret die that a boss dropped: its film (Play/DropFilms/<die id>). The first tap jumps to the die, the next one ends it.
-- RaidDropShow.Play(dieId)   yields until it is over; never errors. Does nothing for a die without a film (DropFilms/Ready).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShowStage = require(script.Parent.Parent.Effects.ShowStage)
local Kit = require(script.Parent.DropFilms.Kit)
local Ready = require(script.Parent.DropFilms.Ready)
local Fx = require(script.Parent.RaidDropFx)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Layout = require(Shared:WaitForChild("Layout"))

local ORIGIN = CFrame.new(0, Layout.Y + 0.24, -9000) -- a film looks every way: far enough that no name sign of the lobby shows

local RaidDropShow = {}
RaidDropShow.READY = 45 -- seconds after joining: before that the engine draws nothing new this far from the lobby

function RaidDropShow.Play(id: string)
	if not Ready[id] then
		return
	end
	local film = require(script.Parent.DropFilms:FindFirstChild(id)) :: any
	Kit.Load(film.Keys(), 8)
	while time() < RaidDropShow.READY do
		task.wait(1)
	end
	local die = Display.Dice[id]
	local hue, sat = die.Color:ToHSV()
	local light = Color3.fromHSV(hue, math.clamp(sat, 0.35, 0.85), 1)
	return ShowStage.Play("RaidDropShow", film.Total, function(stage)
		return film.Build(stage, Kit.Open(stage), { Id = id, Name = die.Name, Light = light })
	end, {
		origin = ORIGIN,
		score = film.Score,
		scene = film.Scene,
		skipAfter = 1,
		skipTo = film.Land,
		enter = Kit.Enter,
		leave = Kit.Leave,
	})
end

ShowStage.Warm(Fx.Textures)

return RaidDropShow
