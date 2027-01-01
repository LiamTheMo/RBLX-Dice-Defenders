-- Results: the unified end-of-match window (Summary / Victory / Defeat). Lobby calls :Render(snap) on every State / Meta tick;
-- ResultsLogic turns the Ended snapshot into a view-model, ResultsView draws it. The server owns every number.
-- CONTINUE only dismisses the window locally in every mode (the duel server returns players to the lobby itself).

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local NetClient = require(script.Parent.Parent.NetClient)
local UiSounds = require(script.Parent.Parent.UiSounds)
local DiceTab = require(script.Parent.Parent.Bag.Tabs.Dice)
local ResultsLogic = require(script.Parent.ResultsLogic)
local ResultsView = require(script.Parent.ResultsView)
local RaidDropShow = require(script.Parent.Parent.Play.RaidDropShow)
local ShopLogic = require(script.Parent.Parent.Shop.ShopLogic)

local Results = {}
Results.__index = Results

function Results.new(
	parent: GuiObject,
	deps: {
		hud: any,
		show: ((groups: { any }, opts: any?) -> ())?,
		onContinue: (() -> ())?,
		onNext: ((next: any, die: string?) -> ())?,
		onFriend: (() -> ())?,
		onCoach: ((coach: any) -> ())?,
	}
)
	local self =
		setmetatable({ _dismissed = false, _sig = nil, _open = false, _pending = nil, _pendingSig = nil }, Results)
	self._flight = ShopLogic.guard()
	self._view = ResultsView.new(parent, {
		hud = deps.hud,
		onContinue = function() -- the window just closed: by the player, or by _hide (then nothing to do)
			if self._open then
				self:_continue()
			end
		end,
		onNext = function() -- NEXT STAGE: straight into the run
			self._next = self._v and self._v.Next
			self._view:Hide()
		end,
		onFriend = function() -- BRING A FRIEND: the same close, then the Co-op page
			self._friend = true
			self._view:Hide()
		end,
		onCoach = function() -- a lost stage's advice: straight on to the coach's step
			self._coach = self._v and self._v.Coach
			self._view:Hide()
		end,
		onDaily = function() -- CLAIM DAILY: the window stays; the server's answer plays the reward show over it
			if self._flight.begin() then
				task.spawn(function()
					NetClient.Request("ClaimQuest", "LOGIN")
					task.delay(1, self._flight.finish)
				end)
			end
		end,
		onRestore = function()
			local r = self._v and self._v.Restore
			if not r or not self._flight.begin() then
				return
			end
			task.delay(1, self._flight.finish) -- short single-flight; the server grants on the receipt and pushes Meta
			pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, Players.LocalPlayer, r.ProductId)
		end,
	})
	self._show = deps.show
	self._onContinue, self._onNext, self._onFriend = deps.onContinue, deps.onNext, deps.onFriend
	self._onCoach = deps.onCoach
	return self
end

-- The window closed: the rewards only fly into the HUD. It has just listed every one of them (a new player's free Epic too), so nothing is
-- shown a second time; only a raid's Secret still has its cutscene (PurchaseFlow).
function Results:_continue()
	local groups, won, drop = ResultsLogic.rewards(self._v and self._v.Tiles)
	local onDone, next = if self._friend then self._onFriend else self._onContinue, self._next
	local coach = self._coach
	self._next, self._friend, self._coach = nil, nil, nil
	if coach and self._onCoach then
		onDone = function()
			self._onCoach(coach)
		end
	end
	if next and self._onNext then
		onDone = function()
			self._onNext(next, won)
		end
	end
	self._dismissed = true
	self._pending = nil -- _pendingSig stays, so a re-read of the same snapshot cannot re-pop it
	self:_hide()
	if self._show and #groups > 0 then
		self._show(groups, { drop = drop, onDone = onDone })
	elseif onDone then
		onDone()
	end
end

function Results:_hide()
	if self._open then
		self._open = false
		UiSounds.ResultsClosed()
	end
	self._view:Hide()
end

function Results:IsOpen(): boolean
	return self._open
end

-- snap: NetClient.Last, or any snapshot-like Ended table (a duel result handed over by the lobby server plugs in here: pass it as `snap`).
-- A die of the deck that can level up now (Bag's own rule), for the advice after a loss.
local function levelUp(meta): string?
	for _, item in DiceTab.GetItems(meta, NetClient.LastCatalog) do
		if item.Equipped and item.Upgradable then
			return item.Id
		end
	end
	return nil
end

-- Idempotent: an unchanged view-model does nothing.
function Results:Render(snap)
	-- snap.PendingResult (lobby server, sent once, then cleared server-side): keep it here until the player presses CONTINUE.
	local fresh = type(snap) == "table" and snap.PendingResult
	if type(fresh) == "table" then
		local sig = HttpService:JSONEncode(fresh)
		if sig ~= self._pendingSig then
			self._pendingSig, self._pending, self._dismissed, self._sig = sig, fresh, false, nil
		end
	elseif type(snap) == "table" and snap.Phase == "Ended" then
		self._pending = nil -- a new Ended snapshot (solo / co-op) replaces an undismissed duel result
	end
	if type(snap) == "table" and snap.Phase ~= "Ended" and self._pending then
		snap = self._pending -- later Lobby / Idle snapshots do not remove it
	end
	if type(snap) ~= "table" or snap.Phase ~= "Ended" then
		self._dismissed, self._sig, self._v, self._hadTiles = false, nil, nil, false
		if self._open then
			self:_hide()
		end
		return
	end
	if self._dismissed then
		return
	end
	local lp = Players.LocalPlayer
	local v = ResultsLogic.view(
		snap,
		NetClient.LastMeta,
		{ Name = lp.DisplayName, UserId = lp.UserId },
		NetClient.LastCatalog,
		if snap.Result == "Lost" then levelUp(NetClient.LastMeta) else nil
	)
	if not v then
		return
	end
	v.Level = nil -- not drawn: a late Meta must not redraw the window for it
	self._v = v
	local sig = HttpService:JSONEncode(v)
	if sig == self._sig then
		return
	end
	self._sig = sig
	local first = not self._open
	local tilesAppeared = #v.Tiles > 0 and not self._hadTiles -- the reward cells can land after the first Ended snapshot: pop them in then
	self._hadTiles = #v.Tiles > 0
	if tilesAppeared then
		local _, _, drop = ResultsLogic.rewards(v.Tiles)
		RaidDropShow.Warm({ { Id = drop } })
	end
	self._view:Render(v, first or tilesAppeared)
	if first then
		self._open = true
		self._view:Show()
		UiSounds.MatchEnded(v.Stinger)
	end
end

function Results:Destroy()
	self._view:Destroy()
end

return Results
