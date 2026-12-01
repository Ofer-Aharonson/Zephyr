local _, ns = ...

-- Remembers what every character carries and keeps in the bank, so tooltips can say
-- "Bank 40, Mage 14" and /zephyr bank or /zephyr find work from anywhere.

local Inventory = {}
ns.Inventory = Inventory

local MAX_TOOLTIP_CHARS = 8
local bankOpen = false
local bagScanPending = false

local function BagIDs()
	local ids = {}
	local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
	for bag = 0, last do
		ids[#ids + 1] = bag
	end
	return ids
end

local function BankIDs()
	local ids = {}
	local main = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1
	ids[#ids + 1] = main
	local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
	local count = NUM_BANKBAGSLOTS or 6
	for bag = first, first + count - 1 do
		ids[#ids + 1] = bag
	end
	return ids
end

local function Scan(bagIDs)
	local counts = {}
	if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then
		return counts
	end
	for i = 1, #bagIDs do
		local bag = bagIDs[i]
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID and not ns:IsSecret(itemID) then
				counts[itemID] = (counts[itemID] or 0) + (info.stackCount or 1)
			end
		end
	end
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
	char.bags = Scan(BagIDs())
	UpdateMeta(char)
end

function Inventory:ScanBank()
	local char = ns:CharData()
	if not char or not bankOpen then
		return
	end
	char.bank = Scan(BankIDs())
	char.bankUpdated = time()
end

local function QueueBagScan()
	if bagScanPending then
		return
	end
	bagScanPending = true
	C_Timer.After(0.5, function()
		bagScanPending = false
		Inventory:ScanBags()
		if bankOpen then
			Inventory:ScanBank()
		end
	end)
end

-- Every character's count of one item: { { key, class, bags, bank }, ... }
function Inventory:Holders(itemID)
	local global = ns:AccountData()
	local holders = {}
	if not global or not itemID then
		return holders
	end
	for key, char in pairs(global.chars) do
		if type(char) == "table" then
			local bags = type(char.bags) == "table" and char.bags[itemID] or 0
			local bank = type(char.bank) == "table" and char.bank[itemID] or 0
			if bags > 0 or bank > 0 then
				holders[#holders + 1] = { key = key, class = char.class, bags = bags, bank = bank }
			end
		end
	end
	table.sort(holders, function(a, b)
		return (a.bags + a.bank) > (b.bags + b.bank)
	end)
	return holders
end

local function CountText(bags, bank)
	if bags > 0 and bank > 0 then
		return (bags + bank) .. " (bags " .. bags .. ", bank " .. bank .. ")"
	elseif bank > 0 then
		return bank .. " (bank)"
	end
	return bags .. " (bags)"
end

local function AddTooltipLines(tooltip, itemID)
	if not itemID or not ns:ModuleOn("inventory") then
		return
	end
	local holders = Inventory:Holders(itemID)
	if #holders == 0 then
		return
	end
	local me = ns.GetCharacterKey and ns:GetCharacterKey()
	if #holders == 1 and holders[1].key == me and holders[1].bank == 0 then
		return
	end
	local total = 0
	tooltip:AddLine(" ")
	for i = 1, #holders do
		local holder = holders[i]
		total = total + holder.bags + holder.bank
		if i <= MAX_TOOLTIP_CHARS then
			tooltip:AddDoubleLine(ns:ColoredName(holder.key, holder.class), CountText(holder.bags, holder.bank), 1, 1, 1, 1, 1, 1)
		end
	end
	if #holders > 1 then
		tooltip:AddDoubleLine("Total", tostring(total), 1, 0.82, 0, 1, 0.82, 0)
	end
	tooltip:Show()
end

local function ItemName(itemID)
	local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID)
	if type(name) == "string" then
		return name
	end
	if C_Item and C_Item.RequestLoadItemDataByID then
		C_Item.RequestLoadItemDataByID(itemID)
	end
	return "item " .. itemID
end

local function ListLines(counts, filter, indent)
	local rows = {}
	for itemID, count in pairs(counts or {}) do
		local name = ItemName(itemID)
		if not filter or name:lower():find(filter, 1, true) then
			rows[#rows + 1] = { name = name, count = count }
		end
	end
	table.sort(rows, function(a, b)
		return a.name < b.name
	end)
	local lines = {}
	for i = 1, #rows do
		lines[#lines + 1] = indent .. rows[i].name .. (rows[i].count > 1 and (" x" .. rows[i].count) or "")
	end
	return lines
end

local function SortedChars()
	local global = ns:AccountData()
	local keys = {}
	if not global then
		return keys
	end
	for key in pairs(global.chars) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

function Inventory:BankLines(filter)
	local global = ns:AccountData()
	local lines = {}
	for _, key in ipairs(SortedChars()) do
		local char = global.chars[key]
		if type(char.bank) == "table" and next(char.bank) then
			local when = char.bankUpdated and date("%d %b %H:%M", char.bankUpdated) or "unknown"
			local items = ListLines(char.bank, filter, "    ")
			if #items > 0 then
				lines[#lines + 1] = ns:ShortName(key) .. " - bank as of " .. when
				for i = 1, #items do
					lines[#lines + 1] = items[i]
				end
				lines[#lines + 1] = ""
			end
		end
	end
	if #lines == 0 then
		lines[1] = filter and ("No bank items match \"" .. filter .. "\".") or "No bank seen yet. Open your bank once on each character."
	end
	return lines
end

function Inventory:FindLines(filter)
	local global = ns:AccountData()
	local lines = {}
	for _, key in ipairs(SortedChars()) do
		local char = global.chars[key]
		local bags = ListLines(char.bags, filter, "    bags: ")
		local bank = ListLines(char.bank, filter, "    bank: ")
		if #bags + #bank > 0 then
			lines[#lines + 1] = ns:ShortName(key)
			for i = 1, #bags do
				lines[#lines + 1] = bags[i]
			end
			for i = 1, #bank do
				lines[#lines + 1] = bank[i]
			end
		end
	end
	if #lines == 0 then
		lines[1] = "Nothing matching \"" .. filter .. "\" on any character."
	end
	return lines
end

local function ShowLines(title, lines)
	if ns.UI and ns.UI.TextPopup then
		ns.UI.TextPopup(title, table.concat(lines, "\n"), { editable = false })
	else
		ns:PrintLines(lines)
	end
end

ns:RegisterModule({
	key = "inventory",
	name = "Alt inventory",
	desc = "Item tooltips show how many each of your characters has, in bags and bank.",
	never = "Only counts what each character has seen. Open the bank once per character to include it.",
	default = true,
	commands = {
		bank = function(rest)
			local filter = rest ~= "" and rest:lower() or nil
			ShowLines("Banks", Inventory:BankLines(filter))
		end,
		find = function(rest)
			if rest == "" then
				ns:Print("usage: /zephyr find <item name>")
				return
			end
			ShowLines("Find: " .. rest, Inventory:FindLines(rest:lower()))
		end,
	},
	start = function()
		ns:OnItemTooltip(AddTooltipLines)
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:RegisterEvent("BAG_UPDATE_DELAYED")
		frame:RegisterEvent("BANKFRAME_OPENED")
		frame:RegisterEvent("BANKFRAME_CLOSED")
		pcall(frame.RegisterEvent, frame, "PLAYERBANKSLOTS_CHANGED")
		frame:SetScript("OnEvent", function(_, event)
			if event == "BANKFRAME_OPENED" then
				bankOpen = true
				if ns:ModuleOn("inventory") then
					Inventory:ScanBank()
				end
				return
			end
			if event == "BANKFRAME_CLOSED" then
				bankOpen = false
				return
			end
			if ns:ModuleOn("inventory") then
				QueueBagScan()
			end
		end)
	end,
})
