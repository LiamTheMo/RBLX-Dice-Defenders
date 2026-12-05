local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Tutorial = require(script.Parent.Parent.Rules.Tutorial)
local MatchService = require(script.Parent.MatchService)
local ProfileService = require(script.Parent.ProfileService)

local TutorialService = {}
local rng = Random.new()

local function handle(player: Player, action: string, dieId: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if not profile then
		return false, "NotLoaded"
	end
	local ok, code, result
	if action == "Roll" or action == "RollAll" then
		ok, code, result = (if action == "Roll" then Tutorial.Roll else Tutorial.RollAll)(profile, rng)
	elseif action == "Skip" then
		ok, code = Tutorial.Skip(profile)
	elseif action == "End" then
		if not Tutorial.CanFinish(profile) then
			return false, "WrongTutorialStep"
		end
		ok, code = MatchService.FinishTutorial(player)
		if ok then
			Tutorial.Finish(profile)
		end
	elseif action == "Continue" then
		ok, code = Tutorial.Finish(profile), "WrongTutorialStep"
		if ok then
			code = nil
		end
	else
		return false, "WrongTutorialStep"
	end
	if ok then
		if action == "Roll" or action == "RollAll" then
			Analytics.Onboarding(player, Analytics.Onboard.FirstRoll)
			if profile.Tutorial and profile.Tutorial.Stage == "Play" then
				Analytics.Onboarding(player, Analytics.Onboard.StarterDiceDone)
			end
		elseif action == "End" or action == "Continue" then
			Analytics.TutorialRewardReady(player, profile)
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
