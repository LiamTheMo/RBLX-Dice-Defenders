-- W2B3. The ice pack's counter-rotating sprays use the approved W2 textures.
-- All damage, marks, target selection and breakable-object lifetimes come from A records.
local Effects = script.Parent.Parent
local Layout = require(game.ReplicatedStorage.Shared.Layout)
local HIT_HEIGHT = Layout.PadTop + 4.15 - Layout.Y -- CellPosition is on the route plane, not the top of a die
local Clock = require(Effects.Parent.MatchClock)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Fx = require(Effects.FxLib)
local BossData = require(Effects.BossFxData)
local Counter = require(Effects.HitCounter)
local Oracle = {}
local ICE, ROSE = Color3.fromHex("50AAEF"), Color3.fromHex("EF5CAC")
local GOLD, WHITE = Color3.fromHex("F7B760"), Color3.fromHex("C0DFF5")
local RED = Color3.fromHex("FF426D")
local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
local tau = math.pi * 2
local scenes, objects, guards, arenas, channels = {}, {}, {}, {}, {}

-- One scheduler entry per composition, including particles and every mesh.
local function scene(duration, draw)
	local reduced = Settings.get("reducedMotion") == true
	local low = reduced or Fx.Tier(reduced) == "Low"
	local meshes, sprays = {}, {}
	local elapsed, index = 0, 0
	local handle
	local function mesh(key, cf, size, color, alpha)
		index += 1
		local p = meshes[index]
		if not p then
			local material = if key == "Fx_Diamond" and size.X > 0.9 then Enum.Material.SmoothPlastic else Enum.Material.Neon
			p = Fx.Part(key, { Parent = workspace, Material = material, Transparency = 1 })
			if not p then
				return
			end
			meshes[index] = p
		end
		p.CFrame, p.Size, p.Color = cf, size, color
		p.Transparency = math.clamp(alpha + (if reduced then 0.16 else 0), 0, 1)
	end
	local sprayed = false
	local function spray(pos, color)
		-- step advances elapsed before drawing. Latch the first draw that asks
		-- for spray, including a first frame that arrives after the windup.
		if sprayed or reduced then
			return
		end
		sprayed = true
		for i, texture in { "W2Snowflake", "W2ShardA", "W2IceSpark" } do
			if low and i > 1 then
				break
			end
			local h = Fx.Emitter(CF(pos), {
				Texture = "FxTex_" .. texture, Color = { { 0, WHITE }, { 1, color } },
				Size = { { 0, 0.2 }, { 0.16, if i == 1 then 1.2 else 0.75 }, { 1, 0 } },
				Transparency = { { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } },
				SpreadAngle = 130, Speed = { 4, 12 }, Lifetime = { 0.4, 0.78 },
				Acceleration = V(0, -14, 0), Drag = 2, RotSpeed = if i == 1 then -130 else 155,
				LightEmission = 0.45,
			})
			if h then
				Fx.Emit(h, if low then 3 else 2 * i)
				table.insert(sprays, h)
			end
		end
	end
	local function finish()
		if handle then
			scenes[handle] = nil
		end
		for _, p in meshes do
			Fx.Release(p)
		end
		for _, h in sprays do
			Fx.ReleaseEmitter(h)
		end
	end
	local function step(dt)
		elapsed += dt * Clock.Mult()
		index = 0
		local u = math.min(1, elapsed / duration)
		draw(mesh, spray, u, if reduced then 0 else elapsed, low)
		return u >= 1
	end
	handle = Fx.Run(step, finish)
	if handle then
		scenes[handle] = true
		step(0)
	end
	return handle
end

local function ring(mesh, cf, d, color, alpha)
	mesh("Fx_Ring", cf, V(d, 0.11, d), color, alpha)
end

