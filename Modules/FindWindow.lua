local _, ns = ...

-- The item search window: type a name, see which characters have it and where. Opened with
-- /zephyr find, /zephyr bank, or the Find box on the first settings page.

local FindWindow = {}
ns.FindWindow = FindWindow

local WIDTH, HEIGHT = 440, 460
local ROW_HEIGHT, ICON_SIZE = 36, 28
local MAX_ROWS = 100
local MAX_NAMED = 2
local REFRESH_DELAY = 0.7

local window
local refreshPending = false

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

local function ShowRowTooltip(row)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	-- The item tooltip already gets one line per character from Modules/Inventory.lua.
	GameTooltip:SetHyperlink("item:" .. row.itemID)
	GameTooltip:Show()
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
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

	local holder = CreateFrame("Frame", nil, row)
	holder:SetSize(ICON_SIZE, ICON_SIZE)
	holder:SetPoint("LEFT", 4, 0)
	row.iconHolder = holder

	row.total = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.total:SetPoint("TOPRIGHT", -6, -4)
	row.total:SetJustifyH("RIGHT")

	row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("TOPLEFT", holder, "TOPRIGHT", 8, 1)
	row.name:SetPoint("RIGHT", row.total, "LEFT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.where = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.where:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", 8, 0)
	row.where:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.where:SetJustifyH("LEFT")
	row.where:SetWordWrap(false)
	ns.UI.Ink(row.where, "soft")

	row:SetScript("OnEnter", ShowRowTooltip)
	row:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", LinkInChat)
	return row
end

local function FillRow(row, item)
	row.itemID = item.itemID
	ns.UI.ItemIcon(row.iconHolder, item.itemID)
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

local function Refresh()
	if not window or not window:IsShown() then
		return
	end
	local filter = strtrim(window.search:GetText() or "")
	local bankOnly = window.bankOnly:GetChecked() and true or false
	local results, loading = ns.Inventory:Search(filter, bankOnly)
	local shown = math.min(#results, MAX_ROWS)
	for i = 1, shown do
		window.rows[i] = window.rows[i] or CreateRow(window.list, i)
		FillRow(window.rows[i], results[i])
	end
	for i = shown + 1, #window.rows do
		window.rows[i]:Hide()
	end
	window.list:SetHeight(math.max(shown * ROW_HEIGHT, 1))
	window.empty:SetText(shown == 0 and EmptyText(filter, bankOnly, loading) or "")
	window.status:SetText(shown > 0 and StatusText(#results, bankOnly, loading) or "")
end

-- Bag changes and item names arriving from the server come in bursts; redraw once for each.
local function QueueRefresh()
	if refreshPending or not window or not window:IsShown() then
		return
	end
	refreshPending = true
	C_Timer.After(REFRESH_DELAY, function()
		refreshPending = false
		Refresh()
	end)
end

local function RefreshFromTop()
	window.scroll:SetVerticalScroll(0)
	Refresh()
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

local function Build()
	window = ns.UI.Window("ZephyrFindWindow", WIDTH, HEIGHT)
	window.title:SetText("Find an item")
	window.rows = {}

	window.search = ns.UI.SearchBox(window, 230, RefreshFromTop, "Item name")
	window.search:SetPoint("TOPLEFT", 26, -46)
	-- The box has focus from the start, so one Escape should close the window.
	window.search:SetScript("OnEscapePressed", function()
		window:Hide()
	end)

	window.bankOnly = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
	window.bankOnly:SetSize(24, 24)
	window.bankOnly:SetPoint("LEFT", window.search, "RIGHT", 14, 0)
	window.bankOnly:SetScript("OnClick", RefreshFromTop)
	window.bankOnly:SetScript("OnEnter", ShowBankDates)
	window.bankOnly:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	local label = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("LEFT", window.bankOnly, "RIGHT", 2, 0)
	label:SetText("Banks only")
	ns.UI.Ink(label, "ink")

	window.scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
	window.scroll:SetPoint("TOPLEFT", 18, -78)
	window.scroll:SetPoint("BOTTOMRIGHT", -38, 40)
	window.list = CreateFrame("Frame", nil, window.scroll)
	window.list:SetSize(WIDTH - 56, 1)
	window.scroll:SetScrollChild(window.list)

	window.empty = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	window.empty:SetPoint("TOPLEFT", window.scroll, "TOPLEFT", 8, -24)
	window.empty:SetPoint("RIGHT", window.scroll, "RIGHT", -8, 0)
	window.empty:SetJustifyH("CENTER")
	window.empty:SetWordWrap(true)
	ns.UI.Ink(window.empty, "soft")

	window.status = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	window.status:SetPoint("BOTTOMLEFT", 20, 20)
	window.status:SetPoint("RIGHT", window, "RIGHT", -20, 0)
	window.status:SetJustifyH("LEFT")
	window.status:SetWordWrap(false)
	ns.UI.Ink(window.status, "soft")

	window:RegisterEvent("BAG_UPDATE_DELAYED")
	window:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	window:SetScript("OnEvent", QueueRefresh)
end

-- Opens the window with a search filled in. bankOnly limits it to banks.
function FindWindow:Open(filter, bankOnly)
	if not window then
		Build()
	end
	window.search:SetText(filter or "")
	window.bankOnly:SetChecked(bankOnly and true or false)
	window:Show()
	window.search:SetFocus()
	RefreshFromTop()
end
