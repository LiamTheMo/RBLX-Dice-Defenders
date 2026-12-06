--!strict
-- Pure parts of the schema-2 decal / light / badge / screen layers and of the flight adapter (no Instances).
--   decal    flat textured mark on the ground or under an enemy: size keys (studs) + opacity keys
--   light    PointLight pulse: Range = size_studs[1], peak Brightness = size_studs[2], brightness = peak * alpha curve
--   badge    shared BillboardGui badge (FxTex_BadgePlate plate + text): size curve = pop, alpha curve = fade (W-030)
--   text     short-lived BillboardGui label (layer.text, else ctx.badgeText): rises size_studs[2] studs, size curve = pop,
--            alpha curve = fade; no plate texture, so it cannot vanish with a missing asset
--   screen   ColorCorrection tint (strength = size_studs[1] <= MAX_TINT) + camera FOV nudge (degrees = size_studs[2]
--            <= MAX_NUDGE_DEG); refused for Common / Rare, off on Low and Reduced (Quality.allowed)
-- Curve value f(u) in 0..1 follows Curves: opacity = f(alpha), scale = f(size).

local Curves = require(script.Parent.Curves)

local LayerFxLogic = {}

LayerFxLogic.MAX_TINT = 0.25 -- tint opacity ceiling (ColorCorrection blend toward the colour)
LayerFxLogic.MAX_NUDGE_DEG = 3
LayerFxLogic.KINDS = table.freeze({ decal = true, light = true, badge = true, text = true, screen = true })
LayerFxLogic.ANCHORS = table.freeze({ die = true, ground = true, enemy = true, projectile = true })
LayerFxLogic.MAX_TEXT = 12
local SCREEN_RARITIES = { E = true, L = true, M = true, S = true }

local function at(layer: { [string]: any }, which: string, u: number): number
	return Curves.sample(layer.curves[which], math.clamp(u, 0, 1))
end

-- Fields beyond the common layer fields (anchor, text): error string or nil. Rarity letter gates the screen kind.
function LayerFxLogic.validate(layer: { [string]: any }, letter: string): string?
	local kind = layer.kind
	if layer.anchor ~= nil and not LayerFxLogic.ANCHORS[layer.anchor] then
		return "anchor must be die, ground, enemy or projectile"
	end
	if layer.text ~= nil and kind ~= "badge" and kind ~= "text" then
		return "text is for badge and text layers"
	end
	if kind == "badge" or kind == "text" then
		local t = layer.text
		if t ~= nil and not (type(t) == "string" and #t >= 1 and #t <= LayerFxLogic.MAX_TEXT) then
			return "badge/text text must be 1.." .. LayerFxLogic.MAX_TEXT .. " characters"
		end
	elseif kind == "screen" then
		if not SCREEN_RARITIES[letter] then
			return "screen layers are refused for Common and Rare dice"
		end
		local s = layer.size_studs
		if s[1] > LayerFxLogic.MAX_TINT or s[2] > LayerFxLogic.MAX_NUDGE_DEG then
			return ("screen tint must be <= %s and nudge <= %s degrees"):format(
				LayerFxLogic.MAX_TINT,
				LayerFxLogic.MAX_NUDGE_DEG
			)
		end
	elseif kind == "light" and layer.size_studs[2] > 10 then
		return "light brightness (size_studs[2]) must be <= 10"
	end
	return nil
end

-- Opacity and scale of a decal / badge at u (0..1 of its dur).
function LayerFxLogic.visual(layer: { [string]: any }, u: number): (number, number)
	return at(layer, "alpha", u), at(layer, "size", u)
end

function LayerFxLogic.lightBrightness(layer: { [string]: any }, u: number): number
	return layer.size_studs[2] * at(layer, "alpha", u)
end

function LayerFxLogic.screenTint(layer: { [string]: any }, u: number): number
	return math.min(layer.size_studs[1] * at(layer, "alpha", u), LayerFxLogic.MAX_TINT)
end

function LayerFxLogic.screenNudge(layer: { [string]: any }, u: number): number
	return math.min(layer.size_studs[2], LayerFxLogic.MAX_NUDGE_DEG) * at(layer, "size", u)
end

-- Playback speed that puts a clip's `impact` event at targetS (the server hit time); 1 without the event.
function LayerFxLogic.clipSpeed(clip: { Fps: number, Events: { [string]: number }? }, targetS: number): number
	local frame = if clip.Events then clip.Events.impact else nil
	if frame == nil or frame <= 0 or targetS <= 0 then
		return 1
	end
	return (frame / clip.Fps) / targetS
end

return LayerFxLogic
