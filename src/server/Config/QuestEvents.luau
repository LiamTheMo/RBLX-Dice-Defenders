-- Event quests hook (docs/QUESTS_V2.md 4.5). Empty today: the Event tab shows "No event right now".
-- Entry shape: { Id = "EV_W4", From = unix, To = unix, World = 4, Quests = { { Id = "EV_W4_1", Name, Desc, Counter, Goal, Reward } } }.
-- Counters are the Config/Quests.Counters of runs played in `World`; progress would live in profile.Event = { Id, C, Claimed }.
return table.freeze({})
