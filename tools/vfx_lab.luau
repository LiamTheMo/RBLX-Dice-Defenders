--!nocheck
-- Studio-only VFX lab. NEVER shipped (not under src/). Run on the CLIENT datamodel in Play via execute_luau:
-- paste this file, then add a call line, e.g.  Lab.Cutscene("M03", {t0 = 5.3, freeze = true})  or  Lab.Aura("CursedKing", false)
-- Lab.Clear() removes everything (also what to call before leaving Play). State lives in workspace._VfxLab + a render-step name,
-- so a later execute_luau call can Clear without the old closure.
local RS = game:GetService("RunService")
local Players = game:GetService("Players")
local STEP = "_VfxLabCam"
local COMP_FOV, COMP_PITCH = 49, 8.13 -- visible-pane compensation: the Studio viewport is partly covered by panes
local Lab = {}

local ctrl = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Controllers")
local function hideGuis() -- marked by attribute so a later execute_luau call can restore them
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			g:SetAttribute("_labHid", true)
		end
	end
end

-- Whatever the cutscene / lobby camera does, this runs after it (Camera+2) and applies FOV 49 + pitch 8.13 (cutscene) or a fixed CFrame (aura).
local function bindCam(fn)
	pcall(function()
		RS:UnbindFromRenderStep(STEP)
	end)
	RS:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, fn)
end

function Lab.Cutscene(id: string, o: { t0: number?, speed: number?, freeze: boolean?, reduced: boolean? }?)
	o = o or {}
	local DC = require(ctrl.Play.DropCutscene.DropCutscene)
	hideGuis()
	bindCam(function()
		local cam = workspace.CurrentCamera
		if workspace:FindFirstChild("DropCutsceneStage") then
			cam.FieldOfView = COMP_FOV
			cam.CFrame = cam.CFrame * CFrame.Angles(-math.rad(COMP_PITCH), 0, 0)
		end
	end)
	if o.snaps then
		return Lab.SnapRun(DC, id, o)
	end
	DC.Play(id, o)
	return DC
end

-- Real cutscene from t=0 with an exact snap list. The show clock is driven by the lab (frozen run + Scrub every frame), emitters get
-- TimeScale = speed, so everything runs slow-mo from the real start. At each snap time the clock and every emitter PAUSE for `hold` s and a
-- marker square (viewport top-left 8x8, colour R255 G0 B=idx*10; green while running) tells the external grabber (_job snaploop.ps1) to take the frame.
-- Clock values below Timing.SHOW_START (0.6, black pre-show) run in wall time and only hold the marker for 0.35 s. Log: Lab.Log / workspace attribute _LabLog.
function Lab.SnapRun(DC, id, o)
	local Timing = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DropCutscene"))
	local SS, speed, hold = Timing.SHOW_START, o.speed or 0.25, o.hold or 1.2
	local snaps = o.snaps
	local o2 = table.clone(o)
	o2.snaps, o2.freeze, o2.t0, o2.speed = nil, true, nil, nil
	local gui = Instance.new("ScreenGui")
	gui.Name = "_LabMark"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000
	gui.ResetOnSpawn = false
	local mk = Instance.new("Frame")
	mk.Size = UDim2.fromOffset(8, 8)
	mk.BorderSizePixel = 0
	mk.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
	mk.Parent = gui
	gui.Parent = Players.LocalPlayer.PlayerGui
	local log = {}
	Lab.Log = log
	DC.Play(id, o2)
	local idx, c, last, wall0, pauseEnd = 1, 0, os.clock(), os.clock(), nil
	local function ts(v)
		local stage = workspace:FindFirstChild("DropCutsceneStage")
		if stage then
			for _, e in stage:GetDescendants() do
				if e:IsA("ParticleEmitter") and e.TimeScale ~= v then
					e.TimeScale = v
				end
			end
		end
	end
	local function mark(i)
		mk.BackgroundColor3 = if i then Color3.fromRGB(255, 0, i * 10) else Color3.fromRGB(0, 255, 0)
	end
	pcall(function()
		RS:UnbindFromRenderStep("_VfxLabSnap")
	end)
	RS:BindToRenderStep("_VfxLabSnap", Enum.RenderPriority.Camera.Value + 3, function()
		local now = os.clock()
		local st = DC.State()
		if st.phase == "idle" then
			return
		end
		gui.Enabled = true -- the cutscene disables every ScreenGui when the show starts
		local dt = now - last
		last = now
		local show = st.phase == "show"
		if pauseEnd then
			if now >= pauseEnd then
				pauseEnd = nil
				mark(nil)
				idx += 1
				ts(show and speed or 1)
			end
		elseif idx <= #snaps then
			if not show then
				c = now - wall0
			else
				c = math.max(c, SS) + dt * speed
			end
			local want = snaps[idx]
			if c >= want and (show or want < SS) then
				c = want
				pauseEnd = now + (if want < SS then 0.35 else hold)
				mark(idx)
				if show then
					ts(0)
				end
				table.insert(
					log,
					string.format(
						"snap %d t%d clock=%.3f wall=%.2f",
						idx,
						math.floor(want * 1000 + 0.5),
						c,
						now - wall0
					)
				)
				workspace:SetAttribute("_LabLog", table.concat(log, "\n"))
			end
		elseif show then
			c = c + dt * speed
		end
		if show then
			DC.Scrub(c)
			if not pauseEnd then
				ts(speed)
			end
		end
	end)
	return DC
