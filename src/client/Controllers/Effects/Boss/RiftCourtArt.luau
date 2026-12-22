--!strict
-- The two attachment origins are joint names in the six supplied walk rigs.
-- Impacts supplement the dedicated handlers only on server-selected cells.
local Art = {}

local function cue(
	left: string,
	right: string,
	motion: string,
	tint: string,
	edge: string,
	impact: string?,
	delay: number?
)
	return table.freeze({ left = left, right = right, motion = motion, tint = tint, edge = edge, impact = impact, delay = delay
		or 0 })
end

Art.Cues = table.freeze({
	-- W1B1. Wings spread, the brood folds in, the swarm returns to the mouth.
	WingGale = cue("Pinion_L", "Pinion_R", "wing", "87BDF1", "9BDF44", "gust"),
	BroodSac = cue("Claw_L", "Claw_R", "cocoon", "CBAC72", "9ACF39"),
	Chrysalis = cue("Wing_L", "Wing_R", "carapace", "D7C3A2", "8961C3"),
	Updraft = cue("Wing_L", "Wing_R", "lift", "65BDDD", "A4D5EF"),
	Devour = cue("Claw_L", "Claw_R", "drain", "A72B51", "ABDD55"),
	HiveFrenzy = cue("Crown_L", "Crown_R", "rake", "E42641", "8E133D"),
	-- W1B2. Separate the purple gravity, green summon, ember, teal ward and hex cues.
	GravityHymn = cue("Hand_L", "Hand_R", "well", "9D51F7", "5723AF", "well", 0.18),
	RaiderCall = cue("Seal_L", "Seal_R", "horn", "79C948", "368164"),
	HellfireMeteor = cue("Hand_L", "Hand_R", "meteor", "FF561B", "E59828", "ember", 0.14),
	WarChant = cue("Seal_L", "Seal_R", "chime", "20D2C9", "65D4EB"),
	HexBarrier = cue("Hand_L", "Hand_R", "ward", "8745E8", "C458EF"),
	-- W1B3. Keep the gold stance legible against scarlet slashes.
	BladeRush = cue("Sword", "Hand_R", "rake", "DE123D", "EE8B29", "cut", 0.10),
	ShadowRanks = cue("Hand_L", "Hand_R", "rank", "8E193F", "DC3253"),
	ParryStance = cue("Sword", "Hand_L", "ward", "EDAF32", "BC6E19"),
	VowMark = cue("Sword", "Hand_R", "brand", "AA0C41", "ED3452", "brand"),
	CrimsonFury = cue("Plume", "Sword", "wing", "F1334C", "961A37"),
	-- W2B1. Red steel, acid drops and the linked knot use different silhouettes.
	TwinReap = cue("Fang_L", "Fang_R", "rake", "F42C51", "A30532", "cut", 0.34),
	VenomBloom = cue("Fang_L", "Fang_R", "venom", "97D237", "DA2E54", "venom", 0.12),
	ReapingGuard = cue("Hand_L", "Hand_R", "knot", "CA0A39", "FC4855"),
	CrimsonGyre = cue("Fang_L", "Fang_R", "gyre", "EC2540", "960834", "cut", 0.08),
	-- W2B2. Compass points and a kick from the foot, not a hand.
	MeridianCompass = cue("Hand_L", "Hand_R", "compass", "23B8EC", "E850B8", "needle"),
	SkyHammer = cue("Hand_L", "Hand_R", "hammer", "49C8EF", "E25AC5", "hammer", 0.34),
	PulseStep = cue("Foot_L", "Foot_R", "stride", "20C8FF", "C4379F"),
	FaultlineKick = cue("Foot_R", "Foot_L", "kick", "FF51B6", "33C7F4", "swap", 0.51),
	-- W2B3. Keep warning red on marked dice, pink for the flower and gold fan tips.
	FrostFans = cue("Hand_L", "Hand_R", "fan", "77CFE8", "EAB85D", "fan", 0.12),
	FrozenLotus = cue("Hand_L", "Hand_R", "lotus", "F493CD", "51C4DF", "lotus", 0.16),
	RimeNeedles = cue("Hand_L", "Hand_R", "needle", "73B9EF", "E44167", "needle"),
	WinterMirror = cue("Hand_L", "Hand_R", "mirror", "50C4CA", "F4BF67"),
	PaleGarden = cue("Hand_L", "Hand_R", "garden", "78CEF4", "EB8FD0", "garden", 0.14),
})

Art.Looks = table.freeze({
	W2B1 = table.freeze({ main = "DF1740", edge = "9BD343", left = "Fang_L", right = "Fang_R" }),
	W2B2 = table.freeze({ main = "26C5F3", edge = "E653AE", left = "Hand_L", right = "Hand_R" }),
	W2B3 = table.freeze({ main = "5CC9ED", edge = "F798C6", left = "Hand_L", right = "Hand_R" }),
})

-- At most five distinct pads, including the second operation of a compound cast.
function Art.cells(data: any, limit: number): { number }
	local seen, out = {}, {}
	local function add(list: any)
		if type(list) ~= "table" then
			return
		end
		for _, cell in list do
			if
				type(cell) == "number"
				and cell % 1 == 0
				and cell >= 1
				and cell <= limit
				and not seen[cell]
				and #out < 5
			then
				seen[cell] = true
				table.insert(out, cell)
			end
		end
	end
	add(data.Cells)
	for _, op in data.Also or {} do
		add(op.Cells)
	end
	return out
end

return Art
