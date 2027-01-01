-- Client-only enemy parts. Position is a pure function of the server's SpawnAt and
-- Speed; HP, hits and deaths come from the Enemies batches. Presentation only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local RaidAudio = require(script.Parent.Effects.RaidAudio)

local Display = require(ReplicatedStorage.Shared.Display)
local MatchClock = require(script.Parent.MatchClock)
local Layout = require(ReplicatedStorage.Shared.Layout)
local TapConfig = require(ReplicatedStorage.Shared.TapConfig)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Parts = require(script.Parent.Bag.Parts)
local EnemyRig = require(script.Parent.EnemyRig)
local EnemyStatus = require(ReplicatedStorage.Shared.EnemyStatus)
local EnemyStatusStrip = require(script.Parent.EnemyStatusStrip)
local BossAbilityPlayer = require(script.Parent.BossAbilityPlayer)
local BossFxRegistry = require(script.Parent.Effects.Boss.BossFxRegistry)
local BossClips = require(script.Parent.BossClips)
local BossClipDirector = require(script.Parent.BossClipDirector)
local NetClient = require(script.Parent.NetClient)
local RaidRide = require(script.Parent.RaidRide)
local Projectiles = require(script.Parent.Effects.Projectiles)
local RarityEffects = require(script.Parent.Effects.RarityEffects)
local DiceWiring = require(script.Parent.Effects.DiceWiring)
local DiceVfxLogic = require(script.Parent.Effects.Dice.DiceVfxLogic)
local DiceVisuals = require(script.Parent.Dice.Visuals)
local DamageText = require(script.Parent.Effects.DamageText)
local RareFx = require(script.Parent.Effects.NewDice.RareFx)
local LegendaryFx = require(script.Parent.Effects.NewDice.LegendaryFx)
local EpicCues = require(script.Parent.Effects.NewDice.EpicCues)
local MythicSecretFx = require(script.Parent.Effects.NewDice.MythicSecretFx)
local EnemyFx = require(script.Parent.Effects.EnemyFx)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

local EnemyView = {}

local SIZES = { Grunt = 2.4, Runner = 1.8, Brute = 3.4, Boss = 7 }
local TRACER_MAX = 40
local TRACER_SECONDS = 0.12
local GROUND_Y = Layout.Y - 0.8 + 0.05 -- flat dice-effect layers sit just over the route cap (Projectiles GROUND_Y)

local enemies = {} -- id -> { part, fill, spawnAt, speed, maxHp, lift }
local TOSS_SECONDS, TOSS_HIGH = 0.7, 6
local folder: Folder
local tracers = {} -- pool of { part, until }
local tracerFolder: Folder
local chronoCells
local chronoSeat, chronoPlayerCount

-- Spawn pop-in: the same ease-out expand the board dice use (BoardView MIN_DIE_SCALE / EXPAND_TIME).
local MIN_SCALE = 0.001
local EXPAND_TIME = 0.25
local MIN_HIT_VISIBLE = 0.14

local function setScale(e, s: number)
	if e.rig then
		e.rig.model:ScaleTo(s * e.base)
	else
		e.part.Size = Vector3.one * e.size * s
	end
	e.scale = s
end

local waiting = {} -- each pending spawn record is its own token, even if the next run reuses its id

local function remove(id: number)
	waiting[id] = nil
	local e = enemies[id]
	if e then
		BossAbilityPlayer.Remove(e)
		BossFxRegistry.Removed(e) -- a boss kit module drops its per-boss effects
		BossClipDirector.Removed(e)
		RareFx.ClearEnemy(e) -- hex marks back to the pool
		Projectiles.CancelTarget(e.part) -- shots still in the air at a gone enemy vanish with it
		if not EnemyFx.Remove(e) then -- a model with extras fades out and frees the part itself
			e.part:Destroy()
		end
		enemies[id] = nil
	end
end

local function clear()
	table.clear(waiting)
	for id in table.clone(enemies) do
		remove(id)
	end
end

