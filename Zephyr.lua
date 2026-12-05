local addonName, ns = ...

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
		restock = { enabled = true, items = {} },
	},
	mail = { enabled = true },
	quest = { enabled = true },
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

local characterKey
-- Zephyr 1.3.0 and earlier keyed characters by first name only. Kept so saved data can move over.
local firstNameKey

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) and true or false
end

local function RealmLabel()
	local realm = GetRealmName() or ""
	local _, _, _, version = GetBuildInfo()
	version = tonumber(version) or 0
	if version > 16000 and version < 20000 and C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule then
		if Enum.GameRule.HardcoreRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset) then
			realm = "Hardcore"
		elseif Enum.GameRule.RPRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.RPRuleset) then
			realm = "RP"
		elseif Enum.GameRule.PvPRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.PvPRuleset) then
			realm = "PvP"
		else
			realm = "PvE"
		end
	end
	return realm
end

-- Forever characters have a first name and a surname. UnitName's second return is the surname
-- there (on other clients it is the realm, or nil for the player).
local function PlayerNames()
	local first, second = UnitName("player")
	if type(first) ~= "string" or first == "" or first == UNKNOWNOBJECT or IsSecret(first) then
		return nil
	end
	local full = first
	if type(second) == "string" and second ~= "" and not IsSecret(second)
		and second ~= GetRealmName() and not first:find(second, 1, true) then
		local consts = Constants and Constants.CharacterNameSeparatorConsts
		local separator = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
		if type(separator) ~= "string" or separator == "" then
			separator = " "
		end
		full = first .. separator .. second
	end
	return full, first
end

local function CharacterKey()
	if characterKey then
		return characterKey
	end
	local full, first = PlayerNames()
	if not full then
		return nil
	end
	local realm = RealmLabel()
	local key = full .. " - " .. realm
	firstNameKey = first .. " - " .. realm
	-- Before login the surname may not be known yet, so only remember a key from then on.
	if not IsLoggedIn or IsLoggedIn() then
		characterKey = key
	end
	return key
end

function ns:GetCharacterKey()
	return CharacterKey()
end

local function ProfileStore()
	if type(ZephyrProfilesDB) ~= "table" then
		ZephyrProfilesDB = {}
	end
	if type(ZephyrProfilesDB.profiles) ~= "table" then
		ZephyrProfilesDB.profiles = {}
	end
	if type(ZephyrProfilesDB.profileKeys) ~= "table" then
		ZephyrProfilesDB.profileKeys = {}
	end
	if type(ZephyrProfilesDB.global) ~= "table" then
		ZephyrProfilesDB.global = {}
	end
	return ZephyrProfilesDB
end

local function ValidProfileName(name)
	if type(name) ~= "string" then
		return nil
	end
	name = strtrim(name)
	if name == "" then
		return nil
	end
	local length = strlenutf8 and strlenutf8(name) or #name
	if length > 50 then
		return nil
	end
	return name
end

local function DeepCopy(src)
	if type(src) ~= "table" then
		return src
	end
	local dst = {}
	for key, value in pairs(src) do
		dst[key] = DeepCopy(value)
	end
	return dst
end

-- Moves this character's saved data from the old first-name-only key to the full-name key.
-- The old profile mapping is kept, because another character with the same first name may share it.
local function MigrateCharacterKey(store, key)
	local old = firstNameKey
	if not key or not old or old == key then
		return
	end
	if store.profileKeys[key] == nil and store.profileKeys[old] ~= nil then
		store.profileKeys[key] = store.profileKeys[old]
	end
	local global = store.global
	if type(global.legacyImported) == "table" and global.legacyImported[old] and not global.legacyImported[key] then
		global.legacyImported[key] = true
	end
	if type(global.chars) == "table" and global.chars[old] ~= nil and global.chars[key] == nil then
		global.chars[key] = global.chars[old]
		global.chars[old] = nil
	end
end

