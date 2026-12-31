local _, ns = ...

-- The Restock, Keep and Sell lists at the bottom of the My items page: a heading, a note, and
-- one row per item with a button to take it off. Restock rows also set how many to hold.

local ItemSections = {}
ns.ItemSections = ItemSections

local ROW = 32
local SHIFT_STEP = 10
-- Wide enough that a click on + does not land on the x.
local REMOVE_GAP = 28
local AMOUNTS = { 1, 5, 10, 20, 40, 60, 100, 200, 400, 600, 1000 }

local function SellNote()
	if not ns.db.vendor.sellJunk then
		return "Sell junk is off, so Zephyr sells nothing. Turn it on under Vendors and mail."
	end
	local limit = tonumber(ns.db.vendor.sellWarnAbove) or 0
	if limit > 0 then
		return "Sold at the next vendor, except stacks worth more than " .. ns:CoinText(limit) .. "."
	end
	return "Sold at the next vendor, even if it isn't grey."
end

local SECTIONS = {
	{ mode = "restock", title = "Restock", color = { 0.4, 0.7, 0.95 }, note = function()
		return "Zephyr buys these back up to the number you set."
	end },
	{ mode = "keep", title = "Keep", color = { 0.45, 0.8, 0.35 }, note = function()
		return "Zephyr never sells these."
	end },
	{ mode = "sell", title = "Sell", color = { 0.95, 0.72, 0.2 }, note = SellNote },
}

local function Section(mode)
	for _, section in ipairs(SECTIONS) do
		if section.mode == mode then
			return section
		end
	end
end

function ItemSections:Title(mode)
	return Section(mode).title
end

function ItemSections:Color(mode)
	return Section(mode).color
end

local function SmallButton(parent, text, tip, onClick)
	local button = ns.UI.Button(parent, text, 24)
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(tip)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	return button
end

-- The preset amounts, plus the current one when it is something else.
local function AmountItems(current)
	local items = {}
	local listed = current == nil
	for _, amount in ipairs(AMOUNTS) do
		if not listed and current < amount then
			items[#items + 1] = { key = current, text = tostring(current) }
			listed = true
		end
		listed = listed or current == amount
		items[#items + 1] = { key = amount, text = tostring(amount) }
	end
	if not listed then
		items[#items + 1] = { key = current, text = tostring(current) }
	end
	return items
end

-- Adds minus, amount and plus to a Restock row. Returns the leftmost one.
local function AddAmountControls(row)
	local function Change(direction)
		local step = IsShiftKeyDown() and SHIFT_STEP or 1
		ns.ItemLists:Add("restock", row.itemID, ns:RestockCount(row.itemID) + direction * step)
	end
	row.more = SmallButton(row, "+", "One more. Shift-click for ten.", function()
		Change(1)
	end)
	row.more:SetPoint("RIGHT", row.remove, "LEFT", -REMOVE_GAP, 0)
	row.amount = ns.UI.Dropdown(row, 80, {
		items = function()
			return AmountItems(ns:RestockCount(row.itemID))
		end,
		get = function()
			return ns:RestockCount(row.itemID)
		end,
		set = function(count)
			ns.ItemLists:Add("restock", row.itemID, count)
		end,
	})
	row.amount:SetPoint("RIGHT", row.more, "LEFT", -6, 0)
	row.less = SmallButton(row, "-", "One less. Shift-click for ten.", function()
		Change(-1)
	end)
	row.less:SetPoint("RIGHT", row.amount, "LEFT", -6, 0)
	return row.less
end

local function ListRow(canvas, mode, index, onDrop)
	local rows = canvas.lists[mode].rows
	local row = rows[index]
	if row then
		return row
	end
	row = CreateFrame("Frame", nil, canvas.inner)
	row:SetHeight(ROW)
	row.icon = ns.UI.ItemButton(row, 26)
	row.icon:SetPoint("LEFT", 10, 0)
	row.icon:SetScript("OnReceiveDrag", onDrop)
	row.remove = SmallButton(row, "x", "Take it off " .. ItemSections:Title(mode), function()
		ns.ItemLists:Remove(mode, row.itemID)
	end)
	row.remove:SetPoint("RIGHT", -8, 0)
	local leftmost = mode == "restock" and AddAmountControls(row) or row.remove
	row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
	row.name:SetPoint("RIGHT", leftmost, "LEFT", -10, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	rows[index] = row
	return row
end

-- The item's name in its quality color, without the brackets a chat link has.
local function PlainName(itemID)
	return (ns:ItemLabel(itemID):gsub("%[(.-)%]", "%1", 1))
end

local function RowText(mode, itemID, bags)
	if mode ~= "restock" then
		return PlainName(itemID)
	end
	-- Lists from before 1.6.0 can hold an item on both Sell and Restock. Restock skips those.
	local extra = ns.ItemLists:Has("sell", itemID) and "on your Sell list, so not bought" or ("you have " .. (bags[itemID] or 0))
	return PlainName(itemID) .. "  |cffb8b8b8" .. extra .. "|r"
end

local function FillList(canvas, section, y, onDrop)
	local list = canvas.lists[section.mode]
	local ids = ns.ItemLists:Items(section.mode)
	local bags = ns.ItemLists:BagCounts()
	list.header:SetPoint("TOPLEFT", 8, y)
	list.header:SetText(section.title .. " (" .. #ids .. ")")
	list.note:SetPoint("TOPLEFT", 10, y - 20)
	list.note:SetText(section.note())
	y = y - 42
	for i, itemID in ipairs(ids) do
		local row = ListRow(canvas, section.mode, i, onDrop)
		row.itemID = itemID
		row.icon:SetItem(itemID)
		row.name:SetText(RowText(section.mode, itemID, bags))
		if row.amount then
			row.amount.Sync()
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, y)
		row:SetPoint("RIGHT", canvas.inner, "RIGHT", 0, 0)
		row:Show()
		y = y - ROW
	end
	for i = #ids + 1, #list.rows do
		list.rows[i]:Hide()
	end
	return y - 14
end

function ItemSections:Build(canvas)
	canvas.lists = {}
	for _, section in ipairs(SECTIONS) do
		local header = canvas.inner:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		ns.UI.Tint(header, section.color[1], section.color[2], section.color[3])
		local note = canvas.inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		ns.UI.Ink(note, "soft")
		canvas.lists[section.mode] = { header = header, note = note, rows = {} }
	end
end

-- Draws the lists from y down and returns where they end. onDrop takes a dragged item.
function ItemSections:Fill(canvas, y, onDrop)
	for _, section in ipairs(SECTIONS) do
		y = FillList(canvas, section, y, onDrop)
	end
	return y
end
