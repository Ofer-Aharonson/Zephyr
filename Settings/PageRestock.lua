local _, ns = ...

local TIP_R, TIP_G, TIP_B = 0.72, 0.72, 0.72
local ICON, GAP, PER_ROW = 36, 6, 8

local function ClampCount(number)
	number = math.floor(tonumber(number) or 1)
	if number < 1 then
		number = 1
	elseif number > 9999 then
		number = 9999
	end
	return number
end

local function DropRestock()
	local infoType, itemID, link = GetCursorInfo()
	if infoType ~= "item" then
		return
	end
	itemID = ns:ItemIDFromArg(link) or itemID
	if not itemID then
		return
	end
	if not ns:RestockCount(itemID) then
		ns:SetRestock(itemID, 1)
	end
	ClearCursor()
	if ns.Settings and ns.Settings.Refresh then
		ns.Settings:Refresh()
	end
end

local function SaveCount(row)
	local edit = row.edit
	local itemID = row.itemID
	if not itemID or not edit then
		return
	end
	local number = ClampCount(edit:GetText())
	edit:SetText(tostring(number))
	if ns:RestockCount(itemID) == number then
		return
	end
	ns:SetRestock(itemID, number)
	if ns.Settings and ns.Settings.Refresh then
		ns.Settings:Refresh()
	end
end

local function RemoveRestock(itemID)
	ns.UI.Confirm("Remove " .. ns:ItemLabel(itemID) .. " from Restock?", function()
		ns:SetRestock(itemID, nil)
		if ns.Settings and ns.Settings.Refresh then
			ns.Settings:Refresh()
		end
	end)
end

local function EnsureBagButton(anchor, index)
	local button = anchor.bagButtons[index]
	if button then
		return button
	end
	button = CreateFrame("Button", nil, anchor)
	button:SetSize(ICON, ICON)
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
		GameTooltip:AddLine("Click to restock " .. self.holdCount .. ".", TIP_R, TIP_G, TIP_B)
		GameTooltip:Show()
	end)
	button:SetScript("OnClick", function(self)
		if ns:RestockCount(self.itemID) then
			return
		end
		ns:SetRestock(self.itemID, self.holdCount)
		if ns.Settings and ns.Settings.Refresh then
			ns.Settings:Refresh()
		end
	end)
	anchor.bagButtons[index] = button
	return button
end

local function EnsureRow(anchor, index)
	local row = anchor.rows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, anchor)
	row:SetHeight(24)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.icon:SetPoint("LEFT", 8, 0)
	row.remove = ns.UI.Button(row, "x", 18)
	row.remove:SetSize(18, 18)
	row.remove:SetPoint("RIGHT", -4, 0)
	row.edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
	row.edit:SetSize(44, 20)
	row.edit:SetPoint("RIGHT", row.remove, "LEFT", -6, 0)
	row.edit:SetAutoFocus(false)
	row.edit:SetNumeric(true)
	row.edit:SetMaxLetters(4)
	row.have = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.have:SetPoint("RIGHT", row.edit, "LEFT", -8, 0)
	row.have:SetJustifyH("RIGHT")
	row.have:SetWordWrap(false)
	ns.UI.Ink(row.have, "soft")
	row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.label:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
	row.label:SetPoint("RIGHT", row.have, "LEFT", -6, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	ns.UI.Ink(row.label, "ink")
	row:EnableMouse(true)
	row:SetScript("OnEnter", function(self)
		if not self.itemID then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local _, link = C_Item.GetItemInfo(self.itemID)
		if link then
			GameTooltip:SetHyperlink(link)
		else
			GameTooltip:SetText(ns:ItemLabel(self.itemID))
		end
		GameTooltip:AddLine("Right-click to remove.", TIP_R, TIP_G, TIP_B)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	row:SetScript("OnMouseUp", function(self, button)
		if GetCursorInfo() == "item" then
			DropRestock()
			return
		end
		if button ~= "RightButton" or not self.itemID then
			return
		end
		RemoveRestock(self.itemID)
	end)
	row.remove:SetScript("OnClick", function()
		if not row.itemID then
			return
		end
		RemoveRestock(row.itemID)
	end)
	row.edit:SetScript("OnEnterPressed", function(self)
		SaveCount(row)
		self:ClearFocus()
	end)
	row.edit:SetScript("OnEditFocusLost", function()
		SaveCount(row)
	end)
	anchor.rows[index] = row
	return row
end

local function HideUnused(buttons, used)
	for i = used + 1, #buttons do
		local row = buttons[i]
		if not row.edit or not row.edit:HasFocus() then
			row:Hide()
		end
	end
end

local function Refresh(canvas)
	local anchor = canvas.anchor
	if not anchor or not ns.db then
		return
	end

	local y = -8
	anchor.bagLabel:ClearAllPoints()
	anchor.bagLabel:SetPoint("TOPLEFT", 8, y)
	y = y - 22

	local bags = ns.UI.BagItems()
	local have = {}
	for i = 1, #bags do
		have[bags[i].itemID] = bags[i].count
	end
	for i = 1, #bags do
		local entry = bags[i]
		local button = EnsureBagButton(anchor, i)
		local column = (i - 1) % PER_ROW
		local rowIndex = math.floor((i - 1) / PER_ROW)
		button.itemID = entry.itemID
		button.holdCount = entry.count
		button.icon:SetTexture(entry.texture)
		button.count:SetText(entry.count)
		local already = ns:RestockCount(entry.itemID)
		button.icon:SetDesaturated(already and true or false)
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

	local index = 0
	local entries = {}
	if type(ns.db.vendor) == "table" and type(ns.db.vendor.restock) == "table" then
		entries = ns:RestockList()
	end
	for _, entry in ipairs(entries) do
		index = index + 1
		local row = EnsureRow(anchor, index)
		row.itemID = tonumber(entry.id) or entry.id
		row.label:SetText(ns:ItemLabel(row.itemID))
		row.have:SetText("have " .. tostring(have[row.itemID] or 0))
		if not row.edit:HasFocus() then
			row.edit:SetText(tostring(entry.count))
		end
		ns.UI.ItemIcon(row, row.itemID)
		if not C_Item.GetItemInfo(row.itemID) and C_Item.RequestLoadItemDataByID then
			C_Item.RequestLoadItemDataByID(row.itemID)
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, y)
		row:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -8, y)
		row:Show()
		y = y - 26
	end
	HideUnused(anchor.rows, index)

	anchor:SetHeight(-y + 8)
	canvas.inner:SetHeight(anchor:GetHeight() + 12)
