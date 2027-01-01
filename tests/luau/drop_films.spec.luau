-- The drop films (Play/DropFilms): every one runs from its first to its last frame on a pretend stage, uses real pieces and effects, and
-- never sends anything to a place that is not a number.
local Films = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Play.DropFilms

-- Stand-ins: vectors that multiply, and a CFrame that keeps places and forgets turns.
local V = getmetatable(Vector3.zero)
local times, index = V.__mul, V.__index
V.__mul = function(a, b)
	if type(a) == "table" and type(b) == "table" then
		return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
	end
	return times(a, b)
end
V.__index = function(v, key)
	if key == "Unit" then
		return v / index(v, "Magnitude")
	end
	return index(v, key)
end
function V:Lerp(other, u)
	return self + (other - self) * u
end
V.__unm = function(v)
	return v * -1
end
Vector3.one = Vector3.new(1, 1, 1)
local F = {}
local function place(p)
	return setmetatable({ Position = p }, F)
end
F.__mul = function(a, b)
	return if getmetatable(b) == F then place(a.Position + b.Position) else a.Position + b
end
F.__index = function(self, key)
	if key == "ToObjectSpace" then
		return function(_, cf)
			return cf
		end
	end
	if key == "UpVector" then
		return Vector3.new(0, 1, 0)
	elseif key == "LookVector" then
		return Vector3.new(0, 0, -1)
	elseif key == "Rotation" then
		return CFrame.identity
	elseif key == "Lerp" then
		return function(a, b, u)
			return place(a.Position:Lerp(b.Position, u))
		end
	end
	return rawget(self, "Position")[key]
end
CFrame = {
	new = function(x, y, z)
		return place(if type(x) == "table" then x else Vector3.new(x, y, z))
	end,
	Angles = function(x, y, z)
		expect(x + y + z == x + y + z, "a turn that is not a number")
		return place(Vector3.zero)
	end,
	lookAt = place,
	lookAlong = place,
}
CFrame.identity = place(Vector3.zero)
local function empty()
	return {}
end
Instance = { new = empty }
for _, name in
	{
		"NumberSequence",
		"ColorSequence",
		"NumberSequenceKeypoint",
		"ColorSequenceKeypoint",
		"NumberRange",
		"UDim2",
		"UDim",
		"Vector2",
		"TweenInfo",
	}
do
	getfenv()[name] = { new = empty, fromScale = empty, fromOffset = empty }
end
for _, path in { "EnemyRig", "BossClips", "BossWalk", "UiKit" } do
	__defineModule({ "StarterPlayer", "StarterPlayerScripts", "Client", "Controllers", path }, empty)
end

local Kit = require(Films.Kit)
local Meshes = require(Films.Meshes)
local Ready = require(Films.Ready)
local Sounds =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.GameFeedbackAudioAssets)
local Fx = require(Films.Parent.RaidDropFx)

local function sound(v, what)
	expect(v and v.X == v.X and v.Magnitude < 1e5, what)
end

test("a path rests at its ends, passes through its keys and holds a value given twice", function()
	local keys = { { 0, 0 }, { 1, 5 }, { 2, 5 }, { 4, 9 } }
	expect(Kit.path(keys, -1) == 0 and Kit.path(keys, 9) == 9, "ends")
	expect(Kit.path(keys, 1) == 5 and Kit.path(keys, 2) == 5, "keys")
	expect(math.abs(Kit.path(keys, 0.001)) < 0.01, "starts from rest")
	expect(Kit.path({ { 0, Vector3.zero }, { 1, Vector3.new(2, 0, 0) } }, 0.5).X == 1, "vectors too")
end)

