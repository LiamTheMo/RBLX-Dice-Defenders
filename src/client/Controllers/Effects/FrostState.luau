--!strict
-- Client-only choices from the replicated ability and board records. No combat state is modified.
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local BossAbilityLib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local Data = require(script.Parent.BossFxData)
local Frost = {}

-- Peak height grows gently with jumps longer than the original 12% leap: 4.8 + 0.1 per extra stud, capped at 9.
local BASE_PEAK, BASE_LEAP = 4.8, 0.12
local function peak(start: number, finish: number): number
	local extra = math.max(0, (finish - start) - BASE_LEAP * Layout.PathLength)
	return math.min(9, BASE_PEAK + 0.1 * extra)
end

local function validNumber(n: any): boolean
	return type(n) == "number" and math.abs(n) < math.huge
end

function Frost.accept(lastAt: number?, casted: boolean?, at: number, phase: string): boolean
	if not validNumber(at) or (phase ~= "windup" and phase ~= "cast") then
		return false
	end
	if lastAt == nil or at > lastAt then
		return true
	end
	return at == lastAt and phase == "cast" and not casted
end

-- A missing endpoint is an in-place jump. Never let a visual skip the exit or move backward.
function Frost.landing(dist: number, info: any): number?
	local last = Layout.PathLength * 0.9
	if info.NoJump or dist > last or not validNumber(dist) then
		return nil
	end
	local target = info.LandDistance or info.Distance
	return if validNumber(target)
		then math.clamp(target, dist, math.min(last, dist + Layout.PathLength * BossAbilityLib.Abilities.WhiteoutDive.Ops[1].Advance))
		else dist
end

local function sample(track: { number }, frame: number): number
	local index = math.floor(frame)
	local a = track[index + 1]
	return a + (track[index + 2] - a) * (frame - index)
end

function Frost.root(data: any, t: number, start: number, finish: number): (number, number)
	if t <= 1 then
		return start, 0
	end
	if t >= 1.35 then
		return finish, 0
	end
	local f = (t - 1) / 0.35
	local scale = peak(start, finish)
	local height, progress = 4 * f * (1 - f) * scale, f
	if data and data.root_dy and data.root_forward then
		-- Frame 41 is the authored contact, exactly 1.35 s on the match clock.
		local frame = 30 + 11 * f
		height = sample(data.root_dy, frame) * scale / BASE_PEAK
		progress = math.clamp(sample(data.root_forward, frame), 0, 1)
	end
	return start + (finish - start) * progress, height
end

function Frost.shield(value: any): (number, number)
	local hp = if validNumber(value) then math.clamp(value, 0, 1) else 1
	return hp, if hp <= 0.25 then 3 elseif hp <= 0.5 then 2 elseif hp <= 0.75 then 1 else 0
end

function Frost.hits(value: any, previous: number): number
	return if validNumber(value) then math.clamp(math.floor(value), 0, previous) else previous
end

-- A socket and each marked slot have exactly one owner on a board. Input may contain
-- cell numbers or the {S,C} records used by other boss events.
function Frost.targets(info: any, seat: number, arena: any, pillars: any, board: any)
	local slot = info.Socket
	local empty = { Cells = {}, Hits = 0, Socket = nil }
	if not validNumber(slot) or not Data.Socket(arena, seat, slot) or type(info.Cells) ~= "table" then
		return empty
	end
	local hits = Frost.hits(info.Hits, 10)
	if hits == 0 then
		return empty
	end
	local used = {}
	for _, host in pillars do
		if host.seat == seat and not host.brokenAt then
			if host.state.Socket == slot then
				return empty
			end
			for _, i in host.state.Cells do
				used[i] = true
			end
		end
	end
	local cells = {}
	for _, target in info.Cells do
		local i = target
		if type(target) == "table" then
			if target.S and target.S ~= seat then
				continue
			end
			i = target.C
		end
		if
			validNumber(i)
			and i % 1 == 0
			and i >= 1
			and i <= Layout.ROWS * Layout.COLS
			and not used[i]
			and (not board or board[i])
		then
			table.insert(cells, i)
			used[i] = true
			if #cells == 3 then
				break
			end
		end
	end
	return if #cells == 0 then empty else { Cells = cells, Hits = hits, Socket = slot }
end

-- Active marks only shrink. Explicit removals are authoritative when two copies of
-- the same die occupy a cell in successive snapshots. Pips alone can change via Jester.
function Frost.prune(cells: { number }, current: any, previous: any, retained: any)
	local keep = {}
	for _, i in cells do
		local die = current and current[i]
		local old = previous and previous[i]
		if current and not die then
			continue
		end
		if retained and not table.find(retained, i) then
			continue
		end
		if old and die and (old.T ~= die.T or old.DieId ~= die.DieId) then
			continue
		end
		table.insert(keep, i)
	end
	return keep
end

-- Match.PillarHit sends an empty Cells placeholder with the socket and hit count.
-- Explicit link updates without the hit envelope may remove even the last mark.
function Frost.links(cells: { number }, fields: any): { number }
	local retained = fields.Cells
	if type(retained) ~= "table" or (fields.Socket and fields.Hits and #retained == 0) then
		return cells
	end
	return Frost.prune(cells, nil, nil, retained)
end

return table.freeze(Frost)
