local _, ns = ...

-- Session-only memory: what Zephyr did, what you looted, and running totals.
-- Nothing here is saved; a /reload starts a new session.

local History = {}
ns.History = History

local MAX_ACTIONS = 30
local MAX_LOOT = 50
local SOURCE_WINDOW = 15

local actions = {}
local loot = {}
local session = {
	start = time(),
	soldItems = 0,
	soldCopper = 0,
	repairCopper = 0,
	restocked = 0,
	restockCopper = 0,
	mailCopper = 0,
	mailItems = 0,
	quests = 0,
	questXP = 0,
	questCopper = 0,
	looted = 0,
}

local lootSource
local lootSourceTime = 0
local lootPatterns

local function Push(list, entry, max)
	list[#list + 1] = entry
	if #list > max then
		table.remove(list, 1)
	end
end

local function Stamp()
	return date("%H:%M")
end

local function Coins(amount)
	if ns.CoinText then
		return ns:CoinText(amount)
	end
	return tostring(amount) .. " copper"
end

local function Number(value)
	value = tonumber(value) or 0
	if value < 0 then
		return 0
	end
	return value
end

-- Turns a localized format string like "You receive loot: %sx%d." into a match pattern.
local function ToPattern(format)
	if type(format) ~= "string" or format == "" then
		return nil
	end
	local pattern = format:gsub("%%s", "\001"):gsub("%%d", "\002")
	pattern = pattern:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
	pattern = pattern:gsub("\001", "(.+)"):gsub("\002", "(%%d+)")
	return "^" .. pattern .. "$"
end

local function LootPatterns()
	if not lootPatterns then
		lootPatterns = {}
		local multiple = ToPattern(LOOT_ITEM_SELF_MULTIPLE)
		if multiple then
			lootPatterns[#lootPatterns + 1] = { pattern = multiple, counted = true }
		end
		local single = ToPattern(LOOT_ITEM_SELF)
		if single then
			lootPatterns[#lootPatterns + 1] = { pattern = single, counted = false }
		end
	end
	return lootPatterns
end

local function ParseLoot(message)
	if type(message) ~= "string" then
		return nil
	end
	local patterns = LootPatterns()
	for i = 1, #patterns do
		local entry = patterns[i]
		local link, count = message:match(entry.pattern)
		if link then
			if entry.counted then
				return link, tonumber(count) or 1
			end
			return link, 1
		end
	end
	return nil
end

local function RememberLootSource()
	local source = "Container"
	if IsFishingLoot and IsFishingLoot() then
		source = "Fishing"
	elseif UnitExists and UnitExists("target") and UnitIsDead and UnitIsDead("target") then
		source = UnitName("target") or source
	end
	lootSource = source
	lootSourceTime = GetTime()
end

local function CurrentLootSource()
	if lootSource and GetTime() - lootSourceTime <= SOURCE_WINDOW then
		return lootSource
	end
	return nil
end

function History:Action(kind, message)
	if type(message) ~= "string" or message == "" then
		return
	end
	Push(actions, { time = Stamp(), kind = kind or "info", text = message }, MAX_ACTIONS)
end

-- Called by ns.Stats:Record with the same data the summaries use.
function History:Totals(kind, data)
	if type(data) ~= "table" then
		return
	end
	if kind == "vendor" then
		session.soldItems = session.soldItems + Number(data.soldItems)
		session.soldCopper = session.soldCopper + Number(data.soldCopper)
		session.repairCopper = session.repairCopper + Number(data.repairCopper)
		session.restocked = session.restocked + Number(data.restocked)
		session.restockCopper = session.restockCopper + Number(data.restockCopper)
	elseif kind == "mail" then
		session.mailCopper = session.mailCopper + Number(data.copper)
		session.mailItems = session.mailItems + Number(data.items)
	end
end

function History:QuestTurnedIn(xp, copper)
	session.quests = session.quests + 1
	session.questXP = session.questXP + Number(xp)
	session.questCopper = session.questCopper + Number(copper)
end

function History:SessionLines()
	local lines = {}
	local minutes = math.floor((time() - session.start) / 60)
	local length
	if minutes >= 60 then
		length = math.floor(minutes / 60) .. "h " .. (minutes % 60) .. "m"
	else
		length = minutes .. "m"
	end
	lines[#lines + 1] = "This session (" .. length .. ", since " .. date("%H:%M", session.start) .. "):"
	local any = false
	if session.soldCopper > 0 then
		lines[#lines + 1] = "  Sold " .. session.soldItems .. " items for " .. Coins(session.soldCopper)
		any = true
	end
	if session.repairCopper > 0 then
		lines[#lines + 1] = "  Repairs cost " .. Coins(session.repairCopper)
		any = true
	end
	if session.restocked > 0 then
		lines[#lines + 1] = "  Restocked " .. session.restocked .. " items for " .. Coins(session.restockCopper)
		any = true
	end
	if session.mailCopper > 0 or session.mailItems > 0 then
		lines[#lines + 1] = "  Mail: " .. Coins(session.mailCopper) .. " and " .. session.mailItems .. " items"
		any = true
	end
	if session.quests > 0 then
		lines[#lines + 1] = "  Quests: " .. session.quests .. " turned in, " .. session.questXP .. " XP, " .. Coins(session.questCopper)
		any = true
	end
	if session.looted > 0 then
		lines[#lines + 1] = "  Looted " .. session.looted .. " items"
		any = true
	end
	if not any then
		lines[#lines + 1] = "  Nothing yet."
	end
	return lines
end

function History:ActionLines()
	if #actions == 0 then
		return { "Zephyr has not done anything yet this session." }
	end
	local lines = {}
	for i = #actions, 1, -1 do
		local entry = actions[i]
		lines[#lines + 1] = entry.time .. "  " .. entry.text
	end
	return lines
end

function History:LootLines()
	if #loot == 0 then
		return { "Nothing looted yet this session." }
	end
	local lines = {}
	for i = #loot, 1, -1 do
		local entry = loot[i]
		local text = entry.time .. "  " .. entry.link
		if entry.count > 1 then
			text = text .. " x" .. entry.count
		end
		if entry.source then
			text = text .. "  (" .. entry.source .. ")"
		end
		lines[#lines + 1] = text
	end
	return lines
end

function History:Start()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("LOOT_READY")
	frame:RegisterEvent("CHAT_MSG_LOOT")
	frame:SetScript("OnEvent", function(_, event, message)
		if event == "LOOT_READY" then
			RememberLootSource()
			return
		end
		local link, count = ParseLoot(message)
		if not link then
			return
		end
		session.looted = session.looted + count
		Push(loot, { time = Stamp(), link = link, count = count, source = CurrentLootSource() }, MAX_LOOT)
	end)
end
