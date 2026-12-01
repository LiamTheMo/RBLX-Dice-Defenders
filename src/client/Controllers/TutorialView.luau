local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local UiKit = require(script.Parent.UiKit)

local TutorialView = {}

-- Panel numbers per screen class: phones (screen shorter than UiKit.PHONE_H) get a small strip.
local FULL = { w = 490, h = 116, bare = 60, text = 19, textH = 48, btnH = 44, btnY = 62, bottom = -90, btnMax = 30 }
local PHONE = { w = 340, h = 76, bare = 40, text = 12, textH = 30, btnH = 30, btnY = 40, bottom = -58, btnMax = 14 }

function TutorialView.new(parent, openMenu, toast)
	local panel = Chrome.panel(parent, {
		Name = "Tutorial",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -90),
		Size = UDim2.new(1, -24, 0, 116),
		Visible = false,
		ZIndex = 65,
	})
	local sizeLimit = UiKit.make("UISizeConstraint", { MaxSize = Vector2.new(FULL.w, FULL.h) }, panel)
	local text = Parts.text(panel, {
		Name = "Instruction",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 48),
		TextSize = 19,
		TextWrapped = true,
		ZIndex = 66,
	})
	local action, alternate
	local busy = false

	local function request(name)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok, code = NetClient.Request("TutorialAction", name, "")
			busy = false
			if not ok then
				toast(
					if code == "ContinueCoop"
						then "Your shared co-op run can keep going."
						else "That tutorial action is unavailable right now."
				)
			end
		end)
	end

	local first = UiKit.button(
		{ Name = "Primary", Size = UDim2.new(0.48, 0, 0, 44), ZIndex = 66 },
		panel,
		UiKit.GREEN,
		function()
			if action then
				action()
			end
		end
	)
	local second = UiKit.button(
		{ Name = "Secondary", Position = UDim2.new(0.51, 0, 0, 62), Size = UDim2.new(0.48, 0, 0, 44), ZIndex = 66 },
		panel,
		Color3.fromRGB(195, 220, 246),
		function()
			if alternate then
				alternate()
			end
		end
	)
	local function btnLimit(btn)
		return btn:FindFirstChildOfClass("UITextSizeConstraint")
	end
	return function(menuOpen)
		local meta, snap = NetClient.LastMeta, NetClient.Last
		local tutorial = meta and meta.Tutorial
		local phase = snap and snap.Phase
		local playing = phase == "Playing"
		local lobby = phase == "Lobby" or phase == "Ended"
		action, alternate = nil, nil
		panel.Visible = false
		if not tutorial or (not lobby and not playing) or (menuOpen and not playing) then
			return
		end
		local title, subtitle
		if tutorial.Stage == "Roll" and lobby then
			text.Text =
				`Roll your first five dice. You have {tutorial.Gems} starter Gems and {tutorial.Rolls}/{tutorial.RollCount} dice.`
			title, action = "OPEN ROLL", function()
				openMenu("Roll")
			end
		elseif tutorial.Stage == "Play" and lobby then
			text.Text = `Your new dice are equipped. Open Play and clear wave {tutorial.TargetWave}.`
			title, action = "OPEN PLAY", function()
				openMenu("Play")
			end
		elseif tutorial.Stage == "Play" and playing then
			text.Text =
				`Tutorial: clear wave {tutorial.TargetWave}   ·   {snap.WavesCompleted or 0}/{tutorial.TargetWave}`
		elseif tutorial.Stage == "Choose" and playing then
			text.Text =
				`Wave {tutorial.TargetWave} cleared. End the run to claim your wave {tutorial.TargetWave} reward in Play, or keep playing for more wave rewards.`
			if snap.PlayerCount == 2 then
				text.Text =
					`Wave {tutorial.TargetWave} cleared. Keep playing for more rewards and claim your wave {tutorial.TargetWave} reward when the team run ends.`
				title, action = "KEEP GOING", function()
					request("Continue")
				end
			else
				title, action = "END RUN", function()
					request("End")
				end
				subtitle, alternate = "KEEP GOING", function()
					request("Continue")
				end
			end
		elseif tutorial.Stage == "Gift" and lobby then
			text.Text =
				`Open Play and claim the wave {tutorial.TargetWave} milestone: a Rare die, {tutorial.GiftGems} Gems and {tutorial.GiftTablets} Common Tablets.`
			title, action = "OPEN PLAY", function()
				openMenu("Play")
			end
		else
			return
		end
		local d = if UiKit.screenSize(parent).Y < UiKit.PHONE_H then PHONE else FULL
		local height = if title then d.h else d.bare
		sizeLimit.MaxSize = Vector2.new(d.w, d.h)
		panel.Position = UDim2.new(0.5, 0, 1, d.bottom)
		panel.Size = UDim2.new(1, -24, 0, height)
		text.TextSize = d.text
		text.Position = UDim2.fromOffset(12, if d.h == FULL.h then 8 else 5)
		text.Size = UDim2.new(1, -24, 0, if title then d.textH else height - 10)
		for _, btn in { first, second } do
			btn.Size = UDim2.new(0.48, 0, 0, d.btnH)
			btnLimit(btn).MaxTextSize = d.btnMax
			btnLimit(btn).MinTextSize = math.min(14, d.btnMax)
		end
		panel.Visible = true
		first.Visible, second.Visible = title ~= nil, subtitle ~= nil
		second.Position = UDim2.new(0.51, 0, 0, d.btnY)
		first.Position = UDim2.new(if subtitle then 0.01 else 0.26, 0, 0, d.btnY)
		first.Text, second.Text = title or "", subtitle or ""
	end
end

return TutorialView
