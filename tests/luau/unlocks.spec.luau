-- What progress opens (Shared/UnlockDefs, Rules/Unlocks): each lock is held by the server, opens on its condition, is celebrated once, and an
-- older save keeps what it could already play.

local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Claims = require(Server.Rules.Claims)
local Dice = require(Server.Config.Dice)
local Progression = require(Server.Config.Progression)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RaidConfig = require(Server.Config.Raids)
local Raids = require(Server.Rules.Raids)
local TitleDefs = require(Shared.TitleDefs)
local UnlockDefs = require(Shared.UnlockDefs)
local Unlocks = require(Server.Rules.Unlocks)

local NOW = 20000 * 86400

local function xpFor(level: number): number
	local xp = 0
	for l = 1, level - 1 do
		local _, _, need = Progression.Level(xp, Progression.Account)
		xp += need
		expectEq((Progression.Level(xp, Progression.Account)), l + 1, "level " .. l)
	end
	return xp
end

local function die(rarity: string): string
	for id, d in Dice.Types do
		if d.rarity == rarity then
			return id
		end
	end
	error("no " .. rarity)
end

local function due(p): string
	return table.concat(Claims.View(p, NOW).Unlocks, ",")
end

local function wealth(p): string
	local n = 0
	for _, d in p.Dice do
		n += 1 + d.Copies
	end
	for _, count in p.Items do
		n += count
	end
	return `{p.Gold}|{p.Gems}|{p.TraitCrystals}|{p.RaidTokens}|{n}`
end

test("every unlock has a condition in words, a known title and a picture", function()
	local looks = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/UnlockLooks"]
	for _, u in UnlockDefs.List do
		expect(string.sub(u.Id, 1, 1) == "U" and #u.Need > 0 and #u.Need <= 24, u.Id .. " need")
		expect(#u.Desc > 0 and #u.Desc <= 80, u.Id .. " desc")
		expect(u.Title == nil or TitleDefs.ById[u.Title] ~= nil, u.Id .. " title")
		expect((string.find(looks, "\n\t" .. u.Id .. " = {", 1, true) ~= nil) == not u.Quiet, u.Id .. " look")
	end
	for _, raid in RaidConfig.List do
		expect(UnlockDefs.ById[raid.Unlock] ~= nil, raid.Id)
	end
end)

test(
	"a new player: Co-op after one run, Traits with a crystal, raids at 5 and 10, Ranger and Challenges with World 1",
	function()
		local p = ProfileSchema.Default()
		expectEq(due(p), "")
		for _, id in { "UCoop", "URanger", "UTraits", "UEvolve", "URaids", "UChallenges", "UCulling" } do
			expect(Claims.View(p, NOW).Locked[id], id .. " starts locked")
		end
		for _, action in { "Create", "Invite", "Search" } do
			expect(not Unlocks.MayParty(p, action), action .. " before the first run")
		end
		for _, action in { "Join", "Accept", "Decline", "Leave" } do
			expect(Unlocks.MayParty(p, action), action .. ": a friend's party is open")
		end
		p.RunsPlayed = 1
		expectEq(due(p), "UCoop")
		expect(Unlocks.MayParty(p, "Create"), "after it")
		p.TraitCrystals = 1
		expectEq(due(p), "UCoop,UTraits")
		p.TraitCrystals, p.Stats.Rerolls = 0, 1
		expect(Unlocks.Open(p, "UTraits"), "spending the first crystal locks nothing")
		p.Xp = xpFor(4)
		expect(Raids.Locked(p, 1) and Raids.View(p)[1].Need == "REACH LEVEL 5", "no raid at level 4")
		p.Xp = xpFor(5)
		expect(
			not Raids.Locked(p, 1) and Raids.View(p)[1].Need == nil and Raids.Locked(p, 2),
			"Shibuya stage 1 at level 5"
		)
		expect(Raids.Locked(p, 4), "The Culling waits")
		p.Xp = xpFor(10)
		expect(not Raids.Locked(p, 4), "for level 10")
		p.StagesCleared.W1S6 = true
		p.Dice[die("Mythic")] = { Level = 1, Copies = 0 }
		p.Claimed.GF = true
		expectEq(
			due(p),
			"UCoop,UTraits,UEvolve,URaids,UGuide2,URanger,UChallenges,UInfinite,UMythic",
			"no world and no second raid"
		)
		expect(UnlockDefs.Need({ Locked = Unlocks.Locked(p) }, "UChallenges") == nil, "nothing left to do for it")
		expectEq(UnlockDefs.Need({ Locked = Unlocks.Locked(p) }, "USecret"), "GET A SECRET DIE")
	end
)

test("a level and an unlock are celebrated once and pay nothing", function()
	local p = ProfileSchema.Default()
	expect(not Claims.Claim(p, "LEVELUP", NOW) and not Claims.Claim(p, "UNLOCKS", NOW), "nothing new yet")
	p.Xp, p.RunsPlayed = xpFor(6), 1
	local before = wealth(p)
	expect(Claims.Claim(p, "LEVELUP", NOW) and Claims.Claim(p, "UNLOCKS", NOW), "seen")
	expectEq(wealth(p), before, "no gold, gems, crystals, items or dice")
	expectEq(p.LevelSeen, 6)
	expectEq(due(p), "")
	expect(not Claims.Claim(p, "LEVELUP", NOW) and not Claims.Claim(p, "UNLOCKS", NOW), "once")
	local saved = ProfileSchema.Migrate(p)
	expect(saved.LevelSeen == 6 and due(saved) == "" and saved.Milestones.URaids, "kept by the save")
end)

test("a save from before the locks keeps Traits and the raids, and gets no shows for old progress", function()
	local old = ProfileSchema.Default()
	old.LevelSeen = nil
	old.RunsPlayed, old.Xp = 4, xpFor(3)
	old.StagesCleared.W1S1, old.StagesCleared.W1S2 = true, true
	local p = ProfileSchema.Migrate(ProfileSchema.DeepCopy(old))
	expect(not Raids.Locked(p, 1) and not Raids.Locked(p, 4), "both raids stay open below level 5")
	expect(due(p) == "" and p.LevelSeen == 3, "nothing old is celebrated")
	p.Xp = xpFor(5)
	expectEq(due(p), "", "nor what it kept, once it reaches the level")
	old.StagesCleared.W1S2, old.Xp = nil, 0
	p = ProfileSchema.Migrate(old)
	expect(Unlocks.Open(p, "UTraits") and Raids.Locked(p, 1), "one run: Traits stay, the raids were not open yet")
end)

test("Next: the closest unlock or title, content first, nothing past the last title", function()
	expectEq(UnlockDefs.Next(1).Unlock, "URaids")
	expectEq(UnlockDefs.Next(3).Unlock, "URaids", "level 5 has a title too")
	expectEq(UnlockDefs.Next(3, {}).Title, "T02", "an older player who has the raids")
	expectEq(UnlockDefs.Next(5).Title, "T03", "The Culling is no unlock of its own")
	expectEq(UnlockDefs.Next(10).Title, "T04")
	expectEq(UnlockDefs.Next(50), nil)
end)
