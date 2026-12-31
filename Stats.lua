local _, ns = ...

ns.Stats = { last = {} }

function ns:CoinText(amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount < 0 then
		amount = 0
	end
	if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
		local coins = C_CurrencyInfo.GetCoinTextureString(amount)
		if coins and coins ~= "" then
			return coins
		end
	end
	local gold = math.floor(amount / 10000)
	local silver = math.floor((amount % 10000) / 100)
	local copper = amount % 100
	local parts = {}
	if gold > 0 then
		parts[#parts + 1] = gold .. " gold"
	end
	if silver > 0 then
		parts[#parts + 1] = silver .. " silver"
	end
	if copper > 0 or #parts == 0 then
		parts[#parts + 1] = copper .. " copper"
	end
	return table.concat(parts, " ")
end

local function CountEntries(tbl)
	local count = 0
	if type(tbl) ~= "table" then
		return 0
	end
	for _ in pairs(tbl) do
		count = count + 1
	end
	return count
end

local function ItemPhrase(count)
	if count == 1 then
		return "1 item"
	end
	return tostring(count) .. " items"
end

function ns.Stats:Record(kind, data)
	if type(data) ~= "table" then
		return
	end
	data.time = time()
	self.last[kind] = data
	ns.Settings:Refresh()
	if ns.History then
		ns.History:Totals(kind, data)
	end
end

function ns.Stats:Summary(kind)
	local data = self.last[kind]
	if type(data) ~= "table" then
		return nil
	end
	if kind == "vendor" then
		local soldItems = tonumber(data.soldItems) or 0
		local soldCopper = tonumber(data.soldCopper) or 0
		local repairCopper = tonumber(data.repairCopper) or 0
		local restocked = tonumber(data.restocked) or 0
		local restockCopper = tonumber(data.restockCopper) or 0
		if soldItems < 0 then
			soldItems = 0
		end
		if soldCopper < 0 then
			soldCopper = 0
		end
		if repairCopper < 0 then
			repairCopper = 0
		end
		if restocked < 0 then
			restocked = 0
		end
		if restockCopper < 0 then
			restockCopper = 0
		end
		local parts = {}
		if soldCopper > 0 then
			if soldItems > 0 then
				parts[#parts + 1] = "sold " .. ItemPhrase(soldItems) .. " for " .. ns:CoinText(soldCopper)
			else
				parts[#parts + 1] = "sold for " .. ns:CoinText(soldCopper)
			end
		end
		if repairCopper > 0 then
			parts[#parts + 1] = "repaired for " .. ns:CoinText(repairCopper)
		end
		if restocked > 0 then
			local text = "restocked " .. ItemPhrase(restocked)
			if restockCopper > 0 then
				text = text .. " for " .. ns:CoinText(restockCopper)
			end
			parts[#parts + 1] = text
		end
		if #parts == 0 then
			return nil
		end
		local line = table.concat(parts, ", ")
		return line:sub(1, 1):upper() .. line:sub(2) .. "."
	end
	if kind == "mail" then
		local copper = tonumber(data.copper) or 0
		local items = tonumber(data.items) or 0
		if copper < 0 then
			copper = 0
		end
		if items < 0 then
			items = 0
		end
		if copper <= 0 and items <= 0 then
			return nil
		end
		if copper > 0 and items > 0 then
			return "Took " .. ns:CoinText(copper) .. " and " .. ItemPhrase(items) .. " from the mailbox."
		end
		if copper > 0 then
			return "Took " .. ns:CoinText(copper) .. " from the mailbox."
		end
		return "Took " .. ItemPhrase(items) .. " from the mailbox."
	end
	return nil
end

local function OnOff(value)
	if value then
		return "on"
	end
	return "off"
end

local function OutputMode(output, kind)
	local value = output and output[kind]
	if value == "chat" or value == "float" or value == "off" then
		return value
	end
	return "chat"
end

function ns:DebugReport()
	local lines = {}
	local db = ns.db or {}
	local vendor = db.vendor or {}

	lines[#lines + 1] = "Zephyr " .. tostring(ns.VERSION)

	local clientVersion, clientBuild, _, clientInterface = GetBuildInfo()
	local toc = clientInterface
	if C_AddOns and C_AddOns.GetAddOnMetadata then
		local listed = C_AddOns.GetAddOnMetadata("Zephyr", "Interface")
		if listed and listed ~= "" then
			toc = listed
		end
	elseif GetAddOnMetadata then
		local listed = GetAddOnMetadata("Zephyr", "Interface")
		if listed and listed ~= "" then
			toc = listed
		end
	end
	lines[#lines + 1] = "client " .. tostring(clientVersion)
		.. " build " .. tostring(clientBuild)
		.. " interface " .. tostring(clientInterface)
		.. " toc " .. tostring(toc)

	lines[#lines + 1] = "locale " .. tostring(GetLocale())

	local character = "unknown"
	if ns.GetCharacterKey then
		character = ns:GetCharacterKey() or "unknown"
	end
	lines[#lines + 1] = "character " .. character

	local profile = "unknown"
	if ns.CurrentProfile then
		profile = ns:CurrentProfile() or "unknown"
	end
	lines[#lines + 1] = "profile " .. tostring(profile)

	lines[#lines + 1] = "loot " .. OnOff(db.loot and db.loot.enabled)
	lines[#lines + 1] = "sell " .. OnOff(vendor.sellJunk)
	lines[#lines + 1] = "repair " .. OnOff(vendor.repair)
	lines[#lines + 1] = "mail " .. OnOff(db.mail and db.mail.enabled)
	lines[#lines + 1] = "quest " .. OnOff(db.quest and db.quest.enabled)
	lines[#lines + 1] = "gossip " .. OnOff(db.gossip and db.gossip.enabled)
	lines[#lines + 1] = "cinematic " .. OnOff(db.cinematic and db.cinematic.enabled)
	lines[#lines + 1] = "stand " .. OnOff(db.stand and db.stand.enabled)
	lines[#lines + 1] = "delete " .. OnOff(db.delete and db.delete.enabled)
	lines[#lines + 1] = "debug " .. OnOff(db.debug)

	local restockCount = 0
	if ns.db and ns.db.vendor and ns.RestockList then
		restockCount = CountEntries(ns:RestockList())
	end
	lines[#lines + 1] = "keep " .. CountEntries(vendor.neverSell)
		.. "  sell " .. CountEntries(vendor.alwaysSell)
		.. "  restock " .. restockCount

	local output = db.output
	lines[#lines + 1] = "output sell=" .. OutputMode(output, "sell")
		.. " repair=" .. OutputMode(output, "repair")
		.. " restock=" .. OutputMode(output, "restock")
		.. " mail=" .. OutputMode(output, "mail")
		.. " info=" .. OutputMode(output, "info")

	local vendorLast = ns.Stats:Summary("vendor")
	local mailLast = ns.Stats:Summary("mail")
	lines[#lines + 1] = "last vendor: " .. (vendorLast or "none")
	lines[#lines + 1] = "last mail: " .. (mailLast or "none")

	local mem
	if UpdateAddOnMemoryUsage then
		UpdateAddOnMemoryUsage()
	end
	if C_AddOns and C_AddOns.GetAddOnMemoryUsage then
		mem = C_AddOns.GetAddOnMemoryUsage("Zephyr")
	elseif GetAddOnMemoryUsage then
		mem = GetAddOnMemoryUsage("Zephyr")
	end
	if type(mem) == "number" then
		lines[#lines + 1] = "memory " .. math.floor(mem + 0.5) .. " KB"
	else
		lines[#lines + 1] = "memory unavailable"
	end

	return lines
end
