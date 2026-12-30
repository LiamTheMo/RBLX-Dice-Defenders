-- The lent deck of an Odyssey run: Shared/OdysseyDeck and Rules/Raids.Fighter.
local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local OdysseyDeck = require(Shared.OdysseyDeck)
local Display = require(Shared.Display)
local Config = require(Server.Config.Raids)
local Dice = require(Server.Config.Dice)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Raids = require(Server.Rules.Raids)
local Unlocks = require(Server.Rules.Unlocks)

local walls
for index, raid in Config.List do
	walls = walls or (if raid.Mode == "Odyssey" then index else nil)
end

local function ids(rows)
	local out = {}
	for i, row in rows do
		out[i] = row.Id .. (if row.Loan then "" else "!")
	end
	return table.concat(out, ",")
end

test("open to a brand-new player, stage by stage", function()
	local p = ProfileSchema.Default()
	expect(not Raids.Locked(p, walls) and Raids.Locked(p, walls + 1), "stage 1 only")
	expectEq(Raids.View(p)[walls].Need, nil, "nothing to reach first")
	expect(next(Unlocks.Locked(p)) ~= nil, "the other modes keep their gates")
end)

test("the loaners fill every slot without an event die, the strongest first", function()
	expectEq(ids(OdysseyDeck.Fill({ "C01", "S01", "M01", "R01", "E01" })), "L08,L05,L03,E11,E01")
	expectEq(ids(OdysseyDeck.Fill(nil)), "L08,L05,L03,E11,E01", "no deck yet")
	expectEq(
		ids(OdysseyDeck.Fill({ "S02", "S12", "M01", "C21", "L08" })),
		"L08,S12!,L05,C21!,L03",
		"event dice keep their slot"
	)
	for id in OdysseyDeck.Event do
		expect(Dice.Types[id] and Display.Dice[id], id .. " exists")
		expect(not table.find(OdysseyDeck.Loaners, id), id .. " is not lent: it would be there twice")
	end
end)

test("the fighter keeps an event die's own power and nothing else of the account", function()
	local p = ProfileSchema.Default()
	p.Dice.S12 = { Level = 5, Copies = 2, Evo = 1, Trait = "Sharp3", ShinyOff = true }
	p.Dice.C21 = { Level = 1, Copies = 0 }
	p.Dice.L08 = { Level = 9, Copies = 0, Trait = "Sharp3", Mas = 2 }
	p.Deck = { "L08", "S12", "C21", "C01", "C02" }
	local f = Raids.Fighter(p, Raids.Find(walls))
	expectEq(table.concat(f.Deck, ","), "L08,S12,C21,L05,L03")
	expect(
		f.Dice.S12.Level == 5 and f.Dice.S12.Evo == 1 and f.Dice.S12.Trait == "Sharp3" and f.Dice.S12.ShinyOff,
		"its own"
	)
	expectEq(f.Dice.C21.Level, OdysseyDeck.Level, "raised to the loaners' level")
	expect(
		f.Dice.L08.Level == OdysseyDeck.Level and f.Dice.L08.Trait == nil and f.Dice.L08.Mas == nil,
		"a loaner, though owned"
	)
	expect(
		p.Dice.C21.Level == 1 and p.Dice.L08.Level == 9 and p.Deck[1] == "L08" and p.Deck[4] == "C01",
		"the save is untouched"
	)
	expect(
		Raids.Fighter(p, Raids.Find(1)) == p and Raids.Fighter(p, nil) == p,
		"a raid and a Story run take the profile itself"
	)
end)
