-- A number that scrolls to its target instead of jumping (HUD gold / gems / XP). Pure: no services, the caller passes `now`
-- and steps it each frame. Display only: the target is always the server's value.
--   Scroller.new(eps, linear?)  eps = how close counts as arrived (0.5 for whole numbers, ~0.002 for a level fraction).
--                            linear = seconds a rise takes at a steady speed (the XP bar fills slowly instead of easing in fast)
--   :Set(value, now)         the server value changed. A drop (spending) scrolls down quickly; a rise waits a moment for the
--                            reward icons that pay it (:Expect) and otherwise scrolls up at a gentle pace
--   :Expect(count, now)      `count` reward icons are about to land for this number: a rise is held back and handed out in
--                            equal parts as they arrive, so the number climbs at the rate the icons are collected
--   :Arrive()                one expected icon landed
--   :Finish()                the fly-in is over: whatever is still held back is released
--   :Hold(on, now)           true while the player cannot see the number move (the results screen): a rise waits, so the
--                            climb plays when the icons fly in or the lobby shows, not behind the screen
--   :Step(dt, now) -> number the displayed value (a float)
local Scroller = {}
Scroller.__index = Scroller

Scroller.RATE_DOWN = 14 -- spending: ~0.25 s to settle
Scroller.RATE_FLY = 12 -- each landed icon: the number catches up within about 0.3 s
Scroller.RATE_UP = 5 -- a rise nothing paid for: about a second
Scroller.GRACE = 0.5 -- seconds a rise waits for its icons (they may be announced just after the value)
Scroller.EXPECT_TTL = 3 -- seconds an announced fly-in may wait for its value to arrive

function Scroller.new(eps: number?, linear: number?)
	return setmetatable({
		linear = linear,
		speed = 0,
		shown = nil,
		goal = nil,
		target = nil,
		rate = Scroller.RATE_UP,
		eps = eps or 0.5,
		expected = 0,
		owed = 0, -- icons that landed before the value they pay arrived
		expectUntil = 0,
		waitUntil = nil,
	}, Scroller)
end

local function release(self)
	local part = (self.target - self.goal) / self.expected
	self.goal += part
	self.expected -= 1
	self.rate = Scroller.RATE_FLY
	if self.expected <= 0 then
		self.expected, self.goal = 0, self.target
	end
end

function Scroller:Set(value: number, now: number)
	if self.shown == nil then
		self.shown, self.goal, self.target = value, value, value
		return
	end
	self.target = value
	if value < self.goal then -- spending: drop, and forget any fly-in that was holding a rise
		self.goal, self.expected, self.owed, self.waitUntil, self.rate = value, 0, 0, nil, Scroller.RATE_DOWN
	elseif value > self.goal then
		if self.expected > 0 and now <= self.expectUntil then
			self.waitUntil = nil -- held: the icons hand it out
			for _ = 1, math.min(self.owed, self.expected) do
				release(self)
			end
			self.owed = 0
		else
			self.waitUntil = now + Scroller.GRACE
		end
	end
end

function Scroller:Expect(count: number, now: number)
	if self.shown == nil or count <= 0 then
		return
	end
	self.expected += count
	self.expectUntil = now + Scroller.EXPECT_TTL
	self.waitUntil = nil -- a rise already waiting for icons now has them
end

function Scroller:Arrive()
	if self.expected <= 0 then
		return
	end
	if self.target > self.goal then
		release(self)
	else
		self.owed += 1 -- the value has not arrived yet: pay this icon when it does
	end
end

function Scroller:Hold(on: boolean, now: number)
	self.held = on
	if not on and self.target and self.target > self.goal and self.expected <= 0 then
		self.waitUntil = now + Scroller.GRACE -- the lobby is back: let any reward icons announce themselves, then climb
	end
end

function Scroller:Finish()
	self.expected, self.owed, self.waitUntil = 0, 0, nil
	if self.target and self.target > self.goal then
		self.goal, self.rate = self.target, Scroller.RATE_FLY
	end
end

function Scroller:Step(dt: number, now: number): number?
	if self.shown == nil then
		return nil
	end
	if self.expected > 0 and now > self.expectUntil + 4 then
		self:Finish() -- the icons never came: do not hold the number back forever
	end
	if self.waitUntil and now >= self.waitUntil and not self.held then
		self.waitUntil = nil
		self.goal, self.rate = self.target, Scroller.RATE_UP
	end
	local gap = self.goal - self.shown
	if math.abs(gap) < self.eps then
		self.shown, self.speed = self.goal, 0
	elseif self.linear and gap > 0 then -- a rise: constant speed, the biggest gap seen so far taking `linear` seconds
		self.speed = math.max(self.speed, gap / self.linear)
		self.shown += math.min(gap, self.speed * dt)
	else
		self.shown += gap * (1 - math.exp(-self.rate * dt))
	end
	return self.shown
end

return Scroller
