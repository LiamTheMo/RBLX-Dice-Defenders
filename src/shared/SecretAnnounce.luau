--!strict
-- Text of the global "<player> rolled a SECRET ... DICE!" chat line. The server sends a die id and the roller's display name; each
-- client takes the die's name from its own catalogue. Without a player name the line says "Someone".

local SecretAnnounce = {}

SecretAnnounce.ColorHex = "#DC143C"
SecretAnnounce.Color = Color3.fromRGB(220, 20, 60)

function SecretAnnounce.Text(name: string, player: string?): string
	return `{player or "Someone"} rolled a SECRET {name} DICE!`
end

-- Rich text for TextChatService (the line is escaped so a name can never inject markup).
function SecretAnnounce.Rich(name: string, player: string?): string
	local line = SecretAnnounce.Text(name, player)
	local safe = string.gsub(string.gsub(string.gsub(line, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	return `<font color="{SecretAnnounce.ColorHex}">{safe}</font>`
end

return SecretAnnounce
