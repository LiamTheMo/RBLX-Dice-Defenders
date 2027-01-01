-- Quest Log detail panel, a scrolling body and a pinned CLAIM strip.
-- Detail.new(slot) -> :Show(model|nil) :OnAction(cb(state, model)) :Destroy. Code-drawn (plan D1); the slot is the detail panel's interior.
-- model = { Name, Section, Action = { Label, State, Enabled }, ClaimAllCount, Body }
--   Body = { Desc, Progress, Goal, Chips = QuestLogic.rewardChips }. State = Claim | Claimed | Progress.
-- Design px. Under 430 px tall the CLAIM strip is slimmer and the body scrolls.
-- Name paths: QuestDetail.Scroll.Body.Quest.*, QuestDetail.ActionRow.

local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local QuestLogic = require(script.Parent.QuestLogic)
local Kit = require(script.Parent.Kit)

local RewardCell = require(script.Parent.Parent.RewardCell)
local make = UiKit.make
local V2 = Vector2.new

local ACTION_H = 70 -- pinned CLAIM strip
local TALL_MIN = 430 -- panel height that still fits the full CLAIM strip
local INS = 12 -- body side inset
local BODY_H = 440
local GREEN_RIM = Color3.fromRGB(62, 200, 70)

local function put(inst, cx: number, cy: number)
	inst.AnchorPoint = V2(0.5, 0.5)
	inst.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(cy + 0.5))
end

local Detail = {}

