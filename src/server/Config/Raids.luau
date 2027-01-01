-- Raids (docs/GROWTH_PLAN.md "Raid mode"). A raid is one long fight against its boss, for one or two players, on its own map; its
-- Modifier holds the Match fields (Rules/Match.SetModifier: Lives, BossVariant, Fight, Burn). Stage names the stage whose pay it shares, Unlock
-- what opens it (Shared/UnlockDefs). Pay is flat on purpose: no HP
-- term, no per-wave term. Every number is *tune*. Rules/Raids owns the cleared key (profile.Challenges "R_<id>", opens the next stage); a raid may be played any time, any number of times.
local Balance = require(script.Parent.Balance)

local Raids = {}

local LAWS = { "NoMerge", "NoSummon", "Merge", "Summon", "Row" } -- Shared/RaidRules.Laws
if Balance.Tap.On then
	table.insert(LAWS, "NoTap")
	table.insert(LAWS, "Tap")
end
table.freeze(LAWS)

-- Levels = the raid's stages, easiest first; the last one is the fight as written. Hp, Score = times its health / its points per round; Slack = seconds
-- longer a marked cell shows; Guests = false: no World 4 boss visits. Pay = what every clear pays ({ min, max } = a random amount between the two). Raid
-- Tokens (profile.RaidTokens) come from raids only. Dice (Balance.RaidDice, rarest first: the menu's order) roll once each per clear and
-- come from nowhere else, besides a Mythic in each raid bundle (Config/Shop); their evolution items are sold for tokens (Config/Market).
-- Every Odyssey stage also rolls Items = { { Id, Chance } } once per clear: the Exclusive Shard.
-- The bosses of the two Odysseys of Legends of Uruk: what they do between two rides. lineup() gives each his share of the health and his stops.
local URUK = {
	HUMBABA = table.freeze({
		Variant = "CedarKeeper",
		Kit = "CedarKeeper",
		Slash = "CedarFist",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Auras",
					Count = 2,
					Seconds = 13,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 12,
					Count = 6,
					HpShare = 0.0003,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Auras",
					Count = 4,
					Seconds = 13,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "SapHeart" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
		}),
	}),
	SCORPION = table.freeze({
		Variant = "ScorpionGuard",
		Kit = "ScorpionGuard",
		Slash = "TwinSting",
		Phases = table.freeze({
			table.freeze({
				Cuts = 2,
				Warn = 3.2,
				Space = 2.4,
				Shapes = table.freeze({ "Col", "Cols" }),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 12,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Cols", "Col" }),
				Rest = 1.5,
				Openers = table.freeze({ "VenomSac" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
		}),
	}),
	BULL = table.freeze({
		Variant = "HeavenBull",
		Kit = "HeavenBull",
		Slash = "HoofQuake",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Charge",
					Seconds = 13,
					Grace = 1.5,
					Share = 0.7,
					Stride = 1.5,
					Surge = 7,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Charge",
					Seconds = 11,
					Grace = 1.5,
					Share = 1,
					Stride = 2.1,
					Surge = 10,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "HeavenChain", "StarFall" }),
				Curses = table.freeze({
					Every = 10,
					Count = 7,
					HpShare = 0.0006,
				}),
			}),
		}),
	}),
	GILGA = table.freeze({
		Variant = "Gilgamesh",
		Kit = "Gilgamesh",
		Slash = "Rampart",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Scales",
					Seconds = 14,
					Grace = 1.5,
					Hits = 2,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Row", "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "CedarAxe" }),
				Curses = table.freeze({
					Every = 11,
					Count = 7,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Scales",
					Seconds = 12,
					Grace = 1.5,
					Hits = 3,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "CityGate", "CedarAxe" }),
				Curses = table.freeze({
					Every = 10,
					Count = 7,
					HpShare = 0.0006,
				}),
			}),
		}),
	}),
	ENKIRU = table.freeze({
		Variant = "Enkidu",
		Kit = "Enkidu",
		Slash = "TwinFists",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Herd",
					Count = 2,
					Seconds = 14,
					Every = 3.5,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 12,
					Count = 5,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Herd",
					Count = 3,
					Seconds = 15,
					Every = 3,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "WildHerd" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "WakingMountain", "WildHerd" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
		}),
	}),
	ASHTARA = table.freeze({
		Variant = "Ishtar",
		Kit = "Ishtar",
		Slash = "VeilDance",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Twins",
					Count = 2,
					Seconds = 14,
					Grace = 1.5,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Twins",
					Count = 3,
					Seconds = 14,
					Grace = 1.5,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "FallingStars" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Cuts = 4,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Row", "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "MorningStar", "FallingStars" }),
				Curses = table.freeze({
					Every = 10,
					Count = 7,
					HpShare = 0.0006,
				}),
			}),
		}),
	}),
	BOATMAN = table.freeze({
		Variant = "BlackFerryman",
		Kit = "BlackFerryman",
		Slash = "BlackWave",
		Phases = table.freeze({
			table.freeze({
				Cuts = 2,
				Warn = 3.2,
				Space = 2.4,
				Shapes = table.freeze({ "Row" }),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 12,
					Count = 5,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Row", "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "DrownedLantern" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
		}),
	}),
	-- Taken by the black water: a blow of theirs taints a clean die (Balance.TaintMul until it is merged) and takes a pip of a tainted one.
	DROWNED_GILGA = table.freeze({
		Variant = "GilgameshDrowned",
		Kit = "GilgameshDrowned",
		Slash = "SunkenWall",
		Water = true,
		Phases = table.freeze({
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Row", "Col" }),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Scales",
					Seconds = 14,
					Grace = 1.5,
					Hits = 2,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "TarAxe" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Cuts = 4,
				Warn = 2.6,
				Space = 2,
				Shapes = table.freeze({ "Row", "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "SunkenGate", "TarAxe" }),
				Curses = table.freeze({
					Every = 11,
					Count = 7,
					HpShare = 0.0005,
				}),
			}),
		}),
	}),
	DROWNED_ASHTARA = table.freeze({
		Variant = "IshtarDrowned",
		Kit = "IshtarDrowned",
		Slash = "Undertow",
		Water = true,
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Flood",
					Rows = 2,
					Seconds = 14,
					Shift = 6,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Flood",
					Rows = 2,
					Seconds = 13,
					Shift = 4,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "DrownedStars" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Cuts = 4,
				Warn = 2.8,
				Space = 2,
				Shapes = table.freeze({ "Row", "Cross" }),
				Rest = 1.5,
				Openers = table.freeze({ "PaleStar" }),
				Curses = table.freeze({
					Every = 11,
					Count = 7,
					HpShare = 0.0005,
				}),
			}),
		}),
	}),
	ERESHKA = table.freeze({
		Variant = "Ereshkigal",
		Kit = "Ereshkigal",
		Slash = "KeyTurn",
		Phases = table.freeze({
			table.freeze({
				Play = table.freeze({
					Kind = "Gates",
					Count = 3,
					Seconds = 6,
					Grace = 1.2,
					Hits = 2,
				}),
				Rest = 1.5,
				Curses = table.freeze({
					Every = 11,
					Count = 5,
					HpShare = 0.0004,
				}),
			}),
			table.freeze({
				Cuts = 3,
				Warn = 2.8,
				Space = 2.2,
				Shapes = table.freeze({ "Col", "Cols" }),
				Rest = 1.5,
				Openers = table.freeze({ "AshWings" }),
				Curses = table.freeze({
					Every = 11,
					Count = 6,
					HpShare = 0.0005,
				}),
			}),
			table.freeze({
				Play = table.freeze({
					Kind = "Gates",
					Count = 4,
					Seconds = 5.5,
					Grace = 1,
					Hits = 2,
				}),
				Rest = 1.5,
				Openers = table.freeze({ "GateLock", "AshWings" }),
				Curses = table.freeze({
					Every = 10,
					Count = 6,
					HpShare = 0.0006,
				}),
			}),
		}),
	}),
}

