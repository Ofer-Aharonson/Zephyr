local _, ns = ...

local TIP_R, TIP_G, TIP_B = 0.72, 0.72, 0.72
local ICON, GAP, PER_ROW = 36, 6, 8
local KEEP_TINT = { 0.45, 0.7, 0.35 }
local SELL_TINT = { 0.8, 0.6, 0.15 }

local pageReady = false

local function MarkAndRefresh()
	if ns.Marks then
		ns.Marks:Update()
	end
	ns.Settings:Refresh()
end

local function Lists()
	if type(ns.db) ~= "table" then
		return nil, nil
	end
	if type(ns.db.vendor) ~= "table" then
		ns.db.vendor = {}
	end
	if type(ns.db.vendor.neverSell) ~= "table" then
		ns.db.vendor.neverSell = {}
	end
	if type(ns.db.vendor.alwaysSell) ~= "table" then
		ns.db.vendor.alwaysSell = {}
	end
	return ns.db.vendor.neverSell, ns.db.vendor.alwaysSell
end

local function MoveItem(itemID, toList, fromList)
	if not itemID or not toList then
		return false
	end
	if toList[itemID] then
		return false
	end
	toList[itemID] = true
	if fromList then
		fromList[itemID] = nil
	end
	return true
end

local function TakeCursor(listName)
	local keep, sell = Lists()
	if not keep or not sell then
		return false
	end
	local infoType, itemID, link = GetCursorInfo()
	if infoType ~= "item" then
		return false
	end
	itemID = ns:ItemIDFromArg(link) or itemID
	if not itemID then
		return false
	end
	local list, other
	if listName == "Sell" then
		list, other = sell, keep
	else
		list, other = keep, sell
	end
	if MoveItem(itemID, list, other) then
		MarkAndRefresh()
	end
	ClearCursor()
	return true
end

local function DropOnPage(anchor)
	if not anchor then
		return
	end
	local _, cursorY = GetCursorPosition()
	local scale = anchor:GetEffectiveScale() or 1
	local header = anchor.headings and anchor.headings.Sell
	local boundary = 0
	if header and header:GetTop() then
		boundary = header:GetTop() * scale
	end
	if cursorY >= boundary then
		TakeCursor("Keep")
	else
		TakeCursor("Sell")
	end
end

local function SortedIDs(tbl)
	local ids = {}
	if type(tbl) ~= "table" then
		return ids
	end
	for itemID in pairs(tbl) do
		ids[#ids + 1] = itemID
	end
	table.sort(ids)
	return ids
end

local function Matches(itemID, filter)
	if not filter or filter == "" then
		return true
	end
	local name = C_Item.GetItemInfo(itemID)
	if type(name) ~= "string" then
		name = ""
	end
	local haystack = string.lower(name .. " " .. tostring(itemID))
	if haystack:find(filter, 1, true) then
		return true
	end
	return false
end

local function EnsureBagButton(anchor, index)
	local button = anchor.bagButtons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, anchor)
	button:SetSize(ICON, ICON)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	button.count:SetPoint("BOTTOMRIGHT", -2, 2)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local _, link = C_Item.GetItemInfo(self.itemID)
		if link then
			GameTooltip:SetHyperlink(link)
		else
			GameTooltip:SetText(ns:ItemLabel(self.itemID))
		end
		local keep, sell = Lists()
		local kept = keep and keep[self.itemID]
		local sold = sell and sell[self.itemID]
		if kept then
			GameTooltip:AddLine("On Keep.", TIP_R, TIP_G, TIP_B)
		elseif sold then
			GameTooltip:AddLine("On Sell.", TIP_R, TIP_G, TIP_B)
		else
			GameTooltip:AddLine("Left-click to keep. Right-click to sell.", TIP_R, TIP_G, TIP_B)
		end
		GameTooltip:Show()
	end)
	button:SetScript("OnClick", function(self, mouseButton)
		local keep, sell = Lists()
		if not keep or not sell then
			return
		end
		if mouseButton == "RightButton" then
			if MoveItem(self.itemID, sell, keep) then
				MarkAndRefresh()
			end
		else
			if MoveItem(self.itemID, keep, sell) then
				MarkAndRefresh()
			end
		end
	end)
	anchor.bagButtons[index] = button
	return button
end

