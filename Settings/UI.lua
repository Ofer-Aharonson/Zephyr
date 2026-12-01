local _, ns = ...

ns.UI = {}

local INK = { 0.22, 0.12, 0.05 }
local SOFT = { 0.40, 0.26, 0.13 }
local GOLD = { 0.9, 0.8, 0.5 }

local fonts = setmetatable({}, { __mode = "k" })
local fontDefault = setmetatable({}, { __mode = "k" })
local backgrounds = setmetatable({}, { __mode = "k" })

local function CurrentStyle()
	local ui = ns.db and ns.db.ui
	if ui and ui.style == "plain" then
		return "plain"
	end
	return "parchment"
end

local function PaintFont(fontString, role)
	if CurrentStyle() == "plain" and role ~= "gold" then
		local default = fontDefault[fontString]
		if default then
			fontString:SetTextColor(default[1], default[2], default[3], default[4] or 1)
		end
		return
	end
	local color = INK
	if role == "soft" then
		color = SOFT
	elseif role == "gold" then
		color = GOLD
	end
	fontString:SetTextColor(color[1], color[2], color[3])
end

local function ApplyBackground(parts)
	if CurrentStyle() == "plain" then
		parts.parchment:Hide()
		parts.border:Hide()
		parts.plain:Show()
	else
		parts.plain:Hide()
		parts.parchment:Show()
		parts.border:Show()
	end
end

function ns.UI.ApplyStyle()
	for _, parts in pairs(backgrounds) do
		ApplyBackground(parts)
	end
	for fontString, role in pairs(fonts) do
		PaintFont(fontString, role)
	end
end

function ns.UI.Ink(fontString, role)
	role = role or "ink"
	if not fontDefault[fontString] then
		local r, g, b, a = fontString:GetTextColor()
		fontDefault[fontString] = { r, g, b, a }
	end
	fonts[fontString] = role
	PaintFont(fontString, role)
end

function ns.UI.PaintBackground(frame)
	local parchment = frame:CreateTexture(nil, "BACKGROUND")
	parchment:SetPoint("TOPLEFT", 6, -6)
	parchment:SetPoint("BOTTOMRIGHT", -6, 6)
	parchment:SetTexture("Interface\\QuestFrame\\QuestBG")
	parchment:SetTexCoord(0, 0.5859375, 0, 0.65625)

	local plain = frame:CreateTexture(nil, "BACKGROUND")
	plain:SetPoint("TOPLEFT", 6, -6)
	plain:SetPoint("BOTTOMRIGHT", -6, 6)
	plain:SetColorTexture(0, 0, 0, 0.35)
	plain:Hide()

	local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	border:SetAllPoints()
	border:SetFrameLevel((frame:GetFrameLevel() or 0) + 5)
	border:EnableMouse(false)
	border:SetBackdrop({
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
		edgeSize = 24,
	})

	local parts = { parchment = parchment, border = border, plain = plain }
	backgrounds[frame] = parts
	ApplyBackground(parts)
end

local function FitCanvas(frame)
	local width = frame:GetWidth()
	if width and width > 40 and frame.inner then
		frame.inner:SetWidth(width - 40)
	end
end

function ns.UI.NewCanvas(withIcon)
	local frame = CreateFrame("Frame")
	ns.UI.PaintBackground(frame)

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 12, withIcon and -78 or -12)
	scroll:SetPoint("BOTTOMRIGHT", -28, 12)

	local inner = CreateFrame("Frame", nil, scroll)
	inner:SetHeight(1)
	scroll:SetScrollChild(inner)
	frame.inner = inner

	frame:SetScript("OnSizeChanged", FitCanvas)

	if withIcon then
		local portrait = frame:CreateTexture(nil, "ARTWORK")
		portrait:SetPoint("TOPLEFT", 18, -16)
		portrait:SetSize(52, 52)
		portrait:SetTexture("Interface\\AddOns\\Zephyr\\Media\\icon")
	end
	return frame
end