local function lotus(mesh, base, radius, open, low, fade)
	local n = if low then 5 else 8
	for tier = 1, if low then 1 else 2 do
		local length = radius * (if tier == 1 then 1.15 else 0.8)
		for i = 1, n do
			local axis = base * rot(0, tau * (i + tier * 0.5) / n, 0) * rot(open * (if tier == 1 then 1.22 else 0.62), 0, 0)
			mesh("Fx_Diamond", axis * CF(0, length * 0.55, 0), V(length * 0.49, length, length * 0.21),
				if tier == 1 then ICE else ROSE, 0.27 + fade)
		end
	end
	mesh("Fx_Star8", base * CF(0, radius * 0.58, 0), V(1, 0.22, 1) * radius * 0.6, GOLD, 0.1 + fade)
end

local function mirrors(mesh, base, radius, low, fade)
	local n = if low then 4 else 7
	for i = 1, n do
		local face = base * rot(0, tau * i / n, 0) * CF(0, 0, radius)
		mesh("Fx_Diamond", face, V(0.7, 1.3, 0.1) * radius, ICE, 0.22 + fade)
		if not low then
			mesh("Frost_Snowflake", face * rot(1.57, 0, 0), V(0.39, 0.05, 0.39) * radius, WHITE, 0.52 + fade)
		end
		mesh("Fx_Star4", face * CF(0, radius * 0.55, 0) * rot(1.57, 0, 0), V(1, 0.1, 1.6), GOLD, fade)
	end
end

local function burst(pos, color, radius)
	scene(0.8, function(mesh, spray, u, t)
		spray(pos, color)
		ring(mesh, CF(pos), radius * (1 - (1 - u) ^ 3) + 0.1, color, u)
		mesh("Frost_Burst", CF(pos) * rot(0, t, 0), V(1, 0.72, 1) * radius * (0.3 + 0.6 * u), color, 0.35 + u)
	end)
end

local function windup(id, info)
	local center = info.Position + V(0, 2, 0)
	return scene(math.clamp(info.CastAt - Clock.Now(), 0.2, 4), function(mesh, spray, u, t, low)
		local base = CF(center)
		local open = 1 - (1 - u) ^ 3
		local fade = u ^ 8
		spray(center, ICE)
		ring(mesh, base, 11 - 7 * u, GOLD, 0.35 + fade)
		if id == "FrostFans" then
			local n = if low then 6 else 12
			for i = 0, n do
				local axis = base * rot(0, 0, (i / n - 0.5) * 2.7 * open)
				mesh("Fx_Diamond", axis * CF(0, 4.6, 0), V(1.25, 5, 0.45), ICE, 0.38 + fade)
				mesh("Fx_Diamond", axis * CF(0, 2, 0), V(0.22, 4, 0.22), GOLD, fade)
			end
		elseif id == "WinterMirror" then
			mirrors(mesh, base * rot(0, t, 0), 5, low, fade)
		elseif id == "RimeNeedles" then
			for i = -1, 1, 2 do
				mesh("Fx_Diamond", base * CF(i * 3, 4 + u, 0) * rot(0, t * 3, 0), V(1.5, 6, 1.5), ICE, 0.24 + fade)
			end
		else
			lotus(mesh, base * rot(0, t, 0), if id == "PaleGarden" then 7 else 4, open, low, fade)
		end
	end)
end

-- Travel from the actual source to a server-selected die, leaving a tapered arc.
local function ribbon(from, to, color)
	if (from - to).Magnitude < 0.1 then
		return
	end
	scene(0.6, function(mesh, _, u, _, low)
		local n = if low then 4 else 10
		for i = 1, n do
			local a = math.clamp(1.45 * u - 0.45 * i / n, 0, 1)
			local point = from:Lerp(to, a) + V(0, 9 * a * (1 - a), 0)
			local dir = to - from + V(0, 9 - 18 * a, 0)
			local cf = CFrame.lookAlong(point, dir) * rot(1.57, 0, 0)
			mesh("Fx_Diamond", cf, V(0.32, dir.Magnitude * 0.65 / n, 0.32), if i == 1 then WHITE else color,
				if a == 0 or a == 1 then 1 else 0.6 * i / n)
		end
	end)
end

