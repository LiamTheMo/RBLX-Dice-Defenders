-- The cutscene of a Secret die that a boss dropped or the event banner gave: its film (Play/DropFilms/<die id>). The first tap jumps to the die, the next one ends it.
-- RaidDropShow.Play(dieId, before?, test?)   yields until it is over; never errors. Does nothing for a die whose film is not finished
-- (DropFilms/Ready); test = the admin panel, which plays those too, without their sound.
-- RaidDropShow.Rolled(results, onlyNew, before)   the same for what a roll gave; before() runs under the black when there is one to play. Not in the first READY seconds
-- RaidDropShow.Warm(results, onlyNew)             fetches those films while the roll still plays, or the results of a raid are read
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ShowStage = require(script.Parent.Parent.Effects.ShowStage)
local Kit = require(script.Parent.DropFilms.Kit)
local Ready = require(script.Parent.DropFilms.Ready)
local Fx = require(script.Parent.RaidDropFx)
local RollLogic = require(script.Parent.Parent.Roll.RollLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Layout = require(Shared:WaitForChild("Layout"))

local ORIGIN = CFrame.new(0, Layout.Y + 0.24, -9000) -- a film looks every way: far enough that no name sign of the lobby shows

local RaidDropShow = {}
RaidDropShow.READY = 45 -- seconds after joining: before that the engine draws nothing new this far from the lobby

local function filmOf(id: string): any
	return require(script.Parent.DropFilms:FindFirstChild(id)) :: any
end

-- Black over everything until the film has the camera: no lobby between a roll and its film, nor while the film is still loading.
local function curtain(): () -> ()
	local gui = UiKit.make("ScreenGui", {
		Name = "RaidDropCurtain",
		DisplayOrder = 999,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local black = UiKit.make("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, gui)
	TweenService:Create(black, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
	Debris:AddItem(gui, 20) -- never leaves the player in the dark
	task.wait(0.15)
	return function()
		gui:Destroy()
	end
end

function RaidDropShow.Play(id: string, before: (() -> ())?, test: boolean?)
	if not (Ready[id] or test) then
		return false
	end
	while time() < RaidDropShow.READY do
		task.wait(1)
	end
	local film = filmOf(id)
	local lift = curtain()
	if before then
		before()
	end
	Kit.Load(film, 8)
	local die = Display.Dice[id]
	local hue, sat = die.Color:ToHSV()
	local light = Color3.fromHSV(hue, math.clamp(sat, 0.35, 0.85), 1)
	local played = ShowStage.Play("RaidDropShow", film.Total, function(stage)
		return film.Build(stage, Kit.Open(stage), { Id = id, Name = die.Name, Light = light })
	end, {
		origin = ORIGIN,
		score = film.Score,
		scene = film.Scene,
		skipAfter = 1,
		skipTo = film.Land,
		enter = function()
			lift()
			Kit.Enter()
		end,
		leave = Kit.Leave,
	})
	lift()
	return played
end

function RaidDropShow.Rolled(results, onlyNew: boolean?, before: () -> ())
	local ids = if time() < RaidDropShow.READY then {} else RollLogic.films(results, Ready, onlyNew)
	for i, id in ids do
		RaidDropShow.Play(id, if i == 1 then before else nil)
	end
end

function RaidDropShow.Warm(results, onlyNew: boolean?)
	for _, id in RollLogic.films(results, Ready, onlyNew) do
		task.spawn(Kit.Load, filmOf(id), 8)
	end
end

ShowStage.Warm(Fx.Textures)

return RaidDropShow
