-- Pure helpers for the admin panel's Roll Animation section.
local Logic = {}

-- "S01_1" -> "XS01"; unique, sorted.
function Logic.DieIds(names)
	local seen, ids = {}, {}
	for _, name in names do
		local id = string.match(name, "^(.-)_%d+$")
		if id and not seen[id] then
			seen[id] = true
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- Wraps 1..n by step (n == 0 returns 0).
function Logic.Cycle(i, n, step)
	if n <= 0 then
		return 0
	end
	return (i - 1 + step) % n + 1
end

-- Shot 0 = start at the beginning.
function Logic.Shot(shot, shotCount)
	return if shot >= 1 and shot <= shotCount then shot else nil
end

return Logic
