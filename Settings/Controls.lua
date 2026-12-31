local _, ns = ...

-- Things to click instead of typing: a row of choices, a slider, and item icons.

local CHOICE_HEIGHT, CHOICE_PAD = 24, 12
local ICON_EDGE = 2
local NO_EDGE = { 0.3, 0.25, 0.2 }
local TAB_WIDTH, TAB_HEIGHT = 13, 14

-- Buttons side by side, one of them pressed. spec: items() like a dropdown, get(), set(key).
function ns.UI.Choices(parent, spec)
	local frame = CreateFrame("Frame", nil, parent)
	-- Shows as an outline, and through the gaps between the buttons as lines.
	local outline = frame:CreateTexture(nil, "BACKGROUND")
	outline:SetPoint("TOPLEFT", -1, 1)
	outline:SetPoint("BOTTOMRIGHT", 1, -1)
	outline:SetColorTexture(0.45, 0.36, 0.17, 1)
	local buttons = {}
	local width = 0
	for i, item in ipairs(spec.items()) do
		local button = CreateFrame("Button", nil, frame)
		button.fill = button:CreateTexture(nil, "BACKGROUND")
		button.fill:SetAllPoints()
		local hover = button:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 0.82, 0, 0.15)
		button.line = button:CreateTexture(nil, "ARTWORK")
		button.line:SetPoint("BOTTOMLEFT")
		button.line:SetPoint("BOTTOMRIGHT")
		button.line:SetHeight(2)
		button.line:SetColorTexture(1, 0.82, 0, 1)
		button.label = button:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		button.label:SetPoint("CENTER", 0, 0)
		button.label:SetText(item.text)
		button.key = item.key
		button.choiceText = item.text
		local mine = math.ceil(button.label:GetStringWidth()) + CHOICE_PAD * 2
		button:SetSize(mine, CHOICE_HEIGHT)
		button:SetPoint("LEFT", width, 0)
		width = width + mine + 1
		button:SetScript("OnClick", function()
			spec.set(item.key)
			frame.Sync()
		end)
		buttons[i] = button
	end
	frame:SetSize(math.max(width - 1, 1), CHOICE_HEIGHT)
	frame.buttons = buttons

	function frame.Sync()
		local current = spec.get()
		for i = 1, #buttons do
			local on = buttons[i].key == current
			if on then
				buttons[i].fill:SetColorTexture(0.45, 0.34, 0.1, 1)
			else
				buttons[i].fill:SetColorTexture(0.17, 0.14, 0.12, 1)
			end
			buttons[i].line:SetShown(on)
			ns.UI.Ink(buttons[i].label, on and "gold" or "ink")
		end
	end
	frame.Sync()
	return frame
end

-- The game's slider with arrows. spec: min, max, step, get(), set(value), format(value).
function ns.UI.Slider(parent, width, spec)
	local frame = CreateFrame("Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
	frame:SetSize(width, 24)
	local value = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	value:SetPoint("LEFT", frame, "RIGHT", 8, 0)
	value:SetWidth(46)
	value:SetJustifyH("LEFT")
	ns.UI.Ink(value, "ink")

	-- Moving the thumb from code also reports a change; only the player's moves are saved.
	local syncing = false
	function frame.Sync()
		syncing = true
		frame:SetValue(spec.get())
		syncing = false
		value:SetText(spec.format(spec.get()))
	end

	frame:Init(spec.get(), spec.min, spec.max, (spec.max - spec.min) / spec.step)
	frame.Slider:HookScript("OnValueChanged", function(_, raw)
		if syncing then
			return
		end
		local number = math.floor(raw / spec.step + 0.5) * spec.step
		number = math.max(spec.min, math.min(spec.max, number))
		if number ~= spec.get() then
			spec.set(number)
		end
		value:SetText(spec.format(number))
	end)
	frame.Sync()
	return frame
end

function ns.UI.ItemTexture(itemID)
	local texture = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
	if not texture or texture == "" or texture == 0 then
		return "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	return texture
end

-- The item's own tooltip, plus one grey line about what a click does.
function ns.UI.ItemTooltip(owner, itemID, hint)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink("item:" .. itemID)
	if hint then
		GameTooltip:AddLine(hint, 0.72, 0.72, 0.72, true)
	end
	GameTooltip:Show()
end

-- A small colored tab with a dark letter, for the top edge of an icon.
local function MarkTab(button, index)
	local tab = CreateFrame("Frame", nil, button)
	tab:SetSize(TAB_WIDTH, TAB_HEIGHT)
	tab:SetPoint("TOPLEFT", (index - 1) * (TAB_WIDTH + 1), 0)
	tab.fill = tab:CreateTexture(nil, "BACKGROUND")
	tab.fill:SetAllPoints()
	tab.letter = tab:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	tab.letter:SetPoint("CENTER", 0, 0)
	tab.letter:SetTextColor(0.08, 0.06, 0.03)
	tab.letter:SetShadowColor(0, 0, 0, 0)
	return tab
end

-- An item icon with a stack count, and a colored edge and letters for the lists it is on.
-- Works as a picture too: without an OnClick it just shows its tooltip.
function ns.UI.ItemButton(parent, size)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(size, size)
	local edge = button:CreateTexture(nil, "BACKGROUND")
	edge:SetAllPoints()
	local icon = button:CreateTexture(nil, "BORDER")
	icon:SetPoint("TOPLEFT", ICON_EDGE, -ICON_EDGE)
	icon:SetPoint("BOTTOMRIGHT", -ICON_EDGE, ICON_EDGE)
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local hover = button:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints(icon)
	hover:SetColorTexture(1, 1, 1, 0.2)
	local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	count:SetPoint("BOTTOMRIGHT", -3, 3)
	local tabs = {}

	function button:SetItem(itemID, amount)
		self.itemID = itemID
		icon:SetTexture(ns.UI.ItemTexture(itemID))
		count:SetText(amount and amount > 1 and tostring(amount) or "")
	end

	-- marks is { { letter, color }, ... }; the first one colors the edge. Empty for none.
	function button:SetMarks(marks)
		local color = marks[1] and marks[1].color or NO_EDGE
		edge:SetColorTexture(color[1], color[2], color[3], 1)
		for i, mark in ipairs(marks) do
			tabs[i] = tabs[i] or MarkTab(self, i)
			tabs[i].fill:SetColorTexture(mark.color[1], mark.color[2], mark.color[3], 1)
			tabs[i].letter:SetText(mark.letter)
			tabs[i]:Show()
		end
		for i = #marks + 1, #tabs do
			tabs[i]:Hide()
		end
	end

	button:SetScript("OnEnter", function(self)
		ns.UI.ItemTooltip(self, self.itemID, self.Hint and self:Hint())
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	button:SetMarks({})
	return button
end
