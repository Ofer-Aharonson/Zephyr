local _, ns = ...

local TIP_R, TIP_G, TIP_B = 0.40, 0.26, 0.13
local ICON, GAP, PER_ROW = 36, 6, 8

local function MarkAndRefresh()
	if ns.Marks then
		ns.Marks:Update()
	end
	ns.Settings:Refresh()
end

local function TakeCursor(list)
	local infoType, itemID, link = GetCursorInfo()
	if infoType ~= "item" then
		return false
	end
	itemID = ns:ItemIDFromArg(link) or itemID
	if not itemID then
		return false
	end
	list[itemID] = true
	ClearCursor()
	MarkAndRefresh()
	return true
end

local function SortedIDs(tbl)
	local ids = {}
	for itemID in pairs(tbl) do
		ids[#ids + 1] = itemID
	end
	table.sort(ids)
	return ids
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
		local kept = ns.db.vendor.neverSell[self.itemID]
		local sold = ns.db.vendor.alwaysSell[self.itemID]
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
		local list = mouseButton == "RightButton" and ns.db.vendor.alwaysSell or ns.db.vendor.neverSell
		if list[self.itemID] then
			return
		end
		list[self.itemID] = true
		MarkAndRefresh()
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
	row:SetHeight(18)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.text:SetAllPoints()
	row.text:SetJustifyH("LEFT")
	row.text:SetWordWrap(false)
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
		if not self.itemID or not self.list then
			return
		end
		if GetCursorInfo() == "item" then
			TakeCursor(self.list)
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

local function ShowEmpty(row)
	row.itemID = nil
	row.list = nil
	row.listName = nil
	row.itemLabel = nil
	row.text:SetText("(empty)")
	ns.UI.Ink(row.text, "soft")
	row:Show()
end

local function ShowItemLink(row, itemID, list, listName)
	local label = ns:ItemLabel(itemID)
	row.itemID = itemID
	row.list = list
	row.listName = listName
	row.itemLabel = label
	row.text:SetText(label)
	ns.UI.Ink(row.text, "ink")
	if C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
	row:Show()
end

local function PlaceHeading(anchor, title, y)
	local header = anchor.headings[title]
	if not header then
		header = anchor:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		header:SetJustifyH("LEFT")
		header:SetText(title)
		ns.UI.Ink(header, "gold")
		anchor.headings[title] = header
	end
	header:ClearAllPoints()
	header:SetPoint("TOPLEFT", 8, y)
	header:Show()
	return header
end

local function FillList(anchor, title, list, y, index)
	PlaceHeading(anchor, title, y)
	y = y - 20

	local ids = SortedIDs(list)
	if #ids == 0 then
		local row = EnsureListRow(anchor, index)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", anchor, "TOPLEFT", 16, y)
		row:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -12, y)
		ShowEmpty(row)
		return y - 18, index + 1
	end

	for i = 1, #ids do
		local row = EnsureListRow(anchor, index)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", anchor, "TOPLEFT", 16, y)
		row:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -12, y)
		ShowItemLink(row, ids[i], list, title)
		y = y - 18
		index = index + 1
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
	for i = 1, #bags do
		local entry = bags[i]
		local button = EnsureBagButton(anchor, i)
		local column = (i - 1) % PER_ROW
		local rowIndex = math.floor((i - 1) / PER_ROW)
		button.itemID = entry.itemID
		button.icon:SetTexture(entry.texture)
		button.count:SetText(entry.count)
		local kept = ns.db.vendor.neverSell[entry.itemID]
		local sold = ns.db.vendor.alwaysSell[entry.itemID]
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

	local index = 1
	y, index = FillList(anchor, "Keep", ns.db.vendor.neverSell, y, index)
	y = y - 10
	y = FillList(anchor, "Sell", ns.db.vendor.alwaysSell, y, index)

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
	hint:SetText("Left-click a bag icon to keep it. Right-click a bag icon to sell it. Right-click a link to remove it.")
	ns.UI.Ink(hint, "soft")
	anchor.hint = hint

	local addBox = CreateFrame("EditBox", nil, anchor, "InputBoxTemplate")
	addBox:SetSize(180, 20)
	addBox:SetAutoFocus(false)
	addBox:SetMaxLetters(80)
	anchor.addBox = addBox

	local keepButton = ns.UI.Button(anchor, "Keep", 48)
	keepButton:SetPoint("LEFT", addBox, "RIGHT", 8, 0)
	local sellButton = ns.UI.Button(anchor, "Sell", 48)
	sellButton:SetPoint("LEFT", keepButton, "RIGHT", 8, 0)

	local function AddTyped(list)
		local itemID = ns:ItemIDFromArg(addBox:GetText() or "")
		if not itemID or list[itemID] then
			return
		end
		list[itemID] = true
		addBox:SetText("")
		addBox:ClearFocus()
		MarkAndRefresh()
	end
	keepButton:SetScript("OnClick", function()
		AddTyped(ns.db.vendor.neverSell)
	end)
	sellButton:SetScript("OnClick", function()
		AddTyped(ns.db.vendor.alwaysSell)
	end)

	anchor:EnableMouse(true)
	anchor:SetScript("OnMouseUp", function()
		if not ns.db or GetCursorInfo() ~= "item" then
			return
		end
		local _, cursorY = GetCursorPosition()
		local scale = anchor:GetEffectiveScale()
		local sell = anchor.headings.Sell
		local boundary = sell and sell:GetTop() and (sell:GetTop() * scale) or 0
		if cursorY >= boundary then
			TakeCursor(ns.db.vendor.neverSell)
		else
			TakeCursor(ns.db.vendor.alwaysSell)
		end
	end)
end

ns.Settings:AddPage({
	key = "lists",
	title = "Lists",
	build = Build,
	refresh = Refresh,
})