function Detail.new(parent, panel)
	local api, conns = {}, {}
	local onAction, onClaimAll
	local panelRim = panel and panel:FindFirstChildOfClass("UIStroke") -- green while the shown quest can be claimed
	local current

	local root = make("Frame", {
		Name = "QuestDetail",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
	}, parent)
	-- A narrow panel (phones) lays out on a bigger virtual panel and shrinks it: every text and box scales together.
	local fit = make("UIScale", {}, root)
	local function panelW(): number
		return parent.Size.X.Offset / fit.Scale
	end
	local z0 = root.ZIndex
	local scroll = make("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 0, -- the code-drawn bar below replaces the native one
		ScrollBarImageTransparency = 1,
		ZIndex = z0 + 1,
	}, root)
	local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, ZIndex = z0 + 2 }, scroll)
	local sbar = Kit.scrollbar(root, scroll, z0 + 6)
	local placeholder = Kit.text(root, {
		Name = "Placeholder",
		Text = "Nothing selected",
		TextSize = 24,
		TextColor3 = Kit.Soft,
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -40, 0, 40),
		ZIndex = z0 + 2,
	})

	local quest = make(
		"Frame",
		{ Name = "Quest", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = body.ZIndex + 1 },
		body
	)
	local function label(f, name: string, size: number, o)
		o = o or {}
		o.Name, o.TextSize = name, size
		o.AnchorPoint = V2(0.5, 0.5)
		o.ZIndex = o.ZIndex or f.ZIndex + 3
		local stroke = o.Stroke or 2
		o.Stroke = nil
		return Kit.text(f, o, stroke)
	end
	local function box(f, name: string)
		return Chrome.panel(f, {
			Name = name,
			BackgroundColor3 = Kit.DetailFill,
			NoGradient = true,
			Radius = 10,
			Rim = 3,
			AnchorPoint = V2(0.5, 0.5),
			ZIndex = f.ZIndex + 1,
		})
	end
	local qName = label(quest, "Name", 30, { TextTruncate = Enum.TextTruncate.None, Stroke = 3 })
	local qObjBox = box(quest, "ProgressBox")
	local qDesc = label(quest, "Desc", 16, {
		TextColor3 = Kit.Soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		RichText = true,
	})

	-- Quest header: category text + "Resets in" pill, big title, description, a boxed progress area, the Rewards cells.
	local qKind = label(
		quest,
		"Kind",
		14,
		{ TextColor3 = Kit.Gold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.None }
	)
	local qTimer = Kit.timer(
		quest,
		{ Name = "Reset", AnchorPoint = V2(0, 0.5), Size = UDim2.fromOffset(150, 26), ZIndex = quest.ZIndex + 5 }
	)
	qTimer.Frame.BackgroundTransparency, qTimer.Frame.BackgroundColor3 = 0, Kit.PanelFill
	make("UICorner", { CornerRadius = UDim.new(0, 999) }, qTimer.Frame)
	local qPct = label(
		quest,
		"Percent",
		17,
		{ TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.None }
	)
	local qState =
		label(quest, "State", 17, { TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.None })
	local qBar = Kit.segBar(quest, { Name = "ProgressBar", AnchorPoint = V2(0.5, 0.5), ZIndex = quest.ZIndex + 5 }, 1)
	local qHelp = label(quest, "Helper", 14, {
		TextColor3 = Kit.Soft,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
	})
	local qRewLabel = label(quest, "RewardsLabel", 18, {
		Text = "Rewards",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
	})
	local resetText = { Daily = nil, Weekly = nil }
	-- The category word hugs its text and the timer follows it: again when a phone enlarges the word after the layout.
	local function placeKind()
		local kw = Parts.measure(qKind.Text, qKind.TextSize) + 6
		qKind.Size = UDim2.fromOffset(kw, 26)
		qTimer.Frame.Position = UDim2.fromOffset(4 + kw + 8, 20)
	end
	table.insert(conns, qKind:GetPropertyChangedSignal("TextSize"):Connect(placeKind))

	-- Actions: a transparent touch-size hit button over a non-interactive Parts.button.
	local actions = make("Frame", {
		Name = "ActionRow",
		BackgroundTransparency = 1,
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0, ACTION_H),
		ZIndex = z0 + 3,
	}, root)
	local function makeAction(name: string, text: string, textSize: number, size: Vector2)
		local h = make("TextButton", {
			Name = name,
			BackgroundTransparency = 1,
			Text = "",
			AnchorPoint = V2(0.5, 0.5),
			ZIndex = actions.ZIndex + 1,
		}, actions)
		local v = Parts.button(h, {
			Name = "Claim",
			Style = "Green",
			Label = text,
			TextSize = textSize,
			Size = UDim2.fromOffset(size.X, size.Y),
		})
		v.AnchorPoint = V2(0.5, 0.5)
		v.Position = UDim2.fromScale(0.5, 0.5)
		v.Interactable = false -- the hit button above takes the tap
		v.Selectable = false
		UiKit.wire(h, function(state)
			v:SetAttribute("DebugState", if state == "Normal" then nil else state)
		end)
		return h, v
	end
	local hit, visual = makeAction("Action", "CLAIM", 34, V2(226, 52))
	hit:SetAttribute("GuideTarget", "GuideClaim") -- the Guidebook outlines this tappable button, not the visual under it
	local hitAll, visualAll = makeAction("ClaimAll", "Claim All", 30, V2(160, 52))
	hitAll.Visible = false
	table.insert(
		conns,
		hit.Activated:Connect(function()
			if onAction and current and current.Action then
				onAction(current.Action.State, current)
			end
		end)
	)
	table.insert(
		conns,
		hitAll.Activated:Connect(function()
			if onClaimAll and current and (current.ClaimAllCount or 0) > 0 then
				onClaimAll()
			end
		end)
	)
	local function placeAction(cx: number, cy: number, w: number, h: number)
		put(hit, cx, cy)
		hit.Size = UDim2.fromOffset(math.max(w, Kit.minHit), math.max(h, Kit.minHit))
		visual.Size = UDim2.fromOffset(w, h)
		visual:SetAttribute("TextMax", 30)
	end

	-- Layout ------------------------------------------------------------------------------------------------------
	local tall = true
	local actionH = ACTION_H -- a short panel (phones) gets a slimmer CLAIM strip
	local function fitScroll()
		if parent.Size.X.Offset <= 0 then
			return
		end
		fit.Scale = if parent.Size.X.Offset < 260 then 0.7 else 1
		root.Size = UDim2.fromScale(1 / fit.Scale, 1 / fit.Scale)
		local W, H = parent.Size.X.Offset / fit.Scale, parent.Size.Y.Offset / fit.Scale
		tall = H >= TALL_MIN
		actionH = if tall then ACTION_H else 52
		local top = 4
		local viewH = H - top - actionH
		scroll.Position = UDim2.fromOffset(0, top)
		scroll.Size = UDim2.fromOffset(W, math.max(10, viewH))
		body.Position = UDim2.fromOffset(INS, 0)
		body.Size = UDim2.fromOffset(W - 2 * INS, BODY_H)
		scroll.CanvasSize = UDim2.fromOffset(0, BODY_H)
		sbar.Layout(math.max(10, viewH - 8), 8, 3, top + 4)
		actions.Size = UDim2.new(1, 0, 0, actionH)
	end

	local qCells = {}
	local function showQuest(m)
		local b = m.Body
		local BW = body.Size.X.Offset
		local pw = panelW()
		local done = m.Action ~= nil and m.Action.State == "Claim"
		-- category label + "Resets in" pill
		local resets = if m.Section then resetText[m.Section] else nil
		local timed = resets ~= nil and resets ~= ""
		qKind.Text = if timed then m.Section else (m.Section or "Story") .. " Quest" -- phones enlarge it: no room beside the timer
		qKind.TextColor3 = Kit.SectionColor[m.Section] or Kit.Soft
		placeKind()
		qKind.AnchorPoint, qKind.Position = V2(0, 0.5), UDim2.fromOffset(4, 20)
		qTimer.Frame.Visible = timed
		if resets then
			qTimer:Set("Resets in", resets)
		end
		-- title, description
		qName.Text = m.Name or ""
		qName.TextColor3 = Color3.new(1, 1, 1)
		qName.TextXAlignment = Enum.TextXAlignment.Left
		qName.Size = UDim2.fromOffset(BW - 8, 44)
		qName.AnchorPoint, qName.Position = V2(0, 0.5), UDim2.fromOffset(4, 64)
		qName.TextSize = Kit.fitSize(qName.Text, BW - 12, 30, 16)
		qDesc.Text = Kit.goldNums(b.Desc or "")
		qDesc.Size = UDim2.fromOffset(BW - 8, 46)
		qDesc.AnchorPoint, qDesc.Position = V2(0, 0), UDim2.fromOffset(4, 94)
		qDesc.TextSize = Kit.fitSize(b.Desc or "", (BW - 8) * 1.8, 16, 11)
		-- boxed progress area
		local pct = QuestLogic.percent(b.Progress, b.Goal)
		local boxTop, boxH = 150, 118
		qObjBox.Size = UDim2.fromOffset(BW, boxH)
		put(qObjBox, BW / 2, boxTop + boxH / 2)
		local rim = qObjBox:FindFirstChildOfClass("UIStroke")
		if rim then
			rim.Color = if done then GREEN_RIM else Chrome.PanelRim
		end
		qPct.Text = 'Progress  <font color="#FFC72E">' .. math.floor(pct * 100 + 0.5) .. "%</font>"
		qPct.RichText = true
		qPct.Size = UDim2.fromOffset((BW - 28) * 0.5, 26)
		qPct.AnchorPoint, qPct.Position = V2(0, 0.5), UDim2.fromOffset(14, boxTop + 24)
		qState.Text = if done or m.Action.State == "Claimed"
			then "Complete!"
			else QuestLogic.progressText(b.Progress, b.Goal)
		qState.TextColor3 = if done then Kit.Green else Color3.new(1, 1, 1)
		qState.Size = UDim2.fromOffset((BW - 28) * 0.5, 26)
		qState.AnchorPoint, qState.Position = V2(1, 0.5), UDim2.fromOffset(BW - 14, boxTop + 24)
		qBar.Frame.Size = UDim2.fromOffset(BW - 28, 16)
		put(qBar.Frame, BW / 2, boxTop + 58)
		qBar:Set(pct, pct >= 1)
		qBar:SetSegments(if b.Goal <= 12 then math.max(1, b.Goal) else 10)
		qHelp.Text = if done
			then "Quest complete. Claim your rewards below."
			elseif m.Action.State == "Claimed" then "Rewards claimed."
			else QuestLogic.format(b.Goal - b.Progress) .. " more to go." .. (if m.Section == "Endless"
				then " Starts again after each claim."
				else "")
		qHelp.Size = UDim2.fromOffset(BW - 28, 24)
		qHelp.AnchorPoint, qHelp.Position = V2(0, 0.5), UDim2.fromOffset(14, boxTop + 92)
		-- rewards: heading + the shared square cells
		local gap = 14
		local side = math.min(92, math.floor((BW - 36 - 3 * gap) / 4)) -- one size for every quest: four cells always fit
		local rewTop = boxTop + boxH + 20
		qRewLabel.Size = UDim2.fromOffset(BW - 8, 26)
		qRewLabel.AnchorPoint, qRewLabel.Position = V2(0, 0.5), UDim2.fromOffset(4, rewTop + 12)
		for _, c in qCells do
			c:Destroy()
		end
		table.clear(qCells)
		local holder = make(
			"Frame",
			{ Name = "RewardCells", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z0 + 4 },
			body
		)
		table.insert(qCells, holder)
		for i, c in b.Chips do
			RewardCell.Build(holder, c, 18 + (i - 1) * (side + gap), rewTop + 38, side, z0 + 4, i, true)
		end
		-- bottom strip: Claim Rewards (wide) and Claim All (n)
		local bh = if tall then 52 else 44
		local totalW = pw - 2 * INS
		local gapB = 12
		local allW = math.floor((totalW - gapB) * 0.42)
		local mainW = totalW - gapB - allW
		placeAction(INS + mainW / 2, actionH / 2, mainW, bh)
		local n = m.ClaimAllCount or 0
		put(hitAll, INS + mainW + gapB + allW / 2, actionH / 2)
		hitAll.Size = UDim2.fromOffset(math.max(allW, Kit.minHit), math.max(bh, Kit.minHit))
		visualAll.Size = UDim2.fromOffset(allW, bh)
		visualAll:SetAttribute("TextMax", 26)
		Parts.setButton(visualAll, {
			Label = "Claim All (" .. n .. ")",
			Enabled = n > 0,
			Style = if n > 0 then "Green" else "Grey",
		})
	end

	local function layout()
		if parent.Size.X.Offset <= 0 then
			return
		end
		fitScroll()
		if current then
			api:Show(current)
		end
	end
	table.insert(conns, parent:GetPropertyChangedSignal("Size"):Connect(layout))

	function api:Show(model)
		current = model
		placeholder.Visible = model == nil
		scroll.Visible, quest.Visible, hitAll.Visible = model ~= nil, model ~= nil, model ~= nil
		if panelRim then
			panelRim.Color = if model
					and model.Action
					and model.Action.State == "Claim"
				then GREEN_RIM
				else Chrome.PanelRim
		end
		fitScroll()
		actions.Visible = model ~= nil
		if not model then
			return
		end
		scroll.CanvasPosition = Vector2.zero
		showQuest(model)
		local a = model.Action
		hit.Visible = a ~= nil
		if a then
			Parts.setButton(visual, {
				Label = a.Label,
				Enabled = a.Enabled ~= false,
				Style = if a.State == "Claim" then "Green" else "Grey",
			})
		end
	end
	function api:SetResetText(daily: string?, weekly: string?)
		resetText.Daily, resetText.Weekly = daily, weekly
		local v = if current and current.Section then resetText[current.Section] else nil
		if v and v ~= "" then
			qTimer.Frame.Visible = true
			qTimer:Set("", v)
		end
	end
	function api:OnAction(cb)
		onAction = cb
	end
	function api:OnClaimAll(cb)
		onClaimAll = cb
	end
	function api:Destroy()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		root:Destroy()
	end
	api:Show(nil)
	return api
end

return Detail
