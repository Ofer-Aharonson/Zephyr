local _, ns = ...

-- Bags, bag marks, and the bank.

local CORNERS = {
	{ key = "TOPLEFT", text = "Top left" },
	{ key = "TOPRIGHT", text = "Top right" },
	{ key = "BOTTOMLEFT", text = "Bottom left" },
	{ key = "BOTTOMRIGHT", text = "Bottom right" },
}

local SIZES = {
	{ key = 12, text = "Small" },
	{ key = 16, text = "Medium" },
	{ key = 22, text = "Large" },
}

local function VendorFlag(field, default)
	return function()
		local value = ns.db.vendor[field]
		if value == nil then
			return default
		end
		return value
	end, function(value)
		ns.db.vendor[field] = value and true or false
	end
end

local tipGet, tipSet = VendorFlag("tooltip", true)
local coinGet, coinSet = VendorFlag("bagMarks", true)
local checkGet, checkSet = VendorFlag("keepMarks", false)

ns.Layout:Page("bags", "Bags and bank", {
	{ header = "Item tooltips" },
	{ check = { name = "Sell value in tooltips", desc = "Bag tooltips say what Zephyr will sell an item for, or that it keeps it.",
		get = tipGet, set = tipSet } },
	{ module = "inventory" },
	{ module = "bagvalue" },

	{ header = "Marks on bag items" },
	{ check = { name = "Coin on items to sell", desc = "Items on your Sell list get a coin in the corner.", get = coinGet, set = coinSet } },
	{ check = { name = "Check on items to keep", desc = "Items on your Keep list get a check mark.", get = checkGet, set = checkSet } },
	{ choices = { label = "Mark corner", items = function()
		return CORNERS
	end, get = function()
		return ns.db.vendor.markCorner or "TOPLEFT"
	end, set = function(key)
		ns.db.vendor.markCorner = key
	end } },
	{ choices = { label = "Mark size", items = function()
		return SIZES
	end, get = function()
			return tonumber(ns.db.vendor.markSize) or 16
		end,
		set = function(value)
			ns.db.vendor.markSize = value
		end } },

	{ header = "Bank" },
	{ module = "deposit" },
	{ module = "bankrestock" },
	{ buttons = {
		{ text = "Show banks", width = 120, onClick = function()
			ns.Modules:HandleCommand("bank", "")
		end, shown = function()
			return ns:ModuleOn("inventory")
		end },
	} },
}, { section = "Settings" })