local function fanCut(pos)
	scene(0.85, function(mesh, spray, u, t, low)
		spray(pos, GOLD)
		local n = if low then 7 else 13
		for i = 1, n do
			local s = i / n
			local axis = CF(pos) * rot(0.35, t * 6 + s * 3, 0) * CF(0, 0, 2.65)
			mesh("Fx_Diamond", axis * rot(0, 0, 1.57), V(0.8 * s, 11 / n, 0.25), if i == n then GOLD else ICE, u)
		end
	end)
end

function Oracle.Ability(id, hook, model, _, info)
	local data = info.Info or {}
	arenas[info.Id] = info.Arena
	if (hook == "Windup" or hook == "Cast" or data.Cancelled) and channels[info.Id] then
		channels[info.Id].cancel()
		channels[info.Id] = nil
	end
	if data.Cancelled then
		return
	end
	if hook == "Windup" then
		channels[info.Id] = windup(id, info)
	elseif hook == "Cast" then
		burst(info.Position, WHITE, 8)
		if id == "WinterMirror" then
			if guards[info.Id] then
				guards[info.Id].cancel()
			end
			local guard = scene(data.Seconds or 6, function(mesh, _, u, t, low)
				local pos = if model and model.Parent then model:GetPivot().Position else info.Position
				mirrors(mesh, CF(pos + V(0, 2, 0)) * rot(0, t, 0), 5.3, low, u ^ 16)
			end)
			guards[info.Id] = guard
		end
	elseif hook == "Impact" then
		if id == "FrostFans" and data.Index then
			local first = Layout.CellPosition(data.Index, info.Seat, info.Arena)
			local last = Layout.CellPosition(data.Index + Layout.COLS * (Layout.ROWS - 1), info.Seat, info.Arena)
			ribbon(first + V(0, HIT_HEIGHT, 0), last + V(0, HIT_HEIGHT, 0), GOLD)
		end
		for _, cell in data.Cells or {} do
			local pos = Layout.CellPosition(cell, info.Seat, info.Arena) + V(0, HIT_HEIGHT, 0)
			if id == "FrostFans" then
				fanCut(pos)
			elseif id == "PaleGarden" then
				scene(1.45, function(mesh, spray, u, t, low)
					spray(pos, ROSE)
					lotus(mesh, CF(pos) * rot(0, -t, 0), 3.6, math.min(1, u * 4), low, u ^ 3)
				end)
			else
				if id == "FrozenLotus" then
					local bud = objects[data.ObjectId]
					ribbon(if bud then bud.pos else info.Position, pos, ICE)
				end
				burst(pos, if id == "RimeNeedles" then RED else ICE, 5)
			end
		end
	end
end

local function stopGuard(id)
	if guards[id] then
		guards[id].cancel()
		guards[id] = nil
	end
end

function Oracle.State(record)
	local data = record.Info
	if data.Op == "ward_end" then
		stopGuard(record.Id)
	elseif data.Op == "strike" or data.Op == "reflect" then
		for _, cell in data.Cells or {} do
			local pos = Layout.CellPosition(cell, data.Seat, arenas[record.Id]) + V(0, HIT_HEIGHT, 0)
			if data.Op == "reflect" then
				for _, obj in objects do
					if obj.kind == "IceMirror" and obj.boss == record.Id then
						ribbon(obj.pos, pos, ROSE)
					end
				end
			end
			burst(pos, if data.Op == "reflect" then ROSE else WHITE, 6)
		end
	end
end

local function remove(id)
	local obj = objects[id]
	if obj then
		objects[id] = nil
		Counter.Set("obj" .. id, nil, nil, nil)
		if obj.handle then
			obj.handle.cancel()
		end
		for _, h in obj.needles do
			h.cancel()
		end
	end
end