end

function Lab.Scrub(t: number)
	require(ctrl.Play.DropCutscene.DropCutscene).Scrub(t)
end

-- boss on a test board (ground + backdrop at y 700) with BossAura attached, free 3/4 camera. opts.pose "still"|"walk", opts.fill 0.6 (frame height share)
function Lab.Aura(boss: string, special: boolean?, o: { pose: string?, fill: number?, yaw: number? }?)
	o = o or {}
	local EnemyRig = require(ctrl.EnemyRig)
	local BossAura = require(ctrl.Effects.BossAura.BossAura)
	local old = workspace:FindFirstChild("_VfxLab")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "_VfxLab"
	f.Parent = workspace
	local O = Vector3.new(0, 700, 0)
	local function part(n, size, pos, col)
		local p = Instance.new("Part")
		p.Name = n
		p.Anchored = true
		p.CanCollide = false
		p.Size = size
		p.Position = pos
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = f
		return p
	end
	part("ground", Vector3.new(80, 1, 80), O - Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 72, 80))
	local height = EnemyRig.Height("Boss", boss) or 8
	part("backdrop", Vector3.new(160, 80, 1), O + Vector3.new(0, 30, -30), Color3.fromRGB(34, 38, 48))
	local root = part("Enemy", Vector3.one * height, O + Vector3.new(0, height / 2, 0), Color3.new(1, 0, 1))
	root.Transparency = 1
	local rig = EnemyRig.New("Boss", root, boss, 1)
	assert(rig, "no rig for " .. boss)
	local e = { part = root, rig = rig, size = height, special = special == true, variant = boss }
	BossAura.Attach(e, boss, special == true)
	hideGuis()
	local cam = workspace.CurrentCamera
	local dist = height * 2.6 / (o.fill or 1)
	local yaw = math.rad(o.yaw or -30)
	local target = O + Vector3.new(0, height * 0.5, 0)
	local pos = target + Vector3.new(math.sin(yaw) * dist, height * 0.25, math.cos(yaw) * dist)
	local d0 = 0
	local t0 = os.clock()
	bindCam(function()
		d0 = (os.clock() - t0) * 4
		-- no CameraType write: the lobby CameraController flips Scriptable back to Custom; a CFrame at Camera+2 still wins.
		cam.FieldOfView = COMP_FOV
		cam.CFrame = CFrame.lookAt(pos, target) * CFrame.Angles(-math.rad(COMP_PITCH), 0, 0)
		EnemyRig.Step(rig, d0, O, O + Vector3.new(0, 0, 1), o.pose ~= "walk")
		BossAura.Step(e, os.clock(), cam.CFrame.Position) -- after the camera: the 80-stud cull reads the camera position
	end)
	return e
end

