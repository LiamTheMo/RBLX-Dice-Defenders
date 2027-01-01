-- Settings menu icons: setting id (Shared/SettingsDefs) -> image, drawn whole inside the row's square tile (56 px of an 84 px tile).
-- Images must be owned by the experience's group (33284082). "stand-in" = an older icon until the new one exists: the wanted art is
-- listed in docs/ICONS_TODO.md, and swapping one is a new id here.

return {
	-- AUDIO
	masterVolume = "rbxassetid://92552353795217",
	musicVolume = "rbxassetid://99219700433598",
	sfxVolume = "rbxassetid://70940096105289",
	interfaceVolume = "rbxassetid://115040468836941",
	ambienceVolume = "rbxassetid://72237656758973",
	muteInBackground = "rbxassetid://71924965246328",
	-- GAMEPLAY
	autoUltimate = "rbxassetid://131944416943844",
	skipRollAnimation = "rbxassetid://84629297802202",
	rollMax = "rbxassetid://113043428458460", -- the Roll menu's six dice
	damageNumbers = "rbxassetid://88838188740398",
	abilityTexts = "rbxassetid://88838188740398", -- stand-in: the damage numbers
	bossIntro = "rbxassetid://116635587781673", -- the boss wave skull (Sprites.Wave.Boss)
	healthBars = "rbxassetid://106383434811485",
	lootPopups = "rbxassetid://91857786130719",
	uiScale = "rbxassetid://111594884270702",
	showFps = "rbxassetid://102123543057035",
	-- GRAPHICS
	performanceMode = "rbxassetid://102123543057035", -- stand-in: the FPS monitor
	effectsQuality = "rbxassetid://137557493909927",
	projectileEffects = "rbxassetid://113656533970622",
	partnerEffects = "rbxassetid://93839146130156",
	shadows = "rbxassetid://122655471081271",
	lightingEffects = "rbxassetid://115026799977357",
	screenShake = "rbxassetid://139910373503070",
	reduceFlashes = "rbxassetid://90212681228401",
	reduceMotion = "rbxassetid://70755898547390",
	-- SOCIAL
	coopInvites = "rbxassetid://131152756306671",
	publicProfile = "rbxassetid://78667658701192",
	announceRolls = "rbxassetid://84063156144190",
	secretMessages = "rbxassetid://99568864360549",
	nameTags = "rbxassetid://138690633891462",
	lobbyDice = "rbxassetid://107453382801037",
}
