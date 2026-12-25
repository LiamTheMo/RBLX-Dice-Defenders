-- Drop cutscene: shared timing, per-cutscene emitter data against the project's emitter rules and budgets, the pure curves
-- (black overlay, die, ghost, camera), event scheduling, which Loot entries start a run, and that the hook is wired.

local Folder = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Play.DropCutscene
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)
local Data = require(Folder.DropCutsceneData)
local Logic = require(Folder.DropCutsceneLogic)
local FxCore = require(Effects.FxCore)
local EmitterLayers = require(Effects.EmitterLayers)
local Bosses = require(game:GetService("ReplicatedStorage").Shared.Bosses)

local IDS = { "XM03", "XM04", "XM05" }
local LOOT = "StarterPlayer/StarterPlayerScripts/Client/Controllers/LootFeed"

local function lifeMin(l)
	return if type(l.lifetime) == "table" then math.min(l.lifetime[1], l.lifetime[2]) else l.lifetime
end

local function eachLayer(fn)
	for _, id in IDS do
		local cfg = Data.Cutscenes[id]
		for _, list in { cfg.events, cfg.reducedEvents } do
			for _, e in list do
				for i, layer in e.layers do
					fn(id, e, layer, i)
				end
			end
		end
	end
end

test("timing: EVENTS is the 9 s timeline, ordered, and the totals add up", function()
	local E = Timing.EVENTS
	local prev = 0
	for _, e in E do
		expect(e.start >= prev and e["end"] >= e.start, e.id .. " ordered")
		prev = e.start
	end
	expectEq(#E, 13, "thirteen events")
	expectNear(Timing.TOTAL, 9.0, 1e-9, "9.0 s")
	expectNear(Timing.FADE_IN + Timing.BLACK_HOLD + Timing.SHOW + Timing.FADE_OUT, Timing.TOTAL, 1e-9, "total adds up")
	expectNear(Timing.SHOW_START, 0.6, 1e-9, "cut at 0.6")
	expectNear(Timing.SHOW, 8.0, 1e-9, "show 0.6-8.6")
	local function w(id, a, b)
		local s0, s1 = Timing.Window(id)
		expectNear(s0, a, 1e-9, id .. " start")
		expectNear(s1, b, 1e-9, id .. " end")
	end
	w("boss_fade_in", 2.0, 2.35)
	w("die_rise_turn120", 3.5, 4.8)
	w("reveal", 5.3, 5.3)
	w("boss_dissolve", 5.9, 6.4)
	w("hold_die_turn20", 6.4, 8.2)
	w("fade_out", 8.2, 8.6)
	w("restore", 8.6, 9.0)
	expectEq(Logic.Phase(0.1), "black", "black")
	expectEq(Logic.Phase(1.0), "gather", "gather")
	expectEq(Logic.Phase(4.0), "die_rise_turn120", "rise")
	expectEq(Logic.Phase(5.3), "reveal", "reveal instant")
	expectEq(Logic.Phase(7.0), "hold_die_turn20", "hold")
	expectEq(Logic.Phase(8.8), "restore", "restore")
	expectEq(Logic.Phase(9.0), nil, "past the end")
	expectEq(Logic.Phase(-0.1), nil, "before the start")
end)

test("data: one cutscene per drop id, each cutscene names its boss", function()
	for _, id in IDS do
		expect(Data.Cutscenes[id] ~= nil, id .. " has a cutscene")
		expect(Timing.IDS[id], id .. " is in the shared ids")
	end
	expectEq(Data.Cutscenes.XM03.boss, "CursedKing", "XM03 boss")
	expectEq(Data.Cutscenes.XM04.boss, "CourtJester", "XM04 boss")
	expectEq(Data.Cutscenes.XM05.boss, "GoblinKing", "XM05 boss")
	for _, id in IDS do
		local boss = Data.Cutscenes[id].boss
		expect(boss == nil or table.find(Bosses.List, boss) ~= nil, id .. " boss is a real variant")
	end
end)

test("every layer passes the emitter rules; events keep to six layers", function()
	eachLayer(function(id, e, layer)
		local err = FxCore.validateLayer(layer)
		expect(err == nil, id .. " " .. e.name .. ": " .. tostring(err))
		expect(
			EmitterLayers.validateExtras(layer) == nil,
			id .. " " .. e.name .. " extras: " .. tostring(EmitterLayers.validateExtras(layer))
		)
	end)
	for _, id in IDS do
		for _, list in { Data.Cutscenes[id].events, Data.Cutscenes[id].reducedEvents } do
			for _, e in list do
				expect(Data.ANCHORS[e.anchor], id .. " " .. e.name .. " anchor")
				expect(#e.layers <= FxCore.EMITTERS_PER_EFFECT, id .. " " .. e.name .. " layer count")
			end
		end
	end
end)

test("number sequences start at 0 and end at 1 (the engine rejects the whole event otherwise)", function()
	eachLayer(function(id, e, layer)
		for _, field in { "size", "transparency" } do
			local seq = layer[field]
			if type(seq) == "table" then
				expectEq(seq[1][1], 0, id .. " " .. e.name .. " " .. field .. " starts at 0")
				expectEq(seq[#seq][1], 1, id .. " " .. e.name .. " " .. field .. " ends at 1")
			end
		end
	end)
end)

test("no white colour stop anywhere", function()
	eachLayer(function(id, e, layer)
		for _, key in layer.color do
			local c = key[2]
			expect(math.min(c.R, c.G, c.B) < 0.85, id .. " " .. e.name .. " has a white stop")
		end
	end)
end)

test("rate layers are steady: rate x lifetime >= 3 and a burst at the window start", function()
	eachLayer(function(id, e, layer)
		if (layer.rate or 0) > 0 then
			expect(layer.rate * lifeMin(layer) >= 3, id .. " " .. e.name .. " rate x lifetime")
			expect(
				(layer.burst or 0) > 0 and (layer.at or 0) == layer.window[1],
				id .. " " .. e.name .. " burst at window start"
			)
		end
	end)
end)

test("the full timeline is empty of particles by the end of SHOW and follows the phases", function()
	for _, id in IDS do
		local cfg = Data.Cutscenes[id]
		-- XM04 / XM05: emission stops at stop_emitting (checked in their own tests below); drifting particles may live on inside the fade
		-- to black, the stage is destroyed at SHOW
		expect(
			id == "XM04" or id == "XM05" or Logic.LastParticleTime(cfg.events) <= Timing.SHOW - Data.END_BLACK + 0.2,
			id .. " last particle"
		)
		local starts = {}
		for _, e in cfg.events do
			starts[e.name] = e.at
		end
		expectNear(starts.Gather, 0, 1e-9, id .. " gather start")
		expectNear(starts.Rise, 3.5 - Timing.SHOW_START, 1e-9, id .. " rise start")
		expectNear(starts.Burst, 5.3 - Timing.SHOW_START, 1e-9, id .. " burst start")
		expect(Logic.LastParticleTime(cfg.reducedEvents) <= Data.REDUCED_HOLD + 1.5, id .. " reduced stays small")
	end
end)

test(
	"budgets: the cutscene owns its emitters; estimated live particles stay under ~600, every colour key is bright",
	function()
		local function value(c: Color3)
			return math.max(c.R, c.G, c.B)
		end
		for _, id in IDS do
			local emitters, peak = 0, 0
			local live, ends = {}, {}
			for i, e in Data.Cutscenes[id].events do
				emitters += #e.layers
				live[i], ends[i] = 0, 0
				for _, layer in e.layers do
					live[i] += FxCore.layerLive(layer, layer.burst or 0, layer.rate or 0)
					ends[i] = math.max(ends[i], FxCore.layerEnd(layer))
					for _, key in layer.color do
						expect(value(key[2]) >= 0.4, id .. " " .. e.name .. " colour key darker than 40% value")
					end
				end
			end
			for t = 0, Timing.SHOW, 0.05 do -- events alive together (an upper bound: every layer at its peak)
				local total = 0
				for i, e in Data.Cutscenes[id].events do
					if t >= e.at and t < e.at + ends[i] then
						total += live[i]
					end
				end
				peak = math.max(peak, total)
			end
			expect(emitters <= 60, id .. " emitters " .. emitters)
			expect(peak <= 600, id .. " estimated concurrent live " .. peak)
		end
	end
)

test(
	"light, silhouette key and screen pulse: bounded, peak at the reveal, zero outside the timeline, tint within 0.25",
	function()
		local S = Data.Stage
		expectEq(Logic.Light(-0.1), 0, "off before")
		expectEq(Logic.Light(Timing.TOTAL), 0, "off after")
		expect(Logic.Light(0.6) > 0.3 and Logic.Light(0.6) < 1, "gentle at the cut")
		expectNear(Logic.Light(5.55), S.lightPeak, 1e-6, "peak just after the reveal")
		for i = 0, 900 do
			local v = Logic.Light(i * 0.01)
			expect(v >= 0 and v <= S.lightPeak + 0.2, "light bounds at " .. i * 0.01)
		end
		expectNear(Logic.Light(8.59), 0.8, 1e-6, "light held through fade_out (the black overlay fades the end)")
		expectEq(Logic.Key(3), 0, "silhouette before the reveal")
		expectEq(Logic.Key(6), 1, "lit after the reveal")
		expectEq(Logic.Key(8.6), 1, "stays lit through fade_out (the black overlay fades the end)")
		expectEq(Logic.Pulse(5.29), 0, "no pulse before the reveal")
		expectNear(Logic.Pulse(5.45), 1, 1e-6, "pulse peak")
		expectEq(Logic.Pulse(6.6), 0, "pulse over")
		expectEq(Logic.Flash(5.29), 0, "no flash before the reveal")
		expectNear(Logic.Flash(5.45), 1, 1e-6, "flash peak 0.15 s after the reveal")
		expectEq(Logic.Flash(5.9), 0, "flash gone by 0.6 s")
		expectNear(Logic.GhostCap(3.4, 0.17), 1, 1e-9, "no cap before the silhouette")
		expectNear(Logic.GhostCap(4.4, 0.17), 0.17, 1e-9, "faint cap from the silhouette on")
		expect(S.tint <= 0.25, "tint cap")
		for _, id in { "XM03", "XM04", "XM05" } do -- one faint-but-visible boss ghost level to the end of the hold
			local k = Data.Cutscenes[id].ghostKeys
			for _, t in { 4.4, 5.4, 6.4, 7.5, 8.1 } do
				expectNear(
					math.min(Logic.Keys(k, t) * Data.Cutscenes[id].ghostPeak, Logic.GhostCap(t, S.ghostFaint)),
					S.ghostFaint,
					1e-6,
					id .. " ghost level at " .. t
				)
			end
		end
	end
)

test("texture keys: no colour-baked sprite whose tint turns the cutscene's palette muddy", function()
	-- S02_Starburst2 is baked cyan (69,240,254), L02_Diamond2 baked gold: both were swapped for white procedural sprites
	eachLayer(function(id, e, layer)
		expect(layer.texture ~= "FxTex_S02_Starburst2", id .. " " .. e.name .. " cyan burst")
		expect(layer.texture ~= "FxTex_L02_Diamond2", id .. " " .. e.name .. " gold diamond")
		expect(layer.texture ~= "FxTex_Ember" or id == "XM05", id .. " " .. e.name .. " ember")
	end)
end)

test("black overlay: fade in, cut, clear, end black, reveal", function()
	local start, len = Timing.FADE_IN, Timing.SHOW
	expectEq(Logic.Black(0, start, len), 0, "clear at start")
	expectNear(Logic.Black(Timing.FADE_IN / 2, start, len), 0.5, 1e-9, "half in")
	expectEq(Logic.Black(Timing.FADE_IN, start, len), 1, "black at the cut")
	expectEq(Logic.Black(start + Data.CUT_LIFT, start, len), 0, "stage visible")
	expectEq(Logic.Black(start + len / 2, start, len), 0, "clear mid show")
	expectNear(Logic.Black(start + len - Data.END_BLACK / 2, start, len), 0.125, 1e-9, "rising (eased in, cubic)")
	expectEq(Logic.Black(start + len, start, len), 1, "black at restore")
	expectNear(Logic.Black(start + len + Timing.FADE_OUT, start, len), 0, 1e-9, "revealed")
	expectEq(Logic.Black(1e6, start, len), 0, "never stuck black")
	expectEq(Logic.Black(3, math.huge, len), 1, "building keeps it black")
	for _, hold in { Data.REDUCED_HOLD } do
		expectNear(Logic.Black(start + hold + Timing.FADE_OUT, start, hold), 0, 1e-9, "reduced revealed")
	end
end)

test("GhostShow lifts the faint ghost level to its drawn level, continuous and monotone", function()
	local S = Data.Stage
	expectNear(Logic.GhostShow(0, S.ghostFaint, S.ghostSeen), 0, 1e-9, "nothing stays nothing")
	expectNear(
		Logic.GhostShow(S.ghostFaint, S.ghostFaint, S.ghostSeen),
		S.ghostSeen,
		1e-9,
		"the faint level is drawn at ghostSeen"
	)
	expectNear(Logic.GhostShow(1, S.ghostFaint, S.ghostSeen), 1, 1e-9, "a solid boss stays solid")
	local prev = 0
	for i = 0, 100 do
		local v = Logic.GhostShow(i / 100, S.ghostFaint, S.ghostSeen)
		expect(v >= prev - 1e-9 and v <= 1, "monotone and bounded at " .. i)
		prev = v
	end
end)

test("silhouette: die grows from its appearance, the boss dips in the reveal panel and returns for the hold", function()
	local span = { 3.5, 5.3 }
	expectNear(Logic.DieSize(3.4, span, 1.3), 1, 1e-9, "full size until the silhouette")
	expectNear(Logic.DieSize(5.3, span, 1.3), 1.3, 1e-9, "grown by the reveal")
	expectNear(Logic.DieSize(8, span, 1.3), 1.3, 1e-9, "and it stays")
	expectNear(Logic.SilProgress(3.5, span), 0, 1e-9, "rim starts thin")
	expectNear(Logic.SilProgress(5.3, span), 1, 1e-9, "rim grown at the reveal")
	expectNear(Logic.GhostLevel(5.0, 0.4, 0.28, 0.1), 0.4, 1e-9, "suspense level")
	expectNear(Logic.GhostLevel(5.8, 0.4, 0.28, 0.1), 0.1, 1e-9, "dip in the reveal panel")
	expectNear(Logic.GhostLevel(8, 0.4, 0.28, 0.1), 0.28, 1e-9, "hold level")
	expectNear(Logic.GhostLevel(8, 0.4, 0.28, -1), 0.28, 1e-9, "no dip: straight ease")
	expect(
		Logic.Black(Timing.TOTAL - 0.2 - Timing.FADE_OUT, Timing.SHOW_START, Timing.SHOW) < 0.2,
		"still lit at clock 8.4"
	)
end)

test("die, ghost and camera curves follow the timeline, are continuous and end settled", function()
	local S = Data.Stage
	expectNear(Logic.DieHeight(0.6), S.dieY, 0.3, "rests at home")
	expectNear(Logic.DieHeight(3.5), S.dieY, 0.3, "still home when the rise starts")
	expectNear(Logic.DieHeight(4.8), S.dieY + S.rise, 0.01, "apex when the turn ends")
	expectNear(Logic.DieHeight(8.6), S.dieY + S.rise, 0.01, "stays at the apex")
	expectNear(S.rise, 0.8 * S.unit, 1e-9, "rise 0.8 x unit")
	local prev = Logic.DieHeight(0)
	for i = 1, 900 do
		local h = Logic.DieHeight(i * 0.01)
		expect(math.abs(h - prev) < 0.2, "die jump at " .. i * 0.01)
		prev = h
	end
	expectNear(Logic.DieYaw(3.5), -math.rad(120), 1e-9, "starts 120 degrees short")
	expectNear(Logic.DieYaw(4.8), 0, 1e-9, "turn 120 done at 4.8")
	expectNear(Logic.DieYaw(6.4), 0, 1e-9, "still until 6.4")
	expectNear(Logic.DieYaw(5.3), 0, 1e-9, "hero pose at the reveal")
	expect(
		math.abs(Logic.DieYaw(7.0)) > 0.05 and math.abs(Logic.DieYaw(7.0)) <= math.rad(S.holdSwing) + 1e-9,
		"hold sways about the hero pose"
	)
	expectNear(Logic.DieYaw(8.2), 0, 1e-9, "back on the hero pose at 8.2")
	expectNear(Logic.DieYaw(8.6), 0, 1e-9, "stays there")
	for _, id in { "XM03", "XM04", "XM05" } do
		expect(
			type(Data.Cutscenes[id].heroYaw) == "number" and type(Data.Cutscenes[id].heroPitch) == "number",
			id .. " hero pose"
		)
	end
	expectEq(Logic.GhostAlpha(1.9), 0, "no ghost before boss_fade_in")
	expectNear(Logic.GhostAlpha(2.35), 1, 1e-9, "full ghost after the fade in")
	expectEq(Logic.GhostAlpha(5.8), 1, "full ghost until the dissolve")
	expectEq(Logic.GhostAlpha(6.4), 0, "ghost gone after the dissolve")
	expectEq(Logic.GhostAlpha(8.5), 0, "no ghost at the end")
	expectEq(Logic.DiePulse(0), 1, "no pulse early")
	expect(Logic.DiePulse(5.55) > 1.1, "pulse peaks after the reveal")
	local c0, c1 = Logic.Camera(0), Logic.Camera(Timing.TOTAL)
	expect(c1.pos.Z < c0.pos.Z, "push in")
	expectNear(Logic.Camera(8.2).pos.Z, c1.pos.Z, 1e-9, "settled at the last key")
	local mid, last = Logic.Camera(2.05), Logic.Camera(0.6)
	expect(mid.pos.Z < last.pos.Z and mid.pos.Z > Logic.Camera(3.5).pos.Z, "eases between keys")
end)

test("camera keyframes: ordered, FOV 35, target (0,3,0) x unit, the die ends at (0,3,0) x unit", function()
	local S = Data.Stage
	for i, k in S.camera do
		expect(i == 1 or k.t > S.camera[i - 1].t, "key times rise")
		expectEq(k.fov, 35, "fov")
		expectNear(k.target.Y, 3 * S.unit, 1e-9, "target y")
	end
	expectNear(S.camera[1].pos.Z, 12 * S.unit, 1e-9, "start z")
	expectNear(S.dieY + S.rise, 3 * S.unit, 1e-9, "die ends at (0, 3, 0)")
end)

test("event scheduling fires each event once, including one at t = 0", function()
	local list = { { at = 0 }, { at = 1 }, { at = 2.2 } }
	local last, fired = -math.huge, 0
	for t = 0, 6, 1 / 30 do
		fired += #Logic.Due(list, last, t)
		last = t
	end
	expectEq(fired, 3, "every event once")
end)

test("DropIds picks only new boss Mythic entries", function()
	local loot = {
		{ Id = "TabletCommon", Count = 1 },
		{ Id = "XM03", Count = 1 },
		{ Id = "Gems", Count = 30 },
		{ Id = "XM05", Count = 1 },
		{ Id = "M04", Count = 1 }, -- a Mythic that is not a boss die
	}
	expectEq(#Logic.DropIds(loot, 0, Timing.IDS), 2, "both boss dice")
	expectEq(#Logic.DropIds(loot, 2, Timing.IDS), 1, "only entries after `from`")
	expectEq(Logic.DropIds(loot, 2, Timing.IDS)[1], "XM05", "the id")
	expectEq(#Logic.DropIds(loot, 5, Timing.IDS), 0, "nothing new")
	expectEq(#Logic.DropIds(nil, 0, Timing.IDS), 0, "no loot table")
	expectEq(#Logic.DropIds({ "junk", { Id = 5 } }, 0, Timing.IDS), 0, "junk entries")
end)

test("registration: LootFeed starts the cutscene from new Loot entries and the director restores everything", function()
	local feed = __sources[LOOT]
	expect(feed:find("DropIds(loot, from, DropCutscene.IDS)", 1, true) ~= nil, "feed asks for the new boss drops")
	expect(feed:find("startDropCutscenes(loot, seen)", 1, true) ~= nil, "called with the already-shown count")
	expect(feed:find("pcall(function()", 1, true) ~= nil, "feed is shielded from a broken cutscene")
	local director = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Play/DropCutscene/DropCutscene"]
	for _, needle in
		{
			"Timing.TOTAL + 2",
			"RollMusicDuck.Duck",
			"RollMusicDuck.Restore",
			"freezeT",
			"UnbindFromRenderStep",
			"GuiService.MenuOpened",
			"CameraType = r.saved.type",
			"MoveControls.Hold, r, false",
			"r.post",
		}
	do
		expect(director:find(needle, 1, true) ~= nil, "director has " .. needle)
	end
	expect(
		director:find("ReplicatedStorage.Shared", 1, true) ~= nil and director:find("Remote", 1, true) == nil,
		"no network use"
	)
end)

test("boss stage clone drops the throne / legs / base pieces; XM03 reveal rays and wash sit behind the die", function()
	local director = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Play/DropCutscene/DropCutscene"]
	for _, needle in { "HIDE_BELOW", '"Throne"', '"Boot"', '"_Leg"', "p:Destroy()" } do
		expect(director:find(needle, 1, true) ~= nil, "director has " .. needle)
	end
	for _, e in Data.Cutscenes.XM03.events do
		if e.name == "Burst" or e.name == "BurstFront" then
			for _, layer in e.layers do
				local z = if layer.attOffset then layer.attOffset[3] else 0
				expect(
					layer.texture ~= "FxTex_Spike"
							and layer.texture ~= "FxTex_Streak"
							and layer.texture ~= "FxTex_SoftGlow"
						or z <= 0,
					e.name .. " ray / wash layer is not in front of the die"
				)
			end
		end
	end
end)

test(
	"XM04 rebuild: <= 8 emitters emitting at once, <= 150 live (Full), stop at 8.2, silhouette / ghost / camera data",
	function()
		local cfg = Data.Cutscenes.XM04
		local function span(e, layer): (number, number)
			local a = e.at + (layer.window and layer.window[1] or layer.at or 0)
			local b = e.at
				+ (layer.window and layer.window[2] or ((layer.at or 0) + FxCore.layerEnd(layer) - (layer.at or 0)))
			return a, b
		end
		local peakEmitting, peakLive = 0, 0
		for t = 0, Timing.SHOW, 0.05 do
			local emitting, live = 0, 0
			for _, e in cfg.events do
				for _, layer in e.layers do
					local life = if type(layer.lifetime) == "table" then layer.lifetime[2] else layer.lifetime
					local a, b = span(e, layer)
					local w = layer.window
					if if w then t >= a and t < b else t >= a and t < a + life then
						emitting += 1
					end
					if w then
						local overlap = math.max(0, math.min(t, e.at + w[2]) - math.max(t - life, e.at + w[1]))
						live += (layer.rate or 0) * overlap
					end
					local at = e.at + (layer.at or 0)
					if t >= at and t < at + life then
						live += layer.burst or 0
					end
					expect(not w or e.at + w[2] <= Timing.SHOW - Data.END_BLACK + 1e-6, "emission stops by 7.6")
				end
			end
			peakEmitting, peakLive = math.max(peakEmitting, emitting), math.max(peakLive, live)
		end
		expect(peakEmitting <= 8, "emitters at once " .. peakEmitting)
		expect(peakLive <= 150, "estimated live " .. peakLive)
		local lights = 2 + (if cfg.rimLights == 1 then 1 else 2) -- key + burst + boss rim lights
		expect(lights <= 3, "lights")
		expectEq(Logic.DieMode(3.0, cfg.dieSil), "hidden", "no die before the silhouette")
		expectEq(Logic.DieMode(4.0, cfg.dieSil), "sil", "silhouette")
		expectEq(Logic.DieMode(5.3, cfg.dieSil), "real", "the real die at the reveal")
		expectEq(Logic.Keys(cfg.ghostKeys, 1.0), 0, "no boss before 2.0")
		expectEq(Logic.Keys(cfg.ghostKeys, 3.0), 1, "boss full in panel 3")
		expect(Logic.Keys(cfg.ghostKeys, 6.0) > 0 and Logic.Keys(cfg.ghostKeys, 6.0) < 0.3, "faint ghost in the hold")
		for i, k in cfg.camera do
			expect(i == 1 or k.t > cfg.camera[i - 1].t, "camera key times rise")
		end
		expectNear(Logic.Camera(0.6, cfg.camera).pos.Z, cfg.camera[1].pos.Z, 1e-9, "camera starts on key 1")
	end
)

test(
	"XM05 rebuild: <= 8 emitters emitting at once, <= 150 live (Full), stop at 8.2, silhouette / ghost / camera data",
	function()
		local cfg = Data.Cutscenes.XM05
		local peakEmitting, peakLive = 0, 0
		for t = 0, Timing.SHOW, 0.05 do
			local emitting, live = 0, 0
			for _, e in cfg.events do
				for _, layer in e.layers do
					local life = if type(layer.lifetime) == "table" then layer.lifetime[2] else layer.lifetime
					local w = layer.window
					if w then
						local a, b = e.at + w[1], e.at + w[2]
						emitting += if t >= a and t < b then 1 else 0
						live += (layer.rate or 0) * math.max(0, math.min(t, b) - math.max(t - life, a))
						expect(b <= Timing.SHOW - Data.END_BLACK + 1e-6, "emission stops by 7.6")
					end
					local at = e.at + (layer.at or 0)
					if t >= at and t < at + life then
						live += layer.burst or 0
						emitting += if w then 0 else 1 -- a one-shot burst counts while its particles live
					end
				end
			end
			peakEmitting, peakLive = math.max(peakEmitting, emitting), math.max(peakLive, live)
		end
		expect(peakEmitting <= 8, "emitters at once " .. peakEmitting)
		expect(peakLive <= 150, "estimated live " .. peakLive)
		expectEq(2 + (if cfg.rimLights == 1 then 1 else 2), 3, "key + burst + one rim light")
		expectEq(Logic.DieMode(3.0, cfg.dieSil), "hidden", "no die before the silhouette")
		expectEq(Logic.DieMode(4.0, cfg.dieSil), "sil", "silhouette")
		expectEq(Logic.DieMode(5.3, cfg.dieSil), "real", "the real die at the reveal")
		expectEq(Logic.Keys(cfg.ghostKeys, 1.0), 0, "no boss before 2.0")
		expect(Logic.Keys(cfg.ghostKeys, 3.0) > 0.85, "boss large in panel 3")
		expect(Logic.Keys(cfg.ghostKeys, 6.0) > 0 and Logic.Keys(cfg.ghostKeys, 6.0) < 0.3, "faint ghost in the hold")
		for i, k in cfg.camera do
			expect(i == 1 or k.t > cfg.camera[i - 1].t, "camera key times rise")
		end
		expect(
			cfg.bossPose.bossHeight > 0 and cfg.reducedPoseT >= Timing.Window("hold_die_turn20"),
			"boss pose, reduced still is the hold"
		)
	end
)

test(
	"XM03 rebuild: <= 8 emitters emitting at once, <= 150 live (Full), stop at 8.2, silhouette / ghost / camera / boss data",
	function()
		local cfg = Data.Cutscenes.XM03
		local peakEmitting, peakLive = 0, 0
		for t = 0, Timing.SHOW, 0.05 do
			local emitting, live = 0, 0
			for _, e in cfg.events do
				for _, layer in e.layers do
					local life = if type(layer.lifetime) == "table" then layer.lifetime[2] else layer.lifetime
					local w = layer.window
					if w then
						local a, b = e.at + w[1], e.at + w[2]
						emitting += if t >= a and t < b then 1 else 0
						live += (layer.rate or 0) * math.max(0, math.min(t, b) - math.max(t - life, a))
						expect(b <= Timing.SHOW - Data.END_BLACK + 1e-6, "emission stops by 7.6")
					end
					local at = e.at + (layer.at or 0)
					if t >= at and t < at + life then
						live += layer.burst or 0
						emitting += if w then 0 else 1 -- a one-shot burst counts while its particles live
					end
				end
			end
			peakEmitting, peakLive = math.max(peakEmitting, emitting), math.max(peakLive, live)
		end
		expect(peakEmitting <= 8, "emitters at once " .. peakEmitting)
		expect(peakLive <= 150, "estimated live " .. peakLive)
		expectEq(2 + (if cfg.rimLights == 1 then 1 else 2), 3, "key + burst + one rim light")
		expectEq(Logic.DieMode(3.0, cfg.dieSil), "hidden", "no die before the silhouette")
		expectEq(Logic.DieMode(4.0, cfg.dieSil), "sil", "silhouette")
		expectEq(Logic.DieMode(5.3, cfg.dieSil), "real", "the real die at the reveal")
		expectEq(Logic.Keys(cfg.ghostKeys, 1.0), 0, "no boss before 2.0")
		expect(Logic.Keys(cfg.ghostKeys, 3.0) > 0.85, "boss large in panel 3")
		expect(
			Logic.Keys(cfg.ghostKeys, 4.5) > 0.1 and Logic.Keys(cfg.ghostKeys, 4.5) < 0.3,
			"faint ghost in the suspense"
		)
		expect(Logic.Keys(cfg.ghostKeys, 6.0) > 0 and Logic.Keys(cfg.ghostKeys, 6.0) < 0.3, "faint ghost in the hold")
		for i, k in cfg.camera do
			expect(i == 1 or k.t > cfg.camera[i - 1].t, "camera key times rise")
		end
		expect(
			cfg.bossPose.bossHeight > 0 and cfg.reducedPoseT >= Timing.Window("hold_die_turn20"),
			"boss pose, reduced still is the hold"
		)
	end
)

local Audio = require(Folder.DropCutsceneAudio)

test("audio: every boss has its full cue set and the reduced pair, ordered on the 9 s clock", function()
	for _, id in IDS do
		local full, reduced = Audio.Plan(id, false), Audio.Plan(id, true)
		expect(#full >= 23, id .. " full cues " .. #full)
		expectEq(#reduced, 2, id .. " reduced pair")
		for _, plan in { full, reduced } do
			for i, cue in plan do
				expect(cue.start >= 0 and cue.start + cue.dur <= Timing.TOTAL + 1e-6, cue.id .. " inside 0-9 s")
				expect(i == 1 or cue.start >= plan[i - 1].start, cue.id .. " in start order")
				expect(cue.bus == "CutsceneSfx" or cue.bus == "CutsceneScore", cue.id .. " bus")
				expect(cue.volume > 0 and cue.volume <= 1, cue.id .. " volume")
			end
		end
		local loops = 0
		for _, cue in full do
			loops += if cue.loop then 1 else 0
		end
		expectEq(loops, 1, id .. " one looped bed")
	end
	expectEq(#Audio.Plan("nope", false), 0, "unknown boss is silent")
end)

test("audio: the reveal hit is on the reveal beat and the XM04 second hit on its own beat", function()
	local function startsAt(id, t)
		for _, cue in Audio.Plan(id, false) do
			if math.abs(cue.start - t) < 1e-6 then
				return true
			end
		end
		return false
	end
	for _, id in IDS do
		expect(startsAt(id, (Timing.Window("reveal"))), id .. " cue on the reveal")
		expect(startsAt(id, (Timing.Window("fade_out"))), id .. " cue on fade_out")
	end
	expect(startsAt("XM04", (Timing.Window("m04_second_burst"))), "XM04 second burst cue")
end)

test("audio: gain follows master x SoundEffects (sfx bus) or master x Music (score bus)", function()
	expectNear(Audio.Gain("CutsceneSfx", 100, 50, 10), 0.5, 1e-9, "sfx")
	expectNear(Audio.Gain("CutsceneScore", 100, 50, 10), 0.1, 1e-9, "score")
	expectEq(Audio.Gain("CutsceneSfx", 0, 100, 100), 0, "muted master")
end)

test("audio: Update fires each cue once in order; Stop silences the rest and clears the players", function()
	local fired = {}
	local h = Audio.Start("XM03", false, function(_, cue)
		table.insert(fired, cue.id)
	end)
	h:Update(0)
	expectEq(fired[1], "M03_c01", "sting at t=0")
	h:Update(0)
	local n = #fired
	expectEq(n, 1, "no double fire")
	h:Update(1.0)
	expect(#fired > n, "cues due at 0.6 fire by 1.0")
	h:Update(5.3)
	expect(table.find(fired, "M03_c15") ~= nil, "reveal cue fired")
	h.players = { { player = { Parent = nil } :: any, endAt = 8.2 } }
	h:Stop()
	expectEq(#h.players, 0, "players cleared")
	local after = #fired
	h:Update(9.0)
	expectEq(#fired, after, "nothing fires after Stop")
	local r = Audio.Start("XM03", true, function(_, cue)
		table.insert(fired, cue.id)
	end)
	r:Update(9.0)
	expect(table.find(fired, "M03_r01") ~= nil and table.find(fired, "M03_r02") ~= nil, "reduced plays the pair only")
	expectEq(#fired, after + 2, "and nothing else")
end)

test("audio: the director starts, ticks and stops the audio", function()
	local src = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Play/DropCutscene/DropCutscene"]
	expect(src ~= nil, "director source")
	if src then
		expect(src:find("Audio.Start(id, reduced)", 1, true) ~= nil, "started")
		expect(src:find("r.audio:Update(", 1, true) ~= nil, "ticked")
		expect(src:find("r.audio.Stop", 1, true) ~= nil, "stopped in finish")
	end
end)
