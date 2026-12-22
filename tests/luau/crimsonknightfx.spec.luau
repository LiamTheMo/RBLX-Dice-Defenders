-- CrimsonKnightFxData: every Crimson Knight ability has telegraph / cast / impact beats, Feel recipes and known layers, every
-- particle spec obeys the EmitterLayers caps, every texture / mesh key exists, uploaded sprite ids are listed, the curves behave,
-- the registry routes the kit.

local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Effects = Client.Effects
local Data = require(Effects.Boss.CrimsonKnightFxData)
local Registry = require(Effects.Boss.BossFxRegistry)
local FxCore = require(Effects.FxCore)
local FxMeshes = require(Effects.FxMeshes)
local FxTextures = require(Effects.FxTextures)
local EmitterLayers = require(Effects.EmitterLayers)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)

test("every ability has telegraph, cast and impact beats, Feel recipes and known kit sets", function()
	expectEq(#Data.Abilities, 5, "five abilities")
	for _, id in Data.Abilities do
		local beats = Data.Beats[id]
		expect(beats ~= nil, id .. " has beats")
		for _, beat in { "Telegraph", "Cast", "Impact" } do
			expect(type(beats[beat]) == "string" and #beats[beat] > 10, id .. " " .. beat)
		end
		expect(#beats.Feel > 0 and #beats.Mockups > 0 and #beats.Kit > 0, id .. " feel / mockups / kit")
		for _, name in beats.Feel do
			expect(Data.Feel[name] ~= nil, id .. " feel " .. name)
		end
		for _, name in beats.Layers do
			expect(Data.Sets[name] ~= nil and #Data.Sets[name] > 0, id .. " set " .. name)
		end
		expect(Lib.Abilities[id] ~= nil, id .. " exists in BossAbilityLib")
	end
	for _, kind in Data.ObjectKinds do
		expect(Data.ObjectSpec[kind] ~= nil, kind .. " spec")
	end
	for name, m in Data.Moments do
		expect(#m.Mockups > 0 and #m.Note > 5, name .. " moment")
		for _, set in m.Layers do
			expect(Data.Sets[set] ~= nil, name .. " set " .. set)
		end
	end
end)

test(
	"every kit group respects the EmitterLayers caps (<= 6 layers, ~150 live, lifetime <= 2 s, rate <= 100, burst <= 40)",
	function()
		local n, groups = 0, 0
		for name, set in Data.Sets do
			n += 1
			for gi, g in set do
				groups += 1
				local tag = name .. "#" .. gi
				expect(FxCore.validateSpec(g.layers) == nil, tag .. ": " .. tostring(FxCore.validateSpec(g.layers)))
				expect(g.offset ~= nil and g.up ~= nil, tag .. " offset / aim")
				local live = 0
				for _, layer in g.layers do
					for _, field in { "size", "transparency", "color", "squash" } do
						local keys = layer[field]
						if type(keys) == "table" then
							for i = 2, #keys do
								expect(keys[i][1] > keys[i - 1][1], tag .. " " .. field .. " keypoint times ascend")
							end
							expect(keys[1][1] == 0 and keys[#keys][1] == 1, tag .. " " .. field .. " spans 0..1")
						end
					end
					expect(
						EmitterLayers.validateExtras(layer) == nil,
						tag .. " extras " .. tostring(EmitterLayers.validateExtras(layer))
					)
					expect(layer.drag == nil or layer.drag >= 0, tag .. " no negative drag (use shapeInOut Inward)")
					live += FxCore.layerLive(layer, math.ceil((layer.burst or 0) / 2), math.ceil((layer.rate or 0) / 2))
				end
				expect(live <= FxCore.LIVE_PER_EFFECT, tag .. " Low estimate " .. live)
			end
		end
		expect(n >= 25 and groups >= n, "sets exist: " .. n .. " sets, " .. groups .. " groups")
	end
)

test(
	"the kit dumps are replayed whole: every emitter resolves a texture, coverage and the Slash Example timeline hold",
	function()
		local total = 0
		for name, dump in Data.Kit do
			expect(#dump.emitters > 0, name .. " has emitters")
			for _, e in dump.emitters do
				total += 1
				expect(
					FxCore.EMITTER_TEXTURES[e.tex] ~= nil,
					name .. "." .. tostring(e.n) .. " texture " .. tostring(e.tex)
				)
				expect(
					type(e.size) == "table" and #e.size >= 2 and type(e.lifetime) == "table",
					name .. " keeps the kit curves"
				)
			end
			local cov = Data.Coverage[dump.name]
			expect(cov ~= nil and cov.used > 0, name .. " is replayed by at least one set")
		end
		expectEq(#Data.Kit.SlashExample.emitters, 32, "Slash Example dump has all 32 emitters")
		expectEq(#Data.Kit.ParryBurst.emitters, 9, "Parry burst dump has all 9 emitters")
		expectEq(#Data.Kit.Pull.emitters, 13, "Pull dump has all 13 emitters")
		-- the row cut is NOT the whole Slash Example (no blue disc / rings): only its star flare + our shard slivers
		expect(Data.Sets.BR_RowCombo == nil and Data.Sets.BR_RowHit == nil, "the whole slash combo is gone")
		expect(Data.Sets.BR_RowStar ~= nil and #Data.Sets.BR_RowStar > 0, "row end star flare")
		-- the Astral Copy glyph ("Wiggly") emitters are excluded from the launch / brake replay
		local wiggly, plain = 0, 0
		for _, e in Data.Kit.AstralCopy.emitters do
			if string.find(e.n or "", "Wiggly", 1, true) then
				wiggly += 1
			else
				plain += 1
			end
		end
		local used = 0
		for _, name in { "BR_Launch", "BR_Brake" } do
			for _, g in Data.Sets[name] do
				used += #g.layers
			end
		end
		expect(
			wiggly > 0 and used <= plain,
			"glyph emitters are not replayed: " .. used .. " layers of " .. plain .. " plain"
		)
		expect(total >= 150, "kit emitters dumped: " .. total)
		expect(#Data.Clamps > 0, "clamps are listed")
	end
)

test("no unknown texture or mesh keys, uploaded sprites are listed with ids", function()
	for name, set in Data.Sets do
		for _, g in set do
			for _, layer in g.layers do
				expect(FxCore.EMITTER_TEXTURES[layer.texture] ~= nil, name .. " texture " .. tostring(layer.texture))
			end
		end
	end
	for _, key in Data.Meshes do
		expect(FxMeshes[key] ~= nil, "mesh " .. key)
	end
	expect(#Data.Uploads >= 1, "the slash sheet upload is listed")
	for _, up in Data.Uploads do
		expect(FxTextures[up.Key] ~= nil and type(up.Id) == "number", "upload " .. tostring(up.Key))
		expect(FxTextures[up.Key].Texture == "rbxassetid://" .. up.Id, "FxTextures carries the uploaded id")
		expect(
			Data.SHEETS[up.Key] == "Grid4x4" or table.find(Data.FlatSprites, up.Key) ~= nil,
			"sheet layout or flat sprite"
		)
	end
	expect(#Data.FlatSprites >= 14, "the flat sprites are listed")
	for _, key in Data.FlatSprites do
		expect(string.sub(key, 1, 9) == "FxTex_CK_", "CK prefix " .. key)
		expect(FxTextures[key] ~= nil and FxTextures[key].Texture ~= nil, "FxTextures has an approved id for " .. key)
		expect(FxCore.EMITTER_TEXTURES[key] ~= nil, "resolves " .. key)
	end
end)

test("budgets and Feel recipes stay inside the playbook", function()
	local worst = Data.Budget.Windup
		+ Data.Budget.Cast
		+ Data.Budget.Impact
		+ Data.Budget.Guard
		+ Data.Budget.Sword
		+ Data.Budget.Seal
	expect(worst <= Data.MaxLive + 20, "overlapping budgets " .. worst)
	expect(Data.Budget.Ghosts * Data.GhostEvery >= Data.GhostFade, "enough ghosts that each fades before reuse")
	expect(Data.MaxEnemyAuras <= 8, "fury aura cap")
	for name, f in Data.Feel do
		expect((f.Shake or 0) <= 0.6, name .. " shake")
		expect((f.HitStop or 0) <= 6, name .. " hit stop frames")
	end
	expectEq(Data.Uploads ~= nil, true, "uploads table listed")
end)

test("curves: pop overshoots and settles, ghosts every 45 ms fade out, link orbit keeps its radius", function()
	expectEq(Data.Pop(0, 0.18), 0, "starts at 0")
	expect(Data.Pop(0.18 * 0.6, 0.18) > 1.1, "overshoot")
	expect(math.abs(Data.Pop(0.18, 0.18) - 1) < 1e-9, "settles at 1")
	local times = Data.GhostTimes(Data.DashSeconds, 6)
	expectEq(#times, 6, "six ghosts over the dash")
	expect(Data.GhostAlpha(0) == Data.Style.GhostMaxAlpha and Data.GhostAlpha(Data.GhostFade) == 0, "ghost fades")
	for k = 1, 3 do
		local x, z = Data.LinkOrbit(k, 3, 1.3, 4)
		expect(math.abs(math.sqrt(x * x + z * z) - 4) < 1e-9, "orbit radius")
	end
	expect(Data.GlintGrow(3) == 0 and Data.GlintGrow(0) == 1, "glint grows over the last 2 s")
	expect(Data.Countdown(7, 7) == 1 and Data.Countdown(0, 7) == 0, "countdown")
	local _, y = Data.Ballistic(0, 10, 0, 0, 30)
	expectEq(y, 0, "ballistic starts at the origin")
end)

test("the registry routes every Crimson Knight ability, object kind and the W1B3 look", function()
	for _, id in Data.Abilities do
		expectEq(Registry.Abilities[id], "CrimsonKnightFx", id)
	end
	for _, kind in Data.ObjectKinds do
		expectEq(Registry.Objects[kind], "CrimsonKnightFx", kind)
	end
	expectEq(Registry.Bosses[Data.Look], "CrimsonKnightFx", "look")
	expect(Effects.Boss.CrimsonKnightFx ~= nil, "module exists")
end)

test("no body tint: outline-only rim, real-material translucent ghosts, no solid neon clones", function()
	expectEq(Data.Style.RimFill, 0, "highlight fill is always off")
	expect(Data.Style.RimOutlineMin >= 0.4, "outline never above 60 percent")
	expect(Data.Style.GhostMaxAlpha <= 0.35 and Data.Style.GhostKeepsMaterial, "ghosts translucent and keep materials")
end)

test(
	"sizes: boss effects scale with the 15 stud boss and stay inside the board (30 studs), board effects use cells",
	function()
		local H = Data.BossHeight
		expectEq(H, 15, "boss height")
		expect(Data.ArenaCap <= 30, "no boss-attached floor effect is wider than the 5 cell board")
		for name, d in Data.Dim do
			local studs = Data.Stud(name, H)
			if d.h then
				expect(studs <= Data.ArenaCap, name .. " within the arena " .. studs)
				expect(studs <= d.h * H + 1e-6, name .. " scales with the boss")
			else
				expect(d.c <= 8 and studs == d.c * Data.CELL, name .. " is in cells")
			end
		end
		expectEq(Data.Stud("RushLine", H), 30, "row cut line is the 5 cell board width")
		expect(
			Data.Stud("SealDiameter", H) == 9 and Data.Stud("RushLock", H) <= Data.CELL,
			"seal 1.5 cells, lock below a cell"
		)
		expect(
			math.abs(Data.Stud("SwordHeight", H) - 8.25) < 0.1 and Data.ObjectSpec.ParrySword.Height == 8.25,
			"sword 0.55 of the boss"
		)
		expect(Data.Stud("VowBlade", H) == 6 and Data.Stud("VowBurst", H) == 12, "strike blade 6 studs, burst 2 cells")
	end
)

test(
	"new elements are present: sprites for ring, crescent, chevron, burst, seal, lock, line, flame, cracks, crystal, chain",
	function()
		for _, n in
			{
				"RuneSeal",
				"Crescent",
				"Chevron",
				"Burst8",
				"Burst12",
				"OathSeal",
				"DashRing",
				"Lock",
				"Line",
				"Flame",
				"CrackWeb",
				"CrackLine",
				"Crystal",
				"Chain",
			}
		do
			expect(table.find(Data.FlatSprites, "FxTex_CK_" .. n) ~= nil, n)
		end
		for _, n in { "Fx_Diamond", "Fx_R01_Dome", "FxShared_RingThick", "FxShared_ChainLink" } do
			expect(FxMeshes[n] ~= nil and table.find(Data.Meshes, n) ~= nil, n)
		end
		expect(Data.StrikeLead >= 0.3, "the seal is held 0.3 s before the strike")
	end
)

test("fury is toned down: slam and ring no wider than one boss height", function()
	expect(Data.Dim.FurySlam.h <= 1.0 and Data.Dim.FuryRing.h <= 1.0, "fury dims")
end)

test(
	"BladeRush sword path: crosses the front right to left, fastest at the impact, scales with the boss and follows the facing",
	function()
		local tip = Data.BladeTip
		expect(#tip >= 10, "enough samples")
		local speed, peak, peakAt = {}, 0, 0
		for i = 1, #tip do
			expect(i == 1 or tip[i][1] > tip[i - 1][1], "samples ascend in time")
			if i > 1 then
				local a, b = tip[i - 1], tip[i]
				local d = Vector3.new(b[2] - a[2], b[3] - a[3], b[4] - a[4]).Magnitude / (b[1] - a[1])
				speed[i] = d
				if d > peak then
					peak, peakAt = d, (a[1] + b[1]) / 2
				end
			end
		end
		expect(tip[1][1] < 0 and tip[#tip][1] > 0.15, "spans the impact")
		expect(tip[1][2] > 0.5 and tip[#tip][2] < -0.5, "from the knight's right to its left, at least 1.3 H across")
		local atImpact = 0
		for i = 2, #tip do
			if math.abs((tip[i][1] + tip[i - 1][1]) / 2) <= 0.05 then
				atImpact = math.max(atImpact, speed[i])
			end
		end
		expect(math.abs(peakAt) <= 0.1 and atImpact >= 0.85 * peak, "peak speed at the impact, got " .. peakAt)
		expect(peak > 2.5 * speed[2], "accelerates into the cut")
		expect(speed[#tip] < 0.5 * peak, "eases out after the impact")
		local H = 15
		local pos, dir = Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)
		local a = Data.BladePoint(0.9, 0.8, 0.3, pos, dir, H)
		local b = Data.BladePoint(0.9, 0.8, 0.3, pos, dir, H * 2)
		expect((b - a * 2).Magnitude < 1e-6, "scales with the boss height")
		local f = Data.BladePoint(0, 0.5, -1, pos, dir, H) -- one H in front of the boss, half an H up
		expect((f - Vector3.new(0, 7.5, -15)).Magnitude < 1e-6, "front = along the facing, " .. tostring(f))
		local r = Data.BladePoint(1, 0, 0, pos, Vector3.new(1, 0, 0), H) -- facing +X: the knight's right is +Z
		expect((r - Vector3.new(0, 0, 15)).Magnitude < 1e-6, "right of the facing, " .. tostring(r))
		expect(
			Data.Feel.BR_Dash.HitStop >= 2 and Data.Feel.BR_Dash.HitStop <= 3 and Data.Feel.BR_Row.HitStop == nil,
			"one hit stop per cast"
		)
		expect(
			Data.RowSweep >= 0.15 and Data.RowSweep <= 0.25 and Data.Budget.Slash <= 24,
			"row sweep 0.2 s, slash budget"
		)
	end
)

test(
	"no Crimson Knight sprite or kit particle exceeds ArenaCap for boss heights 12..18 and old 52 (k capped by EmitScale)",
	function()
		for _, H in { 12, 15, 18, 52 } do
			for name, d in Data.Dim do
				expect(Data.Stud(name, H) <= Data.ArenaCap, name .. " sprite at H " .. H)
			end
			for name, groups in Data.Sets do
				local k = Data.EmitScale(name, H / 17)
				expect(k <= H / 17 + 1e-9, name .. " k never grows")
				for _, g in groups do
					for _, l in g.layers do
						local keys = if type(l.size) == "number" then { { 0, l.size } } else l.size
						for _, key in keys do
							expect(
								key[2] * k <= Data.ArenaCap + 1e-6,
								name .. " particle " .. key[2] * k .. " at H " .. H
							)
						end
					end
				end
			end
		end
		expectEq(Data.EmitScale("BR_Brake", 0.88), 0.88, "a normal boss is not shrunk")
		expect(Data.EmitScale("BR_Brake", 3.06) < 3.06, "a 52 stud boss is capped")
	end
)

test("the BladeTip ribbon scales with the measured model height exactly once", function()
	local pos, dir = Vector3.new(10, 3, 5), Vector3.new(0, 0, 1)
	for _, H in { 12, 15, 18 } do
		for _, p in Data.BladeTip do
			local w = Data.BladePoint(p[2], p[3], p[4], pos, dir, H)
			local ref = Data.BladePoint(p[2], p[3], p[4], pos, dir, 1)
			expect(((w - pos) - (ref - pos) * H).Magnitude < 1e-3, "once: " .. H)
			expect(
				(w - pos).Magnitude <= 1.5 * H and (w - pos).Magnitude <= Data.ArenaCap,
				"ribbon within reach at H " .. H
			)
		end
	end
end)
