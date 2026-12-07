local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Tutorial = require(script.Parent.Parent.Rules.Tutorial)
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
			local stage = profile.Tutorial and profile.Tutorial.Stage
			if stage == "Play" or stage == "Gift" or stage == "Done" then -- the last roll: before the run (old order) or after it
				Analytics.Onboarding(player, Analytics.Onboard.StarterDiceDone)
				Analytics.Funnel(player, Analytics.Funnels.Tutorial, Analytics.Steps.Tutorial.RollDone)
				if stage ~= "Play" then
					Analytics.TutorialRewardReady(player, profile)
				end
			end
		elseif action == "Continue" then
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