local function EnsureListRow(anchor, index)
	local row = anchor.listRows[index]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, anchor)
	row:SetHeight(22)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.icon:SetPoint("LEFT", 0, 0)
	row.remove = ns.UI.Button(row, "x", 18)
	row.remove:SetSize(18, 18)
	row.remove:SetPoint("RIGHT", -2, 0)
	row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.text:SetJustifyH("LEFT")
	row.text:SetWordWrap(false)
	row.remove:SetScript("OnClick", function()
		if not row.itemID or not row.list then
			return
		end
		local itemID = row.itemID
		local list = row.list
		local listName = row.listName or "the list"
		local label = row.itemLabel or ns:ItemLabel(itemID)
		ns.UI.Confirm("Remove " .. label .. " from " .. listName .. "?", function()
			list[itemID] = nil
			MarkAndRefresh()
		end)
	end)
	row:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	row:SetScript("OnEnter", function(self)
		if not self.itemID then
			return
		end
		local _, link = C_Item.GetItemInfo(self.itemID)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if link then
			GameTooltip:SetHyperlink(link)
		else
			GameTooltip:SetText(self.itemLabel or ns:ItemLabel(self.itemID))
		end
		GameTooltip:AddLine("Right-click to remove.", TIP_R, TIP_G, TIP_B)
		GameTooltip:Show()
	end)
	row:SetScript("OnClick", function(self, button)
		if GetCursorInfo() == "item" then
			if self.listName then
				TakeCursor(self.listName)
			else
				DropOnPage(self:GetParent())
			end
			return
		end
		if not self.itemID or not self.list then
			return
		end
		local _, link = C_Item.GetItemInfo(self.itemID)
		if button == "LeftButton" and IsModifiedClick("CHATLINK") and link and ChatEdit_InsertLink then
			ChatEdit_InsertLink(link)
			return
		end
		if button ~= "RightButton" then
			return
		end
		local itemID = self.itemID
		local list = self.list
		local listName = self.listName or "the list"
		local label = self.itemLabel or ns:ItemLabel(itemID)
		ns.UI.Confirm("Remove " .. label .. " from " .. listName .. "?", function()
			list[itemID] = nil
			MarkAndRefresh()
		end)
	end)
	anchor.listRows[index] = row
	return row
end

local function ShowMessage(row, text)
	row.itemID = nil
	row.list = nil
	row.listName = nil
	row.itemLabel = nil
	row.icon:Hide()
	row.remove:Hide()
	row.text:ClearAllPoints()
	row.text:SetPoint("LEFT", 0, 0)
	row.text:SetPoint("RIGHT", -8, 0)
	row.text:SetText(text)
	ns.UI.Ink(row.text, "soft")
	row:Show()
end

local function ShowItem(row, itemID, list, listName)
	local label = ns:ItemLabel(itemID)
	row.itemID = itemID
	row.list = list
	row.listName = listName
	row.itemLabel = label
	ns.UI.ItemIcon(row, itemID)
	row.icon:Show()
	row.remove:Show()
	row.text:ClearAllPoints()
	row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
	row.text:SetPoint("RIGHT", row.remove, "LEFT", -4, 0)
	row.text:SetText(label)
	ns.UI.Ink(row.text, "ink")
	row:Show()
end

local function PlaceHeading(anchor, key, text, tint, y)
	local header = anchor.headings[key]
	if not header then
		header = anchor:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		header:SetJustifyH("LEFT")
		anchor.headings[key] = header
	end
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", 8, y)
	header:SetText(text)
	ns.UI.Ink(header, "gold")
	ns.UI.Tint(header, tint[1], tint[2], tint[3])
	header:Show()
	return header
end

local function PlaceRow(anchor, row, y)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", anchor, "TOPLEFT", 16, y)
	row:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -8, y)
end