local function spawn(info, boss)
	local id = info.ObjectId
	remove(id)
	local at = if info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
		else BossData.Socket(info.Arena, info.Seat, info.Socket)
	if not at then
		return
	end
	local pos = at + V(0, if info.Cell then 3 else 2, 0)
	local obj = { pos = pos, needles = {}, kind = info.Kind, boss = boss }
	objects[id] = obj
	local life = math.clamp(info.ExpireAt - Clock.Now(), 0.1, 40)
	obj.handle = scene(life + 0.2, function(mesh, spray, u, t, low)
		local base = CF(pos) * rot(0, t * 0.9, 0)
		spray(pos, ROSE)
		ring(mesh, base, 4.8, GOLD, 0.24)
		ring(mesh, base, 0.15 + 4.65 * (1 - u), if info.Kind == "NeedleCore" then RED else ICE, 0.15)
		if info.Kind == "LotusBud" then
			lotus(mesh, base, 3.1, math.min(1, u * 16), low, 0)
		elseif info.Kind == "IceMirror" then
			mesh("Fx_Diamond", base, V(3.6, 6, 0.8), ICE, 0.28)
			mesh("Frost_Snowflake", base * rot(1.57, 0, 0), V(4, 0.25, 4), WHITE, 0.2)
		elseif info.Kind == "GardenHeart" then
			lotus(mesh, base, 4.2, 1 - u * 0.7, low, 0)
			mesh("Fx_Star8", base * CF(0, 2, 0) * rot(1.57, 0, 0), V(5, 0.25, 5), GOLD, 0.13)
		else
			mesh("Frost_Snowflake", base, V(4.5, 0.18, 4.5), RED, 0.1)
		end
	end)
	task.delay(life / math.max(Clock.Mult(), 1) + 1, function()
		if objects[id] == obj then
			remove(id)
		end
	end)
end

function Oracle.Object(record)
	local info = record.Info
	local id = info.ObjectId
	if info.Op == "spawn" then
		arenas[record.Id] = info.Arena
		spawn(info, record.Id)
	end
	local obj = objects[id]
	if not obj then
		return
	end
	if info.Op == "spawn" or info.Op == "hit" then
		Counter.Set("obj" .. id, CF(obj.pos + V(0, 3.6, 0)), info.Hits, info.MaxHits)
		if info.Op == "hit" then
			burst(obj.pos, GOLD, 3)
		end
	else
		if obj.kind == "IceMirror" then
			stopGuard(record.Id)
		elseif obj.kind == "GardenHeart" and channels[record.Id] then
			channels[record.Id].cancel()
			channels[record.Id] = nil
		end
		burst(obj.pos, if info.Op == "break" then GOLD else ICE, 7)
		remove(id)
	end
end

local function needle(mark, arena)
	local pos = Layout.CellPosition(mark.Cell, mark.Seat, arena) + V(0, HIT_HEIGHT, 0)
	local life = math.max(0.1, mark.StrikeAt - Clock.Now())
	return scene(life, function(mesh, spray, u, t)
		spray(pos, ICE)
		local drop = math.max(0, 1 - (1 - u) * life / 0.3) ^ 2
		local axis = CF(pos + V(0, 5 * (1 - drop), 0)) * rot(0, t * 2, 0)
		mesh("Fx_Diamond", axis, V(1.5, 5.5, 1.5), ICE, 0.22)
		mesh("Fx_Star4", axis * CF(0, -2.6, 0) * rot(1.57, 0, 0), V(1.7, 0.2, 1.7), GOLD, 0.12)
		ring(mesh, CF(pos), 5 - 4 * u, RED, 0.1)
	end)
end

-- The mark follows the die. Only attach needles to marks from this object's id.
function Oracle.Sync(snapshot)
	for id, obj in objects do
		if obj.kind == "NeedleCore" then
			local seen = {}
			for _, mark in snapshot.BossEffects or {} do
				if mark.Kind == "mark" and mark.ObjectId == id and mark.Cell then
					seen[mark.Cell] = true
					if not obj.needles[mark.Cell] then
						obj.needles[mark.Cell] = needle(mark, snapshot.Mode or snapshot.PlayerCount)
					end
				end
			end
			for cell, h in obj.needles do
				if not seen[cell] then
					h.cancel()
					obj.needles[cell] = nil
				end
			end
		end
	end
end

function Oracle.Clear()
	for id in objects do
		remove(id)
	end
	for handle in scenes do
		handle.cancel()
	end
	table.clear(guards)
	table.clear(arenas)
	table.clear(channels)
end

return Oracle
