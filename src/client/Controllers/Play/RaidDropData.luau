--!strict
-- The Secret dice that a boss drops, in a raid or on the Infinite waves, each with its own cutscene (RaidDropShow). Pure data, built from the
-- storyboards in Assets/Models/Dice/_overhaul_v3/**/drop_storyboard.png.
--   Cast[i] = { Look = Worlds look id, X = studs from the middle, Path = { { seconds, x, z, faceX?, faceZ? } ... }? }
--   Acts = { seconds, "Enter" | "Move" | "Phase" | "Fall", cast index (0 = all of them), Ability?, effect of its hit (default "Slam") }   in order of time
--   Fx = particles on top of those of the acts and the Burst: the rows of RaidDropFx; Glow (show and cast) = the colours their light has, Rings = the three of the Burst
--   Shots = { seconds, eye, look, eye at the end of the shot, look at the end, fov, fov at the end?, roll? }   every shot is a camera cut
--   Set = props (tools/dice_props/SHO.py and the boss and die props): Key, At, Yaw (degrees, 180 = its front to the camera), Scale and
--     From / To    seconds it is there (default: until the Burst)
--     Lean, Roll   degrees
--     Rise         studs it comes up from below at From; Grow = it pops open (both take Secs, default 0.5)
--     Fly          { x, y, z, seconds, Roll?, Lean? }: from At to there, straight away; Drop = { seconds, x, y, z, roll }: cut off then, slides away
--     Orbit        { radius, laps per second, phase, height swing? } round At; Turn / Spin = rad per second (yaw / roll); Bob = studs
--     Color        for a plain glowing block instead of a mesh: Key = "Glow" (unlit) | "Block" (lit), Size = Vector3; Fade = fades out over its time
--   Lamps = { At, Color, Range, Bright, From?, To? }
--   Tint = the colour of the haze behind it all; Moon = an eclipse in that colour; Disc = { from, colour } fills it to a full moon; Giant = size of the shadow behind the die; Eyes = { height, half gap, colour, shift to the side? } on that shadow, in parts of its height
--   Every time is that of the clips at their own speed; the show runs `Pace` times as fast up to the Burst (see the end of this file).
--   From Gather the bosses' power runs together, at Burst it breaks into the die, at Total the show is over.
export type Act = { any }
export type Piece = { [string]: any }
export type Show = {
	Score: string,
	Scene: string,
	Pace: number,
	Cast: { { Look: string, X: number, Glow: Color3, Path: { { number } }? } },
	Glow: Color3,
	Rings: { Color3 }?,
	Fx: { any },
	Acts: { Act },
	Shots: { { any } },
	Set: { Piece },
	Lamps: { { [string]: any } },
	Tint: Color3,
	Moon: boolean?,
	Disc: { any }?,
	Giant: number,
	Eyes: { any }?,
	Gather: number,
	Burst: number,
	Total: number,
}

local V = Vector3.new
local C = Color3.fromHex
local END = 99
local HEART = V(0, 9, 6) -- where the die appears (RaidDropShow)

local Data = {}

-- Joins lists of pieces into one.
local function set(...: any): { Piece }
	local out = {}
	for _, list in { ... } do
		if list.Key then
			table.insert(out, list)
		else
			for _, piece in list do
				table.insert(out, piece)
			end
		end
	end
	return out
end

local function ring(n: number, make: (number, number) -> Piece): { Piece }
	local out = {}
	for i = 1, n do
		out[i] = make(i, 2 * math.pi * (i - 1) / n)
	end
	return out
end

-- The same piece on the left and the right.
local function both(piece: Piece): { Piece }
	local other = table.clone(piece)
	other.At = V(-piece.At.X, piece.At.Y, piece.At.Z)
	other.Yaw = -(piece.Yaw or 0)
	other.Roll = if piece.Roll then -piece.Roll else nil
	if piece.Drop then
		other.Drop = table.clone(piece.Drop)
		other.Drop[2], other.Drop[5] = -piece.Drop[2], -piece.Drop[5]
	end
	return { piece, other }
end

-- Bits of `key` that hang in the air round `at`.
local function float(
	key: string,
	n: number,
	at: Vector3,
	radius: number,
	height: number,
	scale: number,
	from: number,
	to: number
)
	return ring(n, function(i, a)
		return {
			Key = key,
			At = at + V(0, height * math.sin(i * 2.4), 0),
			Orbit = { radius * (0.8 + 0.4 * math.abs(math.sin(i * 1.7))), 0.04, a, 1.2 },
			Scale = scale * (0.7 + 0.5 * math.abs(math.sin(i * 2.9))),
			Lean = 40 * math.sin(i * 1.3),
			Turn = 0.9,
			From = from,
			To = to,
		}
	end)
end

-- Rows of particles, in lists of any depth, as one list.
local function rows(list: any, out: { any }?): { any }
	local all = out or {}
	for _, row in list do
		if type(row[1]) == "number" then
			table.insert(all, row)
		else
			rows(row, all)
		end
	end
	return all
end

-- The same row on the left and the right.
local function pair(row: any): { any }
	local other = table.clone(row)
	other[3] = V(-row[3].X, row[3].Y, row[3].Z)
	return { row, other }
end

local RED, GOLD = C("#FF2A36"), C("#FFC24A")
local FIRE, JADE, AMBER, STORM, VIOLET, PINK =
	C("#FF6A14"), C("#2BFF6A"), C("#FFA81E"), C("#2FC4FF"), C("#9A4CFF"), C("#FF3FA4")
local BACK, DOWN, RIGHT = Enum.NormalId.Back, Enum.NormalId.Bottom, Enum.NormalId.Right

