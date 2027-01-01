-- BossClipLogic (clip format, blend, events, speed fit) and the shipped BossClipData files.

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Logic = require(Controllers.BossClipLogic)
local FeelLogic = require(Controllers.Effects.FeelLogic)
local Example = require(Controllers.BossClipData.Example)

local function clip(over)
	local c = {
		Name = "Boss_Slam",
		Fps = 30,
		Frames = 31,
		Duration = 1,
		Loop = false,
		Hold = true,
		Events = { { t = 0.4, name = "impact", feel = "SlamHeavy" }, { t = 0.9, name = "recover" } },
		Joints = { Head = table.create(31 * 7, 0) },
	}
	for k, v in over or {} do
		c[k] = v
	end
	return c
end

test("shipped clip data validates and only names real Feel presets", function()
	for boss, c in Example.Clips do
		expectEq(Logic.Validate(c), nil, boss)
		expectEq(Logic.BossOf(c.Name), Example.Boss, "boss key")
		for _, ev in c.Events do
			expect(ev.feel == nil or FeelLogic.Presets[ev.feel] ~= nil, "preset " .. tostring(ev.feel))
		end
	end
	for boss, file in
		{ Example = "Example", KingAnt = "KingAntNew", MageOrc = "MageOrcNew", CrimsonKnight = "CrimsonKnightNew" }
	do
		local ok, data = pcall(function()
			return require(Controllers.BossClipData[file])
		end)
		if ok then -- a file that is not there yet is fine; one that is must be valid
			for name, c in (data :: any).Clips do
				expectEq(Logic.Validate(c), nil, boss .. "/" .. name)
				expectEq(Logic.BossOf(name), boss, "file = boss key")
			end
		end
	end
end)

test("validate rejects malformed clips", function()
	expectEq(Logic.Validate(clip()), nil, "ok")
	expect(Logic.Validate(clip({ Name = "Slam" })) ~= nil, "name needs <Boss>_<Ability>")
	expect(Logic.Validate(clip({ Fps = 0 })) ~= nil, "fps")
	expect(Logic.Validate(clip({ Frames = 1 })) ~= nil, "frames")
	expect(Logic.Validate(clip({ Duration = 3 })) ~= nil, "duration")
	expect(Logic.Validate(clip({ Joints = { Head = { 1, 2, 3 } } })) ~= nil, "joint length")
	expect(Logic.Validate(clip({ Joints = {} })) ~= nil, "no joints")
	expect(
		Logic.Validate(clip({ Events = { { t = 0.9, name = "a" }, { t = 0.2, name = "b" } } })) ~= nil,
		"events sorted"
	)
	expect(Logic.Validate(clip({ Events = { { t = 2, name = "a" } } })) ~= nil, "event inside the clip")
	expectEq(Logic.BossOf("KingAnt_WingGale"), "KingAnt", "boss of")
	expectEq(Logic.BossOf("nounderscore"), nil, "no boss")
end)

test("blend weight ramps in, holds, ramps out, then ends", function()
	local W = Logic.Weight
	expectEq(W(-0.1, 1, 0.12, 0.25, nil), nil, "before")
	expectEq(W(0, 1, 0.12, 0.25, nil), 0, "start")
	expectEq(W(0.06, 1, 0.12, 0.25, nil), 0.5, "half in")
	expectEq(W(0.5, 1, 0.12, 0.25, nil), 1, "hold")
	expect(math.abs(W(1.125, 1, 0.12, 0.25, nil) - 0.5) < 1e-9, "half out")
	expectEq(W(1.3, 1, 0.12, 0.25, nil), nil, "over")
	expectEq(W(0.7, math.huge, 0.12, 0.25, 0.6) < 1, true, "stop request blends out a loop")
	expectEq(W(0.9, math.huge, 0.12, 0.25, 0.6), nil, "stopped loop ends")
	expectEq(W(0.5, 1, 0, 0.25, nil), 1, "zero blend in")
end)

test("frame lookup clamps a one-shot and wraps a loop", function()
	local c = clip()
	expectEq(Logic.Frame(c, -1), 0, "before")
	expectEq(Logic.Frame(c, 0.5), 15, "mid")
	expectEq(Logic.Frame(c, 9), 30, "clamped")
	local l = clip({ Loop = true })
	expect(Logic.Frame(l, 1.1) < 30 and Logic.Frame(l, 1.1) >= 0, "wraps")
end)

