-- LoadQueue: a load that never answers holds only its own worker, and a failed one is tried again.
local LoadQueue = require(game:GetService("ReplicatedStorage").Shared.LoadQueue)
local threads = {}
task = {
	spawn = function(fn, ...)
		local thread = coroutine.create(fn)
		table.insert(threads, thread)
		assert(coroutine.resume(thread, ...))
		return thread
	end,
	wait = function()
		coroutine.yield()
	end,
}

local loaded, tries, most, running = {}, {}, 0, 0
local finished = false
local hang = true
task.spawn(function()
	LoadQueue.Run({ "slow", "a", "bad", "never", "b", "c" }, 2, 3, function(item, attempt)
		tries[item] = attempt
		running += 1
		most = math.max(most, running)
		while item == "slow" and hang do
			coroutine.yield()
		end
		running -= 1
		if item == "never" or (item == "bad" and attempt == 1) then
			error("not served")
		end
		loaded[item] = true
		return true
	end)
	finished = true
end)
local function run(steps)
	for _ = 1, steps do
		for _, thread in table.clone(threads) do
			if coroutine.status(thread) == "suspended" then
				assert(coroutine.resume(thread))
			end
		end
	end
end
run(20)
assert(loaded.a and loaded.b and loaded.c and loaded.bad, "one stuck load must not hold back the others")
assert(tries.bad == 2 and tries.never == 3, "a failed load is tried again, up to the limit")
assert(not finished and not loaded.slow, "Run waits for the stuck one")
hang = false
run(5)
assert(finished and loaded.slow and most <= 2, "never more loads at once than workers")
print("loadqueue.spec ok")