function ns.UI.Header(parent, text, y)
	local header = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	header:SetPoint("TOPLEFT", 8, y)
	header:SetJustifyH("LEFT")
	header:SetText(text)
	ns.UI.Ink(header, "gold")

	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.45)
	line:SetPoint("LEFT", header, "RIGHT", 12, 0)
	line:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
	line:SetHeight(1)

	parent.uiHeaders = parent.uiHeaders or {}
	parent.uiHeaders[#parent.uiHeaders + 1] = header
	return 22
end

function ns.UI.CheckRow(parent, spec, y)
	local row = CreateFrame("Button", nil, parent)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
	row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
	row:SetHeight(50)

	local hover = row:CreateTexture(nil, "BACKGROUND")
	hover:SetAllPoints()
	hover:SetColorTexture(0.45, 0.32, 0.12, 0.12)
	hover:Hide()

	local box = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	box:SetPoint("TOPLEFT", 2, -2)
	box:SetSize(26, 26)
	if box.Text then
		box.Text:SetText("")
		box.Text:Hide()
	end

	local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	name:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, -4)
	name:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	name:SetText(spec.name)
	ns.UI.Ink(name, "ink")

	local desc = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
	desc:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	desc:SetJustifyH("LEFT")
	desc:SetJustifyV("TOP")
	desc:SetWordWrap(true)
	desc:SetText(spec.desc or "")
	ns.UI.Ink(desc, "soft")

	local function Sync()
		if not ns.db then
			return
		end
		box:SetChecked(spec.get() and true or false)
	end

	local function Toggle()
		spec.set(not spec.get())
		Sync()
		ns:OnOptionsChanged()
	end

	box:SetScript("OnClick", function()
		spec.set(box:GetChecked() and true or false)
		ns:OnOptionsChanged()
	end)
	row:SetScript("OnClick", function()
		if box:IsMouseOver() then
			return
		end
		Toggle()
	end)
	row:SetScript("OnEnter", function()
		hover:Show()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(spec.name)
		if spec.desc and spec.desc ~= "" then
			GameTooltip:AddLine(spec.desc, 1, 1, 1, true)
		end
		if spec.never and spec.never ~= "" then
			GameTooltip:AddLine(spec.never, 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		hover:Hide()
		GameTooltip:Hide()
	end)

	row.Sync = Sync
	row.nameText = name
	row.descText = desc
	Sync()
	return 50, row
end

function ns.UI.NumberRow(parent, spec, y)
	local row = CreateFrame("Frame", nil, parent)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
	row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
	row:SetHeight(40)

	local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("LEFT", 8, 0)
	label:SetJustifyH("LEFT")
	label:SetText(spec.label)
	ns.UI.Ink(label, "ink")

	local edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
	edit:SetSize(44, 20)
	edit:SetPoint("LEFT", label, "RIGHT", 8, 0)
	edit:SetAutoFocus(false)
	edit:SetNumeric(true)
	edit:SetMaxLetters(3)

	local suffix = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	suffix:SetPoint("LEFT", edit, "RIGHT", 8, 0)
	suffix:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	suffix:SetJustifyH("LEFT")
	suffix:SetJustifyV("MIDDLE")
	suffix:SetWordWrap(true)
	suffix:SetHeight(36)
	suffix:SetText(spec.suffix or "")
	ns.UI.Ink(suffix, "soft")

	local function Commit(self)
		local number = tonumber(self:GetText())
		if not number then
			number = spec.max or spec.min or 0
		end
		if spec.min and number < spec.min then
			number = spec.min
		end
		if spec.max and number > spec.max then
			number = spec.max
		end
		spec.set(number)
		self:SetText(tostring(number))
	end

	edit:SetScript("OnEnterPressed", function(self)
		Commit(self)
		self:ClearFocus()
	end)
	edit:SetScript("OnEditFocusLost", Commit)

	function row:Sync()
		if not ns.db or edit:HasFocus() then
			return
		end
		edit:SetText(tostring(spec.get()))
	end

	row.labelText = label
	row.suffixText = suffix
	row:Sync()
	return 40, row
end

function ns.UI.Button(parent, text, width)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetText(text)
	return button
end

function ns.UI.Confirm(text, onAccept)
	if not StaticPopupDialogs.ZEPHYR_CONFIRM then
		StaticPopupDialogs.ZEPHYR_CONFIRM = {
			text = "",
			button1 = YES,
			button2 = CANCEL,
			OnAccept = function(dialog, data)
				local fn = StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept
				if not fn and type(data) == "table" then
					fn = data.onAccept
				end
				if not fn and dialog and dialog.data then
					fn = dialog.data.onAccept
				end
				StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = nil
				if fn then
					fn()
				end
			end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
			preferredIndex = 3,
		}
	end
	StaticPopupDialogs.ZEPHYR_CONFIRM.text = text
	StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = onAccept
	local dialog = StaticPopup_Show("ZEPHYR_CONFIRM")
	if dialog then
		dialog.data = { onAccept = onAccept }
	end
end

function ns.UI.BagItems()
	local bags = {}
	local seen = {}
	for bag = 0, 4 do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				local entry = seen[info.itemID]
				if not entry then
					entry = { itemID = info.itemID, count = 0, texture = info.iconFileID }
					seen[info.itemID] = entry
					bags[#bags + 1] = entry
				end
				entry.count = entry.count + (info.stackCount or 1)
			end
		end
	end
	table.sort(bags, function(a, b)
		return a.itemID < b.itemID
	end)
	return bags
end
