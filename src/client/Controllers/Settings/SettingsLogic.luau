-- Client settings store: the ordered registry the Settings menu draws (Shared/SettingsDefs, the same
-- one the server cleans saves against), get/set with change listeners, per-tab reset, and display text.
-- Pure Luau, no Roblox services, so it runs headless. Not auto-loaded: require it.

local SettingsDefs = require(game:GetService("ReplicatedStorage").Shared.SettingsDefs)

export type Def = SettingsDefs.Def

local SettingsLogic = {}

SettingsLogic.TABS = { "AUDIO", "GAMEPLAY", "GRAPHICS", "SOCIAL" } -- in the order the menu shows them
SettingsLogic.DEFS = SettingsDefs.DEFS
SettingsLogic.clean = SettingsDefs.clean -- (def, value) -> cleaned value or nil

local byId = SettingsDefs.ById
SettingsLogic.byId = byId
local values: { [string]: any } = {}
for _, def in SettingsLogic.DEFS do
	values[def.id] = def.default
end

-- What these settings read while Performance Mode is on. The player's own choices stay stored and come back when it is off.
SettingsLogic.LOW = {
	effectsQuality = "Low",
	partnerEffects = false,
	shadows = false,
	lightingEffects = false,
	lobbyDice = "Mine",
} :: { [string]: any }

function SettingsLogic.locked(id: string): boolean
	return values.performanceMode and SettingsLogic.LOW[id] ~= nil
end

local listeners: { (string, any) -> () } = {}
local report = warn or print -- the headless spec runner has no warn

-- The slider value at fraction f (0..1, clamped) of its range, snapped by the store; nil for a non-slider or a NaN f.
function SettingsLogic.fromFraction(id: string, f: number): any
	local def = byId[id]
	if not def or def.kind ~= "slider" or type(f) ~= "number" or f ~= f then
		return nil
	end
	local min = def.min :: number
	return SettingsLogic.clean(def, min + ((def.max :: number) - min) * math.clamp(f, 0, 1))
end

-- Window out of focus with "Mute In Background" on: masterVolume reads 0 (Settings drives it with mute()).
local muted = false

-- "reducedMotion" is not a stored setting: the Reduce Motion switch or Effects Quality "Low" turns it on.
function SettingsLogic.get(id: string): any
	if id == "reducedMotion" then
		return values.reduceMotion or SettingsLogic.get("effectsQuality") == "Low"
	elseif id == "masterVolume" and muted then
		return 0
	elseif SettingsLogic.locked(id) and values[id] ~= "Off" then -- Lobby Dice "Off" is already lower than "Mine"
		return SettingsLogic.LOW[id]
	end
	return values[id]
end

local function notify(id: string)
	for _, cb in table.clone(listeners) do
		local ok, err = pcall(cb, id, values[id])
		if not ok then
			report(`[Settings] {id} listener failed: {err}`)
		end
	end
end

function SettingsLogic.set(id: string, value: any): boolean
	local def = byId[id]
	local cleaned = if def then SettingsLogic.clean(def, value) else nil
	if cleaned == nil then
		return false
	end
	if values[id] ~= cleaned then
		values[id] = cleaned
		notify(id)
		if id == "performanceMode" then
			for low in SettingsLogic.LOW do
				notify(low)
			end
		end
	end
	return true
end

-- Silences everything (get("masterVolume") = 0) without touching the saved volume; listeners hear "masterVolume" and read it again.
function SettingsLogic.mute(on: boolean)
	if muted ~= on then
		muted = on
		notify("masterVolume")
	end
end

local function resetWhere(tab: string?)
	for _, def in SettingsLogic.DEFS do
		if (tab == nil and def.tab ~= "HIDDEN") or def.tab == tab then
			SettingsLogic.set(def.id, def.default)
		end
	end
end

function SettingsLogic.resetTab(tab: string)
	resetWhere(tab)
end

function SettingsLogic.resetAll()
	resetWhere(nil)
end

-- Returns a function that removes the listener.
function SettingsLogic.onChanged(cb: (string, any) -> ()): () -> ()
	table.insert(listeners, cb)
	return function()
		local i = table.find(listeners, cb)
		if i then
			table.remove(listeners, i)
		end
	end
end

function SettingsLogic.format(id: string, value: any?): string
	local def = byId[id]
	local v = if value == nil then values[id] else value
	if def.kind == "toggle" then
		return if v then "On" else "Off"
	elseif def.kind == "slider" then
		return string.format("%d%%", math.round(v))
	end
	return v
end

return SettingsLogic