function Lab.Clear()
	local stage = workspace:FindFirstChild("_VfxLab")
	if stage and stage:FindFirstChild("Control") then
		return stage.Control:Invoke("Clear")
	end
	pcall(function()
		RS:UnbindFromRenderStep(STEP)
	end)
	pcall(function()
		RS:UnbindFromRenderStep("_VfxLabSnap")
	end)
	local mk = Players.LocalPlayer.PlayerGui:FindFirstChild("_LabMark")
	if mk then
		mk:Destroy()
	end
	pcall(function()
		require(ctrl.Play.DropCutscene.DropCutscene).Abort()
	end)
	pcall(function()
		require(ctrl.Effects.BossAura.BossAura).ClearAll()
	end)
	local f = workspace:FindFirstChild("_VfxLab")
	if f then
		f:Destroy()
	end
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g:GetAttribute("_labHid") then
			g.Enabled = true
			g:SetAttribute("_labHid", nil)
		end
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
end

-- World 2 lab. Drive the actual player on its own event clock. Never clone a
-- running emitter to capture it (the live particle buffer does not clone).
local presetTime = {
	formed = 1.3,
	persistent = 2.1,
	reinforce = 3.15,
	["break"] = 1.62,
	cracked1 = 1.75,
	cracked2 = 1.75,
	cracked3 = 1.75,
	hit = 1.56,
	shatter = 1.62,
	merge = 1.75,
	removed = 1.75,
	fewer = 1.35,
	none = 1.12,
	death = 1.75,
	noJump = 1.16,
	marker = 0,
	launch = 1,
	air = 1.175,
	approach = 1.30,
	land = 1.35,
	settle = 1.8,
}

local function bossInfo(variant, o, seat, id, length, distance)
	local state = o.state
	local info, update = {}, nil
	if variant == "AvalancheKing" then
		info.Shield = 1
		local shield = ({ cracked1 = 0.7, cracked2 = 0.45, cracked3 = 0.2, ["break"] = 0 })[state]
		if shield then
			update = { Shield = shield }
		end
	elseif variant == "BlizzardShaman" then
		local cells = o.cells or (if state == "none" then {} elseif state == "fewer" then { 2, 14 } else { 2, 8, 14 })
		info = { Seat = seat, Socket = o.socket or 1, PillarId = "Lab" .. id, Cells = cells, Hits = 10 }
		local hits = tonumber(state) or ({ hit = 9, shatter = 0 })[state]
		if hits then
			assert(hits % 1 == 0 and hits >= 0 and hits <= 10, "invalid hits")
			if hits < 10 then
				update = { Hits = hits }
			end
		elseif state == "removed" or state == "merge" then
			local remaining = table.clone(cells)
			table.remove(remaining, o.removeIndex or 1)
			update = { Cells = remaining }
		end
	elseif variant == "IceDragon" then
		info.NoJump = state == "noJump" or distance > 0.9 * length
		if not info.NoJump then
			local cfg = require(game:GetService("ReplicatedStorage").Shared.Bosses).Ability.IceDragon
			info.LandDistance = math.min(distance + cfg.Advance * length, cfg.MaxRouteFraction * length)
		end
	else
		error("invalid World 2 boss")
	end
	if state == "fallback" then
		info = {}
	end
	return info, update
end

local function bossAnchor(parent, name, position, height)
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.CastShadow = name, 1, false
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Position, p.Size, p.Parent = position, Vector3.one * height, parent
	return p
end

-- Match BoardView's grade on the cloned map. Never change a live match's grade.
local function bossLook(map, save)
	local lighting = game:GetService("Lighting")
	save(lighting, "ColorShift_Top", Color3.fromRGB(242, 240, 238))
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		save(air, "Decay", Color3.fromRGB(165, 155, 150))
		save(air, "Color", Color3.fromRGB(208, 206, 208))
	end
	local tint = lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if tint then
		save(tint, "TintColor", Color3.fromRGB(250, 246, 242))
	end
	for name, value in map:GetAttributes() do
		local ok, original = pcall(function()
			return lighting[name]
		end)
		if ok and typeof(original) == typeof(value) then
			save(lighting, name, value)
		end
	end
	for _, class in { "Sky", "Atmosphere" } do
		local template = map:FindFirstChildOfClass(class)
		if template then
			local old = lighting:FindFirstChildOfClass(class)
			if old then
				save(old, "Parent", nil)
			end
			save(template, "Parent", lighting)
		end
	end
	local lobby = workspace:FindFirstChild("Lobby_v3")
	local water = lobby and lobby:FindFirstChild("Water")
	if water and not map:FindFirstChild("Water") then
		for _, obj in water:GetDescendants() do
			if obj:IsA("BasePart") then
				save(obj, "LocalTransparencyModifier", 1)
			elseif obj:IsA("Texture") or obj:IsA("Decal") then
				save(obj, "Transparency", 1)
			end
		end
	end
