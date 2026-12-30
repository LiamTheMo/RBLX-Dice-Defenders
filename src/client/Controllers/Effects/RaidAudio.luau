-- The boards share one fight. React to changes in the snapshot, not to the
-- number of marked cells, seats, or times a snapshot was sent.
local Feedback = require(script.Parent.GameFeedbackAudio)
local HudLogic = require(script.Parent.Parent.HudLogic)

local RaidAudio = {}
local previous
local lastSecond
local pulse = {}
local pulsing = false
local scorePitch = 0
local lastScore = -math.huge
local ride -- the board of a travelling raid is under way: { untilAt (sim time), seconds, barge }; also the owner of its loop

local function play(key)
	Feedback.Play(key, "sfxVolume")
end

local function scoreChanges(before, score)
	if not before or not score then
		return
	end
	if (score.Missed or 0) > (before.Missed or 0) then
		play("RoundLost")
	elseif score.Round > before.Round then
		play("RoundWon")
	elseif score.Have > before.Have and os.clock() - lastScore >= 0.2 then
		lastScore = os.clock()
		scorePitch = scorePitch % 3 + 1
		play(if scorePitch == 1 then "ScoreUp" else "ScoreUp" .. scorePitch)
	end
	if score.Offer and score.Round ~= before.Round then
		play("RuleOffer")
	end
	if #(score.Rules or {}) > #(before.Rules or {}) then
		play("RulePick")
	end
end

local function taskProgress(task)
	if task.Kind == "Circuit" then
		return #task.Links
	elseif task.Kind == "Scales" then
		return (if task.Have[1] >= task.Need then 1 else 0) + (if task.Have[2] >= task.Need then 1 else 0)
	elseif task.Kind == "Charge" then
		return math.min(task.Have, task.Need)
	end
	local lit = 0
	for _, light in task.Lights or task.Lamps or task.Twins or task.Herd or {} do
		lit += if light.Out or light.Lit then 1 else 0
	end
	for _, want in task.Wants or {} do
		if want.Lit then
			lit += 1
		end
	end
	return lit
end

local function taskChanges(fight)
	local old, current = previous.Play, fight.Play
	local result = fight.Played
	local ended = result and result.n > (previous.Played and previous.Played.n or 0)
	if current and (not old or current.Kind ~= old.Kind or ended) then
		play("Task" .. current.Kind)
		return
	end
	if not old or not (ended or current) then
		return
	end
	if old.Kind == "Laws" or old.Kind == "Gates" then
		if ended or current.N ~= old.N then
			local verdict = if ended then result.verdict else current.Verdict
			local good = verdict == "Kept"
			if old.Kind == "Gates" then
				play(if good then "RingShut" else "RingWrong")
			else
				play(if good then "LawKept" else "LawBroken")
			end
			if not ended then
				play("Task" .. old.Kind)
			end
		end
		return
	end
	local before = taskProgress(old)
	local count = if ended then (if result.won == 1 then before + 1 else before) else taskProgress(current)
	if count > before then
		local key = if old.Kind == "Reels" then "DrumLit" elseif old.Kind == "Herd" then "HerdCaught" else "CircuitLink"
		Feedback.Play(key, "sfxVolume", 1, 0.9 + ((count - 1) % 3) * 0.12)
	end
	for i, beast in current and current.Herd or {} do
		local was = old.Herd and old.Herd[i]
		if was and was.Cell ~= beast.Cell then -- they all jump at once
			play("HerdJump")
			break
		end
	end
end

local FALL_LEFT = 0.334 -- the share of the ride that is left when the barge hits the lower water (RaidRide PLUNGE on its smooth curve)
local SLAP = 2.1 -- seconds into BargeDown

local function rideEnds()
	if ride then
		Feedback.StopShow(ride)
		ride = nil
	end
end

-- The travelling raids (fight.Travel, server Rules/RaidTravel): what changed since the last snapshot.
local function travelChanges(old, travel)
	local barge = travel.Kind == "Barge"
	if travel.RideUntil then
		if ride == nil and not old.RideUntil then
			ride = { barge = barge }
			play(if barge then "GateOpens" else "RideStart")
			if not barge then
				Feedback.PlayShow(ride, "RideLoop")
			end
		end
		if ride then
			ride.untilAt, ride.seconds = travel.RideUntil, travel.Ride
		end
	else
		rideEnds()
	end
	if travel.Next and not old.Next then
		play("RoadWarn")
	end
	if (travel.Turns or 0) > (old.Turns or 0) then
		play("BoardTurn")
	end
	if travel.Offer and not old.Offer then
		play("RuleOffer")
	end
	if #(travel.Rules or {}) > #(old.Rules or {}) then
		play(if barge then "DealTaken" else "CardTaken")
	end
	local water, before = travel.Water or 0, old.Water or 0
	if (travel.Sunk or 0) > (old.Sunk or 0) then
		play("BoardFull")
	elseif math.floor(water * 3) > math.floor(before * 3) then -- another row of the board is under
		play("WaterRise")
	elseif water < before and not travel.RideUntil then
		play("WaterBailed")
	end
