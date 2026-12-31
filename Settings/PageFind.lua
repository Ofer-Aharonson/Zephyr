local _, ns = ...

-- Find an item: type a name, see which characters have it and where. Also opened with
-- /zephyr find and /zephyr bank.

local ROW_HEIGHT, ICON_SIZE = 38, 30
local MAX_ROWS = 100
local MAX_NAMED = 2

-- "Mira 54 (bags 14, bank 40), Bo 3 (mail)", with the rest summed up as "2 more".
local function HoldersText(holders)
	local parts = {}
	for i = 1, math.min(#holders, MAX_NAMED) do
		parts[i] = ns:ColoredName(holders[i].key, holders[i].class) .. " " .. ns.Inventory:CountText(holders[i])
	end
	if #holders > MAX_NAMED then
		parts[#parts + 1] = (#holders - MAX_NAMED) .. " more"
	end
	return table.concat(parts, ", ")
end

local function LinkInChat(row)
	if IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
		local _, link = C_Item.GetItemInfo(row.itemID)
		if link then
			ChatEdit_InsertLink(link)
		end
	end
end

local function CreateRow(parent, index)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
	row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.06)

	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(ICON_SIZE, ICON_SIZE)
	row.icon:SetPoint("LEFT", 8, 0)

	row.total = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.total:SetPoint("TOPRIGHT", -10, -5)
	row.total:SetJustifyH("RIGHT")

	row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
	row.name:SetPoint("RIGHT", row.total, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.where = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.where:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 0)
	row.where:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row.where:SetJustifyH("LEFT")
	row.where:SetWordWrap(false)
	ns.UI.Ink(row.where, "soft")

	-- The item tooltip already gets one line per character from Modules/Inventory.lua.
	row:SetScript("OnEnter", function(self)
		ns.UI.ItemTooltip(self, self.itemID)
	end)
	row:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", LinkInChat)
	return row
end

local function FillRow(row, item)
	row.itemID = item.itemID
	row.icon:SetTexture(ns.UI.ItemTexture(item.itemID))
	row.name:SetText(item.name)
	local color = item.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
	if color then
		row.name:SetTextColor(color.r, color.g, color.b)
	else
		row.name:SetTextColor(1, 1, 1)
	end
	row.total:SetText(tostring(item.total))
	row.where:SetText(HoldersText(item.holders))
	row:Show()
end

-- What to say instead of a list: how to get data in, or that nothing matched.
local function EmptyText(filter, bankOnly, loading)
	if not ns:ModuleOn("inventory") then
		return "Alt inventory is off. Turn it on under Bags and bank."
	end
	if loading > 0 then
		return "Loading item names..."
	end
	if filter ~= "" then
		return "Nothing called \"" .. filter .. "\" " .. (bankOnly and "in any bank Zephyr has seen." or "on any character Zephyr has seen.")
	end
	if bankOnly then
		return "No bank seen yet. Open your bank once on each character."
	end
	return "Nothing here yet. Log in to each character once, and open its bank."
end

local function StatusText(count, bankOnly, loading)
	local text = count == 1 and "1 item" or (count .. " items")
	if loading > 0 then
		text = text .. ". Loading " .. loading .. " more names..."
	elseif count > MAX_ROWS then
		text = text .. ", showing the first " .. MAX_ROWS .. ". Type more of the name to narrow it down."
	elseif bankOnly and count > 0 then
		text = text .. ". Banks last seen: " .. table.concat(ns.Inventory:BankDates(), ", ")
	end
	return text
end

local function Refresh(canvas)
	local filter = strtrim(canvas.search:GetText() or "")
	local bankOnly = canvas.bankOnly:GetChecked() and true or false
	local results, loading = {}, 0
	if ns:ModuleOn("inventory") then
		results, loading = ns.Inventory:Search(filter, bankOnly)
	end
	local shown = math.min(#results, MAX_ROWS)
	for i = 1, shown do
		canvas.rows[i] = canvas.rows[i] or CreateRow(canvas.inner, i)
		FillRow(canvas.rows[i], results[i])
	end
	for i = shown + 1, #canvas.rows do
		canvas.rows[i]:Hide()
	end
	canvas.inner:SetHeight(math.max(shown * ROW_HEIGHT, 1))
	canvas.empty:SetText(shown == 0 and EmptyText(filter, bankOnly, loading) or "")
	canvas.status:SetText(shown > 0 and StatusText(#results, bankOnly, loading) or "")
end

-- The status line only has room for a few dates; this lists every bank.
local function ShowBankDates(box)
	GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
	GameTooltip:SetText("Banks only")
	local dates = ns.Inventory:BankDates()
	if #dates == 0 then
		GameTooltip:AddLine("No bank seen yet.", 1, 1, 1)
	else
		GameTooltip:AddLine("Last seen:", 0.72, 0.72, 0.72)
		for i = 1, #dates do
			GameTooltip:AddLine(dates[i], 1, 1, 1)
		end
	end
	GameTooltip:Show()
end

local function Build(canvas)
	canvas.rows = {}
	local function FromTop()
		canvas.scroll:SetVerticalScroll(0)
		ns.Settings:Refresh()
	end

	canvas.search = ns.UI.SearchBox(canvas, 270, FromTop, "Item name")
	canvas.search:SetPoint("TOPLEFT", 20, -14)
	-- The box usually has focus already, so one Escape should close the window.
	canvas.search:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		ns.Settings:Hide()
	end)

	canvas.bankOnly = CreateFrame("CheckButton", nil, canvas, "UICheckButtonTemplate")
	canvas.bankOnly:SetSize(26, 26)
	canvas.bankOnly:SetPoint("LEFT", canvas.search, "RIGHT", 14, 0)
	canvas.bankOnly:SetScript("OnClick", FromTop)
	canvas.bankOnly:SetScript("OnEnter", ShowBankDates)
	canvas.bankOnly:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	local label = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("LEFT", canvas.bankOnly, "RIGHT", 2, 0)
	label:SetText("Banks only")
	ns.UI.Ink(label, "ink")
	-- The words are clickable too.
	canvas.bankOnly:SetHitRectInsets(0, -math.ceil(label:GetStringWidth()) - 4, 0, 0)

	canvas.status = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	canvas.status:SetPoint("TOPLEFT", 22, -46)
	canvas.status:SetPoint("RIGHT", canvas, "RIGHT", -20, 0)
	canvas.status:SetJustifyH("LEFT")
	canvas.status:SetWordWrap(false)
	ns.UI.Ink(canvas.status, "soft")

	canvas.empty = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	canvas.empty:SetPoint("TOPLEFT", 22, -72)
	canvas.empty:SetPoint("RIGHT", canvas, "RIGHT", -20, 0)
	canvas.empty:SetJustifyH("LEFT")
	canvas.empty:SetWordWrap(true)
	ns.UI.Ink(canvas.empty, "ink")
end

ns.Settings:AddPage({
	key = "find",
	title = "Find an item",
	top = 62,
	live = true,
	build = Build,
	refresh = Refresh,
	-- Not on every open: the minimap button must not take the movement keys away.
	focus = function(canvas)
		canvas.search:SetFocus()
	end,
	open = function(canvas, filter, bankOnly)
		canvas.search:SetText(filter or "")
		canvas.bankOnly:SetChecked(bankOnly and true or false)
		canvas.scroll:SetVerticalScroll(0)
		canvas.search:SetFocus()
	end,
})
