local _, ns = ...

-- Decides what a merchant visit would sell, without selling anything: junk, the Sell list,
-- the Keep list and the sell limit. Sell.lua acts on these answers; the preview and the bag
-- tooltip only read them.

local Vendor = ns.Vendor or {}
ns.Vendor = Vendor

local POOR = (Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
local FIRST_BAG = 0
local LAST_BAG = 4

Vendor.POOR = POOR

-- One merchant visit's shared state. Vendor.lua resets it when a merchant opens.
Vendor.visit = {
	open = false,
	halted = false,
	waves = 0,
	refused = {},
	skippedLimit = {},
	lastSellID = nil,
}

function Vendor.ItemInfo(linkOrID)
	if not linkOrID then
		return
	end
	if C_Item and C_Item.GetItemInfo then
		return C_Item.GetItemInfo(linkOrID)
	end
	if GetItemInfo then
		return GetItemInfo(linkOrID)
	end
end

function Vendor.ContainerInfo(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if type(info) == "table" then
		return info
	end
	local link = C_Container.GetContainerItemLink(bag, slot)
	local itemID = C_Container.GetContainerItemID(bag, slot)
	if not itemID and not link then
		return nil
	end
	return { hyperlink = link, itemID = itemID }
end

-- Calls fn(bag, slot, info) for every filled bag slot; stops early when fn returns true.
function Vendor.EachBagItem(fn)
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = Vendor.ContainerInfo(bag, slot)
			if info and fn(bag, slot, info) then
				return true
			end
		end
	end
	return false
end

function Vendor.CountInBags(itemID)
	local count = 0
	Vendor.EachBagItem(function(_, _, info)
		if info.itemID == itemID then
			count = count + (info.stackCount or 1)
		end
	end)
	return count
end

-- A grey item with a vendor price that is not on the Keep list.
function Vendor.IsJunk(bag, slot)
	local info = Vendor.ContainerInfo(bag, slot)
	if not info or info.isLocked then
		return false
	end
	local itemID = info.itemID
	local link = info.hyperlink
	if not itemID and link then
		itemID = tonumber(link:match("item:(%d+)"))
	end
	if not itemID or ns.db.vendor.neverSell[itemID] then
		return false
	end
	local name, _, quality, _, _, _, _, _, _, _, sellPrice = Vendor.ItemInfo(link or itemID)
	quality = quality or info.quality
	if quality ~= POOR then
		return false
	end
	if info.hasNoValue then
		return false
	end
	if name and sellPrice and sellPrice <= 0 then
		return false
	end
	return true, itemID, link or name
end

function Vendor:Evaluate(bag, slot)
	local info = Vendor.ContainerInfo(bag, slot)
	if not info then
		return false, "empty"
	end
	local itemID = info.itemID
	local link = info.hyperlink
	if not itemID and link then
		itemID = tonumber(link:match("item:(%d+)"))
	end
	if itemID and ns.db.vendor.alwaysSell[itemID] then
		local name, _, _, _, _, _, _, _, _, _, sellPrice = Vendor.ItemInfo(link or itemID)
		if name and sellPrice and sellPrice > 0 then
			return true, "always-sell", itemID, link or name
		end
	end
	if Vendor.IsJunk(bag, slot) then
		return true, "junk", itemID, link
	end
	return false, "skip"
end

-- True when a grey item on the Keep list is in the bags, so "sell all junk" would be wrong.
function Vendor.BagHasKeptPoor()
	return Vendor.EachBagItem(function(_, _, info)
		local itemID = info.itemID
		if itemID and ns.db.vendor.neverSell[itemID] then
			local _, _, quality = Vendor.ItemInfo(info.hyperlink or itemID)
			quality = quality or info.quality
			return quality == nil or quality == POOR
		end
		return false
	end)
end

function Vendor.StackValue(sellPrice, stackCount)
	return (sellPrice or 0) * (stackCount or 1)
end

function Vendor.OverLimit(sellPrice, stackCount)
	local limit = 0
	if ns.db and ns.db.vendor then
		limit = tonumber(ns.db.vendor.sellWarnAbove) or 0
	end
	if limit <= 0 then
		return false
	end
	return Vendor.StackValue(sellPrice, stackCount) > limit
end

-- A Sell-list item that would really be sold: returns name, price and stack size, or nil.
function Vendor.SellListItem(info)
	local itemID = info and info.itemID
	if not itemID or not ns.db.vendor.alwaysSell[itemID] or ns.db.vendor.neverSell[itemID] then
		return nil
	end
	local name, _, quality, _, _, _, _, _, _, _, sellPrice = Vendor.ItemInfo(info.hyperlink or itemID)
	if quality == POOR or not name or not sellPrice or sellPrice <= 0 then
		return nil
	end
	return name, sellPrice, info.stackCount or 1
end

local function CollectSales()
	local grouped = {}
	local order = {}
	local blocked = {}
	local function add(itemID, label, count, sellPrice)
		if not grouped[itemID] then
			grouped[itemID] = { label = label, count = 0 }
			order[#order + 1] = itemID
		end
		local entry = grouped[itemID]
		entry.count = entry.count + (count or 1)
		if sellPrice and sellPrice > 0 then
			entry.price = sellPrice
		end
	end
	Vendor.EachBagItem(function(bag, slot, info)
		local junk, itemID, label = Vendor.IsJunk(bag, slot)
		if junk and itemID then
			local _, _, _, _, _, _, _, _, _, _, sellPrice = Vendor.ItemInfo(info.hyperlink or itemID)
			add(itemID, label or ns:ItemLabel(itemID), info.stackCount or 1, sellPrice)
			return
		end
		local name, sellPrice, stack = Vendor.SellListItem(info)
		if name then
			if Vendor.OverLimit(sellPrice, stack) then
				blocked[info.itemID] = true
			elseif not blocked[info.itemID] then
				add(info.itemID, info.hyperlink or name, stack, sellPrice)
			end
		end
	end)
	local entries = {}
	local total = 0
	local soldItems = 0
	for i = 1, #order do
		local entry = grouped[order[i]]
		entries[#entries + 1] = entry
		soldItems = soldItems + entry.count
		if entry.price and entry.price > 0 then
			total = total + (entry.price * entry.count)
		end
	end
	return entries, total, soldItems
end

-- Short text of what is about to be sold, its value, and how many items.
function Vendor.PlannedSales()
	local entries, total, soldItems = CollectSales()
	local parts = {}
	local shown = math.min(#entries, 8)
	for i = 1, shown do
		local entry = entries[i]
		parts[i] = entry.label .. (entry.count > 1 and (" x" .. entry.count) or "")
	end
	if #entries > shown then
		parts[#parts + 1] = "and " .. (#entries - shown) .. " more"
	end
	return table.concat(parts, ", "), total, soldItems
end

function Vendor:PreviewLines()
	local entries, total = CollectSales()
	if #entries == 0 then
		return { "Nothing to sell." }
	end
	local lines = {}
	for i = 1, #entries do
		local entry = entries[i]
		lines[#lines + 1] = entry.label .. " x" .. entry.count
	end
	lines[#lines + 1] = "Worth about " .. ns:CoinText(total) .. "."
	return lines
end
