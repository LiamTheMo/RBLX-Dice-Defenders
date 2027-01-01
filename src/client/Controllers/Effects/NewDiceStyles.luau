--!strict
-- Registry for the new dice's impact styles. Empty until the per-die tasks add entries; merged into
-- RarityStyles.Styles by ONE line at the end of RarityStyles.luau (NewDiceStyles.merge).
--
-- Entry shape (key = die id, e.g. "C14"): the same table RarityStyles' local style() returns, built with the
-- builder passed to merge:
--   Registry.C14 = function(style, curve)  -- called by merge with RarityStyles' style() and curve()
--       local s = style("<profile>", "Name", "Shape", "mainHex", "streakHex", "ringHex", "accentHex", "flashHex")
--       return s
--   end
-- where the profile (a table in `profiles`) is a normal RarityStyles profile (core / trails / impact / status ...)
-- plus an optional
--   emitters = { <EmitterLayers layer spec>, ... }   -- see EmitterLayers.luau header for the layer fields
-- RarityEffects.startImpact plays `profile.emitters` at the hit point through EmitterLayers.Impact (Low tier
-- halves/skips, reduced motion drops sparks and caps flash opacity, budgets enforced centrally).
-- Specs are validated at merge time (FxCore.validateSpec: <= 6 layers, ~150 live, rates/lifetimes/textures).
-- Layout: profiles[id] = profile table; Registry[id] = builder above. Keep profile and builder together.

local FxCore = require(script.Parent.FxCore)

local NewDiceStyles = {}

NewDiceStyles.profiles = {} :: { [string]: { [string]: any } }
NewDiceStyles.Registry = {} :: { [string]: (any, any) -> { [string]: any } }

-- Group modules (one require line each, appended here; every group fills .profiles / .Registry):
require(script.Parent.NewDice.StylesCommons).register(NewDiceStyles) -- C14 Anvil, C15 Wager, XC10 Shackle, XC11 Blast
require(script.Parent.NewDice.StylesRares).register(NewDiceStyles) -- R01 Hex, R02 Tithe
require(script.Parent.NewDice.StylesLegendaries).register(NewDiceStyles) -- XL07 Sunder, XL08 Overgrowth, XL09 Nexus, XL10 Prism, XL11 Vault
require(script.Parent.NewDice.StylesEpics).register(NewDiceStyles) -- E11 Reaper, XE12 Tether, XE13 Mint, XE14 Surge
require(script.Parent.NewDice.StylesMythicSecret).register(NewDiceStyles) -- XM02 Eclipse, XS02 Doomsday

function NewDiceStyles.merge(styles: { [string]: any }, profiles: { [string]: any }, style: any, curve: any)
	for id, profile in NewDiceStyles.profiles do
		local err = if profile.emitters then FxCore.validateSpec(profile.emitters) else nil
		if err then
			error(("NewDiceStyles %s: %s"):format(id, err), 2)
		end
		profiles[id] = profile
	end
	for id, build in NewDiceStyles.Registry do
		styles[id] = build(style, curve)
	end
end

return NewDiceStyles
