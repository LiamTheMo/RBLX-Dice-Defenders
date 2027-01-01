-- The BOND of two dice (Movesets `bond`: a Passive while its partner is on the board) in the world: when the second die of a pair lands, a
-- pink ribbon joins them, two rings lock over the middle and "BOND!" pops up. Played once each time a pair comes together.
local Fx = require(script.Parent.FxLib)
local MergeCallout = require(script.Parent.MergeCallout)
local P = require(script.Parent.Dice.PropMotion)
local PropShow = require(script.Parent.PropShow)
local TenseLogic = require(script.Parent.Parent.TenseLogic)

local PINK = Color3.fromRGB(255, 122, 200)
local SECONDS, HEIGHT = 1.4, 7 -- length of the ribbon and the rings; studs over the board
local RINGS = P.keys({
	{ 0, { y = 0, lean = 0.6, yaw = -1.6, s = 0.3 } },
	{ 0.35, { y = HEIGHT, yaw = 0, s = 1.25 }, "back" },
	{ 0.75, { yaw = 0.25 }, "line" },
	{ 1, { y = HEIGHT + 1.5, s = 1 }, "in" },
}, 0.08, 0.8)

local BondFx = {}
local seen: { [string]: { [string]: boolean } } = {} -- owner -> pairs that are together

local function play(a: Vector3, b: Vector3, still: boolean)
	require(script.Parent.GameFeedbackAudio).Play("BondLink", "sfxVolume")
	local middle = (a + b) / 2
	MergeCallout.Show("Bond", PINK, CFrame.new(middle), HEIGHT, still)
	if still then
		return
	end
	PropShow.Play(middle, SECONDS, { { "MrgBond", RINGS } })
	local root = workspace:FindFirstChild("ClientWorld") or workspace
	local ends = {}
	for i, at in { a, b } do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = "BondEnd", true, false, false, false
		p.Transparency, p.Size = 1, Vector3.one * 0.2
		p.CFrame = CFrame.lookAt(at + Vector3.yAxis * 3, at + Vector3.yAxis * 4) * CFrame.Angles(0, math.pi / 2, 0) -- leaves the die upwards
		p.Parent = root
		ends[i] = p
	end
	local rise = HEIGHT * 0.7
	local ribbon =
		Fx.Beam(ends[1], ends[2], { Color = PINK, Width0 = 0.1, Segments = 20, CurveSize0 = -rise, CurveSize1 = rise })
	local function clean()
		Fx.ReleaseBeam(ribbon)
		for _, p in ends do
			p:Destroy()
		end
	end
	local age = 0
	local handle = ribbon
		and Fx.Run(function(dt: number): boolean
			age += dt
			local u = math.min(age / SECONDS, 1)
			local width = 0.9 * math.sin(math.pi * u ^ 0.5)
			ribbon.beam.Width0, ribbon.beam.Width1 = width, width
			return u >= 1
		end, clean)
	if not handle then
		clean()
	end
end

-- Call with every board snapshot (nil = no board: forget its pairs). owner = "own" | "ally"; spot(cell) = the cell in the world.
function BondFx.Sync(owner: string, board: { [number]: any }?, spot: (number) -> Vector3, still: boolean)
	local before, now = seen[owner] or {}, {}
	for name, cells in if board then TenseLogic.BondPairs(board) else {} do
		now[name] = true
		if not before[name] then
			play(spot(cells[1]), spot(cells[2]), still)
		end
	end
	seen[owner] = now
end

return BondFx