test("events fire once, in order, including t = 0", function()
	local c =
		clip({ Events = { { t = 0, name = "start" }, { t = 0.4, name = "impact" }, { t = 0.9, name = "recover" } } })
	local got = {}
	local last = -1e-6
	for i = 1, 70 do
		local t = i / 60
		for _, ev in Logic.Due(c, last, t) do
			table.insert(got, ev.name)
		end
		last = t
	end
	expectEq(table.concat(got, ","), "start,impact,recover", "each exactly once")
	expectEq(#Logic.Due(c, 0.4, 0.4), 0, "empty window")
	expectEq(#Logic.Due(c, 0.3, 0.4), 1, "upper bound inclusive")
	local l = clip({ Loop = true, Events = { { t = 0.5, name = "tick" } } })
	expectEq(#Logic.Due(l, 0, 3.2), 3, "a loop fires every cycle")
end)

test("speed fit lines the clip impact up with the cast time", function()
	local c = clip()
	expectEq(Logic.SpeedFor(c, "impact", 0.8), 0.5, "slow clip fits a long windup? 0.4 / 0.8")
	expectEq(Logic.SpeedFor(c, "impact", 0.4), 1, "already matching")
	expectEq(Logic.SpeedFor(c, "impact", 0.1), 2, "clamped fast")
	expectEq(Logic.SpeedFor(c, "impact", 5), 0.5, "clamped slow")
	expectEq(Logic.SpeedFor(c, "missing", 1), 1, "no such event")
	expectEq(Logic.SpeedFor(c, "impact", nil), 1, "no target")
	expectEq(Logic.EventTime(c, "recover"), 0.9, "event time")
end)

test("boss phase thresholds follow the kits (0.34 / 0.67 of health lost)", function()
	expectEq(Logic.PhaseOf(100, 100), 1, "full")
	expectEq(Logic.PhaseOf(67, 100), 1, "33% lost")
	expectEq(Logic.PhaseOf(66, 100), 2, "34% lost")
	expectEq(Logic.PhaseOf(33, 100), 3, "67% lost")
	expectEq(Logic.PhaseOf(0, 0), 1, "no max health")
	for _, variant in { "HighRoller", "GrandMagistrate", "CedarKeeper", "ScorpionGuard", "BlackFerryman" } do
		expectEq(Logic.PhaseOf(51, 100, variant), 1, variant)
		expectEq(Logic.PhaseOf(50, 100, variant), 2, variant)
		expectEq(Logic.PhaseOf(1, 100, variant), 2, variant)
	end
	expectEq(Logic.PhaseOf(33, 100, "StormSovereign"), 3)
	expectEq(Logic.PhaseOf(33, 100, "Ereshkigal"), 3)
end)

test("every hold / one-shot clip the director plays exists for its boss", function()
	local want = {
		KingAnt = { "Entrance", "Phase2", "Phase3", "Stagger", "ChrysalisHold", "Death" },
		MageOrc = { "Entrance", "Phase2", "Phase3", "Stagger", "ChantHold", "BarrierHold", "Death" },
		CrimsonKnight = { "Entrance", "Phase2", "Phase3", "Stagger", "ParryHold", "ParryRecoil", "ParryBreak", "Death" },
	}
	for boss, suffixes in want do
		local data = require(Controllers.BossClipData[boss .. "New"])
		for _, s in suffixes do
			expect(data.Clips[boss .. "_" .. s] ~= nil, boss .. "_" .. s)
		end
	end
	for _, h in Logic.Holds do
		expect(h.Secs > 0 and h.Clip ~= "", "hold " .. h.Clip)
	end
end)

test("RigJoint reads a Motor6D part or a Bone, never Part1 of a Bone", function()
	local RigJoint = require(Controllers.RigJoint)
	local rig = {
		motors = { Hand = { Part1 = { Position = "hand" } } },
		bones = { Head = { TransformedWorldCFrame = { Position = "head" } } },
	}
	expectEq(RigJoint.Position(rig, "Hand"), "hand", "motor")
	expectEq(RigJoint.Position(rig, "Head"), "head", "bone")
	expectEq(RigJoint.Position(rig, "Tail"), nil, "missing")
	expectEq(RigJoint.Position(nil, "Head"), nil, "no rig")
end)

test(
	"CrimsonKnight BladeRush is a weighty cleave: coil, hold, accelerating swing, impact at 1.0 s, slow recovery",
	function()
		local ok, data = pcall(function()
			return require(Controllers.BossClipData.CrimsonKnightNew)
		end)
		expect(ok, "CrimsonKnight clip data loads")
		local c = (data :: any).Clips.CrimsonKnight_BladeRush
		expect(c ~= nil and c.Hold == true and not c.Loop, "BladeRush is a held one-shot")
		expect(c.Duration >= 1.6 and c.Duration <= 2.0, "total 1.6-2.0 s, got " .. c.Duration)
		local cast = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib).Abilities.BladeRush.CastAt
		expect(math.abs(Logic.EventTime(c, "impact") - cast) < 0.05, "impact marker lines up with the server cast beat")
		-- swing speed of the chest (rad per frame): near zero in the hold, climbing into the impact, high at the impact, then eased out
		local q = c.Joints.Chest
		local function step(f) -- frame f (1-based) -> f + 1
			local i, j = (f - 1) * 7, f * 7
			local d = math.abs(q[i + 4] * q[j + 4] + q[i + 5] * q[j + 5] + q[i + 6] * q[j + 6] + q[i + 7] * q[j + 7])
			return 2 * math.acos(math.min(d, 1))
		end
		local hold, early, atImpact, late = 0, 0, 0, 0
		for f = 21, 23 do
			hold = math.max(hold, step(f))
		end
		for f = 25, 25 do
			early = math.max(early, step(f))
		end
		for f = 28, 32 do
			atImpact = math.max(atImpact, step(f))
		end
		for f = 46, 53 do
			late = math.max(late, step(f))
		end
		expect(hold < 0.05, "the hold is nearly still, " .. hold)
		expect(atImpact > 2.3 * early, "accelerates: " .. early .. " -> " .. atImpact)
		expect(atImpact > 0.05, "a big turn through the impact " .. atImpact)
		expect(late < 0.5 * atImpact, "slow recovery " .. late)
	end
)
