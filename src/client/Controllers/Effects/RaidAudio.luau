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
	end
	local lit = 0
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
	if old.Kind == "Laws" then
		if ended or current.N ~= old.N then
			local verdict = if ended then result.verdict else current.Verdict
			play(if verdict == "Kept" then "LawKept" else "LawBroken")
			if not ended then
				play("TaskLaws")
			end
		end
		return
	end
	local before = taskProgress(old)
	local count = if ended then (if result.won == 1 then before + 1 else before) else taskProgress(current)
	if count > before then
		local key = if old.Kind == "Reels" then "DrumLit" else "CircuitLink"
		Feedback.Play(key, "sfxVolume", 1, 0.9 + ((count - 1) % 3) * 0.12)
	end
end

function RaidAudio.Sync(fight)
	if not fight then
		if pulsing then
			Feedback.StopShow(pulse)
		end
		previous, lastSecond, pulsing = nil, nil, false
		scorePitch, lastScore = 0, -math.huge
		return
	end
	if previous then
		taskChanges(fight)
		scoreChanges(previous.Score, fight.Score)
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
function RaidAudio.SovereignWalk(enemy, distance)
	if not enemy.standsSince or enemy.variant ~= "StormSovereign" then
		return
	end
	local step = math.floor(2 * distance / enemy.rig.stride)
	if enemy.speed > 0.01 and enemy.lastStep and step > enemy.lastStep then
		play("SovereignStep")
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
