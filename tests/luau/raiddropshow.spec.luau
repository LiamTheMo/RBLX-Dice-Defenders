-- The boss cutscenes of raid Secrets: every Secret a raid can drop has one, with that raid's bosses, and its acts fit their clips.
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Data = require(Controllers.Play.RaidDropData)
local feedback = require(Controllers.Effects.GameFeedbackAudioAssets)
local BossClipLogic = require(Controllers.BossClipLogic)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local Raids = require(game:GetService("ServerScriptService").Server.Config.Raids)

test("every Secret die a boss drops has its cutscene", function()
	local seen = 0
	for _, id in require(game:GetService("ServerScriptService").Server.Config.Balance).BossDice do
		expect(Data.Shows[id], id)
	end
	for _, raid in Raids.List or Raids do
		for _, d in type(raid) == "table" and raid.Dice or {} do
			if Display.Dice[d.Id].Rarity == "Secret" then
				seen += 1
				expect(Data.Shows[d.Id], d.Id)
			end
		end
	end
	expect(seen >= 2, "both raids have one")
end)

test("Each drop has its own full score on the music bus", function()
	local seen = {}
	for id, show in Data.Shows do
		local sound = feedback[show.Score]
		expect(sound and sound.setting == "musicVolume" and not sound.looped, id)
		expect(not seen[sound.id], id)
		seen[sound.id] = true
	end
end)

test("acts run in order and leave each clip its time", function()
	for id, show in Data.Shows do
		local busy, last = {}, 0
		for n, act in show.Acts do
			local at, kind = act[1], act[2]
			expect(at > last, `{id} act {n} in order`)
			last = at
			for i, c in show.Cast do
				if act[3] == 0 or act[3] == i then
					local model = Worlds.Looks[c.Look].Model
					local suffix = if kind == "Enter"
						then "Entrance"
						elseif kind == "Phase" then "Phase3"
						elseif kind == "Fall" then "Death"
						else Data.Ability(act, i)
					local clip = require(
						Controllers.BossClipData[if model == "CrimsonKnight" then "CrimsonKnightNew" else model]
					).Clips[`{model}_{suffix}`]
					expect(clip, `{id} {model}_{suffix}`)
					expect((busy[i] or 0) <= at + 0.01, `{id} act {n} cuts into the clip before it`)
					busy[i] = at + clip.Duration / show.Pace
					if kind == "Move" then
						expect(BossClipLogic.EventTime(clip, "impact"), "it lands")
					end
				end
			end
		end
		expect(last < show.Gather and show.Gather < show.Burst and show.Burst + 3 < show.Total, id)
	end
end)

test("the sets are built from real props, stand while they are seen, and the camera always has a shot", function()
	local Props = require(Controllers.Effects.Dice.PropMeshes)
	for id, show in Data.Shows do
		expect(show.Shots[1][1] == 0, id .. " opens with a shot")
		for n = 2, #show.Shots do
			expect(show.Shots[n][1] > show.Shots[n - 1][1], `{id} shot {n} in order`)
		end
		expect(show.Shots[#show.Shots][1] <= show.Gather, id .. " last shot")
		for n, p in show.Set do
			expect(Props[p.Key] or (p.Size and p.Color), `{id} piece {n}: {p.Key}`)
			expect((p.From or 0) < (p.To or show.Burst), `{id} piece {n} ({p.Key}) is never seen`)
		end
		expect(#show.Set <= 230, `{id} has {#show.Set} pieces`)
	end
end)

test("every particle row names a real effect and runs inside its show", function()
	local Fx = require(Controllers.Play.RaidDropFx)
	local textures = require(Controllers.Effects.FxCore).EMITTER_TEXTURES
	for _, key in Fx.Textures do
		expect(textures["FxTex_" .. key], key)
	end
	for id, show in Data.Shows do
		for n, row in show.Fx do
			expect(Fx.Effects[row[2]] and row.Color and row[3], `{id} row {n}: {row[2]}`)
			expect(row[1] < show.Total and (row.To == nil or row.To > row[1]), `{id} row {n} is never seen`)
		end
		expect(show.Total < 21, `{id} drags on for {show.Total} s`)
	end
end)

test("every particle curve is one the engine takes: two to twenty keys, from 0 to 1", function()
	local anything = setmetatable({}, {
		__index = function(self)
			return self
		end,
	})
	local function keys(list)
		if type(list) == "table" and #list > 0 then
			expect(
				#list >= 2 and #list <= 20 and list[1].Time == 0 and list[#list].Time == 1,
				`a curve of {#list} keys`
			)
			for i = 2, #list do
				expect(list[i].Time >= list[i - 1].Time, "keys in order")
			end
		end
		return list
	end
	Enum = anything
	NumberSequence, ColorSequence = { new = keys }, { new = keys }
	NumberSequenceKeypoint = {
		new = function(t, v)
			return { Time = t, Value = v }
		end,
	}
	ColorSequenceKeypoint = NumberSequenceKeypoint
	NumberRange = {
		new = function(a, b)
			expect(b == nil or a <= b, `range {a} to {b}`)
			return a
		end,
	}
	local Fx = require(Controllers.Play.RaidDropFx)
	local made = 0
	local stage = {
		at = function() end,
		emitter = function()
			made += 1
			return {}
		end,
	}
	for name in Fx.Effects do
		Fx.Build(stage, { { 1, name, Vector3.zero, Color = Color3.new(1, 0, 0), To = 5 } })
	end
	expect(made > 40, "every layer was built")
end)
