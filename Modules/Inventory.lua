local _, ns = ...

-- Remembers what every character carries and keeps in the bank, so tooltips can say
-- "Bank 40, Mage 14" and the Find an item page (Settings/PageFind.lua) works from anywhere.
-- Mailbox contents come from Modules/AltMail.lua.

local Inventory = {}
ns.Inventory = Inventory

local MAX_TOOLTIP_CHARS = 8
local SCAN_DELAY = 0.5
local bankOpen = false
local bagScanPending = false
-- Items whose name the game was asked for this session, and those it has no data for.
local requested, unknown = {}, {}

local function Scan(ids)
	local counts = {}
	ns.Containers.Each(ids, function(_, _, info)
		counts[info.itemID] = (counts[info.itemID] or 0) + (info.stackCount or 1)
	end)
	return counts
end

local function UpdateMeta(char)
	local _, classFile = UnitClass("player")
	char.class = classFile
	char.level = UnitLevel("player")
	char.faction = UnitFactionGroup and UnitFactionGroup("player") or nil
	char.updated = time()
end

function Inventory:ScanBags()
	local char = ns:CharData()
	if not char then
		return
	end
	char.bags = Scan(ns.Containers.BagIDs())
	UpdateMeta(char)
end

function Inventory:ScanBank()
	local char = ns:CharData()
	if not char or not bankOpen then
		return
	end
	char.bank = Scan(ns.Containers.BankIDs())
	char.bankUpdated = time()
end

local function QueueBagScan()
	if bagScanPending then
		return
	end
	bagScanPending = true
	C_Timer.After(SCAN_DELAY, function()
		bagScanPending = false
		Inventory:ScanBags()
		if bankOpen then
			Inventory:ScanBank()
		end
	end)
end

-- What one character has in each place, as itemID -> count tables.
local function Places(char)
	local mail = ns.AltMail and ns:ModuleOn("altmail") and ns.AltMail:Items(char) or {}
	return type(char.bags) == "table" and char.bags or {}, type(char.bank) == "table" and char.bank or {}, mail
end

local function SortHolders(holders)
	table.sort(holders, function(a, b)
		if a.total ~= b.total then
			return a.total > b.total
		end
		return a.key < b.key
	end)
	return holders
end

-- Every character's count of one item: { { key, class, bags, bank, mail, total }, ... }
function Inventory:Holders(itemID)
	local global = ns:AccountData()
	local holders = {}
	if not global or not itemID then
		return holders
	end
	for key, char in pairs(global.chars) do
		if type(char) == "table" then
			local inBags, inBank, inMail = Places(char)
			local bags, bank, mail = inBags[itemID] or 0, inBank[itemID] or 0, inMail[itemID] or 0
			if bags + bank + mail > 0 then
				holders[#holders + 1] = {
					key = key, class = char.class, bags = bags, bank = bank, mail = mail, total = bags + bank + mail,
				}
			end
		end
	end
	return SortHolders(holders)
end

