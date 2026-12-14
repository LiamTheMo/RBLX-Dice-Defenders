-- Drop cutscene pure helpers (no Roblox services): the black overlay curve, phase names, die / ghost / camera / light curves, all sampled from Timing.EVENTS,
-- event scheduling, and which new State.Loot entries start a cutscene. The director (DropCutscene) only applies these.
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)
local Data = require(script.Parent.DropCutsceneData)

local Logic = {}

local S = Data.Stage

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function smooth(x: number): number -- ease in and out
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Every curve below takes t on the cutscene clock (0 = Start, 0.6 = SHOW start, TOTAL = 9.0) and samples Timing.EVENTS.
local function win(id: string): (number, number)
	return Timing.Window(id)
end

-- 0 before a, 1 after b, eased in between.
local function ramp(t: number, a: number, b: number): number
	if b <= a then
		return if t >= a then 1 else 0
	end
	return smooth((t - a) / (b - a))
end

-- Id of the timeline event running at t (the latest start <= t; zero-length events win only at their own instant), nil outside [0, TOTAL).
function Logic.Phase(t: number): string?
	if t < 0 or t >= Timing.TOTAL then
		return nil
	end
	local name, best = nil, -1
	for _, e in Timing.EVENTS do
		local s = e.start / 1000
		if s <= t and s >= best and (e["end"] / 1000 > t or e["end"] == e.start and s == t) then
			name, best = e.id, s
		end
	end
	return name
end

-- Black overlay opacity (0 clear .. 1 black) t seconds after Start. The stage is cut to at showStart (>= FADE_IN: the
-- director holds the black until the stage is built); the SHOW lasts showLen; the black rises again over the last
-- END_BLACK of it (fade_out) and lifts over FADE_OUT once the world is restored (restore).
function Logic.Black(t: number, showStart: number, showLen: number, lift: number?): number
	local cut = lift or Data.CUT_LIFT -- Tune cutLift: a boss whose first beat must read lifts the black faster
	local s = t - showStart
	if s < 0 then
		return clamp01(t / Timing.FADE_IN)
	elseif s < cut then
		return 1 - s / cut
	elseif s < showLen - Data.END_BLACK then
		return 0
	elseif s < showLen then
		local u = (s - (showLen - Data.END_BLACK)) / Data.END_BLACK
		return u * u * u -- ease in hard: the lit die and its sparks stay through most of fade_out (still lit at clock 8.4)
	end
	return clamp01(1 - (s - showLen) / Timing.FADE_OUT)
end

-- Die centre height (studs above the stage floor): rest with a bob, ease up S.rise over die_rise_turn120, then it stays.
function Logic.DieHeight(t: number): number
	local a, b = win("die_rise_turn120")
	local bob = S.bob * math.sin(t * math.pi * 2 / 1.6)
	local u = ramp(t, a, b)
	return S.dieY + S.rise * u + bob * (1 - u)
end

-- Yaw offset from the hero pose about world up (radians): S.dieSpin degrees short at the start of die_rise_turn120, zero from
-- the end of it (so the reveal is the hero pose), then a +-S.holdSwing sway over hold_die_turn20 that ends back on zero.
function Logic.DieYaw(t: number): number
	local a, b = win("die_rise_turn120")
	local c, d = win("hold_die_turn20")
	return -math.rad(S.dieSpin) * (1 - ramp(t, a, b)) + math.rad(S.holdSwing) * math.sin(2 * math.pi * ramp(t, c, d))
end

-- Die scale multiplier: a short pulse at the reveal.
function Logic.DiePulse(t: number): number
	local u = (t - win("reveal")) / 0.5
	if u < 0 or u > 1 then
		return 1
	end
	return 1 + 0.12 * math.sin(u * math.pi)
end

-- Boss ghost opacity 0..1: in over boss_fade_in, held through boss_hold .. reveal, out over boss_dissolve.
function Logic.GhostAlpha(t: number): number
	local i0, i1 = S.ghostIn[1], S.ghostIn[2]
	local o0, o1 = S.ghostOut[1], S.ghostOut[2]
	return ramp(t, i0, i1) * (1 - ramp(t, o0, o1))
end

-- Ceiling on the boss level 0..1: 1 until the silhouette phase (die_rise_turn120 start), then eased down to `faint` by +0.8 s.
function Logic.GhostCap(t: number, faint: number): number
	local a = win("die_rise_turn120")
	return lerp(1, faint, ramp(t, a, a + 0.8))
