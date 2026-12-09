-- Asks the player once per session to opt in to this experience's out-of-game notifications, right after the guided start is
-- over (Meta.Tutorial is nil) so it never interrupts the first run. The platform decides whether the prompt can show at all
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
	NetClient.Meta:Connect(function(meta)
		if asked or type(meta) ~= "table" or meta.Tutorial ~= nil then
			return
		end
		asked = true
		task.delay(DELAY_SECONDS, ask)
	end)
end

return NotificationPrompt
