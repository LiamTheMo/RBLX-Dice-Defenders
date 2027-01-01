--!strict
-- The rule cards of "The Culling" (server: Rules/RaidScore; client: the picker in the HUD). A score round won offers three of them; a card
-- stacks. Effect fields: Dmg / Spd = share added to the seat's dice, Crit = crit damage percent, Mp = share of the raid's MP pay,
-- Tap = extra break per tap, Pips = random dice that gain a pip; for the whole team: Lives, Clock = seconds on every round clock,
-- Points = share added to every point scored. The travelling raids (Rules/RaidTravel) offer cards too, from the Pools at the end:
-- Turn = share the TURN button loads faster, Long = the middle of the board reaches the boss too, Bail = share a merge bails more water,
-- Water = share the water climbs faster. A deal also has Price, what the player gives for it: Lives below 0, Crown = pips the
-- strongest die loses, Silver = all MP, Lose = the weakest dice that go, Fade = a pip of every die.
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
	Turn: number?,
	Long: boolean?,
	Bail: number?,
	Water: number?,
	Price: string?,
	Crown: number?,
	Silver: boolean?,
	Lose: number?,
	Fade: boolean?,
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

-- Only a travelling raid offers these.
local March: { Rule } = {
	{ Id = "QuickWheels", Name = "QUICK WHEELS", Text = "TURN loads twice as fast", Turn = 1 },
	{ Id = "LongArms", Name = "LONG ARMS", Text = "Dice in the middle reach the boss too", Long = true },
}
local Deals: { Rule } = {
	{
		Id = "Crown",
		Name = "THE CROWN",
		Price = "Your best die loses 2 pips",
		Text = "Your dice deal 35% more damage",
		Crown = 2,
		Dmg = 0.35,
	},
	{
		Id = "Heart",
		Name = "THE HEART",
		Price = "The team loses 1 life",
		Text = "Your dice deal 50% more damage",
		Lives = -1,
		Dmg = 0.5,
	},
	{
		Id = "Silver",
		Name = "THE SILVER",
		Price = "All your MP is gone",
		Text = "You gain 40% more MP",
		Silver = true,
		Mp = 0.4,
	},
	{
		Id = "Rings",
		Name = "THE RINGS",
		Price = "Your 3 weakest dice are gone",
		Text = "Your dice attack 25% faster",
		Lose = 3,
		Spd = 0.25,
	},
	{
		Id = "Veil",
		Name = "THE VEIL",
		Price = "The water climbs 25% faster",
		Text = "Your crits deal 100% more damage",
		Water = 0.25,
		Crit = 100,
	},
	{
		Id = "Beads",
		Name = "THE BEADS",
		Price = "All your dice lose 1 pip",
		Text = "The team gains 2 lives",
		Fade = true,
		Lives = 2,
	},
	{
		Id = "Sandals",
		Name = "THE SANDALS",
		Price = "Your dice attack 10% slower",
		Text = "A merge bails out 60% more water",
		Spd = -0.1,
		Bail = 0.6,
	},
	{
		Id = "Cloak",
		Name = "THE CLOAK",
		Price = "Your dice deal 10% less damage",
		Text = "The water climbs 35% slower",
		Dmg = -0.1,
		Water = -0.35,
	},
}

local ById: { [string]: Rule } = {}
for _, list in { List, March, Deals } do
	for _, rule in list do
		table.freeze(rule)
		ById[rule.Id] = rule
	end
end

-- What RaidTravel offers between two stops, by Travel.Kind.
local Pools = { Wagon = table.clone(March), Barge = Deals }
for _, rule in List do
	if not (rule.Clock or rule.Points) then -- those need score rounds
		table.insert(Pools.Wagon, rule)
	end
end
table.freeze(Pools.Wagon)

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

return table.freeze({
	List = table.freeze(List),
	March = table.freeze(March),
	Deals = table.freeze(Deals),
	ById = table.freeze(ById),
	Pools = table.freeze(Pools),
	Laws = table.freeze(Laws),
})
