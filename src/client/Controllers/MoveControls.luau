-- Switches Roblox's default movement (thumbstick, WASD, jump) off while anyone holds it. Roblox's old way,
-- PlayerScripts.PlayerModule:GetControls(), is gone: without the module it did nothing, silently.
local MoveControls = {}

local held: { [any]: true } = {}

-- `key`: whoever asks (a string or a table); the player can walk again once every key has let go.
function MoveControls.Hold(key: any, on: boolean)
	held[key] = if on then true else nil
	local ok, why = pcall(function()
		(require :: any)("@rbx/PlayerModule").ControlModule.Enabled = next(held) == nil
	end)
	if not ok then
		warn("[MoveControls] " .. tostring(why))
	end
end

return MoveControls
