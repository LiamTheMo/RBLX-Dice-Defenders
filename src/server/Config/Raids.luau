-- Raids (docs/GROWTH_PLAN.md "Raid mode"). A raid is one long fight against its boss, for one or two players, on its own map; its
-- Modifier holds the Match fields (Rules/Match.SetModifier: Lives, BossVariant, Fight, Burn). Stage names the stage whose pay and lock it shares. Pay is flat on purpose: no HP
-- term, no per-wave term. Every number is *tune*. Rules/Raids owns the cleared key (profile.Challenges "R_<id>", opens the next stage); a raid may be played any time, any number of times.
local Raids = {}

local LAWS = table.freeze({ "NoMerge", "NoSummon", "NoTap", "Merge", "Summon", "Tap", "Row" }) -- Shared/RaidRules.Laws

-- Levels = the raid's stages, easiest first; the last one is the fight as written. Hp, Score = times its health / its points per round; Slack = seconds
-- longer a marked cell shows; Guests = false: no World 4 boss visits. Pay = what every clear pays. Raid
-- Tokens (profile.RaidTokens) come from raids only. Dice (Balance.RaidDice, rarest first: the menu's order) roll once each per clear and
-- come from nowhere else, besides a Mythic in each raid bundle (Config/Shop); their evolution items are sold for tokens (Config/Market).
local RAIDS = {
	table.freeze({
		Id = "CrimsonSiege", -- the first raid's id, kept
		Name = "SHIBUYA",
		Desc = "One long fight with the Hex Emperor. Move your dice out of his red cuts, then strike while he reels.",
		World = 1, -- the run's enemies, HP and stage rules
		Map = 5, -- its own street (Shared/Worlds.RaidMaps, ReplicatedStorage.Maps.World5)
		Stage = 3, -- World 1 stage 3: his whole health is worth its 20 waves of pay (both players need stages 1-2 cleared)
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "HexEmperor",
			-- One long boss fight instead of waves (Rules/RaidFight).
			Fight = table.freeze({
				Kit = "HexEmperor", -- Shared/BossKits: where the openers and the slash come from
				-- 2026-12-24 sim (merging, dodging, tapping bots at one action per 0.9 s): a maxed Mythic / Secret duo clears in 6 to 8 minutes,
				-- one alone mostly falls 20% short, five Secrets need 3.
				Hp = 2.5e9,
				CoopHpMul = 1.8, -- both boards take every attack, so a pair gets a little less than twice his health
				PctMul = 0.1, -- share of "cuts x% health" moves he takes: at full strength one Secret took 2.5% a cast at any health
				LookWorld = 4, -- his curses wear the Cursed School models
				Seconds = 480, -- his patience: the raid is lost when it runs out
				SoloDist = 32, -- balance studs along the lane: over the middle of the board (Co-op: where the lanes meet)
				First = 5, -- calm seconds before his first move
				Open = 6, -- seconds he reels after his last slash of a loop,
				OpenMul = 2, -- taking this many times the damage
				Mp = table.freeze({ Base = 28, Step = 3.5 }), -- MP a second: Base + Step x "wave" (every 20th part of his health)
				Clash = table.freeze({ Seconds = 12, Need = 3, Summons = 3, Open = 10 }), -- Need merges per player; Summons = summons' worth of MP it gives
				-- Bosses of LookWorld walk the lane and cast, one every Every seconds from phase Phase on: Abyssal Tide, Briar Sentinel, Seam Shifter.
				Guests = table.freeze({
					Phase = 2,
					Every = 100,
					HpShare = 0.008, -- 20M alone: a raid deck needs 10 to 17 seconds for one (at 0.001 they fell in one or two)
					Variants = table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" }),
				}),
				-- From / ClashAt = share of his health gone. Warn = seconds a marked cell shows, Space = between two slashes, Rest = calm after he recovers.
				Phases = table.freeze({
					table.freeze({
						From = 0,
						ClashAt = 0.17,
						Cuts = 1,
						Warn = 3.5,
						Space = 2,
						Rest = 2,
						Shapes = table.freeze({ "Row", "Col" }),
					}),
					table.freeze({
						From = 0.34,
						ClashAt = 0.5,
						Cuts = 2,
						Warn = 3.2,
						Space = 2,
						Rest = 2,
						Shapes = table.freeze({ "Row", "Col", "Square" }),
						Openers = table.freeze({ "CinderArrow" }),
						Curses = table.freeze({ Every = 14, Count = 4, HpShare = 0.00015 }),
					}),
					table.freeze({
						From = 0.67,
						ClashAt = 0.83,
						Cuts = 3,
						Warn = 2.8,
						Space = 1.8,
						Rest = 2,
						Shapes = table.freeze({ "Row", "Square", "Cross" }),
						Openers = table.freeze({ "BoneShrine" }),
						Curses = table.freeze({ Every = 12, Count = 5, HpShare = 0.0002 }),
					}),
				}),
			}),
			-- The burning board (Rules/Burn) from his second phase on ("wave" 8): every Every seconds one cell of each board catches fire (Max at
			-- once); the die on it loses a pip after Seconds. While his Shrine stands the gap is ShrineMul as long.
			Burn = table.freeze({ From = 8, Every = 12, Seconds = 14, Max = 3, Shrine = "BoneShrine", ShrineMul = 0.4 }),
		}),
		Levels = {
			{
				Hp = 0.12,
				Slack = 1,
				Guests = false,
				Pay = { TraitCrystals = 1, Gems = 30, RaidTokens = 4 },
				Dice = {
					{ Id = "L12", Chance = 0.03 },
					{ Id = "L13", Chance = 0.03 },
				},
			},
			{
				Hp = 0.4,
				Slack = 0.5,
				Pay = { TraitCrystals = 1, Gems = 50, RaidTokens = 7 },
				Dice = {
					{ Id = "M09", Chance = 0.012 },
					{ Id = "L12", Chance = 0.045 },
					{ Id = "L13", Chance = 0.045 },
				},
			},
			{
				Hp = 1,
				Slack = 0,
				Pay = { TraitCrystals = 2, Gems = 75, RaidTokens = 10 },
				Dice = {
					{ Id = "S06", Chance = 0.01 },
					{ Id = "M09", Chance = 0.025 },
					{ Id = "L12", Chance = 0.06 },
					{ Id = "L13", Chance = 0.06 },
				},
			},
		},
	}),
	table.freeze({
		Id = "Culling",
		Name = "THE CULLING",
		Desc = "Three champions, three games: match the drums, obey the law, chain the storm. Beat the score bar in every round.",
		World = 1,
		Map = 6, -- the city arena (Shared/Worlds.RaidMaps, ReplicatedStorage.Maps.World6)
		Stage = 3,
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "HighRoller",
			Fight = table.freeze({
				Hp = 3.5e9, -- of all three together
				CoopHpMul = 1.8,
				PctMul = 0.1,
				Seconds = 900,
				Gap = 4, -- seconds between a fallen boss and the next one
				SoloDist = 32,
				First = 4,
				Open = 6,
				OpenMul = 2,
				Swap = true, -- a die dropped on one it cannot merge with changes places with it
				Mp = table.freeze({ Base = 28, Step = 3.5 }),
				Looks = table.freeze({ Grunt = "R2N1", Runner = "R2N1", Brute = "R2E1" }), -- Token Runner, Barrier Warden
				-- Score rounds (Rules/RaidScore): reach Need + Step x (round - 1) points in Seconds or lose a life; Pick = seconds a card offer stays.
				-- 2026-12-24 sim (as for Shibuya, random cards): the strongest duo clears in 4 to 5 minutes, five-card Mythic duos one time in three to two.
				-- Health = points for each HealthSteps-th part of all the bosses' health.
				Score = table.freeze({
					Need = 75,
					Step = 12,
					CoopMul = 1.8,
					Seconds = 42,
					Pick = 12,
					Points = table.freeze({
						Grunt = 2,
						Runner = 3,
						Brute = 8,
						Merge = 2,
						Object = 8,
						Win = 25, -- a task done (Rules/RaidPlay); a share of it for a share of the laws
						Health = 5,
						HealthSteps = 60,
					}),
				}),
				-- Each champion plays another game with the players (Rules/RaidPlay): High Roller's drums, the Magistrate's laws, the Sovereign's circuit.
				Bosses = table.freeze({
					table.freeze({
						Variant = "HighRoller",
						Kit = "HighRoller",
						Slash = "ReelDrop",
						HpShare = 0.28,
						Phases = table.freeze({
							table.freeze({
								From = 0,
								Play = table.freeze({ Kind = "Reels", Count = 2, Seconds = 14 }),
								Rest = 1.5,
								Openers = table.freeze({ "TokenRain" }),
								Curses = table.freeze({ Every = 13, Count = 5, HpShare = 0.0003 }),
							}),
							table.freeze({
								From = 0.5,
								Play = table.freeze({ Kind = "Reels", Count = 3, Seconds = 14 }),
								Rest = 1.5,
								Openers = table.freeze({ "LuckyDoors", "JackpotPunch" }),
								Curses = table.freeze({ Every = 12, Count = 5, HpShare = 0.0004 }),
							}),
						}),
					}),
					table.freeze({
						Variant = "GrandMagistrate",
						Kit = "GrandMagistrate",
						Slash = "GavelFall",
						HpShare = 0.32,
						Phases = table.freeze({
							table.freeze({
								From = 0,
								Play = table.freeze({
									Kind = "Laws",
									Count = 2,
									Seconds = 6,
									Grace = 2,
									Hits = 1,
									Pool = LAWS,
								}),
								Rest = 1.5,
								Openers = table.freeze({ "VerdictSeal" }),
								Curses = table.freeze({ Every = 12, Count = 5, HpShare = 0.0004 }),
							}),
							table.freeze({
								From = 0.5,
								Play = table.freeze({
									Kind = "Laws",
									Count = 3,
									Seconds = 6,
									Grace = 1.8,
									Hits = 1,
									Pool = LAWS,
								}),
								Rest = 1.5,
								Openers = table.freeze({ "IronDock", "ScalesOfLaw" }),
								Curses = table.freeze({ Every = 11, Count = 5, HpShare = 0.0005 }),
							}),
						}),
					}),
					table.freeze({
						Variant = "StormSovereign",
						Kit = "StormSovereign",
						Slash = "SkySpear",
						HpShare = 0.4,
						Phases = table.freeze({
							table.freeze({
								From = 0,
								Play = table.freeze({
									Kind = "Circuit",
									Seconds = 14,
									Grace = 1.5,
									Hits = 2,
									Stride = 1.4,
									Surge = 6,
								}),
								Rest = 1.5,
								Openers = table.freeze({ "ChargeMarks" }),
								Curses = table.freeze({ Every = 11, Count = 5, HpShare = 0.0004 }),
							}),
							table.freeze({
								From = 0.34,
								Play = table.freeze({
									Kind = "Circuit",
									Seconds = 13,
									Grace = 1.5,
									Hits = 2,
									Stride = 1.7,
									Surge = 8,
									Bent = true,
								}),
								Rest = 1.5,
								Openers = table.freeze({ "StormAnchor", "ChargeMarks" }),
								Curses = table.freeze({ Every = 11, Count = 6, HpShare = 0.0005 }),
							}),
							table.freeze({
								From = 0.67,
								Play = table.freeze({
									Kind = "Circuit",
									Seconds = 12,
									Grace = 1.5,
									Hits = 3,
									Stride = 2,
									Surge = 10,
									Bent = true,
								}),
								Rest = 1.5,
								Openers = table.freeze({ "ThunderBeast", "StormAnchor" }),
								Curses = table.freeze({ Every = 10, Count = 6, HpShare = 0.0006 }),
							}),
						}),
					}),
				}),
			}),
		}),
		-- The harder raid: twice what Shibuya pays, and half again its chances.
		Levels = {
			{
				Hp = 0.12,
				Slack = 0,
				Score = 0.5,
				Pay = { TraitCrystals = 1, Gems = 60, RaidTokens = 8 },
				Dice = {
					{ Id = "L09", Chance = 0.045 },
					{ Id = "L10", Chance = 0.045 },
				},
			},
			{
				Hp = 0.4,
				Slack = 0,
				Score = 0.75,
				Pay = { TraitCrystals = 2, Gems = 100, RaidTokens = 14 },
				Dice = {
					{ Id = "M07", Chance = 0.02 },
					{ Id = "L09", Chance = 0.065 },
					{ Id = "L10", Chance = 0.065 },
				},
			},
			{
				Hp = 1,
				Slack = 0,
				Score = 1,
				Pay = { TraitCrystals = 4, Gems = 150, RaidTokens = 20 },
				Dice = {
					{ Id = "S05", Chance = 0.015 },
					{ Id = "M07", Chance = 0.04 },
					{ Id = "L09", Chance = 0.09 },
					{ Id = "L10", Chance = 0.09 },
				},
			},
		},
	}),
}

