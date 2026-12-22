local _, ns = ...

-- At a merchant and at the mailbox.

local function VisitText()
	local lines = {}
	if ns.Stats then
		local vendor = ns.Stats:Summary("vendor")
		local mail = ns.Stats:Summary("mail")
		if vendor then
			lines[#lines + 1] = vendor
		end
		if mail then
			lines[#lines + 1] = mail
		end
	end
	if #lines == 0 then
		return "Nothing yet this session."
	end
	return table.concat(lines, "\n")
end

local function Preview()
	if ns.Vendor and ns.Vendor.PreviewLines then
		ns:PrintLines(ns.Vendor:PreviewLines())
	end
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
	{ number = { label = "Sell limit", min = 0, max = 100000, letters = 6,
		suffix = "gold. Sell-list items worth more than this are kept. 0 means no limit.",
		get = function()
			return math.floor((tonumber(ns.db.vendor.sellWarnAbove) or 0) / 10000)
		end,
		set = function(value)
			ns.db.vendor.sellWarnAbove = math.floor((tonumber(value) or 0) * 10000)
		end } },
	{ buttons = { { text = "Preview what would be sold", width = 210, onClick = Preview } } },
	{ note = "Choose items to always keep or always sell on the Lists page.", height = 20 },

	{ header = "Repairs" },
	{ check = { name = "Repair", desc = "Repairs your gear with your own gold at a merchant that can repair.",
		never = "Never uses guild funds. Never repairs if you cannot pay.",
		get = repairGet, set = repairSet } },
	{ number = { label = "Repair below", min = 1, max = 100,
		suffix = "% average durability. A broken piece is always mended if you can pay.",
		get = function()
			return ns.db.vendor.repairBelow
		end,
		set = function(value)
			ns.db.vendor.repairBelow = value
		end } },

	{ header = "Restocking" },
	{ note = "Zephyr buys back up to the amounts on your Restock page whenever you open a merchant that sells them.", height = 30 },
	{ number = { label = "Gold floor", min = 0, max = 100000, letters = 6,
		suffix = "gold. Restocking never takes you below this. 0 means no floor.",
		get = function()
			return math.floor(ns:GoldFloor() / 10000)
		end,
		set = function(value)
			ns.db.vendor.restock.keepGold = math.floor((tonumber(value) or 0) * 10000)
		end } },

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
		ns.Modules:HandleCommand("mailbox", "")
	end, shown = function()
		return ns:ModuleOn("altmail")
	end } } },

	{ header = "Last visit" },
	{ text = VisitText, height = 40 },
})
