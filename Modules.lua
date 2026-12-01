local _, ns = ...

-- Optional modules. Each one registers here, can be switched off on the Modules settings page
-- (or with /zephyr module <key>), and checks ns:ModuleOn(key) before doing anything.
-- Account-wide data (alts, gold, instance entries) lives in ZephyrProfilesDB.global.

local Modules = { list = {}, byKey = {}, commands = {} }
ns.Modules = Modules

-- Forever marks some values as secret inside instances; touching them throws.
function ns:IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) and true or false
end

function ns:RegisterModule(spec)
	if type(spec) ~= "table" or not spec.key or Modules.byKey[spec.key] then
		return
	end
	Modules.list[#Modules.list + 1] = spec
	Modules.byKey[spec.key] = spec
	if type(spec.commands) == "table" then
		for word, fn in pairs(spec.commands) do
			Modules.commands[word] = { module = spec, fn = fn }
		end
	end
end

function ns:ModuleOn(key)
	local spec = Modules.byKey[key]
	if not spec or not ns.db then
		return false
	end
	local flags = ns.db.modules
	if type(flags) == "table" and flags[key] ~= nil then
		return flags[key] and true or false
	end
	return spec.default ~= false
end

function ns:SetModule(key, on)
	if not Modules.byKey[key] or not ns.db then
		return
	end
	if type(ns.db.modules) ~= "table" then
		ns.db.modules = {}
	end
	ns.db.modules[key] = on and true or false
	ns:OnOptionsChanged()
end

function ns:ModuleOption(key, option)
	local spec = Modules.byKey[key]
	local opts = ns.db and ns.db.moduleOpts
	local mine = type(opts) == "table" and opts[key]
	if type(mine) == "table" and mine[option] ~= nil then
		return mine[option]
	end
	if spec and type(spec.options) == "table" then
		for i = 1, #spec.options do
			if spec.options[i].key == option then
				return spec.options[i].default
			end
		end
	end
	return nil
end

function ns:SetModuleOption(key, option, value)
	if not ns.db then
		return
	end
	if type(ns.db.moduleOpts) ~= "table" then
		ns.db.moduleOpts = {}
	end
	if type(ns.db.moduleOpts[key]) ~= "table" then
		ns.db.moduleOpts[key] = {}
	end
	ns.db.moduleOpts[key][option] = value
	ns:OnOptionsChanged()
end

-- Account-wide storage --------------------------------------------------------------------

function ns:AccountData()
	if type(ZephyrProfilesDB) ~= "table" then
		return nil
	end
	if type(ZephyrProfilesDB.global) ~= "table" then
		ZephyrProfilesDB.global = {}
	end
	local global = ZephyrProfilesDB.global
	if type(global.chars) ~= "table" then
		global.chars = {}
	end
	return global
end

function ns:CharData(key)
	local global = ns:AccountData()
	key = key or (ns.GetCharacterKey and ns:GetCharacterKey())
	if not global or not key then
		return nil
	end
	local char = global.chars[key]
	if type(char) ~= "table" then
		char = {}
		global.chars[key] = char
	end
	return char, key
end

function ns:ShortName(charKey)
	if type(charKey) ~= "string" then
		return "?"
	end
	return charKey:match("^(.-) %- ") or charKey
end

function ns:ColoredName(charKey, classFile)
	local name = ns:ShortName(charKey)
	local colors = RAID_CLASS_COLORS
	local color = classFile and colors and colors[classFile]
	if color and color.colorStr then
		return "|c" .. color.colorStr .. name .. "|r"
	end
	return name
end

function ns:PrintLines(lines)
	for i = 1, #lines do
		ns:Print(lines[i])
	end
end

-- Turns a localized format string ("Reputation with %s increased by %d.") into a pattern.
function ns:FormatPattern(format)
	if type(format) ~= "string" or format == "" then
		return nil
	end
	local pattern = format:gsub("%%%d?%$?s", "\001"):gsub("%%%d?%$?d", "\002")
	pattern = pattern:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
	pattern = pattern:gsub("\001", "(.+)"):gsub("\002", "(%%d+)")
	return "^" .. pattern .. "$"
end

-- Tooltip hooks shared by modules ---------------------------------------------------------
-- Forever exposes the modern tooltip pipeline, but its own tooltips often still fire the
-- older OnTooltipSet* scripts. Use the modern one only when the tooltip really runs on it.

local tips = { item = {}, unit = {}, spell = {} }
local tipsInstalled = false

local function Run(list, tooltip, value)
	for i = 1, #list do
		local ok, err = pcall(list[i], tooltip, value)
		if not ok and ns.db and ns.db.debug then
			ns:Debug("tooltip hook: " .. tostring(err))
		end
	end
end

local function ItemIDFromTooltip(tooltip)
	if not tooltip or not tooltip.GetItem then
		return nil
	end
	local _, link = tooltip:GetItem()
	if not link or ns:IsSecret(link) then
		return nil
	end
	return tonumber(link:match("item:(%d+)"))
end

local function InstallTooltipHooks()
	if tipsInstalled then
		return
	end
	tipsInstalled = true
	local modern = GameTooltip and type(GameTooltip.GetPrimaryTooltipData) == "function"
		and TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function"
		and Enum and Enum.TooltipDataType
	if modern then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
			if tooltip == GameTooltip or tooltip == ItemRefTooltip then
				Run(tips.item, tooltip, ItemIDFromTooltip(tooltip))
			end
		end)
		if Enum.TooltipDataType.Spell then
			TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip, data)
				if (tooltip == GameTooltip or tooltip == ItemRefTooltip) and type(data) == "table" and not ns:IsSecret(data.id) then
					Run(tips.spell, tooltip, data.id)
				end
			end)
		end
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
			if tooltip == GameTooltip then
				local _, unit = tooltip:GetUnit()
				Run(tips.unit, tooltip, unit)
			end
		end)
		return
	end
	local frames = { GameTooltip, ItemRefTooltip }
	for i = 1, #frames do
		local tooltip = frames[i]
		if tooltip and tooltip.HookScript then
			pcall(tooltip.HookScript, tooltip, "OnTooltipSetItem", function(self)
				Run(tips.item, self, ItemIDFromTooltip(self))
			end)
			pcall(tooltip.HookScript, tooltip, "OnTooltipSetSpell", function(self)
				if self.GetSpell then
					local _, spellID = self:GetSpell()
					if spellID and not ns:IsSecret(spellID) then
						Run(tips.spell, self, spellID)
					end
				end
			end)
		end
	end
	if GameTooltip and GameTooltip.HookScript then
		pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(self)
			local _, unit = self:GetUnit()
			Run(tips.unit, self, unit)
		end)
	end