Data.Shows = {
	-- World 1 Infinite: the Crimson Knight in his hall
	S04 = {
		Score = "DropScoreSanguine",
		Scene = "DropSceneSanguine",
		Pace = 1.3,
		Glow = RED,
		Fx = rows({
			-- 1: the braziers light up, pair by pair
			ring(4, function(i)
				return pair({ 0.2 + 0.34 * i, "Ignite", V(12.5, 6.4, 27 - 11 * i), Color = C("#FF5216"), Scale = 0.55 })
			end),
			ring(4, function(i)
				return pair({ 0.2 + 0.34 * i, "Fire", V(12.5, 6.2, 27 - 11 * i), Color = C("#FF5216"), To = 6.2 })
			end),
			{ 0, "Drift", V(0, 9, -22), Color = RED, Wide = V(50, 18, 2), Dir = BACK, To = 5 },
			-- 2, 3: petals; every sword of the rain strikes sparks
			{ 2.4, "Petals", V(0, 0, -4), Color = RED, Wide = V(44, 0.2, 26), To = 6.2 },
			{ 2.5, "Spikes", V(0, 11, -5), Color = RED, Scale = 0.9 },
			ring(11, function(i)
				local side = if i % 2 == 0 then 1 else -1
				local x = side * (4.4 + 1.6 * math.abs(math.sin(i * 2.1)))
				return { 3.5 + 0.045 * i, "Strike", V(x, 0.6, 2 + 2 * i), Color = AMBER, Scale = 0.8 }
			end),
			-- 4: the dash
			{ 5.08, "Lines", V(-60, 7, -2), Color = RED, Wide = V(2, 20, 18), Dir = RIGHT, To = 5.8 },
			-- 5: the hall bursts
			pair({ 6.3, "Plume", V(27, -1, -16), Color = RED, Scale = 1.2, To = 13.2 }),
			{ 6.94, "Petals", V(0, 5, 0), Color = RED, N = 3, Scale = 1.5 },
			{ 7, "Petals", V(0, 0, 0), Color = RED, N = 1.6, Wide = V(46, 0.2, 30), To = 13.2 },
			{ 6.94, "Crash", V(-16, 13, -14), Color = RED },
			{ 7.3, "Crash", V(17, 15, -12), Color = RED },
			{ 7.75, "Crash", V(-7, 18, -18), Color = RED },
			{ 8.35, "Crash", V(12, 12, -10), Color = RED },
			{ 9.3, "Slash", V(0, 7, 4), Color = RED },
			-- 8: petals round the crown
			{ 13.4, "Petals", HEART, Color = RED, N = 3, Scale = 1.6 },
			{ 13.9, "Petals", V(0, 24, -4), Color = RED, Wide = V(60, 1, 26), Dir = DOWN, To = END },
		}),
		Cast = {
			{
				Look = "W1B3",
				X = 0,
				Glow = RED,
				Path = {
					{ 5.1, 0, 0 },
					{ 5.12, -17, 3, 1, 0 },
					{ 5.5, 8, 3, 1, 0 },
					{ 6.2, 9.5, 3, 1, 0 },
					{ 6.21, 0, 0, 0, 1 },
				},
			},
		},
		Acts = {
			{ 0.55, "Enter", 1 },
			{ 2.4, "Move", 1, "ShadowRanks" },
			{ 4.3, "Move", 1, "BladeRush", "Slash" },
			{ 6.2, "Phase", 1 },
			{ 8.3, "Move", 1, "CrimsonFury" },
			{ 10.2, "Fall", 1 },
		},
		Shots = {
			{ 0, V(0, 3.8, 41), V(0, 9.9, -6.1), V(0, 3, 31.2), V(0, 8.4, -6.1), 58 },
			{ 2.05, V(3, 6.2, 9.4), V(0, 6.4, 0), V(1.8, 6.4, 7.6), V(0, 6.5, 0), 44 },
			{ 2.6, V(-4.6, 1, 16), V(0, 8, -1.5), V(-2.3, 1.4, 13.7), V(0, 8.4, -1.5), 66 },
			{ 3.36, V(3.8, 2.3, 23.6), V(0, 3.8, 4.6), V(2.3, 1.8, 20.5), V(0, 3.8, 4.6), 62 },
			{ 4.3, V(0, 3, 22.8), V(-2.3, 6.1, 0), V(0, 2.6, 20.5), V(0, 6.1, 0), 60, 60, 0.06 },
			{ 6.2, V(-6.8, 1.8, 17.5), V(0, 6.1, 0), V(-3, 2.6, 12.9), V(0, 6.8, 0), 58 },
			{ 8.3, V(8.4, 2, 20.5), V(0, 6.8, 0), V(3.8, 3, 16.7), V(0, 7.2, 0), 60, 56, -0.04 },
			{ 10.2, V(0, 12.9, 25.1), V(0, 3.8, 0), V(0, 9.9, 28.1), V(0, 5.3, 0), 52 },
			{ 11.5, V(0, 6, 47), V(0, 11, 0), V(0, 8, 28), V(0, 9.4, 4), 54 },
		},
		Set = set(
			{ Key = "Block", Size = V(84, 1, 110), Color = C("#241A2C"), At = V(0, -0.55, -4), To = 6.2 },
			{ Key = "Block", Size = V(11, 0.2, 110), Color = C("#A3101F"), At = V(0, 0.02, -4), To = 6.2 },
			{ Key = "ShoKingThrone", At = V(0, 0, -21), Yaw = 180, To = 6.2 },
			{ Key = "ShoRoundWindow", At = V(0, 31, -36), Yaw = 180, Scale = 1.15, To = 6.2 },
			both({ Key = "ShoGothPillar", At = V(21, 0, -22), To = 6.2 }),
			both({ Key = "ShoGothPillar", At = V(21, 0, 0), To = 6.2 }),
			both({ Key = "ShoGothPillar", At = V(21, 0, 22), To = 6.2 }),
			both({ Key = "ShoLancet", At = V(38, 0, -11), Yaw = 90, To = 6.2 }),
			both({ Key = "ShoLancet", At = V(38, 0, 11), Yaw = 90, To = 6.2 }),
			both({ Key = "Glow", Size = V(0.4, 18, 7), Color = C("#4E7FD0"), At = V(39.4, 18, -11), To = 6.2 }),
			both({ Key = "Glow", Size = V(0.4, 18, 7), Color = C("#4E7FD0"), At = V(39.4, 18, 11), To = 6.2 }),
			both({ Key = "ShoCandles", At = V(9, 0, -9), Yaw = 180, To = 6.2 }),
			ring(8, function(i)
				local side = if i % 2 == 0 then 1 else -1
				return { Key = "HexBrazier", At = V(12.5 * side, 0, 27 - 11 * math.ceil(i / 2)), Scale = 0.8, To = 6.2 }
			end),
			both({ Key = "ShoCandles", At = V(9.5, 0, 7), Yaw = 180, Scale = 1.15, To = 6.2 }),
			both({ Key = "ShoBannerTop", At = V(13, 31, -10), Yaw = 180, To = 6.2 }),
			both({ Key = "ShoBannerLow", At = V(13, 31, -10), Yaw = 180, To = 6.2, Drop = { 5.4, 3, -17, 5, 38 } }),
			-- his swords fan out behind him, then stab the carpet up to the camera
			ring(11, function(i)
				local a = math.rad(-80 + 16 * (i - 1))
				return {
					Key = "SangSword",
					At = V(10.5 * math.sin(a), 5.5 + 9.5 * math.cos(a), -4),
					Yaw = 180,
					Roll = 180 - math.deg(a),
					Scale = 2.3,
					From = 2.45 + 0.05 * math.abs(i - 6),
					To = 3.36,
					Grow = true,
					Secs = 0.25,
				}
			end),
			ring(11, function(i)
				local side = if i % 2 == 0 then 1 else -1
				local z = 2 + 2 * i
				local x = side * (4.4 + 1.6 * math.abs(math.sin(i * 2.1)))
				return {
					Key = "SangSword",
					At = V(x * 2.4, 26, z - 16),
					Yaw = 180 + 30 * side,
					Scale = 2.3,
					From = 3.36 + 0.045 * i,
					To = 6.2,
					Fly = { x, 5.2, z, 0.14, 14 * side, -16 },
				}
			end),
			ring(5, function(i)
				local side = if i % 2 == 0 then 1 else -1
				return {
					Key = "CriCrack",
					At = V(side * 5.5, 0, 2 + 4.4 * i),
					Scale = 0.75,
					Yaw = 70 * i,
					From = 3.55 + 0.09 * i,
					To = 6.2,
					Grow = true,
					Secs = 0.15,
				}
			end),
			-- the dash: one red cut through the hall
			{
				Key = "Glow",
				Size = V(70, 0.9, 0.9),
				Color = RED,
				At = V(-20, 5.6, 3),
				From = 5.14,
				To = 5.95,
				Fade = true,
				Roll = -2,
			},
			{
				Key = "Glow",
				Size = V(60, 0.35, 0.35),
				Color = C("#FFD9DC"),
				At = V(-16, 5.9, 3.4),
				From = 5.14,
				To = 5.8,
				Fade = true,
				Roll = -2,
			},
			{
				Key = "Glow",
				Size = V(64, 0.3, 0.3),
				Color = RED,
				At = V(-18, 3.4, 3.8),
				From = 5.2,
				To = 5.85,
				Fade = true,
				Roll = 3,
			},
			-- the floor breaks under him
			{ Key = "ShoBroken", At = V(0, -0.6, 0), Scale = 1.5, From = 6.2, To = END },
			{ Key = "CriSeal", At = V(0, -0.4, 0), Scale = 1.9, From = 6.2, To = 11.5, Turn = 0.3 },
			both({ Key = "ShoRuin", At = V(20, -1, -14), Scale = 1.7, Roll = -8, From = 6.2, To = END }),
			both({ Key = "ShoRuin", At = V(33, -2, -30), Scale = 2.3, Roll = 6, From = 6.2, To = END }),
			both({ Key = "SangSword", At = V(8, 6.6, 2), Yaw = 160, Roll = 10, Scale = 2.6, From = 6.2, To = 11.5 }),
			both({ Key = "SangSword", At = V(14, 6, -5), Yaw = 200, Roll = -14, Scale = 2.4, From = 6.2, To = 11.5 }),
			float("CriShard", 16, V(0, 9, 0), 15, 6, 0.8, 6.3, 11.5),
			-- twelve swords turn round the heart
			ring(12, function(i, a)
				return {
					Key = "SangSword",
					At = HEART + V(12 * math.sin(a), 12 * math.cos(a), -5),
					Yaw = 180,
					Roll = 180 - math.deg(a),
					Scale = 2,
					From = 11.55 + 0.06 * i,
					To = END,
					Grow = true,
					Secs = 0.3,
				}
			end),
			{ Key = "ShoHeart", At = HEART, Yaw = 180, Scale = 0.8, From = 11.5, Grow = true, Turn = 0.5, Bob = 0.4 },
			float("CriShard", 18, HEART, 9, 5, 0.55, 11.6, 13.4),
			{
				Key = "SangCrown",
				At = HEART + V(0, 4.6, 0),
				Scale = 1.25,
				From = 13.55,
				To = END,
				Grow = true,
				Turn = 0.6,
				Bob = 0.3,
			}
		),
		Lamps = {
			{ At = V(0, 22, -24), Color = C("#6FA8FF"), Range = 60, Bright = 5, To = 6.2 },
			{ At = V(0, 5, 10), Color = C("#FFB060"), Range = 34, Bright = 1.6, To = 6.2 },
			{ At = V(0, 2, 4), Color = RED, Range = 40, Bright = 5, From = 6.2, To = END },
		},
		Tint = C("#C4182A"),
		Moon = true,
		Disc = { 6.2, C("#A30F20") },
		Giant = 5.5,
		Eyes = { 0.73, 0.05, C("#FF2A36"), 0.04 },
		Gather = 11.5,
		Burst = 13.4,
		Total = 18,
	},
	-- Shibuya: the Hex Emperor on his volcano
	S06 = {
		Score = "DropScoreCaldera",
		Scene = "DropSceneCaldera",
		Pace = 1.3,
		Glow = FIRE,
		Cast = { { Look = "RB1", X = 0, Glow = FIRE } },
		Fx = rows({
			-- 1, 2: the throne between the fires
			pair({ 0, "Plume", V(30, -2, -24), Color = FIRE, Scale = 1.5, To = 14 }),
			pair({ 0.2, "Fire", V(12, 6.4, -4), Color = FIRE, Scale = 1.2, To = 2.9 }),
			pair({ 0.3, "Fountain", V(23, -1, -12), Color = FIRE, Scale = 0.8, To = 2.9 }),
			{ 0, "Embers", V(0, 0, 10), Color = FIRE, N = 1.6, Wide = V(50, 0.2, 30), To = END },
			{ 0, "Drift", V(0, 9, -22), Color = FIRE, Wide = V(50, 18, 2), Dir = BACK, To = 6 },
			-- 3: the cut goes through the rock
			pair({ 4.22, "Strike", V(17, 14, -7), Color = RED, Scale = 1.5 }),
			pair({ 4.3, "Dust", V(17, 9, -7), Color = FIRE, N = 0.7 }),
			pair({ 4.4, "Chunks", V(29, 12, -1), Color = FIRE, N = 1.5 }),
			{ 4.1, "Lines", V(-60, 10, 0), Color = RED, N = 0.7, Wide = V(2, 26, 12), Dir = RIGHT, To = 4.7 },
			-- 4: the arrow drinks the fire, 5: and is loosed at the lens
			{ 5.4, "Inward", V(0, 7, 4.5), Color = FIRE, Scale = 0.45, To = 7.8 },
			{ 6.3, "Fire", V(0, 5.6, 4.5), Color = FIRE, Scale = 0.7, To = 8 },
			pair({ 5, "Fire", V(11, 6.4, -3), Color = FIRE, Scale = 1.2, To = 8.9 }),
			{ 7.98, "Lines", V(0, 7, -12), Color = FIRE, Wide = V(44, 30, 2), Dir = BACK, To = 8.8 },
			{ 8.02, "Billow", V(0, 6.6, 7), Color = FIRE, N = 0.7 }, -- close to the lens: more of it and the picture stays white
			{ 8.2, "Flash", V(0, 6.4, 12), Color = FIRE, Scale = 0.8 },
			-- 6: the volcano
			{ 8.95, "Fountain", V(0, 2, -15), Color = FIRE, N = 1.6, Scale = 1.7, To = 12.2 },
			{ 8.95, "Plume", V(0, 18, -22), Color = FIRE, Scale = 2.3, To = 14 },
			{ 9.62, "Bombs", V(0, 14, -14), Color = FIRE },
			{ 10.3, "Bombs", V(0, 14, -14), Color = FIRE },
			pair({ 9.3, "Fountain", V(22, -1, -12), Color = FIRE, To = 12.2 }),
			{ 9.7, "Bolts", V(-20, 24, -26), Color = RED, Scale = 1.2 },
			{ 10.1, "Bolts", V(18, 26, -26), Color = RED, Scale = 1.2 },
			{ 10.6, "Bolts", V(-6, 28, -28), Color = RED, Scale = 1.2 },
			-- 8: lava left and right, a crown of flames
			pair({ 14.3, "Fountain", V(19, -2, -5), Color = FIRE, To = END }),
			{ 14.3, "Bombs", V(0, 4, -8), Color = FIRE },
			ring(5, function(i)
				return {
					14.4 + 0.04 * i,
					"Flames",
					HEART + V(-3.6 + 1.2 * i, 3, 0),
					Color = FIRE,
					Scale = 0.6,
					To = END,
				}
			end),
		}),
		Acts = {
			{ 0.55, "Enter", 1 },
			{ 2.9, "Move", 1, "WeighingCut", "Slash" },
			{ 5, "Move", 1, "CinderArrow", "Nova" },
			{ 8.9, "Phase", 1 },
			{ 10.8, "Fall", 1 },
		},
		Shots = {
			{ 0, V(3.8, 3, 42.6), V(0, 10.6, -6.1), V(1.5, 3.8, 31.9), V(0, 9.1, -4.6), 60 },
			{ 2.2, V(-2.7, 8.4, 9.1), V(0, 8.8, 0), V(-1.5, 8.8, 7), V(0, 9, 0), 44 },
			{ 3.15, V(-6.1, 0.9, 16.7), V(0, 8, -1.5), V(-3, 1.2, 14.1), V(0, 8.4, -1.5), 68, 66, 0.04 },
			{ 4, V(2.3, 4.6, 31.9), V(0, 8.4, -3), V(0.8, 4.9, 28.9), V(0, 8.4, -3), 62 },
			{ 5, V(7.6, 2.3, 19), V(0, 6.8, 0), V(4.6, 3.3, 15.2), V(0, 7.1, 0.8), 60 },
			{ 7.4, V(0, 6.1, 22.8), V(0, 7.1, 0), V(0, 6.4, 19.8), V(0, 7.1, 0), 56 },
			{ 8.9, V(-4.6, 1.5, 19.8), V(0, 7.6, 0), V(0, 3, 14.4), V(0, 8.1, 0), 62, 58 },
			{ 10.8, V(0, 15.2, 28.9), V(0, 3.8, -4.6), V(0, 12.2, 31.9), V(0, 5.3, -6.1), 56 },
			{ 12.2, V(0, 8, 52), V(0, 13, -8), V(0, 8.4, 30), V(0, 10, 0), 58, 54 },
		},
		Set = set(
			{ Key = "ShoLavaGround", At = V(0, -1.9, -4), Scale = 1.25, To = END },
			-- 1, 2: the throne
			{ Key = "ShoSpikeThrone", At = V(0, 0, -20), Yaw = 180, Scale = 1.1, To = 2.9 },
			{ Key = "HexRing", At = V(0, 14, -9), Yaw = 180, Scale = 1.5, Spin = 0.4, To = 2.9 },
			both({ Key = "ShoLavaLow", At = V(21, -1, -16), Scale = 1.1, To = 2.9 }),
			both({ Key = "ShoLavaTop", At = V(21, -1, -16), Scale = 1.1, To = 2.9 }),
			both({ Key = "ShoLavaLow", At = V(25, -1, 8), Scale = 1.1, To = 2.9 }),
			both({ Key = "ShoLavaTop", At = V(25, -1, 8), Scale = 1.1, To = 2.9 }),
			both({ Key = "HexBrazier", At = V(12, 0, -4), To = 2.9 }),
			both({ Key = "ShoSkull", At = V(12, -2.4, 7), Yaw = 165, To = 2.9 }),
			both({ Key = "ShoSkull", At = V(16.5, -2.2, 2), Yaw = 140, Scale = 0.8, To = 2.9 }),
			both({ Key = "ShoSkull", At = V(9.5, -3.6, 15), Yaw = 200, Scale = 0.8, To = 2.9 }),
			-- 3: the seal, the broken gate, the eclipse
			{ Key = "HexFloor", At = V(0, 0.25, 0), Scale = 1.7, From = 2.9, To = 5, Turn = 0.2 },
			{ Key = "ShoTorii", At = V(0, -1, -24), Yaw = 180, Scale = 1.25, From = 2.9, To = 8.9 },
			float("HexDiamond", 14, V(0, 10, 0), 14, 6, 1.1, 2.9, 5),
			-- 4: he cuts, the pillars slide apart
			both({ Key = "ShoLavaLow", At = V(17, -1, -8), From = 2.9, To = 8.9 }),
			both({ Key = "ShoLavaTop", At = V(17, -1, -8), From = 2.9, To = 8.9, Drop = { 4.25, 7, -9, 2, -24 } }),
			both({ Key = "ShoLavaLow", At = V(29, -1, -2), From = 2.9, To = 8.9 }),
			both({ Key = "ShoLavaTop", At = V(29, -1, -2), From = 2.9, To = 8.9, Drop = { 4.4, 8, -10, 3, -30 } }),
			ring(9, function(i)
				return {
					Key = "Glow",
					Size = V(110, 0.16 + 0.12 * (i % 3), 0.16),
					Color = if i % 3 == 0 then C("#FFD9DC") else RED,
					At = V(6 * math.sin(i * 2.2), 11 + 7 * math.sin(i * 1.7), 5 + (i % 4)),
					Roll = -38 + 77 * ((i * 0.37) % 1),
					From = 4.08 + 0.035 * i,
					To = 4.62 + 0.035 * i,
					Fade = true,
				}
			end),
			-- 5: the arrow of fire, drawn and loosed at the camera
			both({ Key = "HexBrazier", At = V(11, 0, -3), From = 5, To = 8.9 }),
			{
				Key = "HexArrow",
				At = V(0, 7, 4.5),
				Yaw = 180,
				Scale = 0.9,
				From = 6.4,
				To = 8,
				Grow = true,
				Secs = 1,
				Bob = 0.1,
			},
			{
				Key = "HexArrow",
				At = V(0, 7, 4.5),
				Yaw = 180,
				Scale = 0.9,
				From = 8,
				To = 8.3,
				Fly = { 0, 6.4, 27, 0.22, 0, 0 },
			},
			float("HexFlame", 12, V(0, 6, 0), 9, 4, 0.8, 6, 8.2),
			-- 6: the eruption behind him
			{
				Key = "CalColumn",
				At = V(0, -2, -15),
				Scale = 4.6,
				From = 8.95,
				To = 12.2,
				Rise = 26,
				Secs = 0.6,
				Turn = 1,
			},
			{
				Key = "HexArms",
				At = V(0, 6.4, -1.8),
				Yaw = 180,
				Scale = 1.1,
				From = 9.5,
				To = 10.8,
				Grow = true,
				Secs = 0.35,
			},
			both({ Key = "ShoLavaLow", At = V(22, -2, -12), Scale = 1.3, Roll = -9, From = 8.9, To = END }),
			float("HexShard", 18, V(0, 10, 0), 13, 7, 1.1, 9, 12.2),
			-- 7: the crater, its core hangs in the sky
			{ Key = "ShoFalls", At = V(0, -4, -6), Yaw = 180, Scale = 1, From = 10.8, To = END },
			{ Key = "ShoCore", At = HEART, Scale = 0.62, From = 12.2, Grow = true, Turn = 0.8, Lean = 12 },
			float("HexShard", 14, HEART, 9, 5, 0.9, 12.3, 14.2),
			float("ShoBoulder", 10, HEART, 15, 6, 0.4, 12.3, 14.2),
			-- 8: the die in the crater's ring
			{ Key = "CalRim", At = HEART + V(0, -4.4, 0), Scale = 1.5, From = 14.2, To = END, Grow = true, Turn = 0.4 },
			{
				Key = "HexRing",
				At = HEART + V(0, 0, -5),
				Yaw = 180,
				Scale = 0.95,
				Spin = 0.5,
				From = 14.25,
				To = END,
				Grow = true,
			},
			float("HexShard", 12, HEART, 9, 3, 0.7, 14.5, END)
		),
		Lamps = {
			{ At = V(0, 3, 10), Color = C("#FF6A1F"), Range = 44, Bright = 3.4, To = END },
			{ At = V(0, 14, -14), Color = C("#FF3A20"), Range = 60, Bright = 5, To = END },
		},
		Tint = C("#E0301A"),
		Moon = true,
		Giant = 5.5,
		Eyes = { 0.83, 0.045, C("#FF5A2A") },
		Gather = 12.2,
		Burst = 14.2,
		Total = 19,
	},
	-- The Culling: one after another, then all three at once
	S05 = {
		Score = "DropScoreSoulbound",
		Scene = "DropSceneSoulbound",
		Pace = 1.4,
		Glow = VIOLET,
		Rings = { JADE, AMBER, STORM },
		Cast = {
			{ Look = "RB2", X = -18, Glow = JADE },
			{ Look = "RB3", X = 0, Glow = AMBER },
			{ Look = "RB4", X = 18, Glow = STORM },
		},
		Fx = rows({
			-- each comes down in a beam of his own light
			{ 1, "Beam", V(-18, 24, -2), Color = JADE },
			{ 5.25, "Beam", V(0, 24, -2), Color = AMBER },
			{ 9.5, "Beam", V(18, 24, -2), Color = STORM },
			-- the showman: green fire, coins
			ring(4, function(i)
				local x = -31 + 5.2 * i + (if i > 2 then 5 else 0)
				return { 1.1 + 0.1 * i, "Fire", V(x, 1, -4), Color = JADE, Scale = 0.9, To = 4.8 }
			end),
			{ 1.7, "Coins", V(-18, 24, 0), Color = AMBER, Scale = 0.5, Wide = V(24, 1, 14), Dir = DOWN, To = 4.8 },
			{ 4, "Slam", V(-18, 0.4, 0), Color = JADE },
			{ 4.05, "Coins", V(-18, 5, 3), Color = AMBER, N = 2 },
			-- the judge: his columns come up out of the ground
			pair({ 4.85, "Dust", V(13, 0.4, -11), Color = AMBER, N = 0.6 }),
			pair({ 4.95, "Dust", V(22, 0.4, -4), Color = AMBER, N = 0.6 }),
			{ 5.4, "Embers", V(0, 0, -4), Color = AMBER, N = 1.4, Wide = V(34, 0.2, 20), To = 9 },
			{ 8.32, "Ring", V(0, 1, 2), Color = GOLD, Scale = 1.5 },
			{ 8.27, "Halo", V(0, 6, 2), Color = GOLD, Scale = 1.5 },
			-- the storm lord
			ring(10, function(i)
				local x, y = 18 + 15 * math.sin(i * 2.4), 11 + 5 * math.sin(i * 1.7)
				return { 9.3 + 0.38 * i, "Crash", V(x, y, -11), Color = STORM, Scale = 0.8 }
			end),
			{ 9.5, "Drift", V(18, 9, -20), Color = STORM, Wide = V(34, 18, 2), Dir = BACK, To = 13.4 },
			{ 12.5, "Bolts", V(18, 16, 2), Color = STORM, N = 2 },
			-- all three at once
			{ 13.6, "Inward", V(0, 8, 3), Color = VIOLET, Scale = 0.8, To = 16.2 },
			{ 16.4, "Nova", V(0, 8, 3), Color = VIOLET, Scale = 1.5 },
			{ 16.4, "Lines", V(0, 10, -20), Color = AMBER, Wide = V(50, 30, 2), Dir = BACK, To = 16.9 },
			{ 16.45, "Lines", V(-60, 8, 2), Color = JADE, N = 0.6, Wide = V(2, 20, 12), Dir = RIGHT, To = 16.9 },
			-- three rivers, then the braid
			ring(3, function(i)
				local colour = ({ JADE, AMBER, STORM })[i]
				return {
					{ 16.9, "Inward", V(0, 3, 2), Color = colour, N = 0.5, To = 18.7 },
					{ 18.7, "Fountain", V(2 * i - 4, -2, 2), Color = colour, N = 0.5, Scale = 0.9, To = 20.2 },
					{ 18.9, "Embers", V(0, 0, 2), Color = colour, N = 0.7, Wide = V(20, 0.2, 14), To = 20.4 },
				}
			end),
			-- feathers of light
			{ 20.6, "Feathers", HEART, Color = VIOLET, N = 2, Scale = 1.4 },
			{ 20.95, "Forks", HEART + V(-9, -2, -3), Color = STORM, Scale = 0.7 },
			{ 21.1, "Forks", HEART + V(10, 1, -3), Color = STORM, Scale = 0.7 },
			{ 21.2, "Feathers", V(0, 24, -4), Color = VIOLET, N = 0.6, Wide = V(50, 1, 20), Dir = DOWN, To = END },
		}),
		Acts = {
			{ 0.55, "Enter", 1 },
			{ 2.8, "Move", 1, "TokenRain", "Jackpot" },
			{ 4.8, "Enter", 2 },
			{ 7.05, "Move", 2, "GavelFall" },
			{ 9.05, "Enter", 3 },
			{ 11.3, "Move", 3, "SkySpear" },
			{ 13.4, "Move", 0, { "JackpotPunch", "ScalesOfLaw", "ThunderBeast" } },
			{ 17.3, "Fall", 0 },
		},
		Shots = {
			{ 0, V(0, 6, 56.1), V(0, 11.9, -17), V(-6.8, 5.1, 42.5), V(-8.5, 10.2, -8.5), 62 },
			{ 1.7, V(-22.7, 1.6, 16.4), V(-18, 7.4, 0), V(-20.3, 2, 14), V(-18, 7.8, 0), 62 },
			{ 3.6, V(-14.1, 3.9, 21.1), V(-18, 7, 0), V(-15.7, 4.2, 18.7), V(-18, 7, 0), 58, 58, 0.04 },
			{ 4.8, V(4.7, 1, 17.2), V(0, 7.8, 0), V(2.3, 1.4, 14.4), V(0, 8.6, 0), 66 },
			{ 7.05, V(-7.8, 3.1, 22.6), V(0, 7.4, 0), V(-4.7, 3.6, 19.5), V(0, 7.8, 0), 60, 58, -0.03 },
			{ 9.05, V(13.3, 1.2, 17.2), V(18, 7.8, 0), V(15.7, 1.6, 14.4), V(18, 8.6, 0), 66 },
			{ 11.3, V(25, 3.1, 21.8), V(18, 7.8, 0), V(21.9, 3.9, 18.7), V(18, 8.3, 0), 60, 58, 0.04 },
			{ 13.4, V(13, 4, 32), V(0, 9.3, 0), V(-5, 6, 36), V(0, 9.3, 0), 58, 60, 0.02 },
			{ 15.8, V(0, 45.9, 28.9), V(0, 0, -1.7), V(0, 40, 25.5), V(0, 2.5, 0), 60 },
			{ 17.3, V(0, 15.3, 42.5), V(0, 6, 0), V(0, 10.2, 45.9), V(0, 6.8, 0), 56 },
			{ 18.6, V(0, 5, 58), V(0, 18, 0), V(0, 7, 34), V(0, 11, 2), 60, 54 },
		},
		Set = set(
			{ Key = "ShoArena", At = V(0, -1, -4), Scale = 1.15, To = END },
			-- the three doors of light
			{ Key = "ShoDoor", At = V(-26, 0, -27), Yaw = 158, Scale = 0.95, To = 18.6 },
			{ Key = "ShoDoor", At = V(0, 0, -34), Yaw = 180, Scale = 0.95, To = 18.6 },
			{ Key = "ShoDoor", At = V(26, 0, -27), Yaw = 202, Scale = 0.95, To = 18.6 },
			{
				Key = "Glow",
				Size = V(11, 21, 0.6),
				Color = C("#0FBF45"),
				At = V(-26.6, 11, -28.4),
				Yaw = 158,
				To = 18.6,
			},
			{ Key = "Glow", Size = V(11, 21, 0.6), Color = C("#FF9E0A"), At = V(0, 11, -35.4), Yaw = 180, To = 18.6 },
			{ Key = "Glow", Size = V(11, 21, 0.6), Color = C("#1C9BFF"), At = V(26.6, 11, -28.4), Yaw = 202, To = 18.6 },
			both({ Key = "ShoRuin", At = V(41, -1, -8), Scale = 1.8, To = END }),
			both({ Key = "ShoRuin", At = V(43, -1, 14), Scale = 1.5, Roll = -7, To = END }),
			-- the showman: curtains, coins, green fire
			{ Key = "ShoCurtainL", At = V(-18, 0, -13), Scale = 0.72, From = 0.55, To = 4.8, Rise = -6 },
			{ Key = "ShoCurtainR", At = V(-18, 0, -13), Scale = 0.72, From = 0.55, To = 4.8, Rise = -6 },
			ring(4, function(i)
				return {
					Key = "RolFlame",
					At = V(-31 + 5.2 * i + (if i > 2 then 5 else 0), 0, -4),
					Yaw = 180,
					Scale = 1.5,
					From = 0.8,
					To = 4.8,
					Rise = 6,
					Bob = 0.3,
				}
			end),
			ring(12, function(i, a)
				return {
					Key = if i % 3 == 0 then "RolCoin" else "HagCoin",
					At = V(-18, 9 + 4 * math.sin(i * 2.1), 2),
					Orbit = { 9 + 2 * math.sin(i * 1.3), 0.12, a, 1.5 },
					Turn = 2.4,
					Scale = if i % 3 == 0 then 1.6 else 0.62,
					From = 1.7,
					To = 4.8,
					Grow = true,
				}
			end),
			-- the judge: columns, the great scales, scrolls
			both({ Key = "JudPillar", At = V(13, 0, -11), Scale = 1.9, From = 4.8, To = 9.05, Rise = 26, Secs = 0.7 }),
			both({ Key = "JudPillar", At = V(22, 0, -4), Scale = 1.9, From = 4.8, To = 9.05, Rise = 26, Secs = 0.85 }),
			{
				Key = "GavelScale",
				At = V(0, 6, -17),
				Yaw = 180,
				Scale = 3.2,
				From = 5,
				To = 9.05,
				Rise = 28,
				Secs = 0.9,
			},
			ring(8, function(i, a)
				return {
					Key = "JudScroll",
					At = V(0, 10 + 5 * math.sin(i * 2.3), -2),
					Orbit = { 12, 0.07, a, 1 },
					Scale = 0.55,
					Turn = 0.6,
					From = 5.2,
					To = 9.05,
					Grow = true,
				}
			end),
			-- the storm lord: lightning, cubes of rock, the dragon's head
			{
				Key = "StoHead",
				At = V(18, 17, -16),
				Yaw = 180,
				Scale = 3.1,
				From = 9.4,
				To = 13.4,
				Grow = true,
				Bob = 0.5,
			},
			ring(5, function(i)
				return {
					Key = "StoBolt",
					At = V(18 + 13 * math.cos(i * 1.26 + 0.5), 0, -12 + 6 * math.sin(i * 2.2)),
					Yaw = 180,
					Scale = 0.9,
					From = 9.3 + 0.62 * i,
					To = 9.58 + 0.62 * i,
				}
			end),
			float("ShoBoulder", 12, V(18, 9, 0), 13, 6, 0.42, 9.2, 13.4),
			float("StoShard", 12, V(18, 9, 0), 11, 7, 0.9, 9.2, 13.4),
			-- the three powers meet in the middle
			{
				Key = "Glow",
				Size = V(3.4, 0.6, 40),
				Color = C("#0FBF45"),
				At = V(-15, 1.2, -13),
				Yaw = -49,
				From = 15.8,
				To = 17.3,
				Fade = true,
			},
			{
				Key = "Glow",
				Size = V(3.4, 0.6, 40),
				Color = C("#FF9E0A"),
				At = V(0, 1.2, -20),
				From = 15.8,
				To = 17.3,
				Fade = true,
			},
			{
				Key = "Glow",
				Size = V(3.4, 0.6, 40),
				Color = C("#1C9BFF"),
				At = V(15, 1.2, -13),
				Yaw = 49,
				From = 15.8,
				To = 17.3,
				Fade = true,
			},
			{
				Key = "ShoHalo",
				At = V(0, 0.8, 1),
				Lean = 90,
				Scale = 0.9,
				From = 15.8,
				To = 18.6,
				Grow = true,
				Turn = 0.8,
			},
			-- they climb through a silver ring between floating islands
			{
				Key = "ShoStreamGreen",
				At = V(0, -2, 2),
				Scale = 0.62,
				From = 18.6,
				To = 20.6,
				Rise = 30,
				Secs = 0.9,
				Turn = -1.6,
			},
			{
				Key = "ShoStreamGold",
				At = V(0, -2, 2),
				Yaw = 120,
				Scale = 0.62,
				From = 18.6,
				To = 20.6,
				Rise = 30,
				Secs = 0.9,
				Turn = -1.6,
			},
			{
				Key = "ShoStreamCyan",
				At = V(0, -2, 2),
				Yaw = 240,
				Scale = 0.62,
				From = 18.6,
				To = 20.6,
				Rise = 30,
				Secs = 0.9,
				Turn = -1.6,
			},
			both({ Key = "ShoIsland", At = V(25, 14, -14), Scale = 0.95, From = 18.6, To = 20.6, Bob = 0.8 }),
			both({ Key = "ShoIsland", At = V(38, 25, -30), Scale = 0.8, Yaw = 90, From = 18.6, To = 20.6, Bob = 1 }),
			{
				Key = "ShoHalo",
				At = HEART + V(0, 0, -4),
				Yaw = 180,
				Scale = 0.75,
				From = 18.8,
				To = END,
				Grow = true,
				Secs = 0.8,
				Spin = 0.35,
			},
			float("StoShard", 6, HEART, 9, 4, 0.8, 20.7, END),
			float("StoShardGold", 6, HEART, 8, 4, 0.8, 20.7, END)
		),
		Lamps = {
			{ At = V(-18, 10, 10), Color = C("#6CFF9A"), Range = 40, Bright = 3, To = 4.8 },
			{ At = V(0, 10, 12), Color = GOLD, Range = 44, Bright = 3, From = 4.8, To = 9.05 },
			{ At = V(18, 12, 10), Color = C("#4FE0FF"), Range = 44, Bright = 4, From = 9.05, To = 13.4 },
			{ At = V(0, 20, 12), Color = C("#C9A8FF"), Range = 60, Bright = 3, From = 13.4, To = END },
			{ At = V(0, 14, -22), Color = C("#8A5CFF"), Range = 60, Bright = 4, To = END },
		},
		Tint = C("#A45CFF"),
		Giant = 4.5,
		Gather = 18.6,
		Burst = 20.6,
		Total = 25.4,
	},
	-- Cursed School Infinite: the Seam Shifter on his stage
	S07 = {
		Score = "DropScorePatchwork",
		Scene = "DropScenePatchwork",
		Pace = 1.3,
		Glow = PINK,
		Cast = { { Look = "W4B3", X = 0, Glow = PINK } },
		Fx = rows({
			-- 1: threads whip out of the dark
			{ 0.3, "Threads", V(0, 9, -10), Color = PINK, Dir = BACK, To = 2.1 },
			{ 0, "Drift", V(0, 9, -22), Color = PINK, N = 0.7, Wide = V(50, 18, 2), Dir = BACK, To = 5 },
			pair({ 0, "Plume", V(28, -2, -20), Color = VIOLET, Scale = 1.2, To = 14.4 }),
			-- 3: hundreds of them, from both hands
			pair({ 3.7, "Threads", V(4, 7, 1), Color = PINK, N = 1.4, To = 7.1 }),
			{ 4.05, "Halo", V(0, 8, 0), Color = PINK, Scale = 1.4 },
			-- 4: the hands come up through the boards
			pair({ 6.02, "Slam", V(13, 0.4, 8), Color = VIOLET, Scale = 0.9 }),
			{ 6.17, "Slam", V(0, 0.4, 12), Color = PINK, Scale = 0.8 },
			-- 5: he winds a soul up, 6: and comes apart
			{ 7.5, "Inward", V(3.4, 6.8, 4), Color = PINK, Scale = 0.5, To = 10 },
			{ 7.4, "Lines", V(0, 8, -16), Color = PINK, N = 0.6, Wide = V(46, 30, 2), Dir = BACK, To = 9.6 },
			{ 10.2, "Tear", V(0, 7, 0), Color = PINK, N = 2, Scale = 1.3 },
			{ 10.2, "Scraps", V(0, 7, 0), Color = VIOLET, N = 2, Scale = 1.5 },
			{ 10.4, "Scraps", V(0, 6, 0), Color = PINK, N = 1.4, To = 12.4 },
			{ 10.3, "Threads", V(0, 7, 0), Color = PINK, N = 1.6, To = 12.4 },
			-- 7: the needles sew
			{ 12.7, "Threads", HEART, Color = PINK, N = 1.2, Scale = 0.7, To = 14.2 },
			-- 8: scraps of cloth hang round the die
			{ 14.6, "Tear", HEART, Color = PINK, N = 2, Scale = 1.4 },
			{ 14.65, "Scraps", HEART, Color = VIOLET, N = 2, Scale = 1.6 },
			{ 14.9, "Threads", HEART - V(0, 0, 4), Color = PINK, N = 0.6, To = END },
			{ 15, "Scraps", V(0, 24, -6), Color = VIOLET, N = 0.3, Wide = V(50, 1, 18), Dir = DOWN, To = END },
		}),
		Acts = {
			{ 0.55, "Enter", 1 },
			{ 2.85, "Move", 1, "SoulTwist" },
			{ 5, "Move", 1, "StitchedIdol" },
			{ 7.2, "Move", 1, "TrueForm", "Nova" },
			{ 11.1, "Fall", 1 },
		},
		Shots = {
			{ 0, V(3, 3.8, 42.6), V(0, 10.6, -6.1), V(0.8, 3.8, 31.9), V(0, 9.4, -4.6), 60 },
			{ 2.35, V(3, 8.2, 9.1), V(0, 8.7, 0), V(2, 8.5, 7.1), V(0, 8.7, 0), 44 },
			{ 3.05, V(-3.8, 1.1, 17.5), V(0, 7.9, -1.5), V(-0.8, 1.4, 14.4), V(0, 8.4, -1.5), 68, 66, 0.03 },
			{ 5, V(0, 1.5, 27.4), V(0, 6.8, 0), V(0, 2.1, 22), V(0, 6.1, 0), 64 },
			{ 7.2, V(-10, 3.4, 25), V(0, 7.6, 0), V(-6, 5, 20.5), V(0, 8, 0), 60, 56, 0.07 },
			{ 9.6, V(0, 5.3, 25.8), V(0, 7.6, 0), V(0, 5.3, 21.3), V(0, 7.6, 0), 60 },
			{ 11.1, V(3.8, 9.9, 24.3), V(0, 4.6, 0), V(0, 6.8, 28.9), V(0, 6.1, 0), 56 },
			{ 12.6, V(0, 6, 42), V(0, 11, 0), V(0, 8, 26), V(0, 9.4, 4), 56 },
		},
		Set = set(
			{ Key = "ShoArena", At = V(0, -1, -4), Scale = 0.95, To = END },
			-- 1, 2: the empty house, giant spools, needles stuck in the boards
			{ Key = "PwkSpool", At = V(0, -0.2, -13), Yaw = 180, Scale = 2.5, To = 7.2 },
			both({ Key = "PwkSpool", At = V(20, -0.2, -9), Yaw = 150, Scale = 2.1, To = 11.1 }),
			both({ Key = "PwkSpool", At = V(30, -0.2, 8), Yaw = 210, Scale = 1.7, To = 11.1 }),
			both({ Key = "ShoLancet", At = V(30, 2, -28), Yaw = 160, Scale = 1.15, To = 12.6 }),
			both({
				Key = "Glow",
				Size = V(8, 20, 0.4),
				Color = C("#5C6FE0"),
				At = V(30.3, 23, -29.4),
				Yaw = 160,
				To = 12.6,
			}),
			both({ Key = "PwkNeedle", At = V(11, 6, 3), Yaw = 180, Roll = 16, Scale = 3, To = 7.2 }),
			both({ Key = "PwkNeedle", At = V(15, 5, 12), Yaw = 180, Roll = -12, Scale = 2.4, To = 7.2 }),
			float("PwkPatch", 12, V(0, 22, -8), 20, 4, 2.2, 0, 12.6),
			-- 3: the button moon, threads from his hands
			{
				Key = "PwkButton",
				At = V(0, 19, -30),
				Yaw = 180,
				Scale = 1.5,
				From = 2.85,
				To = 12.6,
				Grow = true,
				Secs = 0.5,
			},
			ring(14, function(i)
				local side = if i % 2 == 0 then 1 else -1
				local a = math.rad(-46 + 14 * math.floor((i - 1) / 2))
				return {
					Key = "Glow",
					Size = V(44, 0.16, 0.16),
					Color = C("#FF4FA3"),
					At = V(side * (3.4 + 22 * math.cos(a)), 6.6 + 22 * math.sin(a), 1 - 0.6 * (i % 5)),
					Roll = side * math.deg(a),
					From = 3.7 + 0.03 * i,
					To = 7.2,
				}
			end),
			-- 4: the puppet hands break the boards
			{
				Key = "PwkHand",
				At = V(0, -1, 12),
				Yaw = 180,
				Scale = 1.25,
				Lean = -20,
				From = 6.1,
				To = 7.2,
				Rise = 13,
				Secs = 0.35,
			},
			both({
				Key = "PwkHand",
				At = V(13, -1, 8),
				Yaw = 160,
				Scale = 1.5,
				Lean = -14,
				From = 5.95,
				To = 7.2,
				Rise = 15,
				Secs = 0.35,
			}),
			both({ Key = "StoRubble", At = V(13, 0, 8), Scale = 0.6, From = 6, To = 11.1, Grow = true, Secs = 0.2 }),
			{ Key = "StoRubble", At = V(0, 0, 12), Scale = 0.5, From = 6.15, To = 11.1, Grow = true, Secs = 0.2 },
			-- 5: a soul between his hands, 6: he comes apart
			{
				Key = "PwkSoul",
				At = V(3.4, 6.8, 4),
				Scale = 1.1,
				From = 7.6,
				To = 10.2,
				Grow = true,
				Secs = 1.2,
				Turn = 2,
				Spin = 1.4,
			},
			{
				Key = "PwkCloak",
				At = V(0, 6.6, 0),
				Scale = 2.2,
				From = 10.2,
				To = 12.6,
				Grow = true,
				Secs = 0.4,
				Turn = 1.6,
			},
			{
				Key = "PwkShards",
				At = V(0, 6.6, 0),
				Lean = 70,
				Scale = 2.8,
				From = 10.2,
				To = 12.6,
				Grow = true,
				Secs = 0.7,
				Turn = 0.5,
			},
			{
				Key = "PwkShards",
				At = V(0, 6.6, 1),
				Lean = 110,
				Scale = 2,
				From = 10.25,
				To = 12.6,
				Grow = true,
				Secs = 0.9,
				Turn = -0.7,
			},
			-- 7: two needles sew the tangle shut
			{ Key = "PwkSoul", At = HEART, Scale = 2, From = 12.6, Grow = true, Turn = 1.4, Spin = 0.8 },
			both({
				Key = "PwkNeedle",
				At = HEART + V(15, 11, 2),
				Yaw = 180,
				Roll = -52,
				Scale = 3,
				From = 12.9,
				Fly = { 0, 0, 0, 1.4, 0, 0 },
			}),
			float("PwkPatch", 18, HEART, 9, 5, 1.6, 12.6, 14.6),
			-- 8: the die inside the fence of needles
			{
				Key = "PwkFence",
				At = V(0, -0.4, -9),
				Scale = 2.1,
				From = 14.7,
				To = END,
				Rise = 16,
				Secs = 0.5,
				Turn = 0.15,
			},
			{ Key = "PwkHalo", At = HEART, Scale = 1.5, Lean = 14, From = 14.7, To = END, Grow = true, Turn = 0.9 },
			{
				Key = "PwkCrown",
				At = HEART + V(0, 0.8, -3),
				Yaw = 180,
				Scale = 1.35,
				From = 14.8,
				To = END,
				Grow = true,
			},
			float("PwkPatch", 12, HEART + V(0, 3, -10), 13, 7, 1.6, 14.8, END)
		),
		Lamps = {
			{ At = V(0, 26, 6), Color = C("#9FB4FF"), Range = 60, Bright = 4, To = 7.2 },
			{ At = V(0, 6, 9), Color = C("#FF4FA3"), Range = 44, Bright = 3.4, From = 2.85, To = END },
			{ At = V(0, 18, -20), Color = C("#7C6CFF"), Range = 60, Bright = 4, To = END },
		},
		Tint = C("#7A3BC0"),
		Giant = 5.5,
		Eyes = { 0.82, 0.045, C("#FF4FA3") },
		Gather = 12.6,
		Burst = 14.6,
		Total = 19.4,
	},
} :: { [string]: Show }