-- Shots use the server's flight duration on the projectile render clock.
-- Lands the shots whose time has come (damage number, bar drop); a killed enemy leaves when the landed damage has
-- used up its hit points, which also drops every shot still flying at it (a closer die landed the lethal hit first).
local function settle(id: number, e, now: number, afterProjectiles: boolean?)
	local flying = e.flying
	local landed = false
	for i = #flying, 1, -1 do
		local shot = flying[i]
		local clock = if shot.legacy then now else DiceWiring.FlightClock()
		if afterProjectiles and shot.at <= clock then
			table.remove(flying, i)
			landed = true
			DamageText.Add(id, e.part.Position, shot.amount, shot.critical, shot.skill)
		end
	end
	local airborne = 0
	for _, shot in flying do
		airborne += shot.hpDamage
	end
	local hp = math.max(0, e.hp - e.over + airborne)
	e.fill.Size = UDim2.new(math.clamp(hp / e.maxHp, 0, 1), 0, 1, 2)
	e.hpText.Text = DamageText.Format(math.ceil(hp)) .. "/" .. DamageText.Format(math.ceil(e.maxHp))
	-- Over can include ability damage that isn't part of a flying shot.
	-- Even when HP already reads zero, let the first hit land.
	if e.dead and not e.left and not e.deathUntil and (#flying == 0 or (landed and hp <= 0)) then
		if e.kind ~= "Boss" and os.clock() - e.createdAt < EXPAND_TIME then
			-- A spawn and kill can share one packet. Retain only the visible rig,
			-- with no health bar, statuses or further shots aimed at it.
			Projectiles.CancelTarget(e.part)
			table.clear(flying)
			e.gui.Enabled = false
			e.deathUntil, e.diedAt = os.clock() + MIN_HIT_VISIBLE, now
		else
			remove(id)
		end
	end
end

-- Settings "Enemy Health Bars": the name, bar and numbers hide; the status icons stay (they say what your dice do).
local function showBar(e)
	local mode = SettingsLogic.get("healthBars")
	local on = (mode == "All" or (mode == "Bosses" and e.kind == "Boss")) and not e.standsSince -- the raid boss's bar is the HUD's
	for _, name in { "EnemyName", "Back", "HpText" } do
		e.gui[name].Visible = on
	end
end

-- The break bar under a boss's health bar: filled by players' taps (server Match.Tap), full = stunned.
local function buildBreak(gui: BillboardGui, room: number, S: (number) -> number)
	local track = Instance.new("Frame")
	track.Name = "Break"
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 1, 4 - room)
	track.Size = UDim2.new(0.8, 0, 0, S(5))
	track.BackgroundColor3 = Color3.fromRGB(58, 42, 8)
	track.BorderSizePixel = 0
	track.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	for _, bar in { track, fill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = bar
	end
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(8, 8, 10)
	outline.Thickness = 2
	outline.Parent = track
	local label = Parts.text(gui, {
		Name = "BreakText",
		Text = "TAP!",
		TextSize = S(13),
		TextColor3 = Color3.fromRGB(255, 220, 110),
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 4 - room + S(5)),
		Size = UDim2.new(1, 0, 0, S(13)),
		ZIndex = 10,
	}, 1.5)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return { fill = fill, label = label }
end

local spawn

-- A boss whose own model has not replicated/loaded yet is held back (max 30 s, then the old fallback model) so it never shows the legacy one.
local function holdForModel(record): boolean
	if waiting[record.Id] then
		return true
	end
	if not EnemyRig.Pending(record.Kind, record.Look) then
		return false
	end
	waiting[record.Id] = record
	task.spawn(function()
		local t0 = os.clock()
		while waiting[record.Id] == record and EnemyRig.Pending(record.Kind, record.Look) and os.clock() - t0 < 30 do
			task.wait(0.25)
		end
		if waiting[record.Id] == record then
			waiting[record.Id] = nil
			spawn(record, true)
		end
	end)
	return true
end

