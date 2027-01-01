-- Roblox notifications sent to players who opted in (Services/NotificationService). An empty id turns that one off.
-- The id is the "Asset ID" of a notification string on Creator Hub > Engagement > Notifications. The Open Cloud key is never in
-- this repo: it is the experience secret named KEY_SECRET.
return table.freeze({
	KEY_SECRET = "NOTIFICATION_KEY",
	DayReady = "", -- "Your Day {day} reward is ready to claim!"
	DayReadyAfter = 24 * 3600, -- seconds after a Daily claim: the hour they played yesterday, not the middle of their night
})
