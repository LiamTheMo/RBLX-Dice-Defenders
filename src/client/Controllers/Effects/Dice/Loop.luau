--!strict
-- Shared driver for a phase = { layers = {[name]=Layer}, timeline = {{t = ms, layer = name}, ...} }.
-- Times are milliseconds from the phase start (the hit, or the shot for a launch phase). Emitter layers go to
-- EmitterLayers as ONE effect (their `at` = timeline time, so they share its pool, budget and caps);
-- mesh/beam/trail/text layers run in ONE Fx.Run loop here. A late start (ctx.ageMs, from the server-stamped
-- hit time) shifts every layer earlier and skips the ones already over. Everything borrowed is returned in
-- onEnd/cancel, so pools return to baseline. A layer with hold = true (see Layers) stays up until the cancel
-- function runs (persistent `pre` marker), at most its safety stop (layer.holdS / ctx.holdS, default HOLD_S, <= 35 s).
-- ctx.persist (the idle beat, owned by IdleRegistry): no safety stop at all - every rate layer runs until the cancel function and
-- decal-type layers are ONE steady particle (Layers.steadyOf). ctx.anchor (a part) + ctx.anchorLocal(anchor) -> cf in its frame make
-- the emitters ride a moving die; ctx.follow() -> the die's current CFrame moves the mesh layers with it.
-- Phase caps: <= Layers.MAX_EMITTERS emitter entries and <= Layers.MAX_SIMPLE other entries (validate and run agree).

local FxCore = require(script.Parent.Parent.FxCore)
local Layers = require(script.Parent.Layers)

export type Phase = { layers: { [string]: Layers.Layer }, timeline: { { t: number, layer: string } } }
export type Step = { t: number, name: string, layer: Layers.Layer }

local Loop = {}

-- Authoring check: error string or nil.
function Loop.validate(phase: Phase): string?
	if type(phase.layers) ~= "table" or type(phase.timeline) ~= "table" or #phase.timeline == 0 then
		return "phase needs layers and a timeline"
	end
	for name, layer in phase.layers do
		local err = Layers.validate(layer)
		if err then
			return ("layer %s: %s"):format(name, err)
		end
	end
	local last, emitters, simple, live = 0, 0, 0, 0
	for i, entry in phase.timeline do
		local layer = phase.layers[entry.layer]
		if layer == nil then
			return ("timeline %d: unknown layer %s"):format(i, tostring(entry.layer))
		end
		if type(entry.t) ~= "number" or entry.t < last then
			return ("timeline %d: t must be a number >= the previous entry (%s)"):format(i, tostring(last))
		end
		last = entry.t
		if layer.kind == "emitter" then
			emitters += 1
			live += FxCore.layerLive(layer, layer.burst or 0, layer.rate or 0)
		else
			simple += 1
		end
	end
	if emitters > Layers.MAX_EMITTERS then
		return "more than " .. Layers.MAX_EMITTERS .. " emitter entries"
	end
	if simple > Layers.MAX_SIMPLE then
		return "more than " .. Layers.MAX_SIMPLE .. " mesh/beam/trail/text/status/highlight entries"
	end
	if live > FxCore.LIVE_PER_EFFECT then
		return "estimated live particles " .. live .. " over " .. FxCore.LIVE_PER_EFFECT
	end
	return nil
end

-- Steps for an effect that started `ageMs` late: fire time max(0, t - age); entries already over
-- (age > t + duration) are dropped. Input order (validated non-decreasing) is kept.
function Loop.plan(phase: Phase, ageMs: number, ctx: any?): { Step }
	local out: { Step } = {}
	for _, entry in phase.timeline do
		local layer = phase.layers[entry.layer]
		if ageMs <= entry.t + Layers.duration(layer, ctx) then
			table.insert(out, { t = math.max(0, entry.t - ageMs), name = entry.layer, layer = layer })
		end
	end
	return out
end

type Simple = { step: Step, rt: Layers.Runtime?, started: boolean, done: boolean }