end

local function bossSession(folder, variant, options)
	local storage = game:GetService("ReplicatedStorage")
	local Layout = require(storage.Shared.Layout)
	local Bosses = require(storage.Shared.Bosses)
	local Player = require(ctrl.BossAbilityPlayer)
	local Rig = require(ctrl.EnemyRig)
	local Fx = require(ctrl.Effects.FxLib)
	local Layers = require(ctrl.Effects.EmitterLayers)
	local camera = workspace.CurrentCamera
	local s = { time = 0, actors = {}, options = options, variant = variant, stopped = false }
	local saved = {}
	local function save(obj, key, value)
		table.insert(saved, { obj, key, obj[key] })
		obj[key] = value
	end
	local arena = Layout.ArenaOf(options.arena)
	local seat = options.seat or 1
	local viewer = options.viewer or seat
	local oldWorld = Layout.World()
	local stage = Instance.new("Folder")
	stage.Name, stage.Parent = "Stage", folder
	local function liveArena()
		local world = workspace:FindFirstChild("ClientWorld")
		return world and world:FindFirstChild("Arena")
	end
	local live = liveArena()
	local dice = {}
	local function die(i, side)
		if live then
			return
		end
		local k = side .. ":" .. i
		if dice[k] then
			return
		end
		local Dice = require(ctrl.Dice.Visuals)
		local id = ({ "C01", "R01", "E01", "L01", "M01" })[(i - 1) % 5 + 1]
		local size = Dice.Size(id)
		local p = Layout.CellPosition(i, side, arena) + Vector3.yAxis * (Layout.PadTop + size / 2 - Layout.Y)
		local part = bossAnchor(stage, k, p, size)
		part.CFrame *= CFrame.Angles(0, Layout.DiceYaw(arena, viewer), 0)
		Dice.Apply(part, id, (i - 1) % 7 + 1, Color3.new(1, 1, 1))
		dice[k] = part
	end

	local function add(name, o)
		local cfg = assert(Bosses.Ability[name], "missing config " .. name)
		local tier = o.tier or options.tier or "Full"
		assert(tier == "Full" or tier == "Low" or tier == "Reduced", "invalid tier")
		local lane = o.seat or seat
		assert(lane == 1 or (lane == 2 and arena ~= "Solo"), "invalid lane")
		local distance = o.distance or (0.46 * Layout.PathLength)
		local id = -1000 - #s.actors
		local info, update = bossInfo(name, o, lane, id, Layout.PathLength, distance)
		local function at(d)
			return Layout.PositionAt(d, lane, arena)
		end
		local height = assert(Rig.Height("Boss", name), "missing model " .. name)
		local part = bossAnchor(stage, name, at(distance) + Vector3.yAxis * height / 2, height)
		local rig = assert(Rig.New("Boss", part, name, arena), "missing rig")
		local lab = {
			Tier = tier,
			Now = function()
				return s.time
			end,
			Frozen = false,
			Solo = o.solo,
			Hide = o.hide,
			Offset = Vector3.zero,
		}
		local e = {
			id = id,
			part = part,
			rig = rig,
			variant = name,
			dist = distance,
			size = height,
			seat = lane,
			playerCount = arena,
			bossLab = lab,
		}
		local actor = { e = e, info = info, actionAt = o.eventAt or 1.5, clip = Player.Data(name) ~= nil }
		local function event(phase, start)
			Player.On(
				e,
				{ Id = id, Phase = phase, At = start + cfg.CastAt, Ability = cfg.Id, Info = info, Target = info.Cells }
			)
		end
		function actor.remove()
			if actor.dead then
				return
			end
			actor.dead = true
			Player.Remove(e)
			part:Destroy()
		end
		function actor.update(change)
			Player.Update(name, info.PillarId or id, change)
		end
		table.insert(s.actors, actor)
		if info.Cells then
			for _, cell in info.Cells do
				die(cell, lane)
			end
		end
		local function pose(t)
			if info.LandDistance and t >= 1.35 then
				e.dist = info.LandDistance
				part.Position = at(e.dist) + Vector3.yAxis * height / 2
			end
			local visual, dy = Player.Root(e, t, e.dist)
			local p = at(visual) + Vector3.yAxis * dy
			local override = Player.Pose(e, t)
			Rig.Step(rig, visual, p, at(visual + 1), lab.Tier == "Reduced", override)
			actor.visual, actor.dy = visual, dy
		end
		function actor.step(prev, t)
			if actor.dead then
				return
			end
			if prev < cfg.CastAt and t >= cfg.CastAt then
				event("cast", 0)
			end
			if o.state == "reinforce" then
				if prev < 2 and t >= 2 then
					event("windup", 2)
				end
				if prev < 2 + cfg.CastAt and t >= 2 + cfg.CastAt then
					event("cast", 2)
				end
			end
			if prev < actor.actionAt and t >= actor.actionAt then
				if update then
					actor.update(update)
				end
				if o.state == "death" then
					actor.remove()
					return
				end
				if not live and (o.state == "merge" or o.state == "removed") then
					local cell = info.Cells[o.removeIndex or 1]
					local removed = dice[lane .. ":" .. cell]
					if removed then
						removed:Destroy()
					end
				end
			end
			pose(t)
		end
		pose(0)
		event("windup", 0)
		pose(0)
	end

	function s.stop()
		if s.stopped then
			return
		end
		s.stopped = true
		if s.guard then
			s.guard:Disconnect()
		end
		if s.marker then
			s.marker:Destroy()
		end
		if s.connection then
			s.connection:Disconnect()
		end
		if s.ownsCamera then
			RS:UnbindFromRenderStep(STEP)
		end
		for _, actor in s.actors do
			if actor.info.PillarId then
				pcall(actor.update, { Clear = true })
			end
			pcall(actor.remove)
		end
		for i = #saved, 1, -1 do
			local item = saved[i]
			pcall(function()
				item[1][item[2]] = item[3]
			end)
		end
		stage:Destroy()
		if liveArena() == live then
			Layout.SetWorld(oldWorld)
		end
	end
	function s.series(times, hold)
		assert(#times > 0 and #times <= 25, "1 to 25 snap times")
		local previous = s.time
		for _, t in ipairs(times) do
			assert(t >= previous and t < math.huge, "snap times must be ascending")
			previous = t
		end
		local gui = Instance.new("ScreenGui")
		s.marker = gui
		gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "_LabMark", true, 1000, false
		local mark = Instance.new("Frame")
		mark.Size, mark.BorderSizePixel, mark.BackgroundColor3, mark.Parent =
			UDim2.fromOffset(8, 8), 0, Color3.fromRGB(0, 255, 0), gui
		gui.Parent = Players.LocalPlayer.PlayerGui
		local result = {}
		for i, t in ipairs(times) do
			table.insert(result, s.seek(t, true))
			mark.BackgroundColor3 = Color3.fromRGB(255, 0, i * 10)
			folder:SetAttribute("Snap", i)
			task.wait(hold or 1.2)
			assert(not s.stopped, "lab cleared")
			mark.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
			folder:SetAttribute("Snap", 0)
		end
		gui:Destroy()
		s.marker = nil
		return result
	end
	function s.status()
		local actors = {}
		for i, actor in s.actors do
			local e = actor.e
			local point = Layout.PositionAt(actor.info.LandDistance or e.dist, e.seat, arena)
			local pixel, onScreen = camera:WorldToViewportPoint(point)
			actors[i] = {
				variant = e.variant,
				id = e.id,
				seat = e.seat,
				tier = e.bossLab.Tier,
				solo = e.bossLab.Solo,
				hide = e.bossLab.Hide,
				clip = actor.clip,
				dead = actor.dead == true,
				visual = actor.visual,
				dy = actor.dy,
				landDistance = actor.info.LandDistance,
				projected = { pixel.X, pixel.Y, pixel.Z },
				onScreen = onScreen,
			}
		end
		return {
			t = s.time,
			frozen = s.frozen,
			arena = arena,
			actors = actors,
			pool = Fx.EmitterStats(),
			scheduled = Fx.Live(),
			reserved = Layers.Budget().live(),
			camera = { camera.ViewportSize.X, camera.ViewportSize.Y, camera.FieldOfView },
			meshPending = s.meshPending,
			match = live ~= nil,
			error = s.error,
		}
	end

	-- Rebuild on rewind. Forward seeks run through every intervening beat,
	-- including the exact event boundaries, without cloning active buffers.
	local function advance(dt, target)
		local prev = s.time
		local t = math.min(prev + dt, target)
		for _, mark in { 1, 1.35, 2, 3 } do
			if prev < mark then
				t = math.min(t, mark)
				break
			end
		end
		for _, actor in s.actors do
			if prev < actor.actionAt then
				t = math.min(t, actor.actionAt)
			end
		end
		s.time = t
		for _, actor in s.actors do
			actor.step(prev, t)
		end
		folder:SetAttribute("Time", t)
	end
	local function freeze(value)
		s.frozen = value
		for _, actor in s.actors do
			actor.e.bossLab.Frozen = value
		end
		folder:SetAttribute("Frozen", value)
	end
	function s.seek(t, hold)
		assert(t >= s.time and t < math.huge, "invalid forward time")
		if s.connection then
			s.connection:Disconnect()
			s.connection = nil
		end
		if not hold or s.time < t then
			freeze(false)
		end
		while s.time < t do
			local dt = RS.PreSimulation:Wait()
			assert(not s.stopped, "lab cleared")
			advance(dt, t)
		end
		freeze(hold)
		if hold then
			for _ = 1, 3 do
				RS.RenderStepped:Wait()
				assert(not s.stopped, "lab cleared")
			end
		else
			s.connection = RS.PreSimulation:Connect(function(dt)
				local ok, err = pcall(advance, dt, math.huge)
				if not ok then
					s.error = tostring(err)
					s.stop()
					warn(err)
				end
			end)
		end
		return s.status()
	end
	local function setup()
		assert((live ~= nil) == (options.match == true), "use match=true only during a live run")
		Layout.SetWorld(2)
		if not live then
			local map = storage.Maps.World2[arena]:Clone()
			map:PivotTo(map:GetPivot() + Vector3.xAxis * Layout.MapShift(arena, 2))
			map.Parent = stage
			bossLook(map, save)
			if options.fullBoard then
				for side = 1, if arena == "Solo" then 1 else 2 do
					for i = 1, Layout.COLS * Layout.ROWS do
						die(i, side)
					end
				end
			end
		end
		if options.hideGui ~= false then
			for _, gui in Players.LocalPlayer.PlayerGui:GetChildren() do
				if gui:IsA("ScreenGui") and gui.Enabled then
					save(gui, "Enabled", false)
				end
			end
		end
		if not live or options.camera then
			local view = if arena == "Solo"
				then Layout.Camera
				elseif arena == "Coop" then Layout.CoopCameraFor(viewer)
				else Layout.DuelCamera(viewer)
			local look = options.camera or CFrame.lookAt(view.Position, view.LookAt)
			local fov = options.fov
				or view.FieldOfView * (if (options.viewHeight or camera.ViewportSize.Y) < 500 then 1.15 else 1)
			save(camera, "CFrame", look)
			save(camera, "Focus", CFrame.new(view.LookAt))
			save(camera, "FieldOfView", fov)
			s.ownsCamera = true
			bindCam(function()
				camera.CFrame = look
				camera.Focus = CFrame.new(view.LookAt)
			end)
		end
		local deadline = os.clock() + (options.warmTimeout or 8)
		s.meshPending = {}
		for name in require(ctrl.Effects.FxMeshes) do
			if string.sub(name, 1, 3) == "W2_" then
				while folder.Parent and not Fx.Ready(name) and os.clock() < deadline do
					task.wait(0.05)
				end
				if not Fx.Ready(name) then
					table.insert(s.meshPending, name)
				end
			end
		end
		assert(folder.Parent and liveArena() == live, "run changed while preparing")
		add(variant, options)
		for _, o in options.others or {} do
			add(o.variant, o)
		end
		s.guard = RS.Heartbeat:Connect(function()
			if liveArena() ~= live or workspace.CurrentCamera ~= camera or not folder.Parent or s.stopped then
				s.stop()
				folder:Destroy()
			end
		end)
	end
	local ok, err = pcall(setup)
	if not ok then
		s.stop()
		error(err)
	end
	return s
end

-- Paste the file in a Studio Play client, replacing the final return with
-- return Lab.BossAbility("IceDragon", { t0=1.35, freeze=true })
-- Later calls only need workspace._VfxLab.Control:Invoke("Scrub",1.80).
function Lab.BossAbility(variant, options)
	assert(RS:IsStudio() and RS:IsClient() and RS:IsRunning(), "Studio Play client required")
	local folder = workspace:FindFirstChild("_VfxLab")
	if folder then
		local control = assert(folder:FindFirstChild("Control"), "Clear the other lab first")
		return control:Invoke("Show", variant, options)
	end
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "_VfxLab", workspace
	local control = Instance.new("BindableFunction")
	control.Name, control.Parent = "Control", folder
	local session, busy = nil, false
	local function show(name, o)
		if session then
			session.stop()
		end
		o = o or {}
		session = bossSession(folder, name, o)
		if o.snaps then
			return session.series(o.snaps, o.hold)
		end
		local t = o.t0 or presetTime[o.state] or (if tonumber(o.state) then 1.8 else 0)
		return session.seek(t, o.freeze == true)
	end
	local function command(op, arg, extra)
		if op == "Show" then
			return show(arg, extra)
		end
		assert(session and not session.stopped, "lab inactive")
		if op == "Scrub" then
			if arg < session.time then
				local o = table.clone(session.options)
				o.t0, o.freeze, o.snaps = arg, true, nil
				return show(session.variant, o)
			end
			return session.seek(arg, true)
		elseif op == "Snaps" then
			if arg[1] and arg[1] < session.time then
				local o = table.clone(session.options)
				o.snaps, o.hold = arg, extra
				return show(session.variant, o)
			end
			return session.series(arg, extra)
		elseif op == "Freeze" then
			return session.seek(session.time, true)
		elseif op == "Resume" then
			return session.seek(session.time, false)
		elseif op == "Update" then
			session.actors[extra or 1].update(arg)
		elseif op == "Remove" then
			session.actors[arg or 1].remove()
		elseif op == "Filter" or op == "Tier" then
			local o = table.clone(session.options)
			o.t0, o.freeze, o.snaps = session.time, true, nil
			if op == "Filter" then
				o.solo, o.hide = arg, extra
			else
				o.tier = arg
				if o.others then
					o.others = table.clone(o.others)
					for i, actor in ipairs(o.others) do
						o.others[i] = table.clone(actor)
						o.others[i].tier = arg
					end
				end
			end
			return show(session.variant, o)
		elseif op ~= "Status" then
			error("unknown lab operation " .. tostring(op))
		end
		return session.status()
	end
	local function clear()
		if session then
			session.stop()
		end
		folder:Destroy()
	end
	control.OnInvoke = function(op, arg, extra)
		if op == "Status" and session and not session.stopped then
			return session.status()
		end
		if op == "Clear" then
			if session then
				session.stop()
			end
			folder.Parent = nil
			task.defer(clear)
			return "Cleared"
		end
		assert(not busy, "lab in use")
		busy = true
		local ok, result = pcall(command, op, arg, extra)
		busy = false
		if not ok then
			task.defer(clear)
			error(result)
		end
		return result
	end
	return control:Invoke("Show", variant, options)
end

return Lab