local function BindProfile()
	local store = ProfileStore()
	local key = CharacterKey()
	if not key then
		return
	end
	MigrateCharacterKey(store, key)
	local name = store.profileKeys[key]
	if not ValidProfileName(name) then
		-- A character new to Zephyr gets its own profile, so keep, sell and restock lists
		-- are per character. Characters already on a shared profile keep it.
		name = ValidProfileName(key) or "Default"
		store.profileKeys[key] = name
	end
	if type(store.profiles[name]) ~= "table" then
		store.profiles[name] = {}
	end
	ns.db = store.profiles[name]
	if not tonumber(ns.db.dbVersion) then
		CopyDefaults(defaults, ns.db)
	end
	MigrateDB(ns.db)
	CopyDefaults(defaults, ns.db)
	if type(ns.db.vendor.neverSell) ~= "table" then
		ns.db.vendor.neverSell = {}
	end
	if type(ns.db.vendor.alwaysSell) ~= "table" then
		ns.db.vendor.alwaysSell = {}
	end
	if type(ns.db.vendor.restock) ~= "table" then
		ns.db.vendor.restock = { enabled = true, list = {} }
	end
	if type(ns.db.vendor.restock.list) ~= "table" then
		ns.db.vendor.restock.list = {}
	end
	if type(ns.db.vendor.restock.items) == "table" then
		for itemKey, count in pairs(ns.db.vendor.restock.items) do
			ns:SetRestock(itemKey, count)
		end
		ns.db.vendor.restock.items = nil
	end
	if type(ns.db.vendor.repairBelow) ~= "number" then
		ns.db.vendor.repairBelow = 100
	end
end

function ns:CurrentProfile()
	local key = CharacterKey()
	if not key then
		return "Default"
	end
	return ProfileStore().profileKeys[key] or ValidProfileName(key) or "Default"
end

function ns:ProfileNames()
	local names = {}
	for name in pairs(ProfileStore().profiles) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

local function ApplyProfile()
	BindProfile()
	ns:OnOptionsChanged()
end

function ns:NewProfile(name)
	name = ValidProfileName(name)
	if not name or not CharacterKey() then
		return false
	end
	local store = ProfileStore()
	if type(store.profiles[name]) == "table" then
		return false
	end
	store.profiles[name] = {}
	store.profileKeys[CharacterKey()] = name
	ApplyProfile()
	return true
end

function ns:UseProfile(name)
	name = ValidProfileName(name)
	if not name or not CharacterKey() then
		return false
	end
	local store = ProfileStore()
	if type(store.profiles[name]) ~= "table" then
		return false
	end
	store.profileKeys[CharacterKey()] = name
	ApplyProfile()
	return true
end

function ns:CopyProfile(name)
	name = ValidProfileName(name)
	local key = CharacterKey()
	if not name or not key then
		return false
	end
	local store = ProfileStore()
	if name == store.profileKeys[key] or type(store.profiles[name]) ~= "table" then
		return false
	end
	local current = store.profileKeys[key]
	store.profiles[current] = DeepCopy(store.profiles[name])
	ns.db = store.profiles[current]
	ApplyProfile()
	return true
end

function ns:DeleteProfile(name)
	name = ValidProfileName(name)
	local key = CharacterKey()
	if not name or not key then
		return false
	end
	local store = ProfileStore()
	if name == store.profileKeys[key] or type(store.profiles[name]) ~= "table" then
		return false
	end
	store.profiles[name] = nil
	-- Other characters that used this profile get their own again at next login.
	for charKey, used in pairs(store.profileKeys) do
		if used == name then
			store.profileKeys[charKey] = nil
		end
	end
	return true
end

function ns:ResetProfile()
	local key = CharacterKey()
	if not key then
		return false
	end
	local store = ProfileStore()
	local name = store.profileKeys[key] or "Default"
	local fresh = CopyDefaults(defaults, {})
	fresh.dbVersion = ns.DB_VERSION
	store.profiles[name] = fresh
	store.profileKeys[key] = name
	ns.db = fresh
	BindProfile()
	ns:OnOptionsChanged()
	ns:Print(name .. " is back to the defaults.")
	return true
end

