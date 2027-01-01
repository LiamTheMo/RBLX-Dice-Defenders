-- Overhead player tag (name + level): pure text, style and "which tags are drawn" rules. The Roblox bits are in
-- Controllers/PlayerNameTags (client) and the Level attribute is set by Services/PlayerLevelService (server).
-- Billboard dimensions are in studs; row heights are relative layout weights.

local TitleDefs = require(script.Parent.TitleDefs)

local NameTagLogic = {}

NameTagLogic.LEVEL_ATTRIBUTE = "Level"
NameTagLogic.TITLE_ATTRIBUTE = "Title" -- the equipped Shared/TitleDefs id, "" or nil = none (set by Services/PlayerLevelService)
NameTagLogic.MAX_DISTANCE = 200 -- studs: far enough for the match camera (same reach the Humanoid tag had)
NameTagLogic.MAX_TAGS = 24 -- nearest tags drawn at once; the rest stay hidden
NameTagLogic.MAX_NAME_CHARS = 20
NameTagLogic.BUBBLE_LIFT = 1.3

NameTagLogic.Style = {
	Font = Enum.Font.FredokaOne,
	Size = Vector2.new(150, 48), -- layout proportions: title 12 + level 14 + name 22
	StudSize = Vector2.new(7.65, 2.448),
	StudsOffset = Vector3.new(0, 2.9, 0), -- above the Head, clear of hats
	LevelColor = Color3.fromRGB(249, 199, 53), -- the game's gold
	NameColor = Color3.new(1, 1, 1),
	StrokeColor = Color3.fromRGB(9, 14, 24),
	StrokeThickness = 1.5,
	LevelHeight = 14,
	TitleHeight = 12,
}

-- BubbleChatConfiguration.VerticalStudsOffset that puts chat bubbles just above the tag, or just above the head while tags
-- are off. Roblox itself already starts them BUBBLE_LIFT studs over the Head's centre (measured, less a small gap).
function NameTagLogic.bubbleOffset(tagShown: boolean): number
	local style = NameTagLogic.Style
	return if tagShown then style.StudsOffset.Y + style.StudSize.Y / 2 - NameTagLogic.BUBBLE_LIFT else 0
end

-- "Level 36"; nil, 0 or garbage clamps to 1.
function NameTagLogic.levelText(level: any): string
	local n = if type(level) == "number" and level == level then math.floor(level) else 1
	return "Level " .. math.max(1, n)
end

-- The equipped title's text ("" when none or unknown) and its rarity colour (white when none).
function NameTagLogic.titleText(id: any): string
	local t = TitleDefs.ById[TitleDefs.clean(id)]
	return if t then t.text else ""
end

function NameTagLogic.titleColor(id: any): Color3
	local t = TitleDefs.ById[TitleDefs.clean(id)]
	return if t then t.color else NameTagLogic.Style.NameColor
end

-- The player's DisplayName; falls back to Name when empty; very long names are cut with "...".
function NameTagLogic.nameText(displayName: any, name: any): string
	local text = if type(displayName) == "string" and displayName ~= "" then displayName else tostring(name or "")
	local max = NameTagLogic.MAX_NAME_CHARS
	if utf8.len(text) and (utf8.len(text) :: number) > max then
		text = text:sub(1, (utf8.offset(text, max + 1) :: number) - 1) .. "..."
	end
	return text
end

-- Which entries ({ distance = studs, ... }) are drawn: within MAX_DISTANCE, nearest first, at most MAX_TAGS.
-- Returns the kept entries' indices as a set { [index] = true }.
function NameTagLogic.visibleSet(distances: { number }): { [number]: boolean }
	local order = {}
	for i, d in distances do
		if d <= NameTagLogic.MAX_DISTANCE then
			table.insert(order, i)
		end
	end
	table.sort(order, function(a, b)
		if distances[a] == distances[b] then
			return a < b
		end
		return distances[a] < distances[b]
	end)
	local keep = {}
	for rank, i in order do
		if rank > NameTagLogic.MAX_TAGS then
			break
		end
		keep[i] = true
	end
	return keep
end

return NameTagLogic
