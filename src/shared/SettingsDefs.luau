-- The settings registry shared by the client store (Settings/SettingsLogic) and the server
-- (Rules/Settings, RemoteGuard, ProfileSchema): the ordered defs the Settings menu draws, value
-- cleaning, and the SaveSettings patch shape. Every def must really change something. Pure Luau, no services: runs headless.

export type Def = {
	id: string,
	tab: string,
	kind: "toggle" | "slider" | "select",
	name: string,
	desc: string,
	default: any,
	min: number?,
	max: number?,
	step: number?,
	options: { string }?,
}

local SettingsDefs = {}

SettingsDefs.DEFS = table.freeze({
	-- AUDIO
	{
		id = "masterVolume",
		tab = "AUDIO",
		kind = "slider",
		name = "Master Volume",
		desc = "Everything you hear in the game.",
		default = 100,
		min = 0,
		max = 100,
		step = 5,
	},
	{
		id = "musicVolume",
		tab = "AUDIO",
		kind = "slider",
		name = "Music",
		desc = "Lobby and battle music.",
		default = 70,
		min = 0,
		max = 100,
		step = 5,
	},
	{
		id = "sfxVolume",
		tab = "AUDIO",
		kind = "slider",
		name = "Sound Effects",
		desc = "Attacks, merges, bosses and rewards.",
		default = 85,
		min = 0,
		max = 100,
		step = 5,
	},
	{
		id = "interfaceVolume",
		tab = "AUDIO",
		kind = "slider",
		name = "Menu Sounds",
		desc = "Buttons, menus and dice rolls.",
		default = 75,
		min = 0,
		max = 100,
		step = 5,
	},
	{
		id = "ambienceVolume",
		tab = "AUDIO",
		kind = "slider",
		name = "Ambience",
		desc = "Background sounds around the lobby.",
		default = 65,
		min = 0,
		max = 100,
		step = 5,
	},
	{
		id = "muteInBackground",
		tab = "AUDIO",
		kind = "toggle",
		name = "Mute In Background",
		desc = "Silence the game while its window is not in focus.",
		default = false,
	},
	-- GAMEPLAY
	{
		id = "autoUltimate", -- the server reads it (Match.SetAutoUlt)
		tab = "GAMEPLAY",
		kind = "select",
		name = "Auto Ultimate",
		desc = "Default is on in Solo and Co-op, off in 1v1.",
		default = "Default",
		options = { "Default", "On", "Off" },
	},
	{
		id = "skipRollAnimation",
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Skip Roll Animation",
		desc = "Show your new dice right away. Auto Roll follows this too.",
		default = false,
	},
	{
		id = "rollMax",
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Roll Max",
		desc = "ROLL 10 rolls as many as you can afford, up to 50.",
		default = false,
	},
	{
		id = "damageNumbers",
		tab = "GAMEPLAY",
		kind = "select",
		name = "Damage Numbers",
		desc = "Numbers that pop up when enemies are hit.",
		default = "All",
		options = { "All", "Crits", "Off" },
	},
	{
		id = "abilityTexts",
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Ability Texts",
		desc = "Show what merges, ultimates and lucky hits just did.",
		default = true,
	},
	{
		id = "bossIntro", -- the server reads it too (MatchService.tickRoom: the pause before the boss)
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Boss Announcements",
		desc = "Stop for a moment and show each boss before the fight.",
		default = true,
	},
	{
		id = "healthBars",
		tab = "GAMEPLAY",
		kind = "select",
		name = "Enemy Health Bars",
		desc = "Names and health above enemies.",
		default = "All",
		options = { "All", "Bosses", "Off" },
	},
	{
		id = "lootPopups",
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Loot Pop-ups",
		desc = "Show drops on the left side during a match.",
		default = true,
	},
	{
		id = "uiScale",
		tab = "GAMEPLAY",
		kind = "slider",
		name = "UI Size",
		desc = "Size of menus and buttons on big screens.",
		default = 100,
		min = 70,
		max = 100,
		step = 5,
	},
	{
		id = "showFps",
		tab = "GAMEPLAY",
		kind = "toggle",
		name = "Show FPS & Ping",
		desc = "Show your frame rate and connection speed.",
		default = false,
	},
	-- GRAPHICS
	{
		id = "performanceMode", -- SettingsLogic.LOW forces other settings down while it is on; PerformanceMode strips the maps
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Performance Mode",
		desc = "For slow phones: lowest graphics and plain maps.",
		default = false,
	},
	{
		id = "effectsQuality",
		tab = "GRAPHICS",
		kind = "select",
		name = "Effects Quality",
		desc = "Lower it if the game lags. Low also calms motion.",
		default = "High",
		options = { "Low", "Medium", "High" },
	},
	{
		id = "projectileEffects",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Attack Effects",
		desc = "Shots, trails, impacts and auras of the dice.",
		default = true,
	},
	{
		id = "partnerEffects",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Other Players' Effects",
		desc = "Attack effects of your partner's or rival's dice.",
		default = true,
	},
	{
		id = "shadows",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Shadows",
		desc = "Shadows from units, enemies and maps.",
		default = true,
	},
	{
		id = "lightingEffects",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Bloom & Lighting",
		desc = "Glow, sun rays and colour grading.",
		default = true,
	},
	{
		id = "screenShake",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Screen Shake",
		desc = "Shake the camera on big hits and boss attacks.",
		default = true,
	},
	{
		id = "reduceFlashes",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Reduce Flashes",
		desc = "Soften bright full-screen flashes in matches.",
		default = false,
	},
	{
		id = "reduceMotion",
		tab = "GRAPHICS",
		kind = "toggle",
		name = "Reduce Motion",
		desc = "Less drifting, popping and pulsing movement.",
		default = false,
	},
	-- SOCIAL
	{
		id = "coopInvites", -- the server reads it (PartyService)
		tab = "SOCIAL",
		kind = "select",
		name = "Co-op Invites",
		desc = "Who can invite you to Co-op or ask you to trade.",
		default = "Everyone",
		options = { "Everyone", "Friends", "Off" },
	},
	{
		id = "publicProfile", -- the server reads it (Rules/PublicProfile)
		tab = "SOCIAL",
		kind = "toggle",
		name = "Public Profile",
		desc = "Let other players open your profile card.",
		default = true,
	},
	{
		id = "announceRolls", -- the server reads it (handleRoll)
		tab = "SOCIAL",
		kind = "toggle",
		name = "Announce My Secrets",
		desc = "Show your name in chat when you roll a Secret die.",
		default = true,
	},
	{
		id = "secretMessages",
		tab = "SOCIAL",
		kind = "toggle",
		name = "Secret Roll Messages",
		desc = "Show chat messages when anyone rolls a Secret die.",
		default = true,
	},
	{
		id = "nameTags",
		tab = "SOCIAL",
		kind = "toggle",
		name = "Player Name Tags",
		desc = "Names, levels and titles above players.",
		default = true,
	},
	{
		id = "lobbyDice",
		tab = "SOCIAL",
		kind = "select",
		name = "Lobby Dice",
		desc = "The dice that follow players in the lobby.",
		default = "All",
		options = { "All", "Mine", "Off" },
	},
	-- HIDDEN: saved with the settings but never drawn (no Settings tab lists it)
	{
		id = "updateSeen",
		tab = "HIDDEN",
		kind = "slider",
		name = "Update seen",
		desc = "The last Update Log the player has seen (UpdateLog.Version).",
		default = 0,
		min = 0,
		max = 9999,
		step = 1,
	},
	{
		id = "starterOfferSeen",
		tab = "HIDDEN",
		kind = "slider",
		name = "Starter offer seen",
		desc = "1 once the one-time Starter bundle popup has been shown after the first run.",
		default = 0,
		min = 0,
		max = 1,
		step = 1,
	},
	{
		id = "showGold", -- the lobby's currency row (CurrencyPicker)
		tab = "HIDDEN",
		kind = "toggle",
		name = "Show Gold",
		desc = "Show Gold in the lobby's currency row.",
		default = true,
	},
	{
		id = "showGems", -- the lobby's currency row (CurrencyPicker)
		tab = "HIDDEN",
		kind = "toggle",
		name = "Show Gems",
		desc = "Show Gems in the lobby's currency row.",
		default = true,
	},
	{
		id = "showTraitCrystals", -- the lobby's currency row (CurrencyPicker)
		tab = "HIDDEN",
		kind = "toggle",
		name = "Show Trait Crystals",
		desc = "Show Trait Crystals in the lobby's currency row.",
		default = true,
	},
	{
		id = "showRaidTokens", -- the lobby's currency row (CurrencyPicker)
		tab = "HIDDEN",
		kind = "toggle",
		name = "Show Raid Tokens",
		desc = "Show Raid Tokens in the lobby's currency row.",
		default = true,
	},
	{
		id = "showLapis", -- the lobby's currency row (CurrencyPicker)
		tab = "HIDDEN",
		kind = "toggle",
		name = "Show Lapis",
		desc = "Show Lapis in the lobby's currency row.",
		default = true,
	},
}) :: { Def }

