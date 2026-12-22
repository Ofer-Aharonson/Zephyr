local addonName, ns = ...

-- Core: version, default settings, chat output, the small helpers every file uses, and the
-- login step that binds settings and starts each feature. Profiles live in ProfileStore.lua,
-- slash commands in Commands.lua.

local tocVersion = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version")
if not tocVersion or tocVersion == "" or tocVersion:find("^@") then tocVersion = "dev" end
ns.VERSION = tocVersion
ns.DB_VERSION = 4

local defaults = {
	dbVersion = 4,
	debug = false,
	ui = {},
	loot = { enabled = true },
	vendor = {
		sellJunk = true,
		repair = true,
		repairBelow = 100,
		bagMarks = true,
		tooltip = true,
		keepMarks = false,
		markCorner = "TOPLEFT",
		markSize = 16,
		sellWarnAbove = 0,
		neverSell = {},
		alwaysSell = {},
		restock = { enabled = true, items = {}, keepGold = 0 },
	},
	mail = { enabled = true },
	quest = { enabled = true, protectGoods = true },
	gossip = { enabled = true, keys = false },
	cinematic = { enabled = false },
	stand = { enabled = true },
	delete = { enabled = true },
	output = { sell = "chat", repair = "chat", restock = "chat", mail = "chat", info = "chat" },
	quickPanel = {},
	modules = {},
	moduleOpts = {},
}

ns.enabled = { loot = false, sell = false, repair = false }

local function CopyDefaults(src, dst)
	if type(dst) ~= "table" then
		dst = {}
	end
	for key, value in pairs(src) do
		if type(value) == "table" then
			dst[key] = CopyDefaults(value, dst[key])
		elseif dst[key] == nil then
			dst[key] = value
		end
	end
	return dst
end

local function MigrateDB(db)
	local version = tonumber(db.dbVersion) or 1
	if version < 2 then
		if db.debug == nil then
			db.debug = false
		end
		db.vendor = db.vendor or {}
		if db.vendor.bagMarks == nil then
			db.vendor.bagMarks = true
		end
	end
	if version < 3 then
		db.mail = db.mail or { enabled = true }
		db.quest = db.quest or { enabled = true }
		db.gossip = db.gossip or { enabled = true }
		db.cinematic = db.cinematic or { enabled = false }
		db.stand = db.stand or { enabled = true }
		db.delete = db.delete or { enabled = true }
	end
	if version < 4 then
		db.quest = db.quest or {}
		db.quest.accept = nil
	end
	db.dbVersion = ns.DB_VERSION
end

-- Shared with ProfileStore.lua, which fills and upgrades each profile.
ns.Core = { defaults = defaults, CopyDefaults = CopyDefaults, MigrateDB = MigrateDB }

function ns:Print(message)
	DEFAULT_CHAT_FRAME:AddMessage("|cff7ec8e3Zephyr:|r " .. tostring(message))
end

function ns:Debug(message)
	if ns.db and ns.db.debug then
		DEFAULT_CHAT_FRAME:AddMessage("|cff888888Zephyr:|r " .. tostring(message))
	end
end

function ns:HoldSkip()
	return IsShiftKeyDown()
end

function ns:ItemIDFromArg(arg)
	if not arg or arg == "" then
		return nil
	end
	return tonumber(arg:match("item:(%d+)")) or tonumber(arg:match("(%d+)"))
end

function ns:RestockList()
	local restock = self.db.vendor.restock
	if type(restock.list) ~= "table" then
		restock.list = {}
	end
	return restock.list
end

function ns:RestockCount(itemID)
	itemID = tonumber(itemID)
	if not itemID then
		return nil
	end
	for _, entry in ipairs(self:RestockList()) do
		if entry.id == itemID then
			return entry.count
		end
	end
end

function ns:SetRestock(itemID, count)
	itemID = tonumber(itemID)
	count = tonumber(count)
	if not itemID then
		return
	end
	local list = self:RestockList()
	for index, entry in ipairs(list) do
		if entry.id == itemID then
			if not count or count < 1 then
				table.remove(list, index)
			else
				entry.count = count
			end
			return
		end
	end
	if count and count > 0 then
		list[#list + 1] = { id = itemID, count = count }
	end
end

function ns:ItemLabel(itemID)
	local name, link = C_Item.GetItemInfo(itemID)
	return link or name or ("item:" .. tostring(itemID))
end

function ns:RefreshEnabled()
	if not ns.db then
		return
	end
	ns.enabled.loot = ns.db.loot.enabled and true or false
	ns.enabled.sell = ns.db.vendor.sellJunk and true or false
	ns.enabled.repair = ns.db.vendor.repair and true or false
end

function ns:OnOptionsChanged()
	ns:RefreshEnabled()
	if ns.Marks then
		ns.Marks:Update()
	end
	if ns.Settings and ns.Settings.Refresh then
		ns.Settings:Refresh()
	end
	if ns.QuickPanel and ns.QuickPanel.Refresh then ns.QuickPanel:Refresh() end
	if ns.Modules then
		ns.Modules:Refresh()
	end
end

-- Features start in this order. Each one is optional and starts inside a pcall, so one
-- failing feature cannot stop the rest.
local START_ORDER = {
	"Loot", "Vendor", "Marks", "Settings", "Mail", "Quest", "GossipKeys", "Cinematic", "Stand",
	"Delete", "Trainer", "History", "Tooltip", "Modules", "Welcome",
}

-- Settings bind at login, not when saved variables load: on Forever the surname that is part of
-- the character key may not be known yet at that point.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
	ns:InitDB()
	ns:RefreshEnabled()
	for i = 1, #START_ORDER do
		local module = ns[START_ORDER[i]]
		if module and module.Start then
			local ok, err = pcall(module.Start, module)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end)
