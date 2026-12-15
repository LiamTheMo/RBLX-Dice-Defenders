--!strict
-- Extras on a rigged enemy that EnemyView drives: ambient motes, a soft ground shadow, a hit flash and a fade-out on death.
-- Data per variant: EnemyFxData. Everything hangs on the rig's model (the shadow follows its pivot, ScaleTo scales it), so Attach
-- runs after the spawn pop-in (ScaleTo from 0.001 would blow the emitters up). Reduced motion (Effects Quality Low): no motes,
-- flash or fade, only the shadow.
-- shortcut: the hit flash is the Body going Neon for FLASH seconds (rate limited per enemy), no per-hit tween; add a Highlight if a colour is wanted.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local EnemyFxData = require(script.Parent.EnemyFxData)

local EnemyFx = {}

local FLASH = 0.09 -- seconds the Body stays Neon after a hit
local FLASH_GAP = 0.3 -- minimum seconds between two flashes of one enemy
local FADE = 0.35 -- death fade seconds

function EnemyFx.Attach(e, variant: string, still: boolean)
	local data = EnemyFxData[variant]
	local rig = e.rig
	if data == nil or rig == nil or e.fx then
		return
	end
	local body = rig.model:FindFirstChild("Body")
	if body == nil or not body:IsA("MeshPart") then
		return
	end
	local fx = { body = body, flashUntil = 0, nextFlash = 0 } :: any
	e.fx = fx
	local shadowData = data.Shadow
	if shadowData then
		local s = Instance.new("Part")
		s.Name = "FxShadow"
		s.Shape = Enum.PartType.Cylinder
		s.Size = Vector3.new(0.05, shadowData.Diameter, shadowData.Diameter)
		s.Color = shadowData.Color or Color3.new(0, 0, 0)
		s.Transparency = shadowData.Transparency
		s.Material = Enum.Material.SmoothPlastic
		s.Anchored, s.CanCollide, s.CanTouch, s.CanQuery, s.CastShadow, s.Massless =
			true, false, false, false, false, true
		s.CFrame = rig.model:GetPivot() * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2) -- the cylinder's axis is X: lay it flat
		s.Parent = rig.model
		fx.shadow = s
	end
	local m = data.Motes
	if m and not still then
		local p = Instance.new("ParticleEmitter")
		p.Name = "FxMotes"
		p.Color = ColorSequence.new(m.Color, m.Color2 or m.Color)
		p.LightEmission = 1
		p.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, m.Size),
			NumberSequenceKeypoint.new(1, 0),
		})
		p.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		p.Lifetime = NumberRange.new(m.Life * 0.7, m.Life)
		p.Rate = m.Rate
		p.Speed = NumberRange.new(0, m.Spread or 0.4)
		p.Acceleration = Vector3.new(0, m.Rise, 0)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Shape = Enum.ParticleEmitterShape.Box
		p.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		p.LockedToPart = false
		p.Parent = body
		fx.motes = p
	end
end

-- A landed shot: the Body flashes bright for FLASH seconds, at most once per FLASH_GAP.
function EnemyFx.Hit(e, clock: number)
	local fx = e.fx
	if fx and clock >= fx.nextFlash and fx.motes then -- no motes = reduced motion: no flash either
		fx.nextFlash = clock + FLASH_GAP
		fx.flashUntil = clock + FLASH
		fx.body.Material = Enum.Material.Neon
	end
end

function EnemyFx.Step(e, clock: number)
	local fx = e.fx
	if fx and fx.flashUntil > 0 and clock >= fx.flashUntil then
		fx.flashUntil = 0
		fx.body.Material = Enum.Material.SmoothPlastic
	end
end

-- The enemy is leaving: fade it out instead of cutting it. Returns true when it took over e.part (it destroys it), false: destroy it as before.
function EnemyFx.Remove(e): boolean
	local fx = e.fx
	if fx == nil or fx.motes == nil then
		return false
	end
	e.gui.Enabled = false -- the health bar goes at once
	fx.motes.Enabled = false
	fx.body.Material = Enum.Material.SmoothPlastic
	local info = TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(fx.body, info, { Transparency = 1 }):Play()
	if fx.shadow then
		TweenService:Create(fx.shadow, info, { Transparency = 1 }):Play()
	end
	Debris:AddItem(e.part, FADE + 0.6) -- the motes still in the air finish inside it
	return true
end

return EnemyFx
