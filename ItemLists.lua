local _, ns = ...

-- The Keep, Sell and Restock lists behind one interface, and the items a player can pick for
-- them. Used by the My items page and the slash commands. Sell excludes the other two: Zephyr
-- does not buy back what it sells. Keep and Restock go together.

local ItemLists = {}
ns.ItemLists = ItemLists

ItemLists.MODES = {
	{ key = "keep", text = "Keep" },
	{ key = "sell", text = "Sell" },
	{ key = "restock", text = "Restock" },
}

local MAX_COUNT = 9999
local FIELD = { keep = "neverSell", sell = "alwaysSell" }
local EXCLUDES = { keep = { "sell" }, restock = { "sell" }, sell = { "keep", "restock" } }

-- profile table -> itemID -> the amount a Restock item had when it was taken off, so a wrong
-- click can be undone. Per profile, because the amount gets bought; a reset makes a new table.
local lastCounts = setmetatable({}, { __mode = "k" })

local function LastCount()
	lastCounts[ns.db] = lastCounts[ns.db] or {}
	return lastCounts[ns.db]
end

-- Item class ids, from Enum.ItemClass, grouped the way a player thinks of them.
local KIND_BY_CLASS = {
	[0] = "use", -- consumables
	[2] = "gear", -- weapons
	[4] = "gear", -- armor
	[5] = "goods", -- reagents
	[6] = "use", -- arrows and bullets
	[7] = "goods", -- trade goods
}

local function ClassOf(itemID)
	if C_Item and C_Item.GetItemInfoInstant then
		local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
		return classID
	end
end

function ItemLists:Has(mode, itemID)
	if mode == "restock" then
		return ns:RestockCount(itemID) ~= nil
	end
	return ns.db.vendor[FIELD[mode]][itemID] and true or false
end

-- The list an item would leave when it is added to this one, or nil.
function ItemLists:Replaces(mode, itemID)
	for _, other in ipairs(EXCLUDES[mode]) do
		if self:Has(other, itemID) then
			return other
		end
	end
end

-- How many to restock when no amount is given: what it was set to before, or what is in this
-- character's bags. Never what the bank or other characters hold, because this gets bought.
function ItemLists:SuggestedCount(itemID)
	return LastCount()[itemID] or self:BagCounts()[itemID] or 1
end

local function TakeOff(mode, itemID)
	if mode == "restock" then
		local last = LastCount()
		last[itemID] = ns:RestockCount(itemID) or last[itemID]
		ns:SetRestock(itemID, nil)
	else
		ns.db.vendor[FIELD[mode]][itemID] = nil
	end
end

-- count only matters for Restock: how many to hold.
function ItemLists:Add(mode, itemID, count)
	if mode == "restock" then
		count = math.floor(tonumber(count) or self:SuggestedCount(itemID))
		ns:SetRestock(itemID, math.max(1, math.min(MAX_COUNT, count)))
	else
		ns.db.vendor[FIELD[mode]][itemID] = true
	end
	for _, other in ipairs(EXCLUDES[mode]) do
		TakeOff(other, itemID)
	end
	ns:OnOptionsChanged()
end

function ItemLists:Remove(mode, itemID)
	TakeOff(mode, itemID)
	ns:OnOptionsChanged()
end

-- The item ids on a list. Restock keeps the order they were added in.
function ItemLists:Items(mode)
	local ids = {}
	if mode == "restock" then
		for _, entry in ipairs(ns:RestockList()) do
			ids[#ids + 1] = entry.id
		end
		return ids
	end
	for itemID in pairs(ns.db.vendor[FIELD[mode]]) do
		ids[#ids + 1] = itemID
	end
	table.sort(ids)
	return ids
end

-- "goods", "use", "gear", "junk" or "other".
function ItemLists:Kind(itemID, quality)
	if quality == nil and C_Item and C_Item.GetItemInfo then
		local _
		_, _, quality = C_Item.GetItemInfo(itemID)
	end
	if quality == 0 then
		return "junk"
	end
	return KIND_BY_CLASS[ClassOf(itemID) or -1] or "other"
end

-- itemID -> how many are in this character's bags right now.
function ItemLists:BagCounts()
	local counts = {}
	ns.Containers.Each(ns.Containers.BagIDs(), function(_, _, info)
		counts[info.itemID] = (counts[info.itemID] or 0) + (info.stackCount or 1)
	end)
	return counts
end

-- False until this character's bank was opened once with Alt inventory on.
function ItemLists:BankSeen()
	local char = ns:CharData()
	return char and type(char.bank) == "table" or false
end

local function BankCounts()
	local char = ns:CharData()
	return char and type(char.bank) == "table" and char.bank or {}
end

local function AccountCounts()
	local counts = {}
	for _, item in ipairs((ns.Inventory:Search())) do
		counts[item.itemID] = item.total
	end
	return counts
end

-- Items to pick from, { { itemID, count, kind }, ... }, similar items together.
-- source is "bags", "bank" or "all"; kind limits the result unless it is "all".
function ItemLists:Pickable(source, kind)
	local counts
	if source == "bank" then
		counts = BankCounts()
	elseif source == "all" then
		counts = AccountCounts()
	else
		counts = self:BagCounts()
	end
	local items = {}
	for itemID, count in pairs(counts) do
		local mine = self:Kind(itemID)
		if kind == "all" or kind == mine then
			items[#items + 1] = { itemID = itemID, count = count, kind = mine, class = ClassOf(itemID) or 99 }
		end
	end
	table.sort(items, function(a, b)
		if a.class ~= b.class then
			return a.class < b.class
		end
		return a.itemID < b.itemID
	end)
	return items
end