-- { { boss, share of the raid's health, stops } }: he is fought at each of his stops for an equal part of his health; the more stops, the finer
-- his phases are cut (fewer stops than phases: his later phases count).
local function lineup(rows: { any })
	local bosses = {}
	for i, row in rows do
		local boss, share, stops = table.clone(row[1]), row[2], row[3]
		local phases = {}
		for n, stop in stops do
			local phase = table.clone(boss.Phases[math.ceil(n * #boss.Phases / #stops)])
			phase.From, phase.Stop = (n - 1) / #stops, stop
			phases[n] = table.freeze(phase)
		end
		boss.HpShare, boss.Phases = share, table.freeze(phases)
		bosses[i] = table.freeze(boss)
	end
	return table.freeze(bosses)
end

local RAIDS = {
	table.freeze({
		Id = "CrimsonSiege", -- the first raid's id, kept
		Name = "SHIBUYA",
		Desc = "One long fight with the Hex Emperor. Move your dice out of his red cuts, then your dice hit harder while he reels.",
		World = 1, -- the run's enemies, HP and stage rules
		Map = 5, -- its own street (Shared/Worlds.RaidMaps, ReplicatedStorage.Maps.World5)
		Stage = 3, -- World 1 stage 3; his whole health pays Stages.FightWaves waves
		Unlock = "URaids", -- both players need it
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "HexEmperor",
			-- One long boss fight instead of waves (Rules/RaidFight).
			Fight = table.freeze({
				Kit = "HexEmperor", -- Shared/BossKits: where the openers and the slash come from
				-- 2026-12-24 sim (merging, dodging, tapping bots at one action per 0.9 s): a maxed Mythic / Secret duo clears in 6 to 8 minutes,
				-- one alone mostly falls 20% short, five Secrets need 3.
				Hp = 3e9, -- 2026-12-31: 3.25e9 while players could hit him (Shared/TapConfig); bots win as often as before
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
			-- Bots (2026-12-30): Epics win stage 1 now and then, one Legendary among them mostly; Legendaries reach stage 2, Mythics win it; stage 3
			-- is his whole health.
			{
				Hp = 0.008,
				Slack = 2,
				Guests = false,
				Pay = { Gems = 150, RaidTokens = 4 },
				Dice = {
					{ Id = "L12", Chance = 0.03 },
					{ Id = "L13", Chance = 0.03 },
				},
			},
			{
				Hp = 0.06,
				Slack = 1,
				Pay = { Gems = 400, RaidTokens = 7 },
				Dice = {
					{ Id = "M09", Chance = 0.012 },
					{ Id = "L12", Chance = 0.045 },
					{ Id = "L13", Chance = 0.045 },
				},
			},
			{
				Hp = 1,
				Slack = 0,
				Pay = { Gems = 1000, RaidTokens = 10 },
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
		Unlock = "UCulling",
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "HighRoller",
			Fight = table.freeze({
				Hp = 4.2e9, -- of all three together (2026-12-31: 4.55e9 while players could hit them)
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
			-- Bots (2026-12-30): good Epics win stage 1 more often than not, Legendaries always; Mythics win stage 2.
			{
				Hp = 0.035,
				Slack = 0,
				Score = 0.3,
				Pay = { Gems = 300, RaidTokens = 8 },
				Dice = {
					{ Id = "L09", Chance = 0.045 },
					{ Id = "L10", Chance = 0.045 },
				},
			},
			{
				Hp = 0.2,
				Slack = 0,
				Score = 0.75,
				Pay = { Gems = 800, RaidTokens = 14 },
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
				Pay = { Gems = 2000, RaidTokens = 20 },
				Dice = {
					{ Id = "S05", Chance = 0.015 },
					{ Id = "M07", Chance = 0.04 },
					{ Id = "L09", Chance = 0.09 },
					{ Id = "L10", Chance = 0.09 },
				},
			},
		},
	}),
	-- ODYSSEY (docs/EVENT_URUK.md): a mode of its own for the player, with its own page, island and unlock; it runs on the raids' engine. Mode names it.
	-- The two journeys of Legends of Uruk pay Lapis and drop the three Secrets its banner does not have.
	table.freeze({
		Id = "Walls",
		Name = "WALLS OF URUK",
		Desc = "Your board is a war wagon. Every stop has new roads: keep your best dice beside the boss.",
		Mode = "Odyssey",
		Feature = "EventUruk", -- Shared/FeatureLocks, instead of Raids
		World = 1,
		Map = 7, -- the city wall (Shared/Worlds.RaidMaps, ReplicatedStorage.Maps.World7)
		Stage = 3,
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "CedarKeeper",
			Fight = table.freeze({
				-- Only event dice may join the lent deck (Shared/OdysseyDeck), so the stages follow the event. Bots, 2026-12-30: the lent dice alone clear
				-- stage 1 in 1.5 minutes; the first event Mythic opens stage 2; two Mythics and two Legendaries at half level win stage 3.
				Hp = 4.2e9, -- of all his bosses together
				CoopHpMul = 1.8,
				PctMul = 0.1,
				Seconds = 780,
				Gap = 7.5, -- 2 s to see him fall, then the ride
				SoloDist = 32,
				First = 2.5,
				Open = 6,
				OpenMul = 2,
				Swap = true,
				Mp = table.freeze({ Base = 28, Step = 3.5 }),
				Looks = table.freeze({ Grunt = "R3N1", Runner = "R3N1", Brute = "R3E1" }), -- Clay Soldier, Bronze Ram
				Travel = table.freeze({ Kind = "Wagon", Ride = 5.5, Pick = 14, Warn = 2.5, Hops = 1, Turn = 16 }),
				Bosses = lineup({ { URUK.HUMBABA, 1, { "Forest" } } }), -- every stage has its own
			}),
		}),
		Levels = {
			{
				Hp = 0.0083,
				Slack = 0,
				Pay = { Lapis = { 40, 60 }, Gems = 100 },
				Dice = {},
				Bosses = lineup({
					{ URUK.HUMBABA, 0.45, { "Forest", "Market" } },
					{ URUK.ENKIRU, 0.55, { "Fields", "Gate" } },
				}),
			},
			{
				Hp = 0.035,
				Slack = 0,
				Pay = { Lapis = { 90, 110 }, Gems = 250 },
				Dice = { { Id = "S10", Chance = 0.003 } },
				Bosses = lineup({
					{ URUK.SCORPION, 0.3, { "Forest", "Market" } },
					{ URUK.BULL, 0.35, { "Fields", "Gate" } },
					{ URUK.ENKIRU, 0.35, { "Market", "Temple" } },
				}),
			},
			{
				Hp = 0.11,
				Slack = 0,
				Pay = { Lapis = { 140, 160 }, Gems = 600 },
				Dice = { { Id = "S10", Chance = 0.01 } },
				Bosses = lineup({
					{ URUK.ENKIRU, 0.3, { "Forest", "Market" } },
					{ URUK.ASHTARA, 0.33, { "Fields", "Gate" } },
					{ URUK.GILGA, 0.37, { "Temple", "Temple", "Temple" } },
				}),
			},
		},
	}),
	table.freeze({
		Id = "Flood",
		Name = "THE BLACK FLOOD",
		Desc = "Your board sinks from gate to gate. Every gate is a deal, and every merge bails water out.",
		Mode = "Odyssey",
		Feature = "EventUruk",
		World = 1,
		Map = 8, -- the river below (ReplicatedStorage.Maps.World8)
		Stage = 3,
		Modifier = table.freeze({
			Lives = 3,
			BossVariant = "BlackFerryman",
			Fight = table.freeze({
				Hp = 4.4e9, -- of all his bosses together
				CoopHpMul = 1.8,
				PctMul = 0.1,
				Seconds = 780,
				Gap = 7.5, -- 2 s to see him fall, then the ride
				SoloDist = 32,
				First = 2.5,
				Open = 6,
				OpenMul = 2,
				Swap = true,
				Mp = table.freeze({ Base = 28, Step = 3.5 }),
				Looks = table.freeze({ Grunt = "R4N1", Runner = "R4N1", Brute = "R4E1" }), -- Drowned Guard, River Hulk
				Travel = table.freeze({
					Kind = "Barge",
					Ride = 5.5,
					Pick = 14,
					Warn = 2.5,
					Hops = 1,
					-- Rise = share of the board's height a second at the first gate, times gate ^ Grow; Merge = share a merge bails; After = where the water
					-- stands once it has cost a life
					Water = table.freeze({ Rise = 0.014, Grow = 0.3, Merge = 0.05, After = 0.5 }),
				}),
				Bosses = lineup({ { URUK.BOATMAN, 1, { "Street" } } }), -- every stage has its own
			}),
		}),
		Levels = {
			{
				Hp = 0.0042,
				Slack = 0,
				Pay = { Lapis = { 70, 90 }, Gems = 100 },
				Dice = {},
				Bosses = lineup({
					{ URUK.BOATMAN, 0.5, { "Street", "Canal" } },
					{ URUK.DROWNED_ASHTARA, 0.5, { "Lamps", "Street" } },
				}),
			},
			{
				Hp = 0.032,
				Slack = 0,
				Pay = { Lapis = { 120, 140 }, Gems = 250 },
				Dice = { { Id = "S11", Chance = 0.003 }, { Id = "S09", Chance = 0.003 } },
				Bosses = lineup({
					{ URUK.BOATMAN, 0.25, { "Street" } },
					{ URUK.DROWNED_ASHTARA, 0.35, { "Canal", "Lamps" } },
					{ URUK.ERESHKA, 0.4, { "Street", "Hall" } },
				}),
			},
			{
				Hp = 0.2,
				Slack = 0,
				Pay = { Lapis = { 170, 190 }, Gems = 600 },
				Dice = { { Id = "S11", Chance = 0.01 }, { Id = "S09", Chance = 0.01 } },
				Bosses = lineup({
					{ URUK.DROWNED_GILGA, 0.3, { "Street", "Canal" } },
					{ URUK.DROWNED_ASHTARA, 0.3, { "Lamps", "Street" } },
					{ URUK.ERESHKA, 0.4, { "Canal", "Lamps", "Hall" } },
				}),
			},
		},
	}),
}

-- Raids.List = one entry per stage, in order: a client asks for a run by this index. The last stage is the raid as written above and keeps its
-- Id (the first-clear key of Rules/Raids); Group = the raid it belongs to.
local EVENT_ITEMS = table.freeze({ table.freeze({ Id = "TabletExclusive", Chance = Balance.ExclusiveShardChance }) })
local list = {}
for _, raid in RAIDS do
	for n, level in raid.Levels do
		local entry, mod, fight =
			table.clone(raid) :: any, table.clone(raid.Modifier) :: any, table.clone(raid.Modifier.Fight) :: any
		entry.Levels = nil
		entry.Group, entry.Level, entry.Of = raid.Id, n, #raid.Levels
		entry.Id = if n == #raid.Levels then raid.Id else raid.Id .. n
		fight.Hp *= level.Hp
		if level.Bosses then -- a stage with a line-up of its own
			fight.Bosses, mod.BossVariant = level.Bosses, level.Bosses[1].Variant
		end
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
		entry.Items = if raid.Mode == "Odyssey" then EVENT_ITEMS else nil
		table.insert(list, entry)
	end
end
Raids.List = table.freeze(list)

return table.freeze(Raids)