end

-- The ghost level a cutscene's keys reach (<= `faint` once he is a ghost) shown at `seen` instead, continuous and monotone: the keys' 0.18
-- is a design level, the lit model at 0.18 vanished behind the die.
function Logic.GhostShow(a: number, faint: number, seen: number): number
	if a <= faint then
		return a * seen / faint
	end
	return seen + (a - faint) * (1 - seen) / (1 - faint)
end

-- Boss level through suspense -> reveal -> hold: `seen` until the reveal, then (when dip >= 0) down to `dip` for the reveal panel,
-- eased up to `hold` once boss_dissolve ends; without a dip the old straight ease seen -> hold over the first 1.1 s of the reveal.
function Logic.GhostLevel(t: number, seen: number, hold: number, dip: number): number
	if dip < 0 then
		return seen + (hold - seen) * Logic.GhostHold(t)
	end
	local r0 = win("reveal")
	local _, e = win("boss_dissolve")
	local down = ramp(t, r0, r0 + 0.2)
	local up = ramp(t, e, e + 0.8)
	return lerp(lerp(seen, dip, down), hold, up)
end

-- Die size multiplier: 1 until the silhouette appears, then eased up to `mul` by the reveal (a bigger die in the frame), then it stays.
function Logic.DieSize(t: number, span: { number }?, mul: number): number
	if span == nil then
		return 1
	end
	return lerp(1, mul, ramp(t, span[1], span[2]))
end

-- Silhouette progression 0 -> 1 from its appearance to the reveal (drives the rim grow / brighten).
function Logic.SilProgress(t: number, span: { number }): number
	return ramp(t, span[1], span[2])
end

-- 0 -> 1 as the die is revealed (ghost level eases from its suspense level to its hold level).
function Logic.GhostHold(t: number): number
	return ramp(t, win("reveal"), win("reveal") + 1.1)
end

-- 0 -> 1 over the first 0.8 s of the silhouette phase: the boss grows / rises (Data.Tune) as the camera pulls back to the die.
function Logic.GhostGrow(t: number): number
	local a = win("die_rise_turn120")
	return ramp(t, a, a + 0.8)
end

-- 0 -> 1 over the first 0.8 s of the silhouette phase: the group is lifted in the frame (Data.Stage.frameLift).
Logic.FrameLift = Logic.GhostGrow

-- Reveal flash 0..1: up to the peak 0.15 s after the reveal, then a quick squared fall to 0 at 0.6 s (a burst, never a held veil);
-- 0 elsewhere (one flash, well under 3 per second).
function Logic.Flash(t: number): number
	local u = t - win("reveal")
	if u < 0 or u >= 0.6 then
		return 0
	elseif u < 0.15 then
		return smooth(u / 0.15)
	end
	local x = 1 - (u - 0.15) / 0.45
	return x * x
end

-- Flash colour mix 0 (warm white) -> 1 (lifted palette colour) over the first 0.25 s of the flash.
function Logic.FlashMix(t: number): number
	return ramp(t, win("reveal"), win("reveal") + 0.25)
end