function spawn(record, finishedWaiting: boolean?)
	if enemies[record.Id] or (not finishedWaiting and holdForModel(record)) then
		return
	end
	local size = SIZES[record.Kind] or 2.4
	local look = if record.Look then Worlds.Looks[record.Look] else nil -- the world's enemy variant (name, colour, model, scale)
	local style = look
		or Display.Enemies[Display.EnemyKey(record.Kind, record.Variant, Layout.World())]
		or Display.Enemies[record.Kind]
	local height = EnemyRig.Height(record.Kind, record.Variant, record.Look) -- nil: no rigged model, keep the cube
	-- own model: scaled to the role's target height (Worlds.TargetHeight); the old fallback model keeps height x the variant's Scale
	local base = if look then look.Scale else 1
	if look and height and EnemyRig.IsOwn(record.Kind, record.Variant, record.Look) then
		base = Worlds.ScaleFor(look, height)
	end
	if record.BornAt then
		base *= 1.35 -- the raid boss towers over the street
	end
	if height then
		size = height
	end
	size *= base
	local p = Instance.new("Part")
	p.Name = "Enemy" .. record.Id
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = Vector3.new(size, size, size)
	p.Color = if style then style.Color else Color3.new(1, 0, 1)
	p.Material = Enum.Material.SmoothPlastic
	local spawnDistance = record.Speed * (MatchClock.Now() - record.SpawnAt)
	local spawnGround = Layout.PositionAt(spawnDistance, record.Seat, record.Arena or record.PlayerCount)
	p.Position = spawnGround + Vector3.yAxis * (size / 2)
	local rig = if height
		then EnemyRig.New(record.Kind, p, record.Variant, record.Arena or record.PlayerCount, record.Look)
		else nil
	if rig and base ~= 1 then
		rig.model:ScaleTo(base)
	end
	if rig then
		p.Transparency = 1 -- the invisible box only carries the health bar and the hit position
	end

	-- Health bar: the enemy's name above a red rounded bar with a dark outline and "current/max" over it.
	local boss = record.Kind == "Boss"
	local cam = workspace.CurrentCamera
	local k = if cam and cam.ViewportSize.Y < 500 then 0.7 else 1 -- phones: a smaller bar (UiKit.PHONE_H)
	local function S(n: number): number
		return math.max(1, math.round(n * k))
	end
	local gui = Instance.new("BillboardGui")
	local room = EnemyStatusStrip.HEADROOM -- equal headroom top and bottom keeps the bar where it was; the strip lives in the top one
	gui.Size = UDim2.fromOffset(S(if boss then 180 else 116), S(if boss then 30 else 24) + 2 * room)
	gui.StudsOffset = Vector3.new(0, size / 2 + (if rig then 1.3 else 1.8), 0)
	gui.AlwaysOnTop = true
	gui.Parent = p
	local nameText = Parts.text(gui, {
		Name = "EnemyName",
		Text = if style then style.Name else tostring(record.Kind),
		TextSize = S(if boss then 15 else 12),
		TextTruncate = Enum.TextTruncate.None,
		Position = UDim2.fromOffset(0, room),
		Size = UDim2.new(1, 0, 0, S(if boss then 17 else 14)),
		ZIndex = 2,
	}, 1.5)
	nameText.TextXAlignment = Enum.TextXAlignment.Center
	local barH = S(if boss then 9 else 7) -- thin, like the player XP bar
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.new(1, 0, 0, barH)
	back.Position = UDim2.new(0, 0, 1, -barH - room)
	back.BackgroundColor3 = Color3.fromRGB(70, 10, 12) -- the XP bar's dark pill track: the only outline is on it, the fill runs right up to it
	back.BorderSizePixel = 0
	back.ClipsDescendants = true -- the fill is clipped to the rounded track and always fills it edge to edge
	back.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = back
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(8, 8, 10)
	outline.Thickness = 2
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(record.Hp / record.MaxHp, 0, 1, 2) -- 1 px over at the top and bottom: nothing of the track shows above the fill
	fill.Position = UDim2.fromOffset(0, -1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fillGradient = Instance.new("UIGradient")
	fillGradient.Color = ColorSequence.new(Color3.fromRGB(255, 70, 60), Color3.fromRGB(196, 20, 24))
	fillGradient.Rotation = 90
	fillGradient.Parent = fill
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = fill
	for i = 1, 3 do -- the segment notches, as on the XP bar
		local tick = Instance.new("Frame")
		tick.Name = "Notch"
		tick.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
		tick.BorderSizePixel = 0
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.fromScale(i / 4, 0)
		tick.Size = UDim2.new(0, 2, 1, 0)
		tick.ZIndex = 2
		tick.Parent = back
	end
	local hpText = Parts.text(gui, { -- on the top layer and taller than the bar (not clipped by it), as the XP label
		Name = "HpText",
		Text = DamageText.Format(math.ceil(record.Hp)) .. "/" .. DamageText.Format(math.ceil(record.MaxHp)),
		TextSize = S(if boss then 17 else 14), -- bigger than the bar: the text overflows it, outlined, as on the XP bar
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -barH / 2 - 2 - room), -- the font sits low in its box: lifted to the bar's centre
		Size = UDim2.new(1, 0, 0, barH + S(12)),
		ZIndex = 10,
	}, 1.5) -- the name's outline thickness
	hpText.TextXAlignment = Enum.TextXAlignment.Center
	local breakBar = if TapConfig.On and boss and not record.BornAt then buildBreak(gui, room, S) else nil
	showBar({ gui = gui, kind = record.Kind, standsSince = record.BornAt })

	p.Parent = folder
	enemies[record.Id] = {
		id = record.Id,
		part = p,
		gui = gui, -- the status icon strip lives in it
		fill = fill,
		hpText = hpText,
		breakBar = breakBar,
		spawnAt = record.SpawnAt,
		speed = record.Speed,
		standsSince = record.BornAt, -- the raid boss: he stands at SpawnAt x Speed and faces the boards
		maxHp = record.MaxHp,
		hp = record.Hp,
		over = 0, -- hp the counted shots overshoot 0 by (the server clamps Hp at 0)
		flying = {}, -- { at = render time of landing, amount, critical } per shot still in the air
		createdAt = os.clock(),
		dead = false, -- the server removed it; it leaves once the shots that kill it have landed
		lift = size / 2,
		rig = rig,
		base = base, -- the variant's own scale (Worlds); setScale multiplies the pop-in by it
		variant = record.Variant,
		look = record.Look, -- the Worlds variant id (EnemyFxData key)
		special = record.Special == true, -- this boss drops a Mythic die when its wave is cleared
		kind = record.Kind,
		seat = record.Seat,
		playerCount = record.Arena or record.PlayerCount, -- the layout arena key
		size = size,
		scale = 1,
		born = if SettingsLogic.get("reducedMotion") then nil else os.clock(),
	}
	local e = enemies[record.Id]
	if e.born then
		setScale(e, MIN_SCALE)
	end
	if rig and record.Look and not e.born then
		EnemyFx.Attach(e, record.Look, SettingsLogic.get("reducedMotion"))
	end
	if record.Kind == "Boss" then
		-- The first entrance effect can resolve an animated joint immediately.
		-- Place the new rig on the lane before any lifecycle hook samples it.
		if rig then
			EnemyRig.Step(
				rig,
				spawnDistance,
				spawnGround,
				if e.standsSince
					then spawnGround + Vector3.zAxis
					else Layout.PositionAt(spawnDistance + 1, e.seat, e.playerCount),
				e.standsSince ~= nil or SettingsLogic.get("reducedMotion") == true,
				nil
			)
		end
		BossFxRegistry.Spawned(e, enemies) -- entrance / idle ring of the boss kit module
		BossClipDirector.Spawned(e) -- Entrance clip
	end
