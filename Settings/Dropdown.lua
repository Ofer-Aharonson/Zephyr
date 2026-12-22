local _, ns = ...

-- A small dropdown. spec: items() returning { { key, text }, ... }, empty (text when nothing
-- is selected), emptyMenu (the menu's only line when there are no items) and onSelect(key).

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
			row.text:SetText(spec.emptyMenu or spec.empty or "")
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
