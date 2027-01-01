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

test("every unlock has a condition in words, and a picture", function()
	local looks = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/UnlockLooks"]
	for _, u in UnlockDefs.List do
		expect(string.sub(u.Id, 1, 1) == "U" and #u.Need > 0 and #u.Need <= 24, u.Id .. " need")
		expect((string.find(looks, "\n\t" .. u.Id .. " = {", 1, true) ~= nil) == not u.Quiet, u.Id .. " look")
	end
	for _, raid in RaidConfig.List do
		expect(if raid.Mode == "Odyssey" then raid.Unlock == nil else UnlockDefs.ById[raid.Unlock] ~= nil, raid.Id)
	end
end)

test(
	"a new player: Co-op after one run, Traits with a crystal, raids at 5 and 10, Ranger and Challenges with World 1",
	function()
		local p = ProfileSchema.Default()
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
		expect(Unlocks.MayParty(p, "Create"), "after it")
		p.TraitCrystals = 1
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
		expect(Unlocks.Open(p, "UEvolve"), "a die that can evolve")
		expect(UnlockDefs.Need({ Locked = Unlocks.Locked(p) }, "UChallenges") == nil, "nothing left to do for it")
		expectEq(UnlockDefs.Need({ Locked = Unlocks.Locked(p) }, "UGuide2"), "FINISH THE GUIDEBOOK")
	end
)

test("a level is celebrated once and pays nothing", function()
	local p = ProfileSchema.Default()
	expect(not Claims.Claim(p, "LEVELUP", NOW), "nothing new yet")
	p.Xp, p.RunsPlayed = xpFor(6), 1
	local before = wealth(p)
	expect(Claims.Claim(p, "LEVELUP", NOW), "seen")
	expectEq(wealth(p), before, "no gold, gems, crystals, items or dice")
	expectEq(p.LevelSeen, 6)
	expect(not Claims.Claim(p, "LEVELUP", NOW), "once")
	expect(not Claims.Claim(p, "UNLOCKS", NOW), "an unlock is no claim")
	expectEq(ProfileSchema.Migrate(p).LevelSeen, 6, "kept by the save")
end)

test("a save from before the locks keeps Traits and the raids, and its levels are not celebrated", function()
	local old = ProfileSchema.Default()
	old.LevelSeen = nil
	old.RunsPlayed, old.Xp = 4, xpFor(3)
	old.StagesCleared.W1S1, old.StagesCleared.W1S2 = true, true
	local p = ProfileSchema.Migrate(ProfileSchema.DeepCopy(old))
	expect(not Raids.Locked(p, 1) and not Raids.Locked(p, 4), "both raids stay open below level 5")
	expectEq(p.LevelSeen, 3, "nothing old is celebrated")
	old.StagesCleared.W1S2, old.Xp = nil, 0
	p = ProfileSchema.Migrate(old)
	expect(Unlocks.Open(p, "UTraits") and Raids.Locked(p, 1), "one run: Traits stay, the raids were not open yet")
end)

test("Next: the closest unlock or title, content first, nothing past the last title", function()
	expectEq(UnlockDefs.Next(1).Unlock, "URaids")
	expectEq(UnlockDefs.Next(3).Unlock, "URaids", "level 5 has a title too")
	expectEq(UnlockDefs.Next(3, {}).Title, "T02", "an older player who has the raids")
	expect(UnlockDefs.Next(5).Unlock ~= "UCulling", "The Culling is no unlock of its own")
	expectEq(UnlockDefs.Next(10).Title, "T04")
	expectEq(UnlockDefs.Next(50), nil)
end)

test("celebrations stay small: one line for a level, the big show only for a title", function()
	local function of(from, to, runs)
		local c = UnlockDefs.Celebrate({ LevelSeen = from, Level = to }, runs)
		return `{c.Level}/{c.Title}`
	end
	expectEq(of(1, 3, 1), "Line/nil", "first run")
	expectEq(of(3, 3, 2), "nil/nil", "no new level")
	expectEq(of(4, 5, 1), "Line/Apprentice", "never a show right after the first run")
	expectEq(of(9, 10, 9), "Show/Adept")
	expectEq(of(10, 11, 9), "Line/nil", "a plain level")
	expectEq(of(nil, 7, 9), "nil/nil", "an old save without LevelSeen")
end)
