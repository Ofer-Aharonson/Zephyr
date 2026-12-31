local _, ns = ...

-- At a merchant and at the mailbox.

local GOLD = { 1, 5, 10, 25, 50, 100, 500 }
local COPPER_PER_GOLD = 10000

-- Gold amounts to pick from, in copper. An amount that is not in the list, set by command or
-- by an older version, gets its own line so the dropdown always shows the real setting.
local function GoldItems(none, get)
	return function()
		local items = { { key = 0, text = none } }
		local current = get()
		local listed = current == 0
		for _, gold in ipairs(GOLD) do
			local copper = gold * COPPER_PER_GOLD
			if not listed and current < copper then
				items[#items + 1] = { key = current, text = ns:CoinText(current) }
				listed = true
			end
			listed = listed or current == copper
			items[#items + 1] = { key = copper, text = gold .. " gold" }
		end
		if not listed then
			items[#items + 1] = { key = current, text = ns:CoinText(current) }
		end
		return items
	end
end

local function SellLimit()
	return tonumber(ns.db.vendor.sellWarnAbove) or 0
end

local function Floor()
	return ns:GoldFloor()
end

local function ChooseItems(list)
	return { text = "Choose items", width = 120, onClick = function()
		ns.Settings:Open("items", list)
	end }
end

local function Preview()
	ns.Settings:ShowReport("What would be sold", function()
		return ns.Vendor:PreviewLines()
	end)
end

local function Vendor(field)
	return function()
		return ns.db.vendor[field]
	end, function(value)
		ns.db.vendor[field] = value
	end
end

local sellGet, sellSet = Vendor("sellJunk")
local repairGet, repairSet = Vendor("repair")

ns.Layout:Page("vendors", "Vendors and mail", {
	{ header = "Selling" },
	{ check = { name = "Sell junk", desc = "Sells grey items, and anything on your Sell list, when you open a merchant.",
		never = "Items on your Keep list are never sold. Everything sold can be bought back from the Buyback tab.",
		get = sellGet, set = sellSet } },
	{ dropdown = { label = "Sell limit", desc = "Sell-list items worth more than this are kept.",
		items = GoldItems("No limit", SellLimit), get = SellLimit,
		set = function(copper)
			ns.db.vendor.sellWarnAbove = copper
		end } },
	{ buttons = { { text = "Preview what would be sold", width = 210, onClick = Preview }, ChooseItems("sell") } },

	{ header = "Repairs" },
	{ check = { name = "Repair", desc = "Repairs your gear with your own gold at a merchant that can repair.",
		never = "Never uses guild funds. Never repairs if you cannot pay.",
		get = repairGet, set = repairSet } },
	{ slider = { label = "Repair below", desc = "Your gear's average durability. Broken gear gets repaired either way.",
		min = 5, max = 100, step = 5,
		format = function(value)
			return value .. "%"
		end,
		get = function()
			return ns.db.vendor.repairBelow
		end,
		set = function(value)
			ns.db.vendor.repairBelow = value
		end } },

	{ header = "Restocking" },
	{ note = "At a merchant, Zephyr buys back up to the amounts on your Restock list.", height = 20 },
	{ dropdown = { label = "Gold floor", desc = "Restocking never takes you below this.",
		items = GoldItems("No floor", Floor), get = Floor,
		set = function(copper)
			ns.db.vendor.restock.keepGold = copper
		end } },
	{ buttons = { ChooseItems("restock") } },

	{ header = "Mailbox" },
	{ check = { name = "Open mail", desc = "Takes gold and attachments from your mailbox.", never = "Leaves COD mail alone.",
		get = function()
			return ns.db.mail.enabled
		end,
		set = function(value)
			ns.db.mail.enabled = value
		end } },
	{ module = "altmail" },
	{ buttons = { { text = "Mail on all characters", width = 180, onClick = function()
		ns.Settings:ShowReport("Mail on all characters", function()
			return ns.AltMail:ReportLines()
		end)
	end, shown = function()
		return ns:ModuleOn("altmail")
	end } } },
}, { section = "Settings" })