function ns:InitDB()
	if not CharacterKey() then
		return
	end
	if ns.db then
		BindProfile()
		return
	end
	local store = ProfileStore()
	local key = CharacterKey()
	MigrateCharacterKey(store, key)
	-- Settings from before profiles existed live in this character's own ZephyrDB.
	-- Import them once per character, into that character's new profile.
	if type(store.global.legacyImported) ~= "table" then
		store.global.legacyImported = {}
	end
	local old
	if not ValidProfileName(store.profileKeys[key]) and not store.global.legacyImported[key]
		and type(ZephyrDB) == "table" and ZephyrDB.vendor and not ZephyrDB.profiles then
		old = ZephyrDB
	end
	BindProfile()
	if old then
		for field, value in pairs(old) do
			ns.db[field] = value
		end
		store.global.legacyImported[key] = true
		BindProfile()
	end
end

local function ModuleStatus(module)
	local savedOn
	if module == "loot" then
		savedOn = ns.db.loot.enabled
	elseif module == "sell" then
		savedOn = ns.db.vendor.sellJunk
	else
		savedOn = ns.db.vendor.repair
	end
	if savedOn then
		return "on"
	end
	return "off"
end

local function CountKeys(tbl)
	local count = 0
	for _ in pairs(tbl) do
		count = count + 1
	end
	return count
end

local function PrintHelp()
	ns:Print("v" .. ns.VERSION .. "  db v" .. tostring(ns.db.dbVersion))
	ns:Print("loot: " .. ModuleStatus("loot"))
	ns:Print("sell: " .. ModuleStatus("sell"))
	ns:Print("repair: " .. ModuleStatus("repair"))
	ns:Print("debug: " .. (ns.db.debug and "on" or "off") .. "  marks: " .. (ns.db.vendor.bagMarks and "on" or "off"))
	ns:Print("mail " .. (ns.db.mail.enabled and "on" or "off")
		.. "  quest " .. (ns.db.quest.enabled and "on" or "off")
		.. "  gossip " .. (ns.db.gossip.enabled and "on" or "off")
		.. "  keys " .. (ns.db.gossip.keys and "on" or "off"))
	ns:Print("cinematic " .. (ns.db.cinematic.enabled and "on" or "off"))
	ns:Print("stand " .. (ns.db.stand.enabled and "on" or "off")
		.. "  delete " .. (ns.db.delete.enabled and "on" or "off"))
	ns:Print("keep " .. CountKeys(ns.db.vendor.neverSell) .. "  sellitem " .. CountKeys(ns.db.vendor.alwaysSell))
	ns:Print("/zephyr opens the quick panel")
	ns:Print("/zephyr loot|sell|repair|mail|quest|gossip|keys|cinematic|stand|delete")
	ns:Print("/zephyr debug|marks|lists|settings")
	ns:Print("/zephyr keep|unkeep|sellitem|unsell [link|id]")
	ns:Print("/zephyr output <sell|repair|restock|mail|info> <chat|float|off>")
	ns:Print("/zephyr selllimit <gold>")
	ns:Print("/zephyr last|status|preview|keepmarks|tooltip")
	ns:Print("/zephyr session|log|lootlog")
	if ns.Modules then
		ns:PrintLines(ns.Modules:HelpLines())
	end
end

local function PrintList(title, tbl)
	ns:Print(title)
	local any = false
	for itemID in pairs(tbl) do
		any = true
		ns:Print("  " .. tostring(itemID) .. "  " .. ns:ItemLabel(itemID))
	end
	if not any then
		ns:Print("  (empty)")
	end
end

local function ToggleSaved(module)
	if module == "loot" then
		ns.db.loot.enabled = not ns.db.loot.enabled
	elseif module == "sell" then
		ns.db.vendor.sellJunk = not ns.db.vendor.sellJunk
	else
		ns.db.vendor.repair = not ns.db.vendor.repair
	end
	ns:OnOptionsChanged()
	ns:Print(module .. " " .. ModuleStatus(module))
end

local function SetListItem(list, itemID, enabled)
	if enabled then
		list[itemID] = true
	else
		list[itemID] = nil
	end
	if ns.Marks then
		ns.Marks:Update()
	end
end

