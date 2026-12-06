-- The only module that calls TeleportService for Duels. pcall + retry; every call returns
-- (ok, valueOrReason). Studio cannot teleport; specs use InMemoryTeleport (same method names).

local TeleportGateway = {}
TeleportGateway.__index = TeleportGateway

TeleportGateway.MAX_ATTEMPTS = 3
TeleportGateway.BASE_DELAY_SECONDS = 1

export type Options = {
	service: any?, -- TeleportService or a stand-in
	lobbyPlaceId: number?,
	sleep: ((number) -> ())?,
	maxAttempts: number?,
	baseDelay: number?,
}

function TeleportGateway.new(options: Options)
	return setmetatable({
		_service = options.service or game:GetService("TeleportService"),
		_lobbyPlaceId = options.lobbyPlaceId or game.PlaceId,
		_sleep = options.sleep or task.wait,
		_maxAttempts = options.maxAttempts or TeleportGateway.MAX_ATTEMPTS,
		_baseDelay = options.baseDelay or TeleportGateway.BASE_DELAY_SECONDS,
	}, TeleportGateway)
end

function TeleportGateway:_call(fn: () -> any, attempts: number?)
	local lastError
	local max = attempts or self._maxAttempts
	for attempt = 1, max do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < max then
			self._sleep(self._baseDelay * 2 ^ (attempt - 1))
		end
	end
	return false, tostring(lastError)
end

-- (true, accessCode, privateServerId) or (false, reason).
function TeleportGateway:ReserveServer(placeId: number)
	local ok, result = self:_call(function()
		local accessCode, privateServerId = self._service:ReserveServer(placeId)
		return { accessCode, privateServerId }
	end)
	if not ok then
		return false, result
	end
	return true, result[1], result[2]
end

-- (true) or (false, reason). `player` is one Player or a list: a list travels together in one TeleportAsync.
function TeleportGateway:TeleportPlayerToReserved(player: any, accessCode: string, teleportData: any, placeId: number)
	local ok, result = self:_call(function()
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = accessCode
		options:SetTeleportData(teleportData)
		self._service:TeleportAsync(placeId, if typeof(player) == "Instance" then { player } else player, options)
	end)
	return ok, if ok then nil else result
end

-- One player to a specific running server of a place (a friend's Co-op party). (true) or (false, reason).
-- `once`: a single try (a full server stays full, so the caller falls back at once instead of after the retry delays).
function TeleportGateway:TeleportToInstance(
	player: Player,
	placeId: number,
	jobId: string,
	teleportData: any,
	once: boolean?
)
	local ok, result = self:_call(function()
		local options = Instance.new("TeleportOptions")
		options.ServerInstanceId = jobId
		options:SetTeleportData(teleportData)
		self._service:TeleportAsync(placeId, { player }, options)
	end, if once then 1 else nil)
	return ok, if ok then nil else result
end

function TeleportGateway:TeleportToLobby(player: Player, teleportData: any?)
	local ok, result = self:_call(function()
		local options
		if teleportData ~= nil then
			options = Instance.new("TeleportOptions")
			options:SetTeleportData(teleportData)
		end
		self._service:TeleportAsync(self._lobbyPlaceId, { player }, options)
	end)
	return ok, if ok then nil else result
end

return TeleportGateway
