--!strict
-- The rule cards of "The Culling" (server: Rules/RaidScore; client: the picker in the HUD). A score round won offers three of them; a card
-- stacks. Effect fields: Dmg / Spd = share added to the seat's dice, Crit = crit damage percent, Mp = share of the raid's MP pay,
-- Tap = extra break per tap, Pips = random dice that gain a pip; for the whole team: Lives, Clock = seconds on every round clock,
-- Points = share added to every point scored.
export type Rule = {
	Id: string,
	Name: string,
	Text: string,
	Dmg: number?,
	Spd: number?,
	Crit: number?,
	Mp: number?,
	Tap: number?,
	Pips: number?,
	Lives: number?,
	Clock: number?,
	Points: number?,
}

local List: { Rule } = {
	{ Id = "Overdrive", Name = "OVERDRIVE", Text = "Your dice deal 25% more damage", Dmg = 0.25 },
	{ Id = "QuickHands", Name = "QUICK HANDS", Text = "Your dice attack 15% faster", Spd = 0.15 },
	{ Id = "WeakPoint", Name = "WEAK POINT", Text = "Your crits deal 60% more damage", Crit = 60 },
	{ Id = "DeepWell", Name = "DEEP WELL", Text = "You gain 30% more MP", Mp = 0.3 },
	{ Id = "ExtraLife", Name = "EXTRA LIFE", Text = "The team gains 1 life", Lives = 1 },
	{ Id = "LongClock", Name = "LONG CLOCK", Text = "8 more seconds in every round", Clock = 8 },
	{ Id = "BonusPoints", Name = "BONUS POINTS", Text = "The team scores 25% more points", Points = 0.25 },
	{ Id = "HeavyHands", Name = "HEAVY HANDS", Text = "Your taps break the boss twice as fast", Tap = 1 },
	{ Id = "FreeUpgrade", Name = "FREE UPGRADE", Text = "Two random dice gain a pip", Pips = 2 },
}

local ById: { [string]: Rule } = {}
for _, rule in List do
	table.freeze(rule)
	ById[rule.Id] = rule
end

-- The laws of the Grand Magistrate's trial (server: Rules/RaidPlay). Ban = it must not happen while the law runs, else it has to be done
-- Need times in time. What = Merge | Summon | Tap | Row (the marked row must stand empty). Icon = its cell of the law icon sheet.
export type Law = { Id: string, Name: string, What: string, Ban: boolean?, Need: number?, Icon: number }

local Laws: { [string]: Law } = {
	NoMerge = { Id = "NoMerge", Name = "DO NOT MERGE", What = "Merge", Ban = true, Icon = 1 },
	NoSummon = { Id = "NoSummon", Name = "DO NOT SUMMON", What = "Summon", Ban = true, Icon = 2 },
	NoTap = { Id = "NoTap", Name = "DO NOT HIT THE BOSS", What = "Tap", Ban = true, Icon = 3 },
	Merge = { Id = "Merge", Name = "MERGE", What = "Merge", Need = 2, Icon = 4 },
	Summon = { Id = "Summon", Name = "SUMMON", What = "Summon", Need = 2, Icon = 5 },
	Tap = { Id = "Tap", Name = "HIT THE BOSS", What = "Tap", Need = 12, Icon = 6 },
	Row = { Id = "Row", Name = "EMPTY THE GOLD ROW", What = "Row", Icon = 7 },
}
for _, law in Laws do
	table.freeze(law)
end

return table.freeze({ List = table.freeze(List), ById = table.freeze(ById), Laws = table.freeze(Laws) })
