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
	local tint = fontString.zephyrTint
	if tint and CurrentStyle() ~= "plain" then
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

function ns.UI.Tint(fontString, r, g, b)
	if not fontString then
		return
	end
	fontString.zephyrTint = { r, g, b }
	local role = fonts[fontString]
	if role then
		PaintFont(fontString, role)
		return
	end
	if CurrentStyle() ~= "plain" then
		fontString:SetTextColor(r, g, b)
	end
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

local DIALOG_BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local MENU_BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 16,
	insets = { left = 5, right = 5, top = 5, bottom = 5 },
}

local openMenuClose

local function MenuItems(spec)
	local items = {}
	if spec and type(spec.items) == "function" then
		local result = spec.items()
		if type(result) == "table" then
			items = result
		end
	end
	return items
end

function ns.UI.Dropdown(parent, width, spec)
	spec = spec or {}
	width = width or 160
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetSize(width, 22)

	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetAllPoints()
	button:SetText("")
	local hidden = button:GetFontString()
	if hidden then
		hidden:SetAlpha(0)
	end

	local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", 10, 0)
	label:SetPoint("RIGHT", -18, 0)
	label:SetJustifyH("LEFT")
	label:SetWordWrap(false)
	ns.UI.Ink(label, "ink")

	local glyph = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	glyph:SetPoint("RIGHT", -8, 0)
	glyph:SetText("v")
	ns.UI.Ink(glyph, "soft")

	local selected
	local list = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	list:SetFrameStrata("FULLSCREEN_DIALOG")
	list:SetBackdrop(MENU_BACKDROP)
	list:EnableMouse(true)
	list:SetClampedToScreen(true)
	list:Hide()
	list.rows = {}

	local catcher = CreateFrame("Button", nil, UIParent)
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN")
	catcher:RegisterForClicks("AnyUp")
	catcher:Hide()

	local CloseList
	CloseList = function()
		if openMenuClose == CloseList then
			openMenuClose = nil
		end
		list:Hide()
		catcher:Hide()
	end

	local function EnsureMenuRow(index)
		local row = list.rows[index]
		if row then
			return row
		end
		row = CreateFrame("Button", nil, list)
		row:SetHeight(20)
		row.hover = row:CreateTexture(nil, "BACKGROUND")
		row.hover:SetAllPoints()
		row.hover:SetColorTexture(1, 0.82, 0, 0.25)
		row.hover:Hide()
		row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.text:SetPoint("LEFT", 6, 0)
		row.text:SetPoint("RIGHT", -6, 0)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		ns.UI.Ink(row.text, "gold")
		row:SetScript("OnEnter", function(self)
			self.hover:Show()
		end)
		row:SetScript("OnLeave", function(self)
			self.hover:Hide()
		end)
		row:SetScript("OnHide", function(self)
			self.hover:Hide()
		end)
		row:SetScript("OnClick", function(self)
			if self.disabled or self.itemKey == nil then
				CloseList()
				return
			end
			selected = self.itemKey
			label:SetText(self.text:GetText() or "")
			CloseList()
			if spec.onSelect then
				spec.onSelect(self.itemKey)
			end
		end)
		list.rows[index] = row
		return row
	end

	local function ShowMenuRow(row, item, index, disabled)
		row.disabled = disabled and true or false
		if disabled then
			row.itemKey = nil
			row.text:SetText(spec.empty or "")
			ns.UI.Ink(row.text, "soft")
		else
			row.itemKey = item and item.key or nil
			row.text:SetText(item and item.text or "")
			ns.UI.Ink(row.text, "gold")
		end
		row.hover:Hide()
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 8, -8 - (index - 1) * 20)
		row:SetPoint("RIGHT", list, "RIGHT", -8, 0)
		row:Show()
	end

	local function FillMenu()
		local items = MenuItems(spec)
		local count = #items
		if count < 1 then
			ShowMenuRow(EnsureMenuRow(1), nil, 1, true)
			count = 1
		else
			for i = 1, count do
				ShowMenuRow(EnsureMenuRow(i), items[i], i, false)
			end
		end
		for i = count + 1, #list.rows do
			list.rows[i]:Hide()
		end
		list:SetWidth(width)
		list:SetHeight(16 + count * 20)
	end

	local function OpenList()
		if openMenuClose and openMenuClose ~= CloseList then
			openMenuClose()
		end
		FillMenu()
		openMenuClose = CloseList
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -2)
		catcher:SetFrameStrata("FULLSCREEN")
		list:SetFrameStrata("FULLSCREEN_DIALOG")
		catcher:Show()
		list:Show()
		list:Raise()
	end

	catcher:SetScript("OnClick", CloseList)
	list:SetScript("OnHide", function()
		catcher:Hide()
		if openMenuClose == CloseList then
			openMenuClose = nil
		end
	end)

	local watcher = frame
	local steps = 0
	while watcher and watcher ~= UIParent and steps < 8 do
		if watcher.HookScript then
			watcher:HookScript("OnHide", CloseList)
		end
		if not watcher.GetParent then
			break
		end
		watcher = watcher:GetParent()
		steps = steps + 1
	end

	button:SetScript("OnClick", function()
		if list:IsShown() then
			CloseList()
		else
			OpenList()
		end
	end)

	function frame:SetValue(key)
		selected = key
		self:Refresh()
	end

	function frame:GetValue()
		return selected
	end

	function frame:Refresh()
		local items = MenuItems(spec)
		local text = spec.empty or ""
		local found = false
		for i = 1, #items do
			if items[i] and items[i].key == selected then
				text = items[i].text or tostring(selected)
				found = true
				break
			end
		end
		if not found then
			selected = nil
			text = spec.empty or ""
		end
		label:SetText(text)
	end

	frame:Refresh()
	return frame