end

local function Build(canvas)
	local anchor = CreateFrame("Frame", nil, canvas.inner)
	anchor:SetPoint("TOPLEFT", canvas.inner, "TOPLEFT", 0, 0)
	anchor:SetPoint("TOPRIGHT", canvas.inner, "TOPRIGHT", 0, 0)
	anchor:SetHeight(80)
	anchor.bagButtons = {}
	anchor.rows = {}
	canvas.anchor = anchor

	local bagLabel = anchor:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	bagLabel:SetJustifyH("LEFT")
	bagLabel:SetText("In your bags")
	ns.UI.Ink(bagLabel, "gold")
	anchor.bagLabel = bagLabel

	local hint = anchor:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	hint:SetJustifyH("LEFT")
	hint:SetWordWrap(true)
	hint:SetText("Click an item from your bags. The number is how many you want to hold. Right-click a line, or the x, to remove it.")
	ns.UI.Ink(hint, "soft")
	anchor.hint = hint

	local addBox = CreateFrame("EditBox", nil, anchor, "InputBoxTemplate")
	addBox:SetSize(180, 20)
	addBox:SetAutoFocus(false)
	addBox:SetMaxLetters(200)
	anchor.addBox = addBox

	local addCount = CreateFrame("EditBox", nil, anchor, "InputBoxTemplate")
	addCount:SetSize(44, 20)
	addCount:SetPoint("LEFT", addBox, "RIGHT", 8, 0)
	addCount:SetAutoFocus(false)
	addCount:SetNumeric(true)
	addCount:SetMaxLetters(4)
	addCount:SetText("1")

	local addButton = ns.UI.Button(anchor, "Add", 48)
	addButton:SetPoint("LEFT", addCount, "RIGHT", 8, 0)

	local function AddFromBox()
		local itemID = ns:ItemIDFromArg(addBox:GetText() or "")
		if not itemID then
			return
		end
		ns:SetRestock(itemID, ClampCount(addCount:GetText()))
		addBox:SetText("")
		addBox:ClearFocus()
		if ns.Settings and ns.Settings.Refresh then
			ns.Settings:Refresh()
		end
	end
	addButton:SetScript("OnClick", AddFromBox)
	addBox:SetScript("OnEnterPressed", AddFromBox)

	anchor:EnableMouse(true)
	anchor:SetScript("OnMouseUp", function()
		if GetCursorInfo() ~= "item" then
			return
		end
		DropRestock()
	end)

	canvas:SetScript("OnEvent", function(self)
		if self:IsShown() then
			Refresh(self)
		end
	end)
	canvas:RegisterEvent("BAG_UPDATE_DELAYED")
	canvas:RegisterEvent("GET_ITEM_INFO_RECEIVED")
end

ns.Settings:AddPage({
	key = "restock",
	title = "Restock",
	build = Build,
	refresh = Refresh,
})
