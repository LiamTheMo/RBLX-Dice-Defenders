-- One turning die in a ViewportFrame's WorldModel (the Roll banner, the Index): `set(id)` shows another one, `pose(t, turn?)` turns it (turn = extra
-- degrees, the Trait menu's spin), `props(on)`
-- puts its own idle props round it. Showcase.new(world, home: CFrame, size: edge in studs, phase) .
local DiceFx = require(script.Parent.Parent.Effects.Dice)
local DiceVisuals = require(script.Parent.Visuals)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local PIPS = 4 -- leaves the icon on the top face free
local TILT = CFrame.Angles(math.rad(27), 0, 0)

local Showcase = {}

function Showcase.new(world: Instance, home: CFrame, size: number, phase: number)
	local model, shown, clear
	local shiny = false
	local wanted = false
	local stand = home * TILT
	local function pose(t: number, turn: number?)
		stand = home * CFrame.new(0, size * 0.035 * math.sin(t * 1.5 + phase), 0) * TILT
		if model then
			model:PivotTo(stand * CFrame.Angles(0, math.rad(45 + 16 * math.sin(t * 0.7 + phase) + (turn or 0)), 0))
		end
	end
	local function dress()
		if clear then
			clear()
			clear = nil
		end
		if wanted and shown then
			clear = DiceFx.IdleProps(shown, function()
				return stand
			end, world, size)
		end
	end
	return {
		pose = pose,
		props = function(on: boolean)
			wanted = on
			dress()
		end,
		set = function(id: string?)
			local wears = id ~= nil and DiceVisuals.IsShiny(id)
			if id == shown and wears == shiny then
				return
			end
			shown, shiny = id, wears
			if model then
				model:Destroy()
				model = nil
			end
			if id then
				model = make("Model", { Name = id })
				local anchor = make("Part", { Size = Vector3.one * size, Transparency = 1, Anchored = true }, model)
				model.PrimaryPart = anchor
				model.DescendantAdded:Connect(function(part) -- the meshes arrive async
					if part:IsA("BasePart") then
						part.Anchored = true
					end
				end)
				model.Parent = world
				DiceVisuals.Apply(anchor, id, PIPS, Color3.new(1, 1, 1))
				pose(os.clock())
			end
			dress()
		end,
	}
end

return Showcase