end

local function tracer()
	local now = os.clock()
	for _, t in tracers do
		if t.untilTime <= now then
			return t
		end
	end
	if #tracers >= TRACER_MAX then
		return nil
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 0, 255)
	local t = { part = p, untilTime = 0 }
	table.insert(tracers, t)
	return t
end

local HIT_SOUND_GAP_MIN, HIT_SOUND_GAP_MAX = 0.025, 0.05 -- random space between hit sounds
local hitSoundGap = HIT_SOUND_GAP_MAX
local lastHitSoundAt = 0

local function playHitSoundNow()
	lastHitSoundAt = os.clock()
	hitSoundGap = HIT_SOUND_GAP_MIN + math.random() * (HIT_SOUND_GAP_MAX - HIT_SOUND_GAP_MIN)
	Feedback.Play("DiceHit" .. math.random(4), "sfxVolume")
end

-- Debounce: a hit sound plays only if a random 0.025-0.05s has passed since the last one.
-- Hits inside the gap are skipped, never delayed, so every sound lines up with its impact.
local function playHitSound()
	if os.clock() - lastHitSoundAt >= hitSoundGap then
		playHitSoundNow()
	end
end

-- Status stamps ride the F record, the break bar the H record; e.st exists only once one was seen.
-- Settings: the attack effects of a die on `seat` (nil = a marker without one) are shown.
local function showsEffects(seat: number?): boolean
	local own = NetClient.Last and NetClient.Last.Seat or 1
	return SettingsLogic.get("projectileEffects") and (SettingsLogic.get("partnerEffects") or (seat or own) == own)
end

local function noteStatus(e, record, authoritative: boolean?)
	local st = e.st or {}
	if EnemyStatus.Apply(st, record, authoritative) then
		local now = MatchClock.Now()
		local heard = e.audioUntil or {}
		for _, stamp in EnemyStatus.Active(st, now, 11) do
			if (heard[stamp.id] or 0) <= now then
				Feedback.Play("Status" .. stamp.id:sub(1, 1):upper() .. stamp.id:sub(2), "sfxVolume")
			end
			heard[stamp.id] = now + (stamp.left or math.huge)
		end
		e.audioUntil = heard
		e.st = st
	end
end

-- The damage a record did to other enemies than its target (Hi / Ha) shows on each of them `delay` seconds from now, with the effect.
local function landOthers(record, delay: number)
	for i, id in record.Hi or {} do
		local e, amount = enemies[id], record.Ha[i]
		if e and delay > 0 then
			table.insert(
				e.flying,
				{ at = DiceWiring.FlightClock() + delay, amount = amount, hpDamage = amount, skill = true }
			)
		elseif e then
			DamageText.Add(id, e.part.Position, amount, nil, true)
		end
	end
end

