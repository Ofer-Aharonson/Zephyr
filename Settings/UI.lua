local _, ns = ...

-- Shared look and small widgets for every Zephyr page and window: text colors, rows, buttons,
-- the search box and item icons. Dropdown.lua and Popup.lua hold the bigger widgets.

ns.UI = {}

-- Text colors on the game's own settings background (no parchment).
local INK = { 1, 1, 1 }
local SOFT = { 0.72, 0.72, 0.72 }
local GOLD = { 1, 0.82, 0 }

local fonts = setmetatable({}, { __mode = "k" })

local function PaintFont(fontString, role)
	local tint = fontString.zephyrTint
	if tint then
		fontString:SetTextColor(tint[1], tint[2], tint[3])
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

function ns.UI.ApplyStyle()
	for fontString, role in pairs(fonts) do
		PaintFont(fontString, role)
	end
end

function ns.UI.Ink(fontString, role)
	role = role or "ink"
	fonts[fontString] = role
	PaintFont(fontString, role)
end

function ns.UI.Tint(fontString, r, g, b)
	if not fontString then
		return
	end
	fontString.zephyrTint = { r, g, b }
	PaintFont(fontString, fonts[fontString] or "ink")
end

-- Pages sit on the settings window's own background; nothing is drawn behind them.
function ns.UI.PaintBackground()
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

-- spec.indent (pixels) nests a row under another; spec.enabled() greys it out when its parent is off.
-- A row without a description is short.
function ns.UI.CheckRow(parent, spec, y)
	local hasDesc = spec.desc and spec.desc ~= ""
	local height = hasDesc and 46 or 28
	local row = CreateFrame("Button", nil, parent)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
	row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
	row:SetHeight(height)

	local hover = row:CreateTexture(nil, "BACKGROUND")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.06)
	hover:Hide()

	local box = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	box:SetPoint("TOPLEFT", 2 + (spec.indent or 0), -1)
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

	local function Usable()
		return not spec.enabled or spec.enabled()
	end

	local function Sync()
		if not ns.db then
			return
		end
		box:SetChecked(spec.get() and true or false)
		local usable = Usable()
		box:SetEnabled(usable)
		ns.UI.Ink(name, usable and "ink" or "soft")
	end

	local function Toggle()
		if not Usable() then
			return
		end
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
	return height, row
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
	local letters = spec.letters or 3
	if type(letters) ~= "number" or letters < 1 then
		letters = 3
	elseif letters > 12 then
		letters = 12
	end
	letters = math.floor(letters)
	local boxWidth = 44
	if letters > 3 then
		boxWidth = 16 + letters * 8
	end
	edit:SetSize(boxWidth, 20)
	edit:SetPoint("LEFT", label, "RIGHT", 8, 0)
	edit:SetAutoFocus(false)
	edit:SetNumeric(true)
	edit:SetMaxLetters(letters)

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
		-- Blank, or left as it was: keep the setting. Saving an untouched box could round it.
		local current = tostring(spec.get())
		local number = tonumber(self:GetText())
		if not number or self:GetText() == current then
			self:SetText(current)
			return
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

-- onChange(text) runs as the player types. hintText shows while the box is empty.
function ns.UI.SearchBox(parent, width, onChange, hintText)
	local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	edit:SetSize(width or 160, 20)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(60)

	local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	hint:SetPoint("LEFT", 6, 0)
	hint:SetText(hintText or "Filter")
	hint:SetTextColor(0.5, 0.5, 0.5)

	local ready = false
	local function UpdateHint()
		if edit:GetText() == "" and not edit:HasFocus() then
			hint:Show()
		else
			hint:Hide()
		end
	end

	edit:SetScript("OnTextChanged", function(self, user)
		UpdateHint()
		if not ready or self.zephyrSilent then
			return
		end
		if user == false then
			return
		end
		if onChange then
			onChange(self:GetText() or "")
		end
	end)
	edit:SetScript("OnEditFocusGained", UpdateHint)
	edit:SetScript("OnEditFocusLost", UpdateHint)
	edit:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	edit:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	ready = true
	UpdateHint()
	return edit
end

function ns.UI.ItemIcon(button, itemID)
	local icon = button.icon
	if not icon then
		icon = button:CreateTexture(nil, "ARTWORK")
		icon:SetAllPoints()
		button.icon = icon
	end
	local texture
	if itemID and C_Item and C_Item.GetItemIconByID then
		texture = C_Item.GetItemIconByID(itemID)
	end
	if (not texture or texture == "" or texture == 0) and itemID and C_Item and C_Item.GetItemInfoInstant then
		local _, _, _, _, file = C_Item.GetItemInfoInstant(itemID)
		texture = file
	end
	if not texture or texture == "" or texture == 0 then
		texture = "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	icon:SetTexture(texture)
	icon:Show()
end