end

-- fn(tooltip, itemID); itemID may be nil.
function ns:OnItemTooltip(fn)
	tips.item[#tips.item + 1] = fn
end

-- fn(tooltip, unit); unit may be nil.
function ns:OnUnitTooltip(fn)
	tips.unit[#tips.unit + 1] = fn
end

-- fn(tooltip, spellID)
function ns:OnSpellTooltip(fn)
	tips.spell[#tips.spell + 1] = fn
end

-- Slash commands --------------------------------------------------------------------------

function Modules:Refresh()
	for i = 1, #Modules.list do
		local spec = Modules.list[i]
		if spec.refresh then
			pcall(spec.refresh)
		end
	end
end

function Modules:HandleCommand(cmd, rest)
	if cmd == "info" then
		local lines = Modules:SummaryLines()
		if #lines == 0 then
			lines = { "Nothing to show. Turn modules on with /zephyr modules." }
		end
		ns:PrintLines(lines)
		return true
	end
	if cmd == "modules" or cmd == "module" then
		local key = rest and rest:match("^(%S+)")
		if key and Modules.byKey[key] then
			ns:SetModule(key, not ns:ModuleOn(key))
			ns:Print(Modules.byKey[key].name .. " " .. (ns:ModuleOn(key) and "on" or "off"))
			return true
		end
		ns:Print("Modules (/zephyr module <key> to switch one):")
		for i = 1, #Modules.list do
			local spec = Modules.list[i]
			ns:Print("  " .. spec.key .. "  " .. spec.name .. ": " .. (ns:ModuleOn(spec.key) and "on" or "off"))
		end
		return true
	end
	local entry = Modules.commands[cmd]
	if not entry then
		return false
	end
	if not ns:ModuleOn(entry.module.key) then
		ns:Print(entry.module.name .. " is off. Turn it on with /zephyr module " .. entry.module.key)
		return true
	end
	entry.fn(rest or "")
	return true
end

-- One or two lines per enabled module, for the addon-list tooltip and /zephyr info.
function Modules:SummaryLines()
	local lines = {}
	for i = 1, #Modules.list do
		local spec = Modules.list[i]
		if spec.summary and ns:ModuleOn(spec.key) then
			local ok, result = pcall(spec.summary)
			if ok and type(result) == "table" then
				for j = 1, #result do
					lines[#lines + 1] = result[j]
				end
			end
		end
	end
	return lines
end

function Modules:HelpLines()
	local words = {}
	for word in pairs(Modules.commands) do
		words[#words + 1] = word
	end
	table.sort(words)
	return { "/zephyr modules|module <key>|info", "/zephyr " .. table.concat(words, "|") }
end

function Modules:Start()
	InstallTooltipHooks()
	for i = 1, #Modules.list do
		local spec = Modules.list[i]
		if spec.start then
			local ok, err = pcall(spec.start)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end
end