local function fire(record)
	local e = enemies[record.Id]
	if e == nil then
		return
	end
	noteStatus(e, record)
	local effectsEnabled = showsEffects(record.Seat)
	landOthers(record, if effectsEnabled then record.Flight or 0 else 0)
	if record.Damage then
		if effectsEnabled and record.Flight then
			-- The old mesh player advances in simulation seconds. Profile
			-- projectiles and their pending callbacks advance in render seconds.
			local legacy = not DiceWiring.Has(record.Type)
			local clock = if legacy then MatchClock.Now() else DiceWiring.FlightClock()
			table.insert(e.flying, {
				at = clock + record.Flight,
				legacy = legacy,
				amount = record.Damage,
				hpDamage = record.HpDamage or record.Damage,
				critical = record.Critical,
			})
		else
			DamageText.Add(record.Id, e.part.Position, record.Damage, record.Critical)
		end
	end
	if record.Hx and not (effectsEnabled and Projectiles.Owns(record, "Hx")) then -- R01 Hex: stacks after this hit, shown when the shot lands (the new status replaces it)
		RareFx.HexMark(e, record.Hx, if effectsEnabled then record.Flight else nil, SettingsLogic.get("reducedMotion"))
	end
	if record.Ecl and effectsEnabled and not Projectiles.Owns(record, "Ecl") then -- XM02 Eclipse boosted this shot: red "+50%" glow ("+25%" bosses) once it lands
		MythicSecretFx.Boost(e, SettingsLogic.get("reducedMotion"), record.Flight)
	end
	local handled, hasImpact
	if effectsEnabled then
		handled, hasImpact =
			Projectiles.Fire(tracerFolder, e, record, SettingsLogic.get("reducedMotion"), playHitSound, enemies)
	end
	if not hasImpact then
		playHitSound()
	end
	if record.ImpactOnly then
		return
	end
	if effectsEnabled then
		DiceWiring.Record(record) -- per-die cue fields of the new profiles (Reap, Sk, Gw, Tt, Nx, Sh ...)
	end
	LegendaryFx.OnRecord(record, e) -- XL07..XL11 trigger / status cues from the F-record fields (and Id = 0 markers via onBatch)
	if handled or not effectsEnabled then
		return
	end
	local from = Layout.CellPosition(record.Cell, record.Seat, record.Arena or record.PlayerCount)
		+ Vector3.new(0, 3, 0)
	local t = tracer()
	if t == nil then
		return
	end
	-- From the path, not e.part: an enemy spawned in this batch isn't positioned until RenderStepped.
	local to = Layout.PositionAt(e.speed * (MatchClock.Now() - e.spawnAt), e.seat, e.playerCount)
		+ Vector3.new(0, e.lift, 0)
	t.part.Size = Vector3.new(0.35, 0.35, (to - from).Magnitude)
	t.part.CFrame = CFrame.lookAt((from + to) / 2, to)
	t.part.Parent = tracerFolder
	t.untilTime = os.clock() + TRACER_SECONDS
end

-- The single dispatch for Id = 0 marker records (they have no enemy: fire() ignores them). Each handler is gated by
-- record.Type, so a marker reaches exactly one: XL10/XL11 Pq Pr Va (LegendaryFx), XM02/XS02 Ec0 Dm (MythicSecretFx). XE13 Mp and
-- XE14 Su markers are drawn by EpicCues' own Enemies listener, which also ignores every other type.
local function onMarker(record)
	-- The damage of an ability shows on each enemy when the effect hits it, like a shot (before the bar learns the new hp).
	landOthers(record, if record.Hi and showsEffects(record.Seat) then DiceWiring.ImpactDelay(record) else 0)
	LegendaryFx.OnRecord(record, nil)
	if showsEffects(record.Seat) then
		MythicSecretFx.Marker(record, SettingsLogic.get("reducedMotion"), enemies)
		if not DiceWiring.Record(record) then -- E01 / E07 / XL02 and the Id = 0 cues of the new profiles
			Projectiles.Marker(tracerFolder, record, SettingsLogic.get("reducedMotion"), enemies)
		end
	end
end