-- The clips run at Pace, so every time before the Burst shrinks with them; after it the die keeps its own time.
for _, show: any in Data.Shows do
	local pace, burst = show.Pace, show.Burst
	local function at(t: number?): number?
		return if t == nil then nil elseif t <= burst then t / pace else burst / pace + t - burst
	end
	for _, row in { show.Acts, show.Shots, show.Fx, show.Cast[1].Path or {}, { show.Disc } } do
		for _, entry in row do
			entry[1] = at(entry[1])
			entry.To = at(entry.To)
		end
	end
	for _, lamp in show.Lamps do
		lamp.From, lamp.To = at(lamp.From), at(lamp.To)
	end
	for _, piece in show.Set do
		if (piece.From or 0) < burst then
			piece.Secs = (piece.Secs or 0.5) / pace
			for name, slot in { Fly = 4, Drop = 1 } do
				if piece[name] then
					piece[name] = table.clone(piece[name]) -- a pair shares one
					piece[name][slot] /= pace
				end
			end
		end
		piece.From, piece.To = at(piece.From), at(piece.To)
	end
	show.Gather, show.Burst, show.Total = at(show.Gather), at(burst), at(show.Total)
end

-- The ability boss `i` plays in an act.
function Data.Ability(act: Act, i: number): string?
	return if type(act[4]) == "table" then act[4][i] else act[4]
end

return Data
