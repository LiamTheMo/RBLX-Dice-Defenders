-- Shared registry of re-firable die timers (used by XL10 Prism). A group that adds a timer ability registers it here:
--   TimerRegistry.<key> = function(die, ab, now): boolean
-- The function restarts that die's own timer so it fires on its next check and then waits a full period again (exactly
-- what a normal expiry does), and returns false to refuse (a lock such as Eclipse's 10 s gap, a cap, nothing to fire).
-- `ab` is the die's config at its class. A timer ability that is not registered here is never re-fired. Prism and
-- Doomsday must not register. Registered by Rules/NewDice/Legendaries: detonate, pull, rift, wyrmfire, mint, surge (die.nextAt keys).
-- Still to register by the group that owns it: eclipse (it keeps its clock in die.eclNext and has its own lock).
local TimerRegistry = {}

return TimerRegistry