local function onBatch(batch)
	for _, record in batch.S or {} do
		spawn(record)
	end
	-- F before H: a shot is in the air before the bar learns the server's new hp, and the projectile still
	-- leads a target that is alive on screen.
	for _, record in batch.F or {} do
		fire(record)
		if record.Id == 0 then
			onMarker(record)
		end
	end
	local now = MatchClock.Now()
	for _, record in batch.H or {} do
		local e = enemies[record.Id]
		if e then
			e.hp, e.over = record.Hp, record.Over or 0
			noteStatus(e, record, true)
			if e.breakBar then
				e.breakBar.fill.Size = UDim2.fromScale(math.clamp(record.Bk or 0, 0, 1), 1)
				e.breakBar.label.Text = if record.Wd then "STUNNED!" elseif record.Bk then "" else "TAP!"
			end
			if e.kind == "Boss" then
				BossFxRegistry.Hp(e) -- phase 2 / 3 moments
				BossClipDirector.Hp(e) -- Phase2 / Phase3 clips
			end
			if record.Speed and record.SpawnAt then
				if e.standsSince and record.Speed < 0 and e.speed >= 0 then
					Feedback.Play("ThrownBack", "sfxVolume")
				end
				e.speed, e.spawnAt = record.Speed, record.SpawnAt
			end
			if record.RideUntil then
				RaidRide.Begin(record.RideUntil)
			end
			if record.Arena then -- a boss of the travelling raids: on another road, or up at the next stop, he leaps there
				e.playerCount = record.Arena
				local to = Layout.PositionAt(e.speed * (now - e.spawnAt), e.seat, e.playerCount) + RaidRide.Ahead()
				local from = e.part.Position - Vector3.yAxis * e.lift
				-- every hit he takes on the way brings the same record: one leap at a time, or he never lands
				if e.leap == nil and (to - from).Magnitude > 4 and not SettingsLogic.get("reducedMotion") then
					local far = (to - from).Magnitude
					e.leap = { from = from, at = os.clock(), secs = 0.5 + far / 110, high = 5 + far / 9 }
					Feedback.Play("BossLeap", "sfxVolume")
				end
			end
			settle(record.Id, e, now)
		end
	end
	for _, record in batch.A or {} do
		local e = enemies[record.Id]
		if record.Phase == "state" and record.Info then
			BossFxRegistry.State(record, enemies) -- boss kit modules read their own state records (strike / clear / reflect / ward_end ...)
			BossClipDirector.State(record, enemies)
		elseif record.Phase == "object" then
			BossAbilityPlayer.Object(record) -- a breakable boss object (spawn / hit / break / expire)
			BossClipDirector.Object(record, enemies) -- Hold loops, Stagger, ParryBreak
		elseif e then
			BossClipDirector.Cast(e, record)
			BossAbilityPlayer.On(e, record)
		end
	end
	for _, record in batch.R or {} do
		local e = enemies[record.Id]
		if e and record.Why == "Kill" then
			if e.kind ~= "Boss" then
				Feedback.Play(if e.kind == "Brute" then "EliteDown" else "EnemyDown", "sfxVolume")
			end
			RareFx.Kill(e, record, NetClient.Last and NetClient.Last.Seat or 1, SettingsLogic.get("reducedMotion")) -- R02 Tithe
			if SettingsLogic.get("projectileEffects") then
				Projectiles.Kill(
					record,
					e,
					enemies,
					SettingsLogic.get("reducedMotion"),
					tracerFolder,
					NetClient.Last and NetClient.Last.Seat or 1
				) -- R06 poison spread
			end
			if e.kind == "Boss" then
				BossFxRegistry.Killed(e)
				local stay = BossClipDirector.Killed(e) -- the death clip: the model stays (frozen on its last frame) until it has played
				if stay then
					e.deathUntil, e.diedAt = os.clock() + stay, now
				end
			end
			e.dead = true
			if e.born then
				e.born = nil
				setScale(e, 1)
			end
			settle(record.Id, e, now)
		elseif e and record.Why == "Left" then -- the raid's board rides on: he stays on his road and goes out of sight with it
			e.dead, e.left, e.gui.Enabled = true, os.clock(), false
		else
			remove(record.Id)
		end
	end
end

local crowd, frameNo = 0, 0 -- enemies seen last frame; above CROWD, ordinary rigs pose every other frame
local CROWD = 30

