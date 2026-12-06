--!strict
-- Text of the global "Someone rolled a SECRET ... DICE!" chat line. The server only ever sends a die id; each client builds the
-- line from the name in its own catalogue, so no server free text is trusted.

local SecretAnnounce = {}

SecretAnnounce.ColorHex = "#DC143C"
SecretAnnounce.Color = Color3.fromRGB(220, 20, 60)

function SecretAnnounce.Text(name: string): string
	return `Someone rolled a SECRET {name} DICE!`
end

-- Rich text for TextChatService (the name is escaped so a name can never inject markup).
function SecretAnnounce.Rich(name: string): string
	local safe = string.gsub(string.gsub(string.gsub(name, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	return `<font color="{SecretAnnounce.ColorHex}">{SecretAnnounce.Text(safe)}</font>`
end

return SecretAnnounce
