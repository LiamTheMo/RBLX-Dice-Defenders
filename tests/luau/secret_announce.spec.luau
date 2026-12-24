-- Secret-roll announcement: payload validation, Secret pick, text for every Secret die, dedupe window, per-minute cap.

local Server = game:GetService("ServerScriptService").Server
local Dice = require(Server.Config.Dice)
local Rules = require(Server.Rules.SecretAnnounce)
local Text = require(game:GetService("ReplicatedStorage").Shared.SecretAnnounce)

local secrets = {}
for id, d in Dice.Types do
	if d.rarity == "Secret" then
		table.insert(secrets, id)
	end
end

test("Valid: only a table with a known Secret id", function()
	expect(#secrets > 0, "config has Secret dice")
	for _, id in secrets do
		expectEq(Rules.Valid({ Id = id }, Dice.Types), id, id)
		expectEq(Rules.Valid({ Id = id, Extra = 1, Text = "x" }, Dice.Types), id, "extra fields ignored")
	end
	expectEq(Rules.Valid({ Id = "C01" }, Dice.Types), nil, "non-secret")
	expectEq(Rules.Valid({ Id = "ZZZ" }, Dice.Types), nil, "unknown")
	expectEq(Rules.Valid({ Id = 5 }, Dice.Types), nil, "non-string id")
	expectEq(Rules.Valid({}, Dice.Types), nil, "no id")
	for _, bad in { "str", 1, true, false } do
		expectEq(Rules.Valid(bad, Dice.Types), nil, "non-table")
	end
	expectEq(Rules.Valid(nil, Dice.Types), nil, "nil")
	local function nameOf(name)
		return select(2, Rules.Valid({ Id = secrets[1], Name = name }, Dice.Types))
	end
	expectEq(nameOf("Mxty"), "Mxty", "the roller's name")
	for _, bad in { "", string.rep("x", 21), 5, "\255" } do
		expectEq(nameOf(bad), nil, "not a display name")
	end
end)

test("Secrets picks only Secret rows, one per row", function()
	local ids = Rules.Secrets({
		{ Id = "C01", Rarity = "Common" },
		{ Id = secrets[1], Rarity = "Secret" },
		{ Id = secrets[1], Rarity = "Secret" },
		{ Id = "E04", Rarity = "Epic" },
	})
	expectEq(#ids, 2, "two")
	expectEq(ids[1], secrets[1], "id")
	expectEq(#Rules.Secrets({ { Id = "C01", Rarity = "Common" } }), 0, "none")
end)

test("text for each Secret die", function()
	for _, id in secrets do
		local name = Dice.Types[id].name
		expectEq(Text.Text(name), "Someone rolled a SECRET " .. name .. " DICE!", id)
		expectEq(
			Text.Rich(name),
			'<font color="#DC143C">Someone rolled a SECRET ' .. name .. " DICE!</font>",
			id .. " rich"
		)
	end
	expectEq(Text.Rich("<b>&"), '<font color="#DC143C">Someone rolled a SECRET &lt;b&gt;&amp; DICE!</font>', "escaped")
	expectEq(Text.Text("Ruinshrine", "Mxty"), "Mxty rolled a SECRET Ruinshrine DICE!", "names the player")
	expectEq(
		Text.Rich("Ruinshrine", "<i>"),
		'<font color="#DC143C">&lt;i&gt; rolled a SECRET Ruinshrine DICE!</font>',
		"player name escaped"
	)
end)

test("Dedupe window", function()
	local t = 0
	local seen = Rules.Dedupe(function()
		return t
	end, 2)
	expect(seen("a"), "first")
	expect(not seen("a"), "repeat")
	expect(seen("b"), "other key")
	t = 2
	expect(seen("a"), "after window")
end)

test("Cap: max per minute, then free again", function()
	local t = 0
	local take = Rules.Cap(function()
		return t
	end, 3)
	expect(take() and take() and take(), "three pass")
	expect(not take(), "fourth dropped")
	t = 59
	expect(not take(), "still full")
	t = 60
	expect(take(), "window slid")
end)
