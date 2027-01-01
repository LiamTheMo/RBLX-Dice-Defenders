--!strict
-- Ornament table of the dice overhaul (docs/DICE_ORNAMENTS.md): per die, the baked ornament colour roles and the small
-- floating object `<Id>_orn` (model name, size, hover offset, idle motion, glow parts, event kicks). Pure data + validator
-- (same pattern as Boss/*FxData.luau); OrnamentPlayer plays it. A die joins by adding ONE entry to DATA.
-- Offsets are studs relative to the die centre for the 4-stud die (the player scales them with the board die).

export type Vec = { x: number, y: number, z: number }
export type Spec = {
	model: string, -- "<Id>_orn" asset in ReplicatedStorage.DiceModels
	size: number, -- longest side in studs
	tris: number?, -- triangle count of the asset (budget check)
	offset: Vec, -- hover centre
	tilt: Vec?, -- degrees: x pitch, y yaw, z roll
	bob: { amp: number, period: number }, -- vertical, studs / seconds
	spin: number?, -- yaw degrees per second
	sway: { deg: number, period: number }?, -- roll degrees / seconds
	orbit: { radius: number, period: number }?, -- small circle in x/z around the hover centre
	glow: { string }, -- part names that pulse (suffix OrnGlow)
	baked: { main: string, trim: string, glow: string }, -- hex of the baked parts <Name>_Orn / _OrnTrim / _OrnGlow
	kicks: { recoil: { lift: number, pitch: number, ms: number }?, cast: { lift: number, glow: number, ms: number }? }?,
}
export type Rule = {
	name: string,
	neonGlow: boolean,
	maxSpin: number,
	maxOrbit: number,
	maxSize: number?,
	maxTris: number?,
}

local OrnamentData = {}

OrnamentData.DIE_HALF = 2 -- 4-stud die
OrnamentData.MAX_OVERHANG = 0.9 -- past a side face, never into the 6-stud cell's gap
OrnamentData.MAX_SIZE = 1.2 -- Common .. Epic; Legendary and above: Rule.maxSize / Rule.maxTris (briefs: envelope 1.8, 800 tris)
OrnamentData.MAX_TRIS = 300
OrnamentData.MAX_SIZE_BIG = 1.8
OrnamentData.MAX_TRIS_BIG = 800
OrnamentData.MAX_XZ = 1.7 -- hover centre limit in x and z
OrnamentData.CLEAR_TOP = 1.3 -- half of the central 2.6 x 2.6 top-face square that stays clear
OrnamentData.HOVER_MIN, OrnamentData.HOVER_MAX = 0.8, 2.2 -- centre height above the top face
OrnamentData.MAX_TOP_Y = 5.0 -- highest point of the object, above the die centre (head height cap)
OrnamentData.MAX_BOB = 0.15
OrnamentData.MAX_SWAY = 15
OrnamentData.MAX_LIVE = 30 -- ornaments alive at once (board cap)

-- Per rarity (first letter of the id). Pips of Common/Rare do not glow, so their OrnGlow parts stay plastic (see
-- DiceModelService.IsNeon); the player still pulses their colour.
OrnamentData.RARITY = table.freeze({
	C = { name = "Common", neonGlow = false, maxSpin = 30, maxOrbit = 0 },
	R = { name = "Rare", neonGlow = false, maxSpin = 60, maxOrbit = 0.2 },
	E = { name = "Epic", neonGlow = true, maxSpin = 120, maxOrbit = 0.3 },
	L = { name = "Legendary", neonGlow = true, maxSpin = 150, maxOrbit = 0.3, maxSize = 1.8, maxTris = 800 },
	M = { name = "Mythic", neonGlow = true, maxSpin = 180, maxOrbit = 0.3, maxSize = 1.8, maxTris = 800 },
	S = { name = "Secret", neonGlow = true, maxSpin = 180, maxOrbit = 0.3, maxSize = 1.8, maxTris = 800 },
}) :: { [string]: Rule }

-- One entry per die with a floating object (filled as dice pass review).
local DATA: { [string]: Spec } = {}
-- W1 Commons batch 1 (C02 E-Rank Jino, C03 Tonkuma; C01 has no floating object): numbers from each orn/orn.json (rear = Blender +Y build).
DATA.C02 = { -- spectral dagger, tip to the rear, +-3 deg sway
	model = "C02_orn",
	size = 1.0,
	offset = { x = 1.6, y = 3.6, z = 1.4 },
	bob = { amp = 0.04, period = 2.8 },
	sway = { deg = 3, period = 2.8 },
	glow = { "Flurry_OrnGlow" },
	baked = { main = "#A593CC", trim = "#2A2039", glow = "#BEADE0" },
	kicks = { recoil = { lift = 0.1, pitch = 6, ms = 140 }, cast = { lift = 0.15, glow = 1, ms = 500 } },
}
DATA.C03 = { -- frost-hammer charm; the windup / slam is the recoil kick, the glint lerp the cast glow
	model = "C03_orn",
	size = 0.92,
	offset = { x = -1.5, y = 3.4, z = 1.5 },
	bob = { amp = 0.08, period = 3.2 },
	glow = { "Mauler_OrnGlow" },
	baked = { main = "#C0D2E9", trim = "#455673", glow = "#E1EBF6" },
	kicks = { recoil = { lift = 0.3, pitch = 8, ms = 330 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}
-- W1 Commons batch 2 (C04 Kesako, C05 Tai-Gyo): numbers from the built models' orn.json (docs/DICE_VFX_W1_COMMONS2_TEXTURES.md).
DATA.C04 =
	{ -- venom drop cluster, rear-centre; the model builder asked for 90 deg/s, Common is capped at 30 (OrnamentData.RARITY)
		model = "C04_orn",
		size = 0.62,
		tris = 222,
		offset = { x = 0, y = 3.6, z = 1.69 },
		bob = { amp = 0.03, period = 4 },
		spin = 30,
		sway = { deg = 4, period = 4 },
		glow = { "Venomfang_orn_OrnGlow" },
		baked = { main = "#ABD920", trim = "#456218", glow = "#D6F060" },
		kicks = { recoil = { lift = 0.05, pitch = 2, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}
DATA.C05 = { -- single slim arrow, left rear, along the lane axis
	model = "C05_orn",
	size = 1.19,
	tris = 62,
	offset = { x = 1.6, y = 2.95, z = 1.5 },
	bob = { amp = 0.06, period = 2.4 },
	glow = { "Deadeye_orn_OrnGlow" },
	baked = { main = "#B7ECCE", trim = "#2B6150", glow = "#D5F5E5" },
	kicks = { recoil = { lift = 0.1, pitch = 2, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}

-- W1 Rares (R01 Go Gunho, R02 Yoo Janhu, R03 Mini Borru, R04 Carberos): numbers from the built models' orn.json (docs/DICE_VFX_W1_RARES_TEXTURES.md).
DATA.R01 =
	{ -- hex seal disc tilted at the right, slow spin; the model is 1.26 long, the validator caps size at 1.2 (the player scales it down 5%)
		model = "R01_orn",
		size = 1.2,
		offset = { x = -1.55, y = 3.5, z = 1.65 },
		bob = { amp = 0.05, period = 3 },
		spin = 30,
		glow = { "Verdict_orn_OrnGlow" },
		baked = { main = "#EFAF23", trim = "#421C63", glow = "#F6D26B" },
		kicks = { recoil = { lift = 0.1, pitch = 2, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}
DATA.R02 =
	{ -- thick gold coin with two orbiting mini coins (modelled in the mesh); the model builder asked 90 deg/s, Rare is capped at 60
		model = "R02_orn",
		size = 1.16,
		offset = { x = 1.55, y = 3.5, z = 1.69 },
		bob = { amp = 0.05, period = 2.4 },
		spin = 60,
		glow = { "Bounty_orn_OrnGlow" },
		baked = { main = "#F9BC20", trim = "#351949", glow = "#F9E9AF" },
		kicks = { recoil = { lift = 0.1, pitch = 1, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}
DATA.R03 = { -- ant drone, rear-right; wings flutter inside the mesh animation
	model = "R03_orn",
	size = 1.05,
	offset = { x = 1.6, y = 3.4, z = 1.69 },
	bob = { amp = 0.07, period = 2 },
	glow = { "Swarmer_orn_OrnGlow" },
	baked = { main = "#AB383D", trim = "#E74D51", glow = "#F9C9CB" },
	kicks = { recoil = { lift = 0.1, pitch = 2, ms = 200 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}
DATA.R04 = { -- keystone with three teeth and three eye notches, rear-left, gentle roll
	model = "R04_orn",
	size = 1.15,
	offset = { x = -1.6, y = 3.3, z = 1.69 },
	bob = { amp = 0.05, period = 2.6 },
	sway = { deg = 6, period = 2.6 },
	glow = { "GateHound_orn_OrnGlow" },
	baked = { main = "#77AEEE", trim = "#335A9A", glow = "#C6DFF2" },
	kicks = { recoil = { lift = 0.1, pitch = 2, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}

-- W1 Epics and Legendary (E01 Balion, E02 Arkitex, E03 Berukka, L01 Borru): numbers from each built orn/orn.json (docs/DICE_VFX_W1_EPICS_TEXTURES.md).
DATA.E01 = { -- two diamond cards swapping places at the rear (the yaw turn is the E01_idle clip)
	model = "E01_orn",
	size = 1.08,
	tris = 136,
	offset = { x = 0, y = 3.05, z = 1.6 },
	bob = { amp = 0.04, period = 3 },
	glow = { "Umbra_orn_OrnGlow" },
	baked = { main = "#C091F5", trim = "#331451", glow = "#C091F5" },
	kicks = { recoil = { lift = 0.05, pitch = 2, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}
DATA.E02 = { -- praying stone hands, rear corner, slow rock
	model = "E02_orn",
	size = 1.18,
	tris = 260,
	offset = { x = -1.5, y = 3.0, z = 1.5 },
	bob = { amp = 0, period = 4 },
	sway = { deg = 4, period = 4 },
	glow = { "Effigy_orn_OrnGlow" },
	baked = { main = "#B89349", trim = "#564E63", glow = "#F2E3A1" },
	kicks = { recoil = { lift = 0.05, pitch = 4, ms = 390 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}
DATA.E03 = { -- fan of three crown shards, rear right, each rocks +-4 deg
	model = "E03_orn",
	size = 1.11,
	tris = 102,
	offset = { x = -1.5, y = 3.25, z = 1.55 },
	bob = { amp = 0.06, period = 2.6 },
	sway = { deg = 4, period = 3.2 },
	glow = { "Rimelord_orn_OrnGlow" },
	baked = { main = "#7FD6F8", trim = "#051D31", glow = "#7FD6F8" },
	kicks = { recoil = { lift = 0.1, pitch = 8, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
}
DATA.L01 =
	{ -- insect wing pair behind the die; the flutter is the L01_idle clip. size 1.2 is the validator cap (the built pair is 1.53 long)
		model = "L01_orn",
		size = 1.2,
		tris = 236,
		offset = { x = 0, y = 3.6, z = 1.6 },
		bob = { amp = 0.05, period = 2.4 },
		glow = { "Carapax_orn_OrnGlow" },
		baked = { main = "#C98C20", trim = "#7C2836", glow = "#F6C344" },
		kicks = { recoil = { lift = 0.15, pitch = 4, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}

-- W1 Secrets (S03 Monarch Jino, S04 Agrys): numbers from each built orn/orn.json (docs/DICE_VFX_W1_SECRETS_TEXTURES.md). Sizes are the built
-- models' longest sides (the player scales the model to `size`); the halo turn is spin, the helm yaw sway is the S04_idle clip.
DATA.S03 = { -- thin vertical halo ring with three shard blades, behind the die, turning 25 deg/s
	model = "S03_orn",
	size = 1.58,
	tris = 212,
	offset = { x = 0, y = 3.4, z = 1.68 },
	bob = { amp = 0.04, period = 3 },
	spin = 25,
	glow = { "Revenant_orn_OrnGlow" },
	baked = { main = "#291241", trim = "#451D70", glow = "#8B3AEC" },
	kicks = { recoil = { lift = 0.1, pitch = 4, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 500 } },
}
DATA.S04 = { -- plumed knight helm tilted back, rear (hover x 1.0); the yaw sway of +-6 deg is the S04_idle clip
	model = "S04_orn",
	size = 1.69,
	tris = 224,
	offset = { x = 1.0, y = 3.3, z = 1.69 },
	bob = { amp = 0.04, period = 3 },
	glow = { "Sanguine_orn_OrnGlow" },
	baked = { main = "#590216", trim = "#877D99", glow = "#D81D3F" },
	kicks = { recoil = { lift = 0.1, pitch = 6, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 500 } },
}

-- W1 Legendary / Mythic (L02 Kargolan, M01 Komysh): numbers from each built orn/orn.json (docs/DICE_VFX_W1_LEGMYTH_TEXTURES.md).
DATA.L02 =
	{ -- shaman staff with a flame orb at the rear right; real size 1.52 (Legendary cap 1.8, 380 tris), the orb pulse and the dip are the L02 clips
		model = "L02_orn",
		size = 1.52,
		tris = 380,
		offset = { x = -1.4, y = 3.5, z = 1.6 },
		bob = { amp = 0.05, period = 2.6 },
		glow = { "Warchant_orn_OrnGlow" },
		baked = { main = "#CEAD7B", trim = "#49642D", glow = "#F9B309" },
		kicks = { recoil = { lift = 0.12, pitch = 6, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}
DATA.M01 =
	{ -- curled flame shard at the rear, sways +-6 deg (the M01_idle clip); real size 1.24 (over the Common-Epic cap 1.2, Mythic cap 1.8)
		model = "M01_orn",
		size = 1.24,
		tris = 140,
		offset = { x = 0, y = 3.5, z = 1.65 },
		bob = { amp = 0.04, period = 2.8 },
		sway = { deg = 6, period = 3.2 },
		glow = { "Dreadwing_orn_OrnGlow" },
		baked = { main = "#DD4501", trim = "#3D3A47", glow = "#FAD684" },
		kicks = { recoil = { lift = 0.2, pitch = 4, ms = 300 }, cast = { lift = 0.15, glow = 1, ms = 600 } },
	}

function OrnamentData.rule(typeId: string): Rule?
	return OrnamentData.RARITY[typeId:sub(1, 1)]
end

-- Do this die's OrnGlow parts render Neon? Mirrors DiceModelService.IsNeon for the OrnGlow suffix.
function OrnamentData.neonGlow(typeId: string): boolean
	local rule = OrnamentData.rule(typeId)
	return rule ~= nil and rule.neonGlow
end

local function isHex(s: any): boolean
	return type(s) == "string" and s:match("^#%x%x%x%x%x%x$") ~= nil
end

local function num(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v >= lo and v <= hi
end

local function vec(v: any): boolean
	return type(v) == "table" and num(v.x, -50, 50) and num(v.y, -50, 50) and num(v.z, -50, 50)
end

-- Returns the list of problems (empty = valid).
function OrnamentData.validate(typeId: string, spec: any): { string }
	local errs: { string } = {}
	local function bad(msg: string)
		table.insert(errs, typeId .. ": " .. msg)
	end
	local rule = OrnamentData.rule(typeId)
	if rule == nil then
		bad("unknown rarity letter")
	end
	if type(spec) ~= "table" then
		bad("spec is not a table")
		return errs
	end
	if spec.model ~= typeId .. "_orn" then
		bad("model must be '" .. typeId .. "_orn'")
	end
	local maxSize = rule and rule.maxSize or OrnamentData.MAX_SIZE
	local maxTris = rule and rule.maxTris or OrnamentData.MAX_TRIS
	if not num(spec.size, 0.1, maxSize) then
		bad("size must be 0.1 .. " .. maxSize)
	end
	if spec.tris ~= nil and not num(spec.tris, 1, maxTris) then
		bad("tris over " .. maxTris)
	end
	if not vec(spec.offset) then
		bad("offset needs x, y, z")
	end
	if spec.tilt ~= nil and not vec(spec.tilt) then
		bad("tilt needs x, y, z degrees")
	end
	if
		type(spec.bob) ~= "table"
		or not num(spec.bob.amp, 0, OrnamentData.MAX_BOB)
		or not num(spec.bob.period, 0.5, 20)
	then
		bad("bob needs amp 0 .. " .. OrnamentData.MAX_BOB .. " and period 0.5 .. 20")
	end
	if type(spec.glow) ~= "table" then
		bad("glow must list part names")
	else
		for _, name in spec.glow do
			if type(name) ~= "string" or not name:match("OrnGlow%d*$") then
				bad("glow part '" .. tostring(name) .. "' must end in OrnGlow")
			end
		end
	end
	local baked = spec.baked
	if type(baked) ~= "table" or not (isHex(baked.main) and isHex(baked.trim) and isHex(baked.glow)) then
		bad("baked needs main, trim, glow hex colours (#RRGGBB)")
	end
	if spec.spin ~= nil and not num(spec.spin, -(rule and rule.maxSpin or 0), rule and rule.maxSpin or 0) then
		bad("spin over the rarity limit")
	end
	if spec.sway ~= nil then
		local s = spec.sway
		if type(s) ~= "table" or not num(s.deg, 0, OrnamentData.MAX_SWAY) or not num(s.period, 0.5, 20) then
			bad("sway needs deg 0 .. " .. OrnamentData.MAX_SWAY .. " and period 0.5 .. 20")
		end
	end
	local orbitR = 0
	if spec.orbit ~= nil then
		local o = spec.orbit
		if type(o) ~= "table" or not num(o.radius, 0, rule and rule.maxOrbit or 0) or not num(o.period, 1, 30) then
			bad("orbit needs radius within the rarity limit and period 1 .. 30")
		else
			orbitR = o.radius
		end
	end
	if spec.kicks ~= nil then
		local k = spec.kicks
		local r, c = type(k) == "table" and k.recoil, type(k) == "table" and k.cast
		if r and not (type(r) == "table" and num(r.lift, 0, 0.3) and num(r.pitch, 0, 20) and num(r.ms, 50, 600)) then
			bad("kicks.recoil needs lift <= 0.3, pitch <= 20, ms 50 .. 600")
		end
		if c and not (type(c) == "table" and num(c.lift, 0, 0.3) and num(c.glow, 0, 1) and num(c.ms, 50, 1200)) then
			bad("kicks.cast needs lift <= 0.3, glow 0 .. 1, ms 50 .. 1200")
		end
	end
	-- geometry (only when the numbers above are usable)
	if #errs == 0 then
		local o, half, r = spec.offset, spec.size / 2, orbitR
		local reach = math.max(math.abs(o.x), math.abs(o.z))
		if reach > OrnamentData.MAX_XZ then
			bad("hover centre beyond " .. OrnamentData.MAX_XZ .. " studs in x/z")
		end
		if reach - r < OrnamentData.CLEAR_TOP then
			bad("object covers the central top-face square")
		end
		local overhang = reach + r + half - OrnamentData.DIE_HALF
		if overhang > OrnamentData.MAX_OVERHANG then
			bad(("overhang %.2f > %.1f"):format(overhang, OrnamentData.MAX_OVERHANG))
		end
		local hover = o.y - OrnamentData.DIE_HALF
		if hover < OrnamentData.HOVER_MIN or hover > OrnamentData.HOVER_MAX then
			bad(
				("hover %.2f outside %.1f .. %.1f above the top face"):format(
					hover,
					OrnamentData.HOVER_MIN,
					OrnamentData.HOVER_MAX
				)
			)
		end
		if o.y + spec.bob.amp + half > OrnamentData.MAX_TOP_Y then
			bad("object rises above " .. OrnamentData.MAX_TOP_Y .. " studs over the die centre")
		end
	end
	return errs
end

function OrnamentData.validateAll(): { string }
	local errs: { string } = {}
	local count = 0
	for id, spec in DATA do
		count += 1
		for _, e in OrnamentData.validate(id, spec) do
			table.insert(errs, e)
		end
	end
	if count > OrnamentData.MAX_LIVE * 3 then
		table.insert(errs, "too many ornament entries")
	end
	return errs
end

function OrnamentData.get(typeId: string): Spec?
	return DATA[typeId]
end

function OrnamentData.ids(): { string }
	local out = {}
	for id in DATA do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

-- Motion actually played on quality tier q ("Full" | "Low" | "Reduced") and reduced-motion flag (see Quality.of):
-- Low (phone) drops orbit and sway and halves bob and spin; reduced motion freezes the idle (glow pulse stays).
function OrnamentData.motion(spec: Spec, q: string, reduced: boolean?)
	local still = reduced == true or q == "Reduced"
	if still then
		return { bob = 0, spin = 0, swayDeg = 0, orbit = 0, rate = 0, kicks = false }
	end
	local low = q == "Low"
	return {
		bob = spec.bob.amp * (if low then 0.5 else 1),
		spin = (spec.spin or 0) * (if low then 0.5 else 1),
		swayDeg = if low or not spec.sway then 0 else spec.sway.deg,
		orbit = if low or not spec.orbit then 0 else spec.orbit.radius,
		rate = if low then 20 else 60, -- updates per second
		kicks = true,
	}
end

-- Test hook: register an entry (specs only; production entries live in DATA above).
function OrnamentData._set(typeId: string, spec: Spec?)
	DATA[typeId] = spec
end

return OrnamentData