end

local textPopup

local function FitEdit(edit)
	local text = edit:GetText() or ""
	local _, breaks = text:gsub("\n", "\n")
	local height = (breaks + 1) * 14 + 12
	if height < 180 then
		height = 180
	elseif height > 4000 then
		height = 4000
	end
	edit:SetHeight(height)
end

local function TrackPopupEscape(popup)
	if not UISpecialFrames then
		return
	end
	_G.ZephyrTextPopup = popup
	local found = false
	for i = 1, #UISpecialFrames do
		if UISpecialFrames[i] == "ZephyrTextPopup" then
			found = true
			break
		end
	end
	if not found then
		UISpecialFrames[#UISpecialFrames + 1] = "ZephyrTextPopup"
	end
end

local function EnsureTextPopup()
	if textPopup then
		return textPopup
	end
	local popup = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	popup:SetSize(480, 320)
	popup:SetPoint("CENTER")
	popup:SetFrameStrata("DIALOG")
	popup:SetBackdrop(DIALOG_BACKDROP)
	popup:EnableMouse(true)
	popup:SetMovable(true)
	popup:SetClampedToScreen(true)
	popup:RegisterForDrag("LeftButton")
	popup:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	popup:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
	end)
	if popup.SetToplevel then
		popup:SetToplevel(true)
	end

	local close = ns.UI.Button(popup, "Close", 70)
	close:SetPoint("TOPRIGHT", -16, -14)
	close:SetScript("OnClick", function()
		popup:Hide()
	end)

	popup.title = popup:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	popup.title:SetPoint("TOPLEFT", 18, -16)
	popup.title:SetPoint("RIGHT", close, "LEFT", -8, 0)
	popup.title:SetJustifyH("LEFT")
	popup.title:SetWordWrap(false)
	ns.UI.Ink(popup.title, "gold")

	local scroll = CreateFrame("ScrollFrame", nil, popup, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 18, -46)
	scroll:SetPoint("BOTTOMRIGHT", -32, 16)
	popup.scroll = scroll

	local edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetWidth(420)
	edit:SetHeight(180)
	edit:SetFontObject(ChatFontNormal or GameFontHighlight)
	edit:SetTextInsets(6, 6, 6, 6)
	edit:SetMaxLetters(999999)
	edit:SetTextColor(1, 0.95, 0.82)
	scroll:SetScrollChild(edit)
	popup.edit = edit

	edit:SetScript("OnEscapePressed", function()
		popup:Hide()
	end)
	edit:SetScript("OnTextChanged", function(self)
		if popup.editGuard then
			return
		end
		if popup.readOnly then
			popup.editGuard = true
			self:SetText(popup.saved or "")
			self:HighlightText()
			popup.editGuard = false
			return
		end
		FitEdit(self)
	end)

	local accept = ns.UI.Button(popup, "Import", 90)
	accept:SetPoint("BOTTOMRIGHT", -16, 14)
	accept:Hide()
	accept:SetScript("OnClick", function()
		local fn = popup.onAccept
		local value = popup.edit:GetText() or ""
		if fn then
			fn(value)
		end
		popup:Hide()
	end)
	popup.accept = accept

	popup:SetScript("OnShow", function(self)
		TrackPopupEscape(self)
		local w = self.scroll:GetWidth()
		if w and w > 40 then
			self.edit:SetWidth(w - 8)
		end
		FitEdit(self.edit)
		self.edit:SetFocus()
		if self.readOnly then
			self.edit:HighlightText()
		end
	end)
	popup:SetScript("OnHide", function(self)
		self.edit:ClearFocus()
		if _G.ZephyrTextPopup == self then
			_G.ZephyrTextPopup = nil
		end
	end)

	textPopup = popup
	popup:Hide()
	return popup
end

function ns.UI.TextPopup(title, text, spec)
	spec = spec or {}
	local popup = EnsureTextPopup()
	popup.readOnly = not spec.editable
	popup.saved = text or ""
	popup.onAccept = spec.onAccept
	popup.title:SetText(title or "")
	popup.editGuard = true
	popup.edit:SetText(popup.saved)
	popup.edit:SetTextColor(1, 0.95, 0.82)
	popup.editGuard = false
	FitEdit(popup.edit)
	if spec.editable and spec.button then
		popup.accept:SetText(spec.button)
		popup.accept:Show()
		popup.scroll:SetPoint("BOTTOMRIGHT", -32, 46)
	else
		popup.accept:Hide()
		popup.scroll:SetPoint("BOTTOMRIGHT", -32, 16)
	end
	popup:Show()
	return popup
end

function ns.UI.SearchBox(parent, width, onChange)
	local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	edit:SetSize(width or 160, 20)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(60)

	local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	hint:SetPoint("LEFT", 6, 0)
	hint:SetText("Filter")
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