-- Piecewise-linear value 0..1 from keys { { t, v }, ... } on the cutscene clock (clamped at both ends): a cutscene's own
-- boss ghost level (Data.Cutscenes[id].ghostKeys) instead of GhostAlpha.
function Logic.Keys(keys: { { number } }, t: number): number
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t <= b[1] then
			return lerp(a[2], b[2], (t - a[1]) / math.max(b[1] - a[1], 1e-6))
		end
	end
	return keys[#keys][2]
end

-- Silhouette phase of the die: "hidden" before sil, "sil" (black, rim lit) until real, "real" after; span = { sil, real } clock seconds.
function Logic.DieMode(t: number, span: { number }?): string
	if span == nil or t >= span[2] then
		return "real"
	end
	return if t >= span[1] then "sil" else "hidden"
end

-- Ghost tint blend 0 -> 1 from the fade in to the end of the dissolve (first palette colour to last).
function Logic.GhostMix(t: number): number
	return ramp(t, S.ghostIn[1], S.ghostOut[2])
end

-- Camera (stage offsets from the origin): eased keyframes S.camera (clock times, clamped at both ends).
-- Returns { pos, target, fov }.
function Logic.Camera(t: number, cameraKeys: any?): { pos: Vector3, target: Vector3, fov: number }
	local keys = cameraKeys or S.camera -- a cutscene may bring its own keys (Data.Cutscenes[id].camera)
	local first, last = keys[1], keys[#keys]
	if t <= first.t then
		return { pos = first.pos, target = first.target, fov = first.fov }
	elseif t >= last.t then
		return { pos = last.pos, target = last.target, fov = last.fov }
	end
	for i = 2, #keys do
		local b = keys[i]
		if t < b.t then
			local a = keys[i - 1]
			local u = (t - a.t) / (b.t - a.t)
			if b.ease == "smooth" then
				u = smooth(u)
			end
			return {
				pos = a.pos + (b.pos - a.pos) * u,
				target = a.target + (b.target - a.target) * u,
				fov = lerp(a.fov, b.fov, u),
			}
		end
	end
	return { pos = last.pos, target = last.target, fov = last.fov }
end

-- World camera CFrame for a Logic.Camera value.
function Logic.CameraCf(origin: Vector3, c: { pos: Vector3, target: Vector3 }): CFrame
	return CFrame.lookAt(origin + c.pos, origin + c.target)
end

-- Silhouette key 0..1: 0 = the dark stage (die only rim lit), 1 = revealed; rises over the reveal flash and stays (the black overlay
-- alone fades the end: lowering the light as well dimmed the die to a flat grey before the screen went black).
function Logic.Key(t: number): number
	local r0 = win("reveal")
	return ramp(t, r0, r0 + 0.3)
end

-- PointLight brightness on the die (0 = off): a gentle breath through gather, a swell through the rise, a peak at the
-- reveal that settles to a glow (held through fade_out). Look only.
function Logic.Light(t: number): number
	local r0 = win("reveal")
	local f0 = win("fade_out")
	local a, b = win("die_rise_turn120")
	if t < 0 or t >= Timing.TOTAL then
		return 0
	elseif t < b then
		return lerp(0.5, 1.2, ramp(t, a - 1, b)) + 0.1 * math.sin(t * 6)
	elseif t < r0 then
		return 1.2
	elseif t < r0 + 0.25 then
		return lerp(1.2, S.lightPeak, (t - r0) / 0.25)
	end
	return lerp(S.lightPeak, 0.8, ramp(t, r0 + 0.25, f0)) -- settles at 0.8 and stays through fade_out (the black overlay fades the end)
end

-- Light column opacity 0..1 under the die: in over the first third of die_rise_turn120, held, out just after the reveal.
function Logic.Column(t: number): number
	local a, b = win("die_rise_turn120")
	local r0 = win("reveal")
	return ramp(t, a, a + (b - a) / 3) * (1 - ramp(t, r0, r0 + 0.4))
end

-- Screen tint / bloom pulse 0..1 at the reveal (up in 0.15 s, back to 0 by 1.2 s later); 0 everywhere else.
function Logic.Pulse(t: number): number
	local u = t - win("reveal")
	if u < 0 or u >= 1.2 then
		return 0
	elseif u < 0.15 then
		return u / 0.15
	end
	return 1 - smooth((u - 0.15) / 1.05)
end

-- Events whose `at` lies in [a, b): call with a = -math.huge the first time so an event at 0 fires.
function Logic.Due(list: { { at: number } }, a: number, b: number): { any }
	local out = {}
	for _, e in list do
		if e.at >= a and e.at < b then
			table.insert(out, e)
		end
	end
	return out
end

-- Ids of the loot entries from index `from` on whose Id starts a cutscene (ids = Timing.IDS); LootFeed owns `from`.
function Logic.DropIds(loot: any, from: number, ids: { [string]: boolean }): { string }
	local out = {}
	if type(loot) ~= "table" then
		return out
	end
	for i = math.max(from, 0) + 1, #loot do
		local entry = loot[i]
		if type(entry) == "table" and type(entry.Id) == "string" and ids[entry.Id] then
			table.insert(out, entry.Id)
		end
	end
	return out
end

-- Longest time any emitter of the full timeline can still be alive (seconds from SHOW start), for the spec.
function Logic.LastParticleTime(list: { any }): number
	local last = 0
	for _, e in list do
		for _, layer in e.layers do
			local life = layer.lifetime
			life = if type(life) == "table" then math.max(life[1], life[2]) else life
			local ends = (layer.at or 0) + life
			if layer.window then
				ends = math.max(ends, layer.window[2] + life)
			end
			last = math.max(last, e.at + ends)
		end
	end
	return last
end

return Logic