local function onFrame(dt: number)
	frameNo += 1
	local seen = 0
	local now = MatchClock.Now()
	local still = SettingsLogic.get("reducedMotion")
	-- Run due impact callbacks before the same frame's lethal bar update
	-- removes the enemy and cancels only the remaining, later shots.
	Projectiles.Step(dt, still)
	for id, e in enemies do
		seen += 1
		if e.deathUntil and os.clock() >= e.deathUntil then
			remove(id)
			continue
		end
		if #e.flying > 0 then
			settle(id, e, now, true)
			if not enemies[id] then
				continue
			end
		end
		if e.st then
			EnemyStatusStrip.Update(e, now)
		end
		local dist = e.speed * ((e.diedAt or now) - e.spawnAt) -- a dying boss stands where it fell
		local p = Layout.PositionAt(dist, e.seat, e.playerCount)
		if e.left or e.diedAt then -- he belongs to the stop the board has left
			if RaidRide.Riding() then
				e.carried = true
				p += RaidRide.Behind()
			elseif e.carried or (e.left and os.clock() - e.left > 0.6) then
				remove(id)
				continue
			end
		elseif e.standsSince then
			p += RaidRide.Ahead()
			local leap = e.leap
			if leap then
				local t = (os.clock() - leap.at) / leap.secs
				if t < 1 then
					p = leap.from:Lerp(p, t) + Vector3.yAxis * leap.high * 4 * t * (1 - t)
				else
					e.leap = nil
					RaidRide.Land(p)
					Feedback.Play("BossLand", "sfxVolume")
				end
			end
		end
		if e.born then
			local t = math.min(1, (os.clock() - e.born) / EXPAND_TIME)
			setScale(e, 1 - (1 - MIN_SCALE) * (1 - t) ^ 2)
			if t == 1 then
				e.born = nil
				if e.rig and e.look then
					EnemyFx.Attach(e, e.look, still)
				end
			end
		end
		local up = e.hover or 0 -- a lane enemy lifted by the King Ant's Updraft
		if e.tossed then
			local t = (os.clock() - e.tossed) / TOSS_SECONDS
			if t < 1 then
				up += TOSS_HIGH * 4 * t * (1 - t)
			else
				e.tossed = nil
			end
		end
		-- a rig's invisible box keeps its full size (health bar, hit point); only a cube grows from the ground
		local target = Vector3.new(p.X, p.Y + up + e.lift * (if e.rig then 1 else e.scale), p.Z)
		if e.part.Position ~= target then
			e.part.Position = target
		end
		if e.rig then
			local visualDist = BossAbilityPlayer.Root(e, now, dist)
			local ground = if visualDist == dist then p else Layout.PositionAt(visualDist, e.seat, e.playerCount)
			if e.hover then
				ground += Vector3.yAxis * e.hover
			end
			local stands = e.standsSince ~= nil and e.speed < 0.01 -- a raid boss who walks turns to the lane
			if e.standsSince and not e.diedAt then
				RaidAudio.Walk(e, dist)
			end
			local ahead = if stands
				then ground + Vector3.zAxis
				else Layout.PositionAt(visualDist + 1, e.seat, e.playerCount)
			-- a running boss ability clip overrides the walk pose (the server holds the boss still meanwhile)
			if e.kind == "Boss" then
				BossClipDirector.Step(e)
			end
			local pose = BossClips.Pose(e.rig.model)
			local override = if still then nil else pose
			if crowd <= CROWD or e.kind == "Boss" or (frameNo + id) % 2 == 0 then -- the motor writes are the cost of a crowd
				EnemyRig.Step(e.rig, dist, ground, ahead, still or stands or BossClips.Holding(e.rig.model), override)
			end
		end
	end
	crowd = seen
	local clock = os.clock()
	for _, t in tracers do
		if t.part.Parent and t.untilTime <= clock then
			t.part.Parent = nil
		end
	end
	LegendaryFx.Step(dt, still)
	RarityEffects.StepStatus(now, still)
	DamageText.Step(dt, still)
	if chronoCells then
		RarityEffects.StepChrono(still)
	end
end

local function clearEffects()
	Projectiles.Clear()
	pcall(function()
		require(script.Parent.Effects.CombatAudio).Clear()
	end)
	LegendaryFx.Clear()
	MythicSecretFx.Clear()
	RarityEffects.ClearStatus()
	DamageText.Clear()
	for _, t in tracers do
		t.part.Parent = nil
		t.untilTime = 0
	end
end

-- Whether an enemy is walking right now.
function EnemyView.Any(): boolean
	for _, e in enemies do
		if not e.dead then
			return true
		end
	end
	return false
end

-- How much of the road (0..1) the enemy closest to the base has walked; `seat` = only that side (Duel). A raid's boss does not count.
function EnemyView.Front(seat: number?): number
	local front, now = 0, MatchClock.Now()
	for _, e in enemies do
		if not e.dead and not e.standsSince and (seat == nil or e.seat == seat) then
			front = math.max(front, e.speed * (now - e.spawnAt))
		end
	end
	return front / Layout.PathLength
end

-- Where the living enemy closest to the base stands, a raid's boss included; nil with nobody on the road.
function EnemyView.FrontSpot(): Vector3?
	local spot, most, now = nil, -1, MatchClock.Now()
	for _, e in enemies do
		local walked = if e.dead then -1 else e.speed * (now - e.spawnAt)
		if walked > most then
			spot, most = e.part.Position - Vector3.yAxis * e.lift, walked
		end
	end
	return spot
end

-- A shock throws everybody but the bosses into the air for a moment (looks only; the server moves nobody).
function EnemyView.Toss()
	for _, e in enemies do
		if not e.dead and e.kind ~= "Boss" then
			e.tossed = os.clock()
		end
	end
end

-- The living bosses on screen: fn(entry).
function EnemyView.EachBoss(fn: (any) -> ())
	for _, e in enemies do
		if e.kind == "Boss" and not e.dead then
			fn(e)
		end
	end
end