end

-- The two beats of a ride that belong to its picture: the barge hits the water, the wagon brakes.
local function rideTick(now, mult)
	if ride == nil or ride.done then
		return
	end
	local left = (ride.untilAt - now) / mult
	if ride.barge then
		local late = FALL_LEFT * ride.seconds / mult + SLAP - left
		if late >= 0 then
			ride.done = true
			Feedback.PlayShow(ride, "BargeDown", late)
		end
	elseif left <= 0.7 then
		ride.done = true
		Feedback.StopShow(ride)
		play("RideStop")
	end
end

function RaidAudio.Sync(fight)
	if not fight then
		if pulsing then
			Feedback.StopShow(pulse)
		end
		rideEnds()
		previous, lastSecond, pulsing = nil, nil, false
		scorePitch, lastScore = 0, -math.huge
		return
	end
	if previous then
		taskChanges(fight)
		scoreChanges(previous.Score, fight.Score)
		if fight.Travel and previous.Travel then
			travelChanges(previous.Travel, fight.Travel)
		end
		if fight.NextAt and not previous.NextAt then
			play("NextChampion")
		end
		if fight.Boss == "HexEmperor" then
			local seen = {}
			for _, cut in previous.Cuts or {} do
				seen[cut.Id] = true
			end
			for _, cut in fight.Cuts or {} do
				if not seen[cut.Id] then
					if cut.At then
						local clock = require(script.Parent.Parent.MatchClock)
						Feedback.PlayUntil("CutWarn", (cut.At - clock.Now()) / clock.Mult())
					else
						play("CutWarn")
					end
					break
				end
			end
			if fight.Clash and not previous.Clash then
				play("ClashStart")
			elseif previous.Clash and not fight.Clash and fight.ClashWon ~= nil then
				play(if fight.ClashWon then "ClashWin" else "ClashLose")
			end
		end
	end
	if not fight.Clash and pulsing then
		Feedback.StopShow(pulse)
		pulsing = false
	end
	previous = fight
end

-- Two footfalls per baked walk cycle. Count distance crossings so speed
-- changes and held poses cannot retrigger a footfall on every frame.
local STEPS = { -- the raid bosses who walk the lane
	StormSovereign = "SovereignStep",
	CedarKeeper = "CedarStep",
	ScorpionGuard = "ScorpionStep",
	HeavenBull = "BullStep",
	BlackFerryman = "FerryStep",
	Gilgamesh = "KingStep",
	Ishtar = "StarStep",
	Enkidu = "ClayStep",
	Ereshkigal = "QueenStep",
	GilgameshDrowned = "TarStep",
	IshtarDrowned = "TarStep",
}
function RaidAudio.Walk(enemy, distance)
	local cue = enemy.standsSince and STEPS[enemy.variant]
	if not cue then
		return
	end
	local step = math.floor(2 * distance / enemy.rig.stride)
	if enemy.speed > 0.01 and enemy.lastStep and step > enemy.lastStep then
		play(cue)
	end
	enemy.lastStep = step
end

-- Follow the same whole seconds as the visible clock. Only the active
-- raid's countdown ticks, even if the other timers are also running.
function RaidAudio.Tick(now, mult)
	local fight = previous
	if not fight then
		return
	end
	if fight.Clash and not pulsing then
		pulsing = Feedback.PlayShow(pulse, "ClashPulse")
	end
	rideTick(now, mult)
	local score = fight.Score
	local left = HudLogic.secondsLeft(if score then score.At else fight.EndsAt, now, mult)
	if left ~= lastSecond and left > 0 and left <= 10 then
		play(if score then "ClockLow" else "LastSeconds")
	end
	lastSecond = left
end

-- The server confirms actual pip loss and a filled break bar. Empty hits
-- and ordinary recovery windows have different sounds.
function RaidAudio.Event(record)
	local info = record.Info
	if record.Ability == "Break" or (info and info.Broke) then
		play("BossBreak")
	end
	if record.Ability == "SeveringLine" and info then
		if info.CutHit then
			play("CutHit")
		elseif info.Op == "open" then
			play("EmperorOpen")
		end
	end
end

return RaidAudio
