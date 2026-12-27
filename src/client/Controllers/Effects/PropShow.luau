-- Plays modelled props (Dice/PropMeshes) with PropMotion motions at a spot in the world, outside any die's effect profile: the Duo Merge,
-- the bonds and the Joker's copy. PropShow.Play(position, seconds, { { mesh key, motion } ... }); the props face the match camera.
local Fx = require(script.Parent.FxLib)
local Motion = require(script.Parent.Dice.PropMotion)
local Props = require(script.Parent.Dice.PropMeshes)

local FRONT = CFrame.Angles(0, math.pi, 0) -- a prop's front is -Z, the match camera stands on +Z

local PropShow = {}

function PropShow.Play(at: Vector3, seconds: number, list: { { any } })
	local root = workspace:FindFirstChild("ClientWorld") or workspace
	local cf = CFrame.new(at) * FRONT
	local shown = {}
	for _, prop in list do
		local part = Fx.Part(prop[1], {
			Parent = root,
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.SmoothPlastic,
			CFrame = cf,
			Transparency = 1,
		})
		if part then
			table.insert(shown, { part = part, info = Props[prop[1]], motion = prop[2] })
		end
	end
	local function clean()
		for _, s in shown do
			Fx.Release(s.part)
		end
	end
	local age = 0
	local function step(dt: number): boolean
		age += dt
		local t = math.min(age / seconds, 1)
		for _, s in shown do
			local p, c = s.motion(t), s.info.Centre
			local k = math.max(p.s or 1, 0.01)
			local scale = Vector3.new(k * (p.sx or 1), k * (p.sy or 1), k * (p.sz or 1))
			s.part.Size = s.info.Size * scale
			s.part.CFrame = cf
				* CFrame.new(p.x or 0, p.y or 0, p.z or 0, Motion.rotation(p))
				* CFrame.new(Vector3.new(c[1], c[2], c[3]) * scale)
			s.part.Transparency = 1 - math.clamp(p.a or 1, 0, 1)
		end
		return t >= 1
	end
	if not Fx.Run(step, clean) then
		clean()
	end
end

return PropShow
