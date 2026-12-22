-- The ribbons of light that circle the Roll station's die: glowing trails on orbiting points, shared by the idle station
-- (RollStation) and the roll cutscene. The orbits are Data.Comets, the maths is RollCutsceneLogic.
--   RollOrbit.new(parent, centre: CFrame, scale, count, rich) -> orbit   (rich: a wide soft ribbon and sparks per comet)
--   orbit.step(s, state?)  s: orbit clock (seconds x multiplier); state = { mult, climb, spread, alpha, count }
--   orbit.colour(c)  orbit.enable(on)  orbit.destroy()
local Data = require(script.Parent.RollCutsceneData)
local FxCore = require(script.Parent.Parent.Parent.Effects.FxCore)
local Logic = require(script.Parent.RollCutsceneLogic)

local RollOrbit = {}

local TEX = FxCore.EMITTER_TEXTURES
local WHITE = Color3.new(1, 1, 1)
local IDLE = { mult = 1, climb = 0, spread = 1, alpha = 1 }

local function ribbon(host, a0, a1, texture, solid, taper)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Texture, t.TextureMode = texture, Enum.TextureMode.Stretch
	t.FaceCamera, t.LightEmission, t.LightInfluence, t.MinLength = true, 0.2, 0, 0.05 -- low: a full glow turns white on the sky
	t.WidthScale = NumberSequence.new({ -- the head comes to a point
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.12, 1),
		NumberSequenceKeypoint.new(1, taper),
	})
	t:SetAttribute("Solid", solid)
	t.Parent = host
	return t
end

local function emitter(host, texture, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.LightInfluence = texture, 1, 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = host
	return e
end

function RollOrbit.new(parent, centre, scale, count, rich)
	local host = Instance.new("Part")
	host.Name = "RollOrbit"
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = true, false, false, false, false
	host.Transparency, host.Size, host.CFrame, host.Parent = 1, Vector3.one, centre, parent

	local comets = {}
	for i = 1, count do
		local c = Data.Comets[i]
		local head = Instance.new("Attachment")
		local outer, inner = {}, {}
		for k = 1, 2 do
			outer[k], inner[k] = Instance.new("Attachment"), Instance.new("Attachment")
			outer[k].Parent, inner[k].Parent = host, host
		end
		head.Parent = host
		local m = { c = c, head = head, outer = outer, inner = inner, trails = {}, emitters = {}, on = true }
		table.insert(m.trails, ribbon(host, inner[1], inner[2], "", 1, 0.15))
		if rich then
			table.insert(m.trails, ribbon(host, outer[1], outer[2], TEX.FxTex_W2Updraft, 0.75, 0.2))
			table.insert(
				m.emitters,
				emitter(head, TEX.FxTex_Sparkle4, {
					Rate = 5,
					Lifetime = NumberRange.new(0.5, 1),
					Speed = NumberRange.new(0.5, 2),
					SpreadAngle = Vector2.new(180, 180),
					Rotation = NumberRange.new(0, 360),
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.2, 1.5 * scale),
						NumberSequenceKeypoint.new(1, 0),
					}),
				})
			)
		end
		table.insert(
			m.emitters,
			emitter(head, TEX.FxTex_SoftGlow, {
				Rate = 6,
				Lifetime = NumberRange.new(0.4),
				Speed = NumberRange.new(0),
				LockedToPart = true,
				Size = NumberSequence.new(c.width * 4 * scale),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.3),
					NumberSequenceKeypoint.new(1, 1),
				}),
			})
		)
		comets[i] = m
	end

	local orbit = {}
	local enabled = true
	local lastAlpha, colourNow = nil, nil

	function orbit.step(s, state)
		local st = state or IDLE
		for i, m in comets do
			local c = m.c
			local on = enabled and st.alpha > 0.02 and (st.count == nil or i <= st.count)
			if on ~= m.on then
				m.on = on
				for _, list in { m.trails, m.emitters } do
					for _, x in list do
						x.Enabled = on
					end
				end
			end
			local p, n = Logic.CometPoint(c, s, st.climb, st.spread)
			local at = Vector3.new(p[1], p[2], p[3]) * scale
			local side = Vector3.new(n[1], n[2], n[3]) * (c.width * scale * (1 + 0.5 * st.climb))
			m.head.Position = at
			m.inner[1].Position, m.inner[2].Position = at + side * 0.8, at - side * 0.8
			m.outer[1].Position, m.outer[2].Position = at + side * 4.3, at - side * 4.3
			local life = Logic.CometLife(c, st.mult, st.climb)
			for _, t in m.trails do
				t.Lifetime = life
			end
			if st.alpha ~= lastAlpha then
				for _, t in m.trails do
					local a = t:GetAttribute("Solid") * st.alpha
					t.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1 - a),
						NumberSequenceKeypoint.new(0.5, 1 - a * 0.85),
						NumberSequenceKeypoint.new(1, 1),
					})
				end
			end
		end
		lastAlpha = st.alpha
	end

	function orbit.colour(c)
		if c == colourNow then
			return
		end
		colourNow = c
		local deep = Color3.new(c.R ^ 1.5, c.G ^ 1.5, c.B ^ 1.5) -- the wide ribbon: more saturated than its core
		for _, m in comets do
			for k, t in m.trails do
				t.Color = ColorSequence.new(if k == 1 then c:Lerp(WHITE, 0.3) else deep)
			end
			for _, e in m.emitters do
				e.Color = ColorSequence.new(c:Lerp(WHITE, 0.3))
			end
		end
	end

	function orbit.enable(on)
		enabled = on -- the ribbons already drawn fade out by their own Lifetime
	end

	function orbit.destroy()
		host:Destroy()
	end

	return orbit
end

return RollOrbit
