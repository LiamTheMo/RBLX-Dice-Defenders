--!strict
-- Unified dice effects registry (stage P framework; proposal_luau section 1). Profiles are migrated one die at
-- a time; until a die has Profiles/<ID> the OLD systems (RarityStyles / NewDiceStyles) keep drawing it.
--   Dice.Lookup(id) -> "new", profile | "old", RarityStyles style | nil
--   Dice.Play(id, phaseName, ctx) -> handled, cancel?   (handled=false: the caller uses the old path)
-- Profile shape: { id, name, pre/launch/impact/proc/status/merge = Phase?, travel = projectile description? }, Phase as in
-- Loop.luau, travel as in Layers.validateTravel. Dice.Play(id, "travel", ctx) flies it; without `travel` it returns
-- false and the caller keeps the old Projectiles flight. Validated at load, so a bad profile fails the first client run and the headless spec, not mid-match.
-- Add a die: create Profiles/<ID>.luau (regex ^[CRELMS]%d%d$) and one line in PROFILES below.

local Layers = require(script.Layers)
local Loop = require(script.Loop)

export type Profile = {
	id: string,
	name: string,
	pre: Loop.Phase?,
	launch: Loop.Phase?,
	impact: Loop.Phase?,
	proc: Loop.Phase?,
	status: Loop.Phase?,
	merge: Loop.Phase?,
	travel: any?,
}

local Dice = {}

local PROFILES: { [string]: Profile } = {
	C01 = require(script.Profiles.C01),
	C02 = require(script.Profiles.C02),
	C03 = require(script.Profiles.C03),
	C04 = require(script.Profiles.C04),
	C05 = require(script.Profiles.C05),
	C06 = require(script.Profiles.C06),
	C07 = require(script.Profiles.C07),
	C08 = require(script.Profiles.C08),
}

-- pre = before the shot (marker the caller cancels; hold layers persist until then), proc = boosted hit,
-- status = enemy-anchored mark, merge = dice merge flourish
local PHASES = { "pre", "launch", "impact", "proc", "status", "merge" }

-- Schema check for one profile: error string or nil.
function Dice.validate(id: string, profile: Profile): string?
	if profile.id ~= id or not id:match("^[CRELMS]%d%d$") then
		return "id must match the registry key and ^[CRELMS]%d%d$"
	end
	if type(profile.name) ~= "string" then
		return "name missing"
	end
	local any = false
	for _, phase in PHASES do
		local p = (profile :: any)[phase]
		if p ~= nil then
			any = true
			local err = Loop.validate(p)
			if err then
				return phase .. ": " .. err
			end
		end
	end
	local travel = (profile :: any).travel
	if travel ~= nil then
		any = true
		local err = Layers.validateTravel(travel)
		if err then
			return "travel: " .. err
		end
	end
	return if any then nil else "no phase or travel"
end

for id, profile in PROFILES do
	local err = Dice.validate(id, profile)
	if err then
		error(("Effects.Dice %s: %s"):format(id, err), 2)
	end
end

Dice.profiles = PROFILES
Dice.Layers = Layers
Dice.Loop = Loop

-- Old style tables, required lazily (avoids a cycle once the old modules call into this one; the headless runner
-- cannot load ProjectileStyles, so the spec swaps these). Commons live in ProjectileStyles.
Dice.legacySources = {
	function(): { [string]: any }
		return (require(script.Parent.RarityStyles) :: any).Styles
	end,
	function(): { [string]: any }
		return require(script.Parent.ProjectileStyles) :: any
	end,
} :: { () -> { [string]: any } }

function Dice.Get(id: string): Profile?
	return PROFILES[id]
end

function Dice.Lookup(id: string): (string?, any)
	local p = PROFILES[id]
	if p then
		return "new", p
	end
	for _, source in Dice.legacySources do
		local old = source()[id]
		if old then
			return "old", old
		end
	end
	return nil, nil
end

function Dice.Play(id: string, phaseName: string, ctx: any): (boolean, (() -> ())?)
	local profile = PROFILES[id]
	local phase = if profile then (profile :: any)[phaseName] else nil
	if phase == nil then
		return false, nil
	end
	if phaseName == "travel" then
		return true, Loop.runTravel(phase, ctx, Layers.Host())
	end
	return true, Loop.run(phase, ctx, Layers.Host())
end

return Dice
