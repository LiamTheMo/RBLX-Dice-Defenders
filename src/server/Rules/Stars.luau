-- Stage stars (docs/STAGE_STARS.md): a cleared Story stage gives star 1; every heart left gives star 2; the stage's own goal (Config/Stages.Goals)
-- gives star 3. Each star pays once, in any order and over several runs, and a world's last star pays its prize.
-- Stored as a bit mask: profile.StageStars["W1S1"] = 1 (cleared) + 2 (hearts) + 4 (goal).
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Stages = require(script.Parent.Parent.Config.Stages)
local Movesets = require(script.Parent.Parent.Config.Movesets)

local Stars = {}

local function rank(rarity: string): number
	return table.find(Movesets.Rarities, rarity) or 1
end

local function count(mask: number): number
	return mask % 2 + mask // 2 % 2 + mask // 4 % 2
end

function Stars.World(profile: any, world: number): number
	local n = 0
	for stage = 1, Stages.Count do
		n += count(profile.StageStars[Stages.Flag(world, stage)] or 0)
	end
	return n
end

-- What the player reads.
function Stars.Text(goal: any): string
	local n = goal.N
	return if goal.Kind == "Summons"
		then `Summon {n} dice or fewer`
		elseif goal.Kind == "Merges" then `Merge {n} times or fewer`
		elseif goal.Kind == "Pips" then `Make a {n}-pip die`
		elseif goal.Kind == "Taps" then "Never hit a boss yourself"
		else `Use no die above {n}`
end

-- A seat's standing on the stage's goal: { Kind, Have, N, Ok }. Ok = the star is theirs if the stage ended cleared now.
function Stars.Goal(world: number, stage: number, seat: any): any
	local goal = Stages.Goals[world][stage]
	local kind, have, ok = goal.Kind, 0, false
	if kind == "Rarity" then
		ok = true
		for _, id in seat.deck do
			ok = ok and rank(Dice.Types[id].rarity) <= rank(goal.N)
		end
	elseif kind == "Pips" then
		have = 1 -- `peak` is written on a merge only
		for _, pip in seat.peak do
			have = math.max(have, pip)
		end
		ok = have >= goal.N
	else
		have = (if kind == "Summons" then seat.summons elseif kind == "Merges" then seat.merges else seat.taps) or 0
		ok = have <= goal.N
	end
	return { Kind = kind, Have = have, N = goal.N, Ok = ok }
end

-- A clear of `seat` with `lives` hearts left: pays the stars it adds and saves them. Returns { Got = this run's mask, Best = the saved mask,
-- New = how many were added, World = the world's stars, Full = the prize was just won } and the bundle paid (nil when nothing was new).
-- A refused payment saves nothing, so the next clear can pay it.
function Stars.Settle(profile: any, world: number, stage: number, lives: number, seat: any): (any, any?)
	local flag = Stages.Flag(world, stage)
	local best, before = profile.StageStars[flag] or 0, Stars.World(profile, world)
	local got = 1
		+ (if lives >= Balance.StartLives then 2 else 0)
		+ (if Stars.Goal(world, stage, seat).Ok then 4 else 0)
	local added = bit32.band(got, bit32.bnot(best))
	local new, bundle = count(added), nil
	local full = new > 0 and before + new == Stages.Count * Stages.Stars.Max
	if new > 0 then
		local gems = 0
		for star, pay in Stages.Stars.Gems do
			gems += if bit32.btest(added, 2 ^ (star - 1)) then pay else 0
		end
		bundle = { Gems = gems }
		if full then
			bundle.Dice = { [Shop.RandomDie(Stages.Stars.Prize)] = 1 }
		end
		if Rewards.Apply(profile, bundle) then
			best = bit32.bor(best, got)
			profile.StageStars[flag] = best
		else
			new, full, bundle = 0, false, nil
		end
	end
	return { Got = got, Best = best, New = new, World = Stars.World(profile, world), Full = full }, bundle
end

return table.freeze(Stars)
