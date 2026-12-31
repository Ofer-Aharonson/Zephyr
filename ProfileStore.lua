local _, ns = ...

-- Which character this is, which profile it uses, and the profile actions on the Profiles
-- page (new, use, copy, delete, reset). ns.db always points at the current profile.

local Core = ns.Core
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

-- Makes sure the list fields every feature reads exist and have the current shape.
local function RepairLists(db)
	if type(db.vendor.neverSell) ~= "table" then
		db.vendor.neverSell = {}
	end
	if type(db.vendor.alwaysSell) ~= "table" then
		db.vendor.alwaysSell = {}
	end
	if type(db.vendor.restock) ~= "table" then
		db.vendor.restock = { enabled = true, list = {} }
	end
	if type(db.vendor.restock.list) ~= "table" then
		db.vendor.restock.list = {}
	end
	if type(db.vendor.restock.items) == "table" then
		for itemKey, count in pairs(db.vendor.restock.items) do
			ns:SetRestock(itemKey, count)
		end
		db.vendor.restock.items = nil
	end
	if type(db.vendor.repairBelow) ~= "number" then
		db.vendor.repairBelow = 100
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
		Core.CopyDefaults(Core.defaults, ns.db)
	end
	Core.MigrateDB(ns.db)
	Core.CopyDefaults(Core.defaults, ns.db)
	RepairLists(ns.db)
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

-- base, or "base 2", "base 3" when that name is taken.
function ns:FreeProfileName(base)
	local profiles = ProfileStore().profiles
	local name, number = base, 1
	while profiles[name] do
		number = number + 1
		name = base .. " " .. number
	end
	return name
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
	local fresh = Core.CopyDefaults(Core.defaults, {})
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
	-- No saved variables at all means Zephyr was just installed (Welcome.lua greets once).
	ns.freshInstall = type(ZephyrProfilesDB) ~= "table"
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
		ns.freshInstall = false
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
