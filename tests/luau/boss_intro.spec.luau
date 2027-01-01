local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Logic = require(Client.BossIntroLogic)
local Portraits = require(Client.BossPortraitSprites)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)

test("every boss of every world has a name, a line that fits, a colour and a portrait", function()
	for id, world in Worlds.Info do
		for variant in world.BossLook do
			local who = Logic.Who(variant, id)
			expect(who and who.Name and who.Color, variant .. " in world " .. id)
			if Portraits[who.Model] then -- the others are a raid boss's helpers, never announced
				expect(who.Line and #who.Line <= 32, who.Model .. " has a line of at most 32 letters")
			end
		end
	end
	for variant in Bosses.Info do
		expect(Logic.Who(variant, 1), variant .. " by its own info")
	end
	expectEq(Logic.Who("Nobody", 1), nil, "unknown")
end)

local function firstBoss(mode: string, seconds: number?)
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, if mode == "Coop" then Dice.Deck else nil)
	state.bossIntro, state.lives = seconds, 1e6
	local told, born, stood, now = nil, nil, 0, 0
	while not born and now < 600 do
		local before = state.lastNow
		now += 0.1
		Match.Step(state, now)
		if state.intro and not told then
			told = now
		end
		stood += if told and state.lastNow == before then 0.1 else 0
		for _, enemy in state.enemies do
			born = born or (enemy.kind == "Boss" and now)
		end
	end
	return told, born, stood, state
end

test("a boss is announced first and walks in when the banner is over; alone the match stands still for it", function()
	local told, born, stood, state = firstBoss("Solo", 2)
	expect(told and born and math.abs(born - told - 2) < 0.35, "two seconds later")
	expect(stood > 1.8, "nothing moved: " .. stood)
	expectEq(state.intro.N, 1, "once")
	told, born, stood = firstBoss("Coop", 2)
	expect(told and born and math.abs(born - told - 2) < 0.35, "a pair waits for the boss too")
	expect(stood < 0.3, "but plays on: " .. stood)
	told, born = firstBoss("Solo", nil)
	expect(told == nil and born, "switched off: he just comes")
end)