local function FillList(anchor, key, tint, list, y, index, filter)
	local ids = SortedIDs(list)
	PlaceHeading(anchor, key, key .. " (" .. #ids .. ")", tint, y)
	y = y - 20

	if #ids == 0 then
		local row = EnsureListRow(anchor, index)
		PlaceRow(anchor, row, y)
		ShowMessage(row, "(empty)")
		return y - 22, index + 1
	end

	local shown = 0
	for i = 1, #ids do
		local itemID = ids[i]
		if C_Item.RequestLoadItemDataByID then
			C_Item.RequestLoadItemDataByID(itemID)
		end
		if Matches(itemID, filter) then
			local row = EnsureListRow(anchor, index)
			PlaceRow(anchor, row, y)
			ShowItem(row, itemID, list, key)
			y = y - 22
			index = index + 1
			shown = shown + 1
		end
	end
	if shown == 0 then
		local row = EnsureListRow(anchor, index)
		PlaceRow(anchor, row, y)
		ShowMessage(row, "No matches")
		return y - 22, index + 1
	end
	return y, index
end

local function HideUnused(buttons, used)
	for i = used + 1, #buttons do
		buttons[i]:Hide()
	end
end

local layingOut = false

local function Refresh(canvas)
	if layingOut then
		return
	end
	local anchor = canvas.anchor
	if not anchor or not ns.db then
		return
	end
	layingOut = true
	local ok, err = pcall(function()
		for i = 1, #anchor.listRows do
			anchor.listRows[i]:Hide()
		end

		local y = -26
		local bags = ns.UI.BagItems()
		local keep, sell = Lists()
		for i = 1, #bags do
			local entry = bags[i]
			local button = EnsureBagButton(anchor, i)
			local column = (i - 1) % PER_ROW
			local rowIndex = math.floor((i - 1) / PER_ROW)
			button.itemID = entry.itemID
			button.icon:SetTexture(entry.texture)
			button.count:SetText(entry.count)
			local kept = keep and keep[entry.itemID]
			local sold = sell and sell[entry.itemID]
			button.icon:SetDesaturated((kept or sold) and true or false)
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", 16 + column * (ICON + GAP), y - rowIndex * (ICON + GAP))
			button:Show()
		end
		HideUnused(anchor.bagButtons, #bags)
		if #bags > 0 then
			y = y - math.ceil(#bags / PER_ROW) * (ICON + GAP)
		end

		y = y - 8
		anchor.hint:ClearAllPoints()
		anchor.hint:SetPoint("TOPLEFT", 8, y)
		anchor.hint:SetPoint("RIGHT", anchor, "RIGHT", -12, 0)
		local hintHeight = anchor.hint:GetStringHeight()
		if not hintHeight or hintHeight < 36 then
			hintHeight = 36
		end
		y = y - hintHeight

		anchor.addBox:ClearAllPoints()
		anchor.addBox:SetPoint("TOPLEFT", 16, y)
		y = y - 28

		anchor.search:ClearAllPoints()
		anchor.search:SetPoint("TOPLEFT", 16, y)
		y = y - 26

		local filter = anchor.filter or ""
		local index = 1
		y, index = FillList(anchor, "Keep", KEEP_TINT, keep or {}, y, index, filter)
		y = y - 10
		y = FillList(anchor, "Sell", SELL_TINT, sell or {}, y, index, filter)

		anchor:SetHeight(-y + 8)
		canvas.inner:SetHeight(anchor:GetHeight() + 16)
	end)
	layingOut = false
	if not ok then
		error(err)
	end
end

local function Build(canvas)
	local anchor = CreateFrame("Frame", nil, canvas.inner)
	anchor:SetPoint("TOPLEFT", canvas.inner, "TOPLEFT", 0, 0)
	anchor:SetPoint("TOPRIGHT", canvas.inner, "TOPRIGHT", 0, 0)
	anchor:SetHeight(40)
	anchor.headings = {}
	anchor.bagButtons = {}
	anchor.listRows = {}
	anchor.filter = ""
	canvas.anchor = anchor

	local bagLabel = anchor:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	bagLabel:SetPoint("TOPLEFT", 8, -4)
	bagLabel:SetJustifyH("LEFT")
	bagLabel:SetText("In your bags")
	ns.UI.Ink(bagLabel, "gold")
	anchor.bagLabel = bagLabel

	local hint = anchor:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	hint:SetJustifyH("LEFT")
	hint:SetWordWrap(true)
	hint:SetText("Left-click a bag icon to keep it. Right-click a bag icon to sell it. That moves it off the other list. Right-click a line, or the x, to remove it.")
	ns.UI.Ink(hint, "soft")
	anchor.hint = hint

	local addBox = CreateFrame("EditBox", nil, anchor, "InputBoxTemplate")
	addBox:SetSize(180, 20)
	addBox:SetAutoFocus(false)
	addBox:SetMaxLetters(200)
	anchor.addBox = addBox

	local keepButton = ns.UI.Button(anchor, "Keep", 48)
	keepButton:SetPoint("LEFT", addBox, "RIGHT", 8, 0)
	local sellButton = ns.UI.Button(anchor, "Sell", 48)
	sellButton:SetPoint("LEFT", keepButton, "RIGHT", 8, 0)

	local function AddTyped(listName)
		local keep, sell = Lists()
		if not keep or not sell then
			return
		end
		local itemID = ns:ItemIDFromArg(addBox:GetText() or "")
		if not itemID then
			return
		end
		local list, other
		if listName == "Sell" then
			list, other = sell, keep
		else
			list, other = keep, sell
		end
		if not MoveItem(itemID, list, other) then
			return
		end
		addBox:SetText("")
		addBox:ClearFocus()
		MarkAndRefresh()
	end
	keepButton:SetScript("OnClick", function()
		AddTyped("Keep")
	end)
	sellButton:SetScript("OnClick", function()
		AddTyped("Sell")
	end)

	local search = ns.UI.SearchBox(anchor, 180, function(text)
		anchor.filter = string.lower(text or "")
		if pageReady then
			Refresh(canvas)
		end
	end)
	anchor.search = search

	anchor:EnableMouse(true)
	anchor:SetScript("OnMouseUp", function()
		if GetCursorInfo() ~= "item" then
			return
		end
		DropOnPage(anchor)
	end)
	pageReady = true
end

ns.Settings:AddPage({
	key = "lists",
	title = "Keep and sell lists",
	build = Build,
	refresh = Refresh,
})
