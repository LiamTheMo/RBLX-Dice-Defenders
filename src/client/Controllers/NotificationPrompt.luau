-- Asks the player once per session to opt in to this experience's out-of-game notifications, in the lobby and only after a finished
-- run (never over a new player's first screen). The platform decides whether the prompt can show at all
-- (age, already opted in, asked too recently) and owns the dialog; sending notifications is a separate server step.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")

local NetClient = require(script.Parent.NetClient)

local NotificationPrompt = {}

local DELAY_SECONDS = 4 -- lets the lobby settle after the last results window
local asked = false

local function ask()
	local ok, can = pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
	if ok and can then
		pcall(ExperienceNotificationService.PromptOptIn, ExperienceNotificationService)
	end
end

function NotificationPrompt.Start()
	NetClient.State:Connect(function(snap)
		if asked or (snap.Phase ~= "Lobby" and snap.Phase ~= "Ended") or (snap.RunsPlayed or 0) < 1 then
			return
		end
		asked = true
		task.delay(DELAY_SECONDS, ask)
	end)
end

return NotificationPrompt
