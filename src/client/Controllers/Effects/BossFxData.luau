--!strict
-- Small shared tables of the boss effects: the overlay colours (HitCounter, LockFx), the pillar sockets and the particle count per tier.

local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local BossFxData = {}

BossFxData.Sockets = require(script.Parent.PillarSockets)

function BossFxData.Socket(arena: any, seat: number, slot: number?): Vector3?
	local seats = BossFxData.Sockets[Layout.ArenaOf(arena)]
	local slots = seats[seat]
	return if slots and slot then slots[slot] else nil
end

local hex = Color3.fromHex
BossFxData.Counter = table.freeze({ Fill = hex("#525A8A"), Edge = hex("#BBE1FD"), Text = hex("#E2F8FA") })
BossFxData.Lock = table.freeze({ Violet = hex("#9B30FF"), Light = hex("#D9A8FF") })

-- Particle count for a hook: none in reduced motion, half on the Low tier (phones).
function BossFxData.Count(full: number, low: boolean, reduced: boolean): number
	if reduced then
		return 0
	end
	return if low then math.ceil(full / 2) else full
end

return table.freeze(BossFxData)