-- "54 (bags 14, bank 40)", or "14 (bags)" when it is all in one place.
function Inventory:CountText(holder)
	local parts, places = {}, {}
	for _, place in ipairs({ "bags", "bank", "mail" }) do
		if holder[place] > 0 then
			parts[#parts + 1] = place .. " " .. holder[place]
			places[#places + 1] = place
		end
	end
	return holder.total .. " (" .. (#parts == 1 and places[1] or table.concat(parts, ", ")) .. ")"
end

local function AddTooltipLines(tooltip, itemID)
	if not itemID or not ns:ModuleOn("inventory") then
		return
	end
	local holders = Inventory:Holders(itemID)
	if #holders == 0 then
		return
	end
	local only = holders[1]
	if #holders == 1 and only.key == ns:GetCharacterKey() and only.bags == only.total then
		return
	end
	local total = 0
	tooltip:AddLine(" ")
	for i = 1, #holders do
		local holder = holders[i]
		total = total + holder.total
		if i <= MAX_TOOLTIP_CHARS then
			tooltip:AddDoubleLine(ns:ColoredName(holder.key, holder.class), Inventory:CountText(holder), 1, 1, 1, 1, 1, 1)
		end
	end
	if #holders > MAX_TOOLTIP_CHARS then
		tooltip:AddLine((#holders - MAX_TOOLTIP_CHARS) .. " more characters", 0.72, 0.72, 0.72)
	end
	if #holders > 1 then
		tooltip:AddDoubleLine("Total", tostring(total), 1, 0.82, 0, 1, 0.82, 0)
	end
	tooltip:Show()
end

-- Name and quality of an item, and whether the name is still loading. Each unseen item is
-- requested once; asking again on every redraw would never end for an item that cannot load.
local function ItemName(itemID)
	local name, quality, _
	if C_Item and C_Item.GetItemInfo then
		name, _, quality = C_Item.GetItemInfo(itemID)
	end
	if type(name) == "string" then
		return name, quality, false
	end
	if not requested[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
		requested[itemID] = true
		C_Item.RequestLoadItemDataByID(itemID)
	end
	return "item " .. itemID, nil, not unknown[itemID]
end

-- Items on any character whose name contains filter (nil or "" for all), sorted by name:
-- { { itemID, name, quality, total, holders }, ... }. bankOnly counts only what is in banks.
-- The second return is how many item names are still loading, which a filter cannot match yet.
function Inventory:Search(filter, bankOnly)
	local global = ns:AccountData()
	local found, results, loading = {}, {}, 0
	if not global then
		return results, loading
	end
	filter = filter and filter ~= "" and filter:lower() or nil
	for key, char in pairs(global.chars) do
		if type(char) == "table" then
			local bags, bank, mail = Places(char)
			local places = bankOnly and { bank = bank } or { bags = bags, bank = bank, mail = mail }
			for place, counts in pairs(places) do
				for itemID, count in pairs(counts) do
					local item = found[itemID] or { itemID = itemID, total = 0, byChar = {} }
					found[itemID] = item
					local holder = item.byChar[key] or { key = key, class = char.class, bags = 0, bank = 0, mail = 0, total = 0 }
					item.byChar[key] = holder
					holder[place] = count
					holder.total = holder.total + count
					item.total = item.total + count
				end
			end
		end
	end
	for itemID, item in pairs(found) do
		local pending
		item.name, item.quality, pending = ItemName(itemID)
		if pending then
			loading = loading + 1
		end
		if not filter or item.name:lower():find(filter, 1, true) then
			item.holders = {}
			for _, holder in pairs(item.byChar) do
				item.holders[#item.holders + 1] = holder
			end
			item.byChar = nil
			SortHolders(item.holders)
			results[#results + 1] = item
		end
	end
	table.sort(results, function(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.itemID < b.itemID
	end)
	return results, loading
end

-- { "Mira 12 Dec", "Bo 3 Dec" }: when each remembered bank was last seen.
function Inventory:BankDates()
	local global = ns:AccountData()
	local parts = {}
	for _, key in ipairs(ns.Characters:Keys()) do
		local char = global.chars[key]
		if type(char.bank) == "table" and char.bankUpdated then
			parts[#parts + 1] = ns:ShortName(key) .. " " .. date("%d %b", char.bankUpdated)
		end
	end
	return parts
end

ns:RegisterModule({
	key = "inventory",
	name = "Alt inventory",
	desc = "Item tooltips show how many each of your characters has, in bags and bank. Search them all from one window.",
	never = "Only counts what each character has seen. Open the bank once per character to include it.",
	default = true,
	commands = {
		bank = function(rest)
			ns.Settings:Open("find", rest, true)
		end,
		find = function(rest)
			ns.Settings:Open("find", rest, false)
		end,
	},
	start = function()
		ns:OnItemTooltip(AddTooltipLines)
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:RegisterEvent("BAG_UPDATE_DELAYED")
		frame:RegisterEvent("BANKFRAME_OPENED")
		frame:RegisterEvent("BANKFRAME_CLOSED")
		frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
		pcall(frame.RegisterEvent, frame, "PLAYERBANKSLOTS_CHANGED")
		frame:SetScript("OnEvent", function(_, event, itemID, success)
			if event == "GET_ITEM_INFO_RECEIVED" then
				if itemID and success == false then
					unknown[itemID] = true
				end
				return
			end
			if event == "BANKFRAME_CLOSED" then
				bankOpen = false
				return
			end
			if event == "BANKFRAME_OPENED" then
				bankOpen = true
				if ns:ModuleOn("inventory") then
					Inventory:ScanBank()
				end
				return
			end
			if ns:ModuleOn("inventory") then
				QueueBagScan()
			end
		end)
	end,
})