function EnemyView.Start()
	local root = workspace:FindFirstChild("ClientWorld")
	if root == nil then
		root = Instance.new("Folder")
		root.Name = "ClientWorld"
		root.Parent = workspace
	end
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = root
	tracerFolder = Instance.new("Folder")
	tracerFolder.Name = "Tracers"
	tracerFolder.Parent = root

	DamageText.Start(root)
	DiceWiring.setWorld({
		parent = tracerFolder,
		reduced = function()
			return SettingsLogic.get("reducedMotion")
		end,
		size = DiceVisuals.Size,
		cols = Layout.COLS,
		enemy = function(id: number)
			local e = enemies[id]
			return if e and e.dead and e.deathUntil and e.kind ~= "Boss" then nil else e
		end,
		cellCf = function(side: number, cell: number, arenaKey, up: number)
			local c = Layout.CellPosition(cell, side, arenaKey)
			return CFrame.new(c.X, Layout.PadTop + up, c.Z)
		end,
		atPart = function(part: BasePart)
			return CFrame.new(part.Position)
		end,
		ground = function(part: BasePart)
			return CFrame.new(part.Position.X, GROUND_Y, part.Position.Z)
		end,
		mid = function(a: BasePart, b: BasePart)
			return CFrame.new((a.Position + b.Position) / 2)
		end,
		lookAt = function(a: BasePart | Vector3, b: BasePart | Vector3)
			return CFrame.lookAt(DiceVfxLogic.pointOf(a), DiceVfxLogic.pointOf(b))
		end,
		own = function(seat: number?): boolean
			local own = NetClient.Last and NetClient.Last.Seat or 1
			return (seat or own) == own
		end,
		apart = function(a: BasePart | Vector3, b: BasePart | Vector3)
			return (DiceVfxLogic.pointOf(a) - DiceVfxLogic.pointOf(b)).Magnitude
		end,
		centroid = function(parts)
			local sum = Vector3.zero
			for _, part in parts do
				sum += part.Position
			end
			local mean = sum / math.max(#parts, 1)
			return CFrame.new(mean.X, GROUND_Y, mean.Z)
		end,
		zoneCf = function(side: number, arenaKey, distance: number)
			local at = Layout.PositionAt(distance, side, arenaKey)
			return CFrame.new(at.X, GROUND_Y, at.Z)
		end,
		lane = function(side: number, arenaKey)
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in Layout.Path(side, arenaKey) do
				x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
			end
			return {
				centre = CFrame.new((x0 + x1) / 2, GROUND_Y, (z0 + z1) / 2),
				length = Layout.PathLength,
				segments = function(n: number) -- n evenly spaced flat cframes along the lane, facing down it
					local out = {}
					for j = 1, n do
						local at = Layout.PathLength * (j - 0.5) / n
						local here = Layout.PositionAt(at, side, arenaKey)
						local ahead = Layout.PositionAt(at + 1, side, arenaKey)
						table.insert(
							out,
							CFrame.lookAt(
								Vector3.new(here.X, GROUND_Y, here.Z),
								Vector3.new(ahead.X, GROUND_Y, ahead.Z)
							)
						)
					end
					return out
				end,
			}
		end,
		victims = function(record)
			local duel = Layout.ArenaOf(record.Arena or record.PlayerCount) == "Duel"
			local out = {}
			for _, e in enemies do
				if e.part.Parent and not e.dead and not (duel and e.seat ~= (record.Seat or 1)) then
					table.insert(out, e.part)
				end
			end
			return out
		end,
	})
	LegendaryFx.SetLookup(function(id: number)
		return enemies[id]
	end)
	NetClient.Enemies:Connect(onBatch)
	NetClient.State:Connect(function(snapshot)
		chronoCells = if snapshot.Phase == "Playing" then snapshot.ChronoCells else nil
		chronoSeat, chronoPlayerCount = snapshot.Seat, snapshot.Mode or snapshot.PlayerCount
		if SettingsLogic.get("projectileEffects") then
			RarityEffects.SetChronoAllies(tracerFolder, chronoCells, chronoSeat, chronoPlayerCount)
		end
		MythicSecretFx.Sync( -- XM02/XS02 board accents (rings, timer arc, countdown skull); nil clears
			if SettingsLogic.get("projectileEffects") then snapshot else nil,
			SettingsLogic.get("reducedMotion")
		)
		BossFxRegistry.Sync(snapshot, enemies) -- BossEffects: slowed dice, marks, wards, regen
		if snapshot.Phase ~= "Playing" then
			clear()
			BossAbilityPlayer.Clear()
			clearEffects()
		end
	end)
	SettingsLogic.onChanged(function(id, value)
		if id == "projectileEffects" then
			RarityEffects.SetChronoAllies(
				tracerFolder,
				if value then chronoCells else nil,
				chronoSeat,
				chronoPlayerCount
			)
			if not value then
				clearEffects()
			end
		elseif (id == "reduceMotion" or id == "effectsQuality") and SettingsLogic.get("reducedMotion") then
			Projectiles.Clear(true)
		elseif id == "healthBars" then
			for _, e in enemies do
				showBar(e)
			end
		end
	end)
	RunService.RenderStepped:Connect(onFrame)
	EpicCues.Start(enemies) -- E11..XE14 trigger / status / merge cues (own Enemies + State listeners)
end

return EnemyView