-- Raids.List = one entry per stage, in order: a client asks for a run by this index. The last stage is the raid as written above and keeps its
-- Id (the first-clear key of Rules/Raids); Group = the raid it belongs to.
local list = {}
for _, raid in RAIDS do
	for n, level in raid.Levels do
		local entry, mod, fight =
			table.clone(raid) :: any, table.clone(raid.Modifier) :: any, table.clone(raid.Modifier.Fight) :: any
		entry.Levels = nil
		entry.Group, entry.Level, entry.Of = raid.Id, n, #raid.Levels
		entry.Id = if n == #raid.Levels then raid.Id else raid.Id .. n
		fight.Hp *= level.Hp
		if level.Guests == false then
			fight.Guests = nil
		end
		if fight.Phases and level.Slack > 0 then
			local phases = table.clone(fight.Phases)
			for i, phase in phases do
				phases[i] = table.clone(phase)
				phases[i].Warn += level.Slack
			end
			fight.Phases = phases
		end
		if fight.Score then
			fight.Score = table.clone(fight.Score)
			fight.Score.Need, fight.Score.Step = fight.Score.Need * level.Score, fight.Score.Step * level.Score
		end
		mod.Fight = fight
		entry.Modifier = mod
		entry.Pay, entry.Dice = level.Pay, level.Dice
		table.insert(list, entry)
	end
end
Raids.List = table.freeze(list)

return table.freeze(Raids)
