-- Scroller: HUD numbers scroll to the server value; spending drops fast, rewards climb with the icons that land.

local Scroller = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Scroller)

local function run(s, from, to, dt)
	local now = from
	while now < to do
		s:Step(dt, now)
		now += dt
	end
	return now
end

test("the first value snaps, a rise nothing paid for scrolls up after a short wait", function()
	local s = Scroller.new()
	s:Set(5000, 0)
	expectEq(s:Step(0.016, 0), 5000, "first value snaps")
	s:Set(5392, 1)
	expectEq(s:Step(0.016, 1.1), 5000, "waits for icons that may follow")
	local now = run(s, 1.1, 1.7, 0.016)
	expect(s.shown > 5000 and s.shown < 5392, "scrolling up")
	run(s, now, 5, 0.016)
	expectEq(s.shown, 5392, "arrived")
end)

test("spending scrolls down quickly and cancels a held fly-in", function()
	local s = Scroller.new()
	s:Set(1000, 0)
	s:Expect(4, 0)
	s:Set(1500, 0)
	s:Set(700, 0.1)
	local now = run(s, 0.1, 0.6, 0.016)
	expectEq(s.expected, 0, "fly-in forgotten")
	expect(s.shown < 760, "down fast: " .. s.shown)
	run(s, now, 2, 0.016)
	expectEq(s.shown, 700, "arrived")
end)

test("announced icons hold the number back and hand it out one landing at a time", function()
	local s = Scroller.new()
	s:Set(1000, 0)
	s:Expect(4, 0)
	s:Set(1400, 0.05)
	local now = run(s, 0.05, 1, 0.016)
	expectEq(s.shown, 1000, "held while the icons fly")
	for i = 1, 4 do
		s:Arrive()
		now = run(s, now, now + 0.6, 0.016)
		expectEq(math.floor(s.shown + 0.5), 1000 + 100 * i, "after landing " .. i)
	end
end)

test("an icon that lands before the value arrives is paid when it does; Finish releases the rest", function()
	local s = Scroller.new()
	s:Set(0, 0)
	s:Expect(2, 0)
	s:Arrive() -- value not here yet
	s:Set(200, 0.2)
	run(s, 0.2, 1, 0.016)
	expectEq(math.floor(s.shown + 0.5), 100, "the early icon paid half")
	s:Finish()
	run(s, 1, 2, 0.016)
	expectEq(s.shown, 200, "finish releases the rest")
end)

test("a fractional scroller (XP progress) settles on its target", function()
	local s = Scroller.new(0.002)
	s:Set(1.2, 0)
	s:Set(2.1, 1)
	run(s, 1, 8, 0.016)
	expect(math.abs(s.shown - 2.1) < 1e-9, "settled exactly")
end)

test(
	"linear mode (the XP bar): a rise moves at a steady speed, no fast start, and takes about `linear` seconds",
	function()
		local s = Scroller.new(0.002, 3)
		s:Set(0.2, 0)
		s:Step(0.016, 0)
		s:Set(0.8, 1)
		local now = run(s, 1, 1.5, 0.016) -- the grace wait
		local at1 = s:Step(0.016, 2.0)
		local at2 = s:Step(0.016, 2.016)
		expect(at1 < 0.8 and at1 > 0.2, "still rising")
		expectNear(at2 - at1, 0.6 / 3 * 0.016, 0.0005, "constant speed of gap / 3 s")
		run(s, 2.016, 5.2, 0.016)
		expectEq(s:Step(0.016, 5.3), 0.8, "arrived within about three seconds of starting")
	end
)

test("held (results screen): a rise waits, then climbs one share per landing icon, steadily for the XP bar", function()
	local s = Scroller.new(0.002, 3)
	s:Set(0.2, 0)
	s:Step(0.016, 0)
	s:Hold(true, 0)
	s:Set(0.8, 1)
	run(s, 1, 6, 0.016)
	expectEq(s:Step(0.016, 6), 0.2, "nothing moves behind the results screen")
	s:Expect(3, 6)
	s:Arrive()
	run(s, 6, 6.5, 0.016)
	local first = s:Step(0.016, 6.5)
	expect(first > 0.2 and first < 0.8, "first icon: a share, not all of it")
	s:Arrive()
	s:Arrive()
	run(s, 6.5, 12, 0.016)
	expectEq(s:Step(0.016, 12), 0.8, "all three icons landed: full value")
end)

test("a hold released without icons climbs after the grace wait", function()
	local s = Scroller.new()
	s:Set(100, 0)
	s:Step(0.016, 0)
	s:Hold(true, 0)
	s:Set(150, 1)
	s:Hold(false, 2)
	expectEq(s:Step(0.016, 2.1), 100, "grace")
	run(s, 2.1, 4, 0.016)
	expectEq(s:Step(0.016, 4), 150, "then up")
end)