test("every film plays through", function()
	for _, name in { "S02", "S04", "S05", "S06", "S07", "S08", "S09", "S10", "S11" } do
		local film = require(Films[name])
		for _, key in film.Keys() do
			expect(Meshes[key], `{name}: {key}`)
		end
		for path, source in __sources do
			if path:sub(-#name - 10) == "DropFilms/" .. name then
				for look in source:gmatch('kit%.actor%("(%w+)"') do
					expect(table.find(film.Cast, look), `{name}: {look} is in its Cast`)
				end
			end
		end
		local build = Fx.Build
		Fx.Build = function(_, rows)
			for n, row in rows do
				expect(Fx.Effects[row[2]] and row.Color and row[3], `{name} row {n}: {row[2]}`)
				expect(row[1] < film.Total and (row.To == nil or row.To > row[1]), `{name} row {n} is never seen`)
			end
			return function() end
		end
		for _, reduced in { false, true } do
			local events, shot = {}, nil
			local function handle()
				return {
					part = empty(),
					put = function(cf, scale)
						sound(cf.Position, `{name} at {shot}`)
						expect(scale == nil or scale == scale, `{name} scale at {shot}`)
					end,
					hide = function() end,
				}
			end
			local pieces = 0
			local stage = {
				reduced = reduced,
				folder = { Dark = {}, GetDescendants = empty },
				gui = {},
				origin = CFrame.new(0, 0, 0),
				at = function(time, fn)
					expect(time < film.Total, `{name}: an event after the end`)
					table.insert(events, { time, fn })
				end,
				camera = function(from, to, fov, roll)
					sound(from, `{name} camera at {shot}`)
					sound(to, `{name} camera at {shot}`)
					expect((from - to).Magnitude > 0.5 and fov > 20 and fov < 100, `{name} lens at {shot}`)
				end,
				shake = function() end,
				flash = function() end,
				card = function()
					return function(pos)
						sound(pos, `{name} card at {shot}`)
					end, empty()
				end,
				emitter = empty,
				die = function()
					return {
						model = {
							GetPivot = function()
								return CFrame.identity
							end,
							PivotTo = function(_, cf)
								sound(cf.Position, `{name} die at {shot}`)
							end,
						},
						idle = function() end,
					}
				end,
			}
			local kit = {
				piece = function(key)
					expect(Meshes[key], `{name}: {key}`)
					pieces += 1
					return handle()
				end,
				block = handle,
				words = function() end,
				card = function()
					return function(pos)
						sound(pos, `{name} card at {shot}`)
					end
				end,
				lamp = function()
					return {}, function(pos)
						sound(pos, `{name} lamp at {shot}`)
					end
				end,
				shots = function(_, sky, shots, always)
					local on = nil
					return function(t)
						local n = 1
						while shots[n + 1] and t >= shots[n + 1].from do
							n += 1
						end
						if on ~= n then
							on = n
							sky(film.Light[n])
							shots[n].enter()
						end
						always(t)
						shots[n].step(t)
					end
				end,
				skin = empty,
				disc = handle,
				ripple = handle,
				stream = function()
					return {
						put = function(at, wide, alpha)
							for _, u in { 0, 0.3, 1 } do
								sound(at(u), `{name} ribbon at {shot}`)
								expect(wide(u) > 0 and alpha(u) == alpha(u), `{name} ribbon at {shot}`)
							end
						end,
						hide = function() end,
					}
				end,
				sky = function(rows)
					return function(light)
						expect(
							light.Sky and light.Glow and (light.Moon == nil or rows[light.Moon[1]]),
							`{name} sky at {shot}`
						)
					end
				end,
				actor = function()
					return {
						tall = 14,
						stand = function(cf, clip)
							sound(cf.Position, `{name} actor at {shot}`)
						end,
						walk = function(cf)
							sound(cf.Position, `{name} actor at {shot}`)
						end,
						mirror = function() end,
						hide = function() end,
						bone = function()
							return CFrame.new(0, 8, 0)
						end,
						on = function()
							return CFrame.identity
						end,
					}
				end,
			}
			local step = film.Build(stage, kit, { Id = name, Name = name, Light = Color3.new(1, 0, 0) })
			for i = 0, math.floor(film.Total * 30) do
				shot = i / 30
				step(shot, 1 / 30)
			end
			step(film.Land, 1 / 30) -- and from a skip
			expect(pieces < 600, `{name} uses {pieces} pieces`)
		end
		Fx.Build = build
	end
end)

test("a film that players see has its effects on the sound bus and its score on the music bus", function()
	for name in Ready do
		local film = require(Films[name])
		local scene, score = Sounds[film.Scene], Sounds[film.Score]
		expect(scene and scene.id > 0 and scene.setting == nil and not scene.looped, `{name} effects`)
		expect(score and score.setting == "musicVolume" and not score.looped and score.id ~= scene.id, `{name} score`)
	end
end)
