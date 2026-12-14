-- World 2 hosts. A shell follows the casting enemy, while a pillar belongs to a
-- board slot and may outlive its caster. Each host owns a single FxLib update.
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local MatchClock = require(script.Parent.Parent.MatchClock)
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)
local Data = require(script.Parent.BossFxData)
local Frost = require(script.Parent.FrostState)
local Kit = require(script.Parent.FrostKit)
local Fx = require(script.Parent.FxLib)

local Hosts = {}
local casts, shells, pillars, boards = {}, {}, {}, {}
local labPillars = {}
local routeFloor = Vector3.new(0, -0.75, 0)

local function stop(host)
	if host and host.handle then
		host.handle.cancel()
	end
end

local function start(registry, ctx, limiter)
	local module = script.Parent:FindFirstChild(ctx.ability)
	if not module then
		return
	end
	local loaded, builder = pcall(require, module) -- a missing or broken ability module must not break a match
	if not loaded or type(builder) ~= "function" then
		return
	end
	local step
	local function finish()
		if registry[ctx.id] == ctx then
			registry[ctx.id] = nil
		end
		if ctx.release then
			ctx.release()
		end
	end
	local last = ctx.age()
	local function update()
		local t = ctx.age()
		if (ctx.kind == "Cast" and t >= 2.2) or (ctx.brokenAt and t >= ctx.brokenAt + 0.42) then
			return true
		end
		if ctx.model and ctx.model.Parent == nil then
			return true
		end
		step(t, math.max(0, t - last))
		ctx.stepPulse(t)
		last = t
		return false
	end
	if ctx.kind == "Cast" and last >= 2.2 then
		return
	end
	ctx.handle = Fx.Run(update, finish, limiter)
	if not ctx.handle then
		return
	end
	registry[ctx.id] = ctx
	local ok, err = pcall(function()
		Kit.attach(ctx)
		step = builder(ctx)
		update()
	end)
	if not ok then
		stop(ctx)
		warn("[FrostHosts] " .. ctx.ability .. ": " .. tostring(err))
	end
end

local function setTarget(ctx, info)
	local state = Frost.targets(
		info,
		ctx.seat,
		ctx.arena,
		if ctx.lab then labPillars else pillars,
		if ctx.lab then nil else boards[ctx.seat]
	)
	ctx.state = state
	local p = Data.Socket(ctx.arena, ctx.seat, state.Socket)
	ctx.socket = if p then p + ctx.offset else nil
	ctx.diameter = if ctx.arena == "Duel" then (if state.Socket == 3 then 2.2 else 3.6) else 4
end

local function context(kind, id, variant, model, rig, info, fields)
	local lab = info.Lab
	local offset = if lab and lab.Offset then lab.Offset else Vector3.zero
	local startAt = info.CastAt - info.Config.CastAt
	local function age()
		local now = if lab and lab.Now then lab.Now() else MatchClock.Now()
		return math.max(0, now - startAt)
	end
	local reduced = Settings.get("reducedMotion") == true
	local tier = if lab and lab.Tier
		then lab.Tier
		elseif reduced then "Reduced"
		elseif Fx.Tier(false) == "Low" then "Low"
		else "Full"
	local seat = if fields.Seat == 1 or fields.Seat == 2 then fields.Seat else info.Seat or 1
	local arena = Layout.ArenaOf(info.Arena)
	local function ground(d)
		return Layout.PositionAt(d, info.Seat, arena) + routeFloor + offset
	end
	local ctx = {
		kind = kind,
		id = id,
		variant = variant,
		ability = info.Config.Id,
		lab = lab,
		age = age,
		mult = MatchClock.Mult(),
		offset = offset,
		seat = seat,
		arena = arena,
		tier = tier,
		low = tier ~= "Full",
		reduced = tier == "Reduced",
		model = if kind == "Pillar" then nil else model,
		rig = if kind == "Pillar" then nil else rig,
		origin = ground(info.Distance),
		ground = ground,
		landing = ground(info.Landing or info.Distance),
		castAt = info.CastAt,
		casted = info.Phase == "cast",
		palette = Data.Palette[variant],
		state = { Cells = {}, Hits = 0, Shield = 1, Stage = 0 },
	}
	ctx.cell = function(i)
		return Layout.CellPosition(i, seat, arena) + Vector3.new(0, Layout.PadTop - Layout.Y, 0) + offset
	end
	if variant == "BlizzardShaman" then
		setTarget(ctx, fields)
	end
	if variant == "AvalancheKing" then
		ctx.state.Shield, ctx.state.Stage = Frost.shield(fields.Shield)
	end
	return ctx
