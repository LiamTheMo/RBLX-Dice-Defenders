local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Tutorial = require(script.Parent.Parent.Rules.Tutorial)
local ProfileService = require(script.Parent.ProfileService)

-- The client's side of the guide: the starter rolls, "I looked at a die" and SKIP. Every other step is driven by what the
-- player really does (the run, the quest claim, a roll, the goal wave) in MatchService.
local TutorialService = {}
local rng = Random.new()

local function handle(player: Player, action: string, _dieId: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if not profile then
		return false, "NotLoaded"
	end
	local ok, code, result
	if action == "Roll" or action == "RollAll" then
		ok, code, result = (if action == "Roll" then Tutorial.Roll else Tutorial.RollAll)(profile, rng)
	elseif action == "Skip" then
		ok, code = Tutorial.Skip(profile)
	elseif action == "Equipped" then
		ok, code = Tutorial.Equipped(profile), "WrongTutorialStep"
		if ok then
			code = nil
			Analytics.Onboarding(player, Analytics.Onboard.BagOpened)
		end
	else
		return false, "WrongTutorialStep"
	end
	if ok then
		if action == "Roll" or action == "RollAll" then
			Analytics.Onboarding(player, Analytics.Onboard.FirstRoll)
			if profile.Tutorial and profile.Tutorial.Stage ~= "Roll" then -- the last starter roll
				Analytics.Onboarding(player, Analytics.Onboard.RollDone)
			end
		end
		ProfileService.MarkChanged(player)
		if result then
			Net.Fire("RollResult", player, result)
		end
		task.spawn(ProfileService.SaveNow, player)
	end
	return ok, code
end

function TutorialService.Init()
	Net.Handle("TutorialAction", handle)
end

return TutorialService