-- Play a phase. ctx: cf (CFrame, emission up axis), dieSize, parent (Instance for mesh parts), reducedMotion,
-- ageMs?, holdS? (hold window, s), from/to/part (beam and trail ends), groundCf (flat mesh), enemy (highlight flash) + statusMs (status layer) and whatever
-- server values a text layer formats.
-- Returns a cancel function, nil when nothing started. host = the Layers host (Tier, Run).
function Loop.run(phase: Phase, ctx: any, host: any): (() -> ())?
	local reduced = ctx.reducedMotion == true
	local tier = host.Tier(reduced)
	local k = (ctx.dieSize or Layers.EDGE) / Layers.EDGE
	local emitters: { Layers.Layer } = {}
	local simple: { Simple } = {}
	for _, step in Loop.plan(phase, ctx.ageMs or 0, ctx) do
		-- ctx.anchor (a moving die): emitters ride that part; mesh layers follow through ctx.follow, beam layers would be left behind
		if
			Layers.allowed(tier, reduced, step.layer)
			and (ctx.anchor == nil or step.layer.kind == "emitter" or (step.layer.kind == "mesh" and ctx.follow ~= nil))
		then
			if step.layer.kind == "emitter" then
				local copy = table.clone(Layers.expand(step.layer, ctx)) -- hold layers: window runs to the safety stop
				copy.at = step.t / 1000
				-- A beat can mix die, ground and target emitters. Keep a single
				-- budget admission, but resolve each layer's explicit frame.
				-- Negative Y offsets in earlier profiles already locate the floor from the
				-- beat frame. Keep those authored coordinates to avoid a second descent.
				if copy.anchor == "ground" and ctx.groundCf and (not copy.attOffset or copy.attOffset[2] >= 0) then
					copy.effectCf = ctx.groundCf
					copy.effectStatic = true
				elseif copy.anchor == "enemy" or copy.anchor == "projectile" then
					local part = if copy.anchor == "enemy" then ctx.enemy else ctx.part
					if typeof(part) == "Instance" and part:IsA("BasePart") and part.Parent then
						copy.effectPart = part
						copy.effectCf = CFrame.new(part.Position) * ctx.cf.Rotation
					end
				end
				table.insert(emitters, copy)
			else
				table.insert(simple, { step = step, rt = nil, started = false, done = false })
			end
		end
	end
	-- same cap as Loop.validate: entries beyond MAX_EMITTERS never play (EmitterLayers.Play keeps the first six)
	local emitterFx = if #emitters > 0
		then Layers.Play(emitters, ctx.cf, reduced, k, ctx.anchor, ctx.emitterClass, nil, nil, ctx.anchorLocal)
		else nil
	local handle: any = nil
	if #simple > 0 then
		local function release()
			for _, s in simple do
				if s.rt then
					s.rt.release()
					s.rt = nil
				end
			end
		end
		local t = 0
		handle = host.Run(function(dt: number): boolean
			t += dt * 1000
			local all = true
			for _, s in simple do
				if not s.done then
					if not s.started and t >= s.step.t then
						s.started = true
						s.rt = Layers.build(s.step.layer, ctx, k, reduced)
						s.done = s.rt == nil
					end
					local rt = s.rt
					if rt and rt.step(t - s.step.t) then
						rt.release()
						s.rt = nil
						s.done = true
					end
				end
				all = all and s.done
			end
			return all
		end, release)
	end
	if emitterFx == nil and handle == nil then
		return nil
	end
	return function()
		if emitterFx then
			emitterFx.cancel()
		end
		if handle then
			handle.cancel()
		end
	end
end

-- Fly a profile's `travel` projectile (Layers.validateTravel): ctx.from/to Vector3, flight (server stamp, s),
-- parent, dieSize, reducedMotion, ageMs?. Same return contract as Loop.run (cancel, or nil when nothing started).
function Loop.runTravel(travel: any, ctx: any, host: any): (() -> ())?
	local reduced = ctx.reducedMotion == true
	local k = (ctx.dieSize or Layers.EDGE) / Layers.EDGE
	local rt = Layers.buildTravel(travel, ctx, k, reduced, host.Tier(reduced))
	if rt == nil then
		return nil
	end
	local t = ctx.ageMs or 0
	local handle = host.Run(function(dt: number): boolean
		t += dt * 1000
		return rt.step(t)
	end, rt.release)
	if handle == nil then
		rt.release() -- over the global cap: the caller keeps the old flight
		return nil
	end
	return function()
		handle.cancel()
	end
end

return Loop
