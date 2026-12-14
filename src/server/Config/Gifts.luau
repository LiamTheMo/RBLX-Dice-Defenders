-- Global admin gifts (Rules/Gift, Services/GiftService). Server-only. *tune* marks placeholder numbers.
local Gifts = {}

-- Largest quantity one gift may carry per kind. *tune*
Gifts.Caps = table.freeze({ Gems = 100_000, Gold = 5_000_000, TraitCrystals = 1000, Items = 1000, Dice = 10 })
Gifts.GiftWindowSeconds = 60 -- a gift can be claimed only this long after it is created (the real expiry rule)
Gifts.StoreTtlSeconds = 120 -- MemoryStore entry lifetime; always longer than the window, never the rule itself
Gifts.CooldownSeconds = 30 -- between two gifts created by this server *tune*
Gifts.MaxActive = 10 -- live gifts at once, across all servers *tune*
Gifts.Ring = 50 -- claimed gift ids kept per profile (Profile.Gifts)
Gifts.PollSeconds = 10 -- each server re-reads the active list (the window is short) *tune*
Gifts.MapName = "GlobalGifts_v1"
Gifts.Topic = "GlobalGift"

return table.freeze(Gifts)