local byId: { [string]: Def } = {}
for _, def in SettingsDefs.DEFS do
	if def.options then
		table.freeze(def.options)
	end
	byId[def.id] = table.freeze(def)
end
SettingsDefs.ById = table.freeze(byId)

local MAX_TEXT = 32 -- bytes: the longest key or string value a SaveSettings patch may carry

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- The cleaned value, or nil when `value` is the wrong type or out of range for `def`.
function SettingsDefs.clean(def: Def, value: any): any
	if def.kind == "toggle" then
		return if type(value) == "boolean" then value else nil
	elseif def.kind == "select" then
		return if type(value) == "string" and table.find(def.options :: { string }, value) then value else nil
	end
	if not finite(value) then
		return nil
	end
	local min, step = def.min :: number, def.step or 1
	local snapped = min + math.round((value - min) / step) * step
	-- Drop float noise from the division (0.30000000000000004 -> 0.3).
	return math.clamp(math.round(snapped * 1000) / 1000, min, def.max :: number)
end

-- SaveSettings guard: a plain table of at most #DEFS entries, string keys of 1..32 bytes, values
-- boolean, finite number or a string of at most 32 bytes. Stops reading after #DEFS + 1 entries.
function SettingsDefs.Shape(patch: any): boolean
	if type(patch) ~= "table" or getmetatable(patch) ~= nil then
		return false
	end
	local n = 0
	for key, value in patch do
		n += 1
		if n > #SettingsDefs.DEFS or type(key) ~= "string" or #key < 1 or #key > MAX_TEXT then
			return false
		end
		local kind = type(value)
		if not (kind == "boolean" or finite(value) or (kind == "string" and #value <= MAX_TEXT)) then
			return false
		end
	end
	return true
end

return table.freeze(SettingsDefs)