SLASH_ZEPHYR1 = "/zephyr"
SlashCmdList.ZEPHYR = function(msg)
	if not ns.db then
		return
	end
	msg = msg and msg:gsub("^%s+", ""):gsub("%s+$", "") or ""
	local cmd, rest = msg:match("^(%S+)%s*(.*)$")
	cmd = cmd and cmd:lower() or ""

	if cmd == "help" then
		PrintHelp()
		return
	end

	if cmd == "" then
		if ns.QuickPanel and ns.QuickPanel.Toggle then
			ns.QuickPanel:Toggle()
		else
			PrintHelp()
		end
		return
	end

	if cmd == "loot" or cmd == "sell" or cmd == "repair" then
		ToggleSaved(cmd)
		return
	end

	local simple = {
		mail = function()
			ns.db.mail.enabled = not ns.db.mail.enabled
			return "mail", ns.db.mail.enabled
		end,
		quest = function()
			ns.db.quest.enabled = not ns.db.quest.enabled
			return "quest", ns.db.quest.enabled
		end,
		gossip = function()
			ns.db.gossip.enabled = not ns.db.gossip.enabled
			return "gossip", ns.db.gossip.enabled
		end,
		keys = function()
			ns.db.gossip.keys = not ns.db.gossip.keys
			return "keys", ns.db.gossip.keys
		end,
		cinematic = function()
			ns.db.cinematic.enabled = not ns.db.cinematic.enabled
			return "cinematic", ns.db.cinematic.enabled
		end,
		stand = function()
			ns.db.stand.enabled = not ns.db.stand.enabled
			return "stand", ns.db.stand.enabled
		end,
		delete = function()
			ns.db.delete.enabled = not ns.db.delete.enabled
			return "delete", ns.db.delete.enabled
		end,
	}
	if cmd == "release" or cmd == "rez" then
		ns:Print("Zephyr leaves that for you.")
		return
	end

	if simple[cmd] then
		local name, on = simple[cmd]()
		ns:OnOptionsChanged()
		ns:Print(name .. " " .. (on and "on" or "off"))
		return
	end

	if cmd == "debug" then
		ns.db.debug = not ns.db.debug
		ns:OnOptionsChanged()
		ns:Print("debug " .. (ns.db.debug and "on" or "off"))
		return
	end

	if cmd == "marks" then
		ns.db.vendor.bagMarks = not ns.db.vendor.bagMarks
		ns:OnOptionsChanged()
		ns:Print("marks " .. (ns.db.vendor.bagMarks and "on" or "off"))
		return
	end

	if cmd == "keepmarks" then
		ns.db.vendor.keepMarks = not ns.db.vendor.keepMarks
		ns:OnOptionsChanged()
		ns:Print("keepmarks " .. (ns.db.vendor.keepMarks and "on" or "off"))
		return
	end

	if cmd == "output" then
		local kind, mode = rest:match("^(%S+)%s+(%S+)$")
		if kind then
			kind = kind:lower()
		end
		if mode then
			mode = mode:lower()
		end
		local kindOk = kind == "sell" or kind == "repair" or kind == "restock" or kind == "mail" or kind == "info"
		local modeOk = mode == "chat" or mode == "float" or mode == "off"
		if not kindOk or not modeOk then
			ns:Print("usage: /zephyr output <sell|repair|restock|mail|info> <chat|float|off>")
			return
		end
		if type(ns.db.output) ~= "table" then
			ns.db.output = {}
		end
		ns.db.output[kind] = mode
		ns:Print("output " .. kind .. " " .. mode)
		return
	end

	if cmd == "selllimit" then
		local gold = tonumber(rest)
		if gold == nil or gold < 0 then
			ns:Print("usage: /zephyr selllimit <gold>")
			return
		end
		local copper = math.floor(gold * 10000 + 0.5)
		ns.db.vendor.sellWarnAbove = copper
		if copper > 0 then
			ns:Print("sell limit " .. ns:CoinText(copper))
		else
			ns:Print("sell limit off")
		end
		return
	end

	if cmd == "last" then
		local vendorLine = ns.Stats and ns.Stats:Summary("vendor")
		local mailLine = ns.Stats and ns.Stats:Summary("mail")
		if not vendorLine and not mailLine then
			ns:Print("nothing yet this session")
			return
		end
		if vendorLine then
			ns:Print(vendorLine)
		end
		if mailLine then
			ns:Print(mailLine)
		end
		return
	end

	if cmd == "status" then
		local lines = ns:DebugReport()
		for i = 1, #lines do
			ns:Print(lines[i])
		end
		return
	end

	if (cmd == "session" or cmd == "log" or cmd == "lootlog") and ns.History then
		local lines
		if cmd == "session" then
			lines = ns.History:SessionLines()
		elseif cmd == "log" then
			lines = ns.History:ActionLines()
		else
			lines = ns.History:LootLines()
		end
		for i = 1, #lines do
			ns:Print(lines[i])
		end
		return
	end

	if cmd == "keycheck" then
		if ns.GossipKeys and ns.GossipKeys.Report then
			ns:PrintLines(ns.GossipKeys:Report())
		else
			ns:Print("Number keys are not loaded. Quit the game fully and start it again.")
		end
		return
	end

	if cmd == "tooltip" then
		ns.db.vendor.tooltip = not ns.db.vendor.tooltip
		ns:OnOptionsChanged()
		ns:Print("tooltip " .. (ns.db.vendor.tooltip and "on" or "off"))
		return
	end

	if cmd == "preview" then
		if not ns.Vendor or not ns.Vendor.PreviewLines then
			ns:Print("Nothing to sell.")
			return
		end
		local lines = ns.Vendor:PreviewLines()
		for i = 1, #lines do
			ns:Print(lines[i])
		end
		return
	end

	if cmd == "settings" then
		if ns.Settings and ns.Settings.Open then
			ns.Settings:Open()
		else
			ns:Print("settings panel is not available on this client")
		end
		return
	end

	if cmd == "lists" then
		PrintList("never-sell", ns.db.vendor.neverSell)
		PrintList("always-sell", ns.db.vendor.alwaysSell)
		return
	end

	if cmd == "keep" or cmd == "unkeep" or cmd == "sellitem" or cmd == "unsell" then
		local itemID = ns:ItemIDFromArg(rest)
		if not itemID then
			ns:Print("usage: /zephyr " .. cmd .. " [link|id]")
			return
		end
		if cmd == "keep" then
			SetListItem(ns.db.vendor.neverSell, itemID, true)
			ns:Print("will not sell " .. ns:ItemLabel(itemID))
		elseif cmd == "unkeep" then
			SetListItem(ns.db.vendor.neverSell, itemID, false)
			ns:Print("removed from never-sell: " .. ns:ItemLabel(itemID))
		elseif cmd == "sellitem" then
			SetListItem(ns.db.vendor.alwaysSell, itemID, true)
			ns:Print("will sell " .. ns:ItemLabel(itemID))
		else
			SetListItem(ns.db.vendor.alwaysSell, itemID, false)
			ns:Print("removed from always-sell: " .. ns:ItemLabel(itemID))
		end
		return
	end

	if ns.Modules and ns.Modules:HandleCommand(cmd, rest) then
		return
	end

	PrintHelp()
end

-- Settings bind at login, not when saved variables load: on Forever the surname that is part of
-- the character key may not be known yet at that point.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		ns:InitDB()
		ns:RefreshEnabled()
		local function SafeStart(module)
			if module and module.Start then
				local ok, err = pcall(module.Start, module)
				if not ok then
					geterrorhandler()(err)
				end
			end
		end
		SafeStart(ns.Loot)
		SafeStart(ns.Vendor)
		SafeStart(ns.Marks)
		SafeStart(ns.Settings)
		SafeStart(ns.Mail)
		SafeStart(ns.Quest)
		SafeStart(ns.GossipKeys)
		SafeStart(ns.Cinematic)
		SafeStart(ns.Stand)
		SafeStart(ns.Delete)
		SafeStart(ns.Trainer)
		SafeStart(ns.History)
		SafeStart(ns.Tooltip)
		SafeStart(ns.Modules)
	end
end)
