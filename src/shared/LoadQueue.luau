-- Loads many assets a few at a time: a slow one holds only its own worker, a failed one goes to the back of the queue.
--   LoadQueue.Run(items, workers, tries, load)   yields until every item is loaded or given up; load(item, attempt) -> true when loaded
local LoadQueue = {}

function LoadQueue.Run(items: { any }, workers: number, tries: number, load: (any, number) -> boolean)
	local queue = {}
	for _, item in items do
		table.insert(queue, { Item = item, Attempt = 1 })
	end
	local head, left = 1, #queue
	for _ = 1, workers do
		task.spawn(function()
			while queue[head] do
				local job = queue[head]
				head += 1
				if job.Attempt > 1 then
					task.wait(math.min(job.Attempt * 2, 30))
				end
				local ok, loaded = pcall(load, job.Item, job.Attempt)
				if (ok and loaded) or job.Attempt >= tries then
					left -= 1
				else
					job.Attempt += 1
					table.insert(queue, job)
				end
			end
		end)
	end
	while left > 0 do
		task.wait(0.1)
	end
end

return LoadQueue
