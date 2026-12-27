-- What progress opens: one table for client and server. Rules/Unlocks decides whether a player has it (the server refuses a mode that is still
-- locked), the menus show Need on a locked one, and the level-up and unlock shows (client LevelUpFx, UnlockFx) celebrate it.
--   When = one of { Runs = n } (runs finished, won or lost) | { Level = n } (account level) | { Stage = "W1S2" } (cleared) | { Quest = "GF" }
--          (claimed) | { Crystals = n } (Trait Crystals held, or one already spent) | { Rarity = { [rarity] = true } } (a die owned)
--   Need = that condition in words, on the locked mode. Lock = the FeatureLocks key that must be open to everyone.
--   Quiet = a lock only: no show and no "next" card. Shows are for a part of the game, not for one more raid or world (owner).
--   Title = the Shared/TitleDefs id this moment also earns (display only: Rules/Titles derives it from the same stats).
-- An unlock pays nothing: the content is the reward. Ids are saved flags (profile.Milestones): never reuse one. Art, colour and GO: UnlockLooks.
local TitleDefs = require(script.Parent.TitleDefs)

local UnlockDefs = {}

local function unlock(
	id: string,
	name: string,
	desc: string,
	need: string,
	when,
	lock: string?,
	title: string?,
	quiet: boolean?
)
	return table.freeze({
		Id = id,
		Name = name,
		Desc = desc,
		Need = need,
		When = table.freeze(when),
		Lock = lock,
		Title = title,
		Quiet = quiet,
	})
end

UnlockDefs.List = table.freeze({
	unlock(
		"UCoop",
		"CO-OP",
		"Play a stage with a friend or a random partner. Press CO-OP in the Play menu.",
		"FINISH YOUR FIRST RUN",
		{ Runs = 1 }
	),
	unlock(
		"UTraits",
		"TRAITS",
		"Spend Trait Crystals at the Trait shrine to give a die a special power.",
		"GET A TRAIT CRYSTAL",
		{ Crystals = 1 },
		"TraitReroll"
	),
	unlock(
		"UEvolve",
		"EVOLUTION",
		"Legendary dice and better can evolve at the Evolution shrine.",
		"GET A LEGENDARY DIE",
		{ Rarity = { Legendary = true, Mythic = true, Secret = true } },
		nil,
		"T27"
	),
	unlock(
		"URaids",
		"RAIDS",
		"One long boss fight. Raids drop dice you cannot get anywhere else.",
		"REACH LEVEL 5",
		{ Level = 5 },
		"Raids"
	),
	unlock(
		"UGuide2",
		"GUIDEBOOK II",
		"Eight new steps, with another Legendary die at the end.",
		"FINISH THE GUIDEBOOK",
		{ Quest = "GF" },
		nil,
		"T26"
	),
	unlock(
		"URanger",
		"RANGER",
		"Harder stages that drop the relics your best dice need to evolve.",
		"CLEAR RIFT DUNGEON",
		{ Stage = "W1S6" },
		"Ranger"
	),
	unlock(
		"UChallenges",
		"CHALLENGES",
		"Special rules that change all day. They drop the stones that evolve dice.",
		"CLEAR RIFT DUNGEON",
		{ Stage = "W1S6" },
		"Challenges"
	),
	unlock(
		"UInfinite",
		"INFINITE",
		"Endless waves. See how far your dice can go.",
		"CLEAR RIFT DUNGEON",
		{ Stage = "W1S6" }
	),
	unlock(
		"UCulling",
		"THE CULLING",
		"The second raid, with its own bosses and its own dice.",
		"REACH LEVEL 10",
		{ Level = 10 },
		"Raids",
		nil,
		true
	),
	unlock(
		"UMythic",
		"FIRST MYTHIC",
		"You own a Mythic die. It can evolve twice.",
		"GET A MYTHIC DIE",
		{ Rarity = { Mythic = true } },
		nil,
		"T28"
	),
	unlock(
		"USecret",
		"FIRST SECRET",
		"You own a Secret die, the rarest there is.",
		"GET A SECRET DIE",
		{ Rarity = { Secret = true } },
		nil,
		"T29"
	),
})

local ById = {}
for _, u in UnlockDefs.List do
	ById[u.Id] = u
end
UnlockDefs.ById = table.freeze(ById)

-- What this player must do to open `id` (Meta.Locked from Rules/Unlocks), nil once it is open or before the first Meta.
function UnlockDefs.Need(meta: any, id: string?): string?
	local locked = meta and meta.Locked
	return if id and type(locked) == "table" and locked[id] then ById[id].Need else nil
end

-- What the levels after `level` bring next: { Level, Unlock = id } or { Level, Title = title id }, nil when nothing is left.
-- locked = Meta.Locked: an older player may own an unlock before its level.
function UnlockDefs.Next(level: number, locked: any?): { Level: number, Unlock: string?, Title: string? }?
	local best = nil
	local function offer(at: number, unlockId: string?, title: string?)
		if at > level and (best == nil or at < best.Level) then
			best = { Level = at, Unlock = unlockId, Title = title }
		end
	end
	for _, u in UnlockDefs.List do -- first: new content goes before a title of the same level
		if not u.Quiet and (locked == nil or locked[u.Id]) then
			offer(u.When.Level or 0, u.Id)
		end
	end
	for _, t in TitleDefs.List do
		offer(if t.stat == "Level" then t.goal else 0, nil, t.id)
	end
	return best
end

return table.freeze(UnlockDefs)