end

local function apply(host, fields)
	if not host then
		return
	end
	if fields.Clear then
		stop(host)
		return
	end
	if host.brokenAt then
		return
	end
	local state, t = host.state, host.age()
	if host.kind == "Shell" and fields.Shield ~= nil then
		local hp, stage = Frost.shield(fields.Shield)
		if hp < state.Shield then
			host.hitAt = t
		end
		if hp > state.Shield then
			host.reinforcedAt = t
		end
		state.Shield, state.Stage = hp, stage
		if hp == 0 then
			host.brokenAt = t
		end
	elseif host.kind == "Pillar" then
		local hits = Frost.hits(fields.Hits, state.Hits)
		if hits < state.Hits then
			host.hitAt = t
		end
		state.Hits = hits
		if hits == 0 then
			host.brokenAt = t
		else
			state.Cells = Frost.links(state.Cells, fields)
		end
	end
end

function Hosts.On(variant, hook, model, rig, info, limiter)
	local id = info.Id
	local cast = casts[id]
	local fields = if type(info.Info) == "table" then info.Info else {}
	if hook == "Windup" or hook == "Cast" then
		if not cast or cast.castAt ~= info.CastAt then
			stop(cast)
			cast = context("Cast", id, variant, model, rig, info, fields)
			cast.fields = table.clone(fields)
			start(casts, cast, limiter)
		elseif hook == "Cast" then
			cast.casted = true
			for k, v in fields do
				cast.fields[k] = v
			end
			if variant == "BlizzardShaman" then
				setTarget(cast, cast.fields)
			elseif variant == "IceDragon" and info.Landing then -- same lane/arena maths as the windup context
				cast.landing = cast.ground(info.Landing)
			end
		end
		return
	end
	-- Host creation is gated on the actual cast record. For the dragon, Impact is
	-- deliberately handled by the cast timeline at 1.35 rather than the cast frame.
	if hook ~= "Impact" then
		return
	end
	if cast then
		fields = cast.fields
	end
	if variant == "AvalancheKing" then
		local shell = shells[id]
		if shell and not shell.brokenAt then
			apply(shell, { Shield = fields.Shield or 1 })
			shell.reinforcedAt = shell.age()
		else
			stop(shell)
			local ctx = context("Shell", id, variant, model, rig, info, fields)
			if ctx.state.Shield > 0 then
				start(shells, ctx, limiter)
			end
		end
	elseif variant == "BlizzardShaman" then
		local registry = if info.Lab then labPillars else pillars
		local key = fields.PillarId or (tostring(id) .. ":" .. tostring(info.CastAt))
		if registry[key] then
			return
		end
		local ctx = context("Pillar", key, variant, model, rig, info, fields)
		if ctx.socket then
			start(registry, ctx, limiter)
		end
	end
end

function Hosts.Board(seat, board)
	for _, pillar in pillars do
		if pillar.seat == seat and not pillar.brokenAt then
			pillar.state.Cells = Frost.prune(pillar.state.Cells, board or {}, boards[seat], nil)
		end
	end
	boards[seat] = board
end

function Hosts.Update(variant, id, fields)
	if type(fields) ~= "table" then
		return
	end
	if variant == "AvalancheKing" then
		apply(shells[id], fields)
	elseif variant == "BlizzardShaman" then
		apply(labPillars[id] or pillars[id], fields)
	end
end

function Hosts.Remove(id)
	stop(casts[id])
	stop(shells[id])
end

function Hosts.Clear()
	for _, registry in { casts, shells, pillars, labPillars } do
		for _, ctx in table.clone(registry) do
			stop(ctx)
		end
	end
	table.clear(boards)
end

return Hosts
