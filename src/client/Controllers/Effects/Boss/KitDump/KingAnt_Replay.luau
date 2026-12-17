--!strict
-- Replays a KingAnt_* kit dump emitter as an EmitterLayers layer, keeping the kit's own numbers: key points of Size / Transparency / Color,
-- Lifetime, Speed, Drag, Acceleration, Spread, Rotation, RotSpeed, LightEmission, Orientation, burst counts (EmitCount at EmitDelay),
-- enabled Rate emitters (as a window). Only these are changed, and every change is listed in Replay.Clamps:
--   * s multiplies Size, Speed and Acceleration (kit effects are ~10 studs, the boss is 52, a cell is 6)
--   * Lifetime > 2 s is cut to 2, Rate > 100 to 100 (rateCap lowers it further to hold ~150 live per effect), burst > 40 to 40
--   * Box shapes are not allowed on our attachments: a flat sprite (VelocityPerpendicular, speed < 1) emits Top, others keep the kit direction
--   * LightInfluence is not exposed by EmitterLayers; flipbook sheets only where the sprite is a real sheet key
-- o: s, at (seconds into the effect), dur (window of Rate emitters), color (Color3: every colour key), ramp ({Color3, Color3}), rate, burst,
--    spark, low, hold, emdir, orient, accel (Vector3 replaces the kit), shape ({kind, radius, style, inout}), speed ({min,max} replaces),
--    le (LightEmission replaces), life ({min,max} replaces), size (list replaces keys), transp (list replaces), lockedToPart.
local Replay = {}

Replay.Clamps = {} :: { string }
local function note(s: string)
	table.insert(Replay.Clamps, s)
end

local hex = Color3.fromHex

local function find(dump: any, name: string): any
	local want, at = name, nil
	local i = string.find(name, "@", 1, true)
	if i then
		want, at = string.sub(name, 1, i - 1), string.sub(name, i + 1)
	end
	for _, em in dump.Emitters do
		if em.n == want and (at == nil or em.at == at) then
			return em
		end
	end
	error("kit emitter not found: " .. name)
end

local function range(r: { number }, k: number): any
	if r[1] == r[2] then
		return r[1] * k
	end
	return { r[1] * k, r[2] * k }
end

-- One layer from emitter `name` ("Wind1" or "Wind1@Start") of `dump`.
function Replay.layer(dump: any, name: string, o: { [string]: any }?): { [string]: any }
	local em = find(dump, name)
	local opt: { [string]: any } = o or {}
	local s: number = opt.s or 1
	local l: { [string]: any } = { texture = em.tex, lightEmission = opt.le or em.le or 0 }
	-- sizes
	local size = opt.size or em.size
	local keys = {}
	for i, key in size do
		keys[i] = { key[1], key[2] * s }
	end
	l.size = keys
	l.transparency = opt.transp or em.transp
	-- colour
	if opt.color then
		local c = {}
		for i, key in em.color do
			c[i] = { key[1], opt.color }
		end
		l.color = c
	elseif opt.ramp then
		local c = {}
		for i, key in em.color do
			local u = (i - 1) / math.max(#em.color - 1, 1)
			local c0, c1 = (opt.ramp :: any)[1], (opt.ramp :: any)[2]
			c[i] = { key[1], Color3.new(c0.R + (c1.R - c0.R) * u, c0.G + (c1.G - c0.G) * u, c0.B + (c1.B - c0.B) * u) }
		end
		l.color = c
	else
		local c = {}
		for i, key in em.color do
			c[i] = { key[1], hex(key[2]) }
		end
		l.color = c
	end
	-- life / motion
	local life = opt.life or em.life
	local lmax = math.max(life[1], life[2])
	if lmax > 2 then
		note(em.n .. " lifetime " .. lmax .. " s cut to 2")
		life = { math.min(life[1], 2), 2 }
	end
	l.lifetime = if life[1] == life[2] then life[1] else { life[1], life[2] }
	local speed = opt.speed or em.speed
	l.speed = range(speed, if opt.speed then 1 else s)
	if em.drag and em.drag > 0 then
		l.drag = em.drag
	end
	local a = em.accel
	if opt.accel then
		l.accel = opt.accel
	elseif a and (a[1] ~= 0 or a[2] ~= 0 or a[3] ~= 0) then
		l.accel = Vector3.new(a[1] * s, a[2] * s, a[3] * s)
	end
	local sp = em.spread
	if sp and (sp[1] ~= 0 or sp[2] ~= 0) then
		l.spread = Vector2.new(math.abs(sp[1]), math.abs(sp[2]))
	elseif sp then
		l.spread = 0
	end
	l.rotation = em.rot
	if em.rotSpeed then
		l.rotSpeed = em.rotSpeed
	end
	l.zOffset = nil
	-- orientation / direction
	l.orientation = opt.orient or em.orient
	local dir = opt.emdir or em.emdir
	if
		l.orientation == "VelocityPerpendicular"
		and math.max(math.abs(speed[1]), math.abs(speed[2])) < 1
		and not opt.emdir
	then
		dir = "Top"
	end
	if dir ~= nil and dir ~= "Top" then
		l.emissionDirection = dir
	end
	if em.lock or opt.lockedToPart then
		l.lockedToPart = opt.lockedToPart ~= false
	end
	if opt.shape then
		local sh: any = opt.shape
		l.shape = sh[1]
		l.shapeRadius = sh[2]
		l.shapeStyle = sh[3] or "Surface"
		l.shapeInOut = sh[4] or "Outward"
	end
	local fl = em.flip
	if fl and fl[1] ~= "None" and string.find(em.tex, "Sheet$") then
		l.flipbook = { layout = fl[1], mode = fl[2], fps = fl[3] }
	end
	-- timing: EmitCount = burst at EmitDelay, otherwise an enabled Rate emitter over the window
	local at: number = opt.at or 0
	local burstN: number? = opt.burst or (if em.count and not opt.rate then em.count else nil)
	if burstN then
		if burstN > 40 then
			note(em.n .. " burst " .. burstN .. " cut to 40")
			burstN = 40
		end
		l.burst = burstN
		l.at = at + (if opt.burst then 0 else em.delay or 0)
	end
	local rate: number? = opt.rate or (if em.count or opt.burst then nil else em.rate)
	if rate then
		if rate > 100 then
			note(em.n .. " rate " .. rate .. " cut to 100")
			rate = 100
		end
		l.rate = rate
		l.window = { at, at + (opt.dur or 0.5) }
		if opt.hold then
			l.hold = true
		end
	end
	l.spark = opt.spark or false
	l.low = opt.low
	return l
end

-- A set of layers: list of { "Wind1@Start", { options } } (options optional) against `dump`; `common` options apply to every entry.
function Replay.set(dump: any, list: { any }, common: { [string]: any }?): { { [string]: any } }
	local out = {}
	for _, item in list do
		local o: { [string]: any } = {}
		for k, v in common or {} do
			o[k] = v
		end
		for k, v in (item[2] or {}) :: { [string]: any } do
			o[k] = v
		end
		table.insert(out, Replay.layer(dump, item[1], o))
	end
	return out
end

return Replay
