local _, ns = ...

-- Classic allows 5 new dungeon instances per hour per account. This counts the ones you
-- entered, warns before you hit the limit, and lists your raid lockouts.

local LIMIT = 5
local WINDOW = 3600

local lastInside

local function Store()
	local global = ns:AccountData()
	if not global then
		return nil
	end
	if type(global.instances) ~= "table" then
		global.instances = {}
	end
	local store = global.instances
	if type(store.entries) ~= "table" then
		store.entries = {}
	end
	if type(store.resets) ~= "table" then
		store.resets = {}
	end
	return store
end

local function Prune(store)
	local now = time()
	local kept = {}
	for i = 1, #store.entries do
		local entry = store.entries[i]
		if type(entry) == "table" and now - (entry.t or 0) < WINDOW then
			kept[#kept + 1] = entry
		end
	end
	store.entries = kept
end

local function Ago(seconds)
	return math.max(0, math.floor(seconds / 60)) .. "m"
end

local function CountLine(store)
	local count = #store.entries
	if count == 0 then
		return "No new instances in the last hour."
	end
	local oldest = store.entries[1].t
	local frees = WINDOW - (time() - oldest)
	return "Instances this hour: " .. count .. " of " .. LIMIT .. ". The next one frees up in " .. Ago(frees) .. "."
end

local function CurrentInstance()
	if not IsInInstance then
		return nil
	end
	local inside, kind = IsInInstance()
	if not inside or (kind ~= "party" and kind ~= "raid") then
		return nil
	end
	local name = GetInstanceInfo and GetInstanceInfo()
	if not name or ns:IsSecret(name) then
		return nil
	end
	return name
end

local function OnZone()
	local name = CurrentInstance()
	if not name then
		lastInside = nil
		return
	end
	if name == lastInside then
		return
	end
	lastInside = name
	local store = Store()
	if not store then
		return
	end
	Prune(store)
	local previous
	for i = #store.entries, 1, -1 do
		if store.entries[i].name == name then
			previous = store.entries[i]
			break
		end
	end
	local resetAt = store.resets[name]
	if previous and not (resetAt and resetAt > previous.t) then
		return
	end
	store.entries[#store.entries + 1] = { t = time(), name = name }
	local count = #store.entries
	local warnAt = ns:ModuleOption("instances", "warnAt") and 4 or LIMIT + 1
	if count >= warnAt then
		ns:Say("info", CountLine(store))
	end
end

local function OnSystemMessage(message)
	if type(message) ~= "string" or ns:IsSecret(message) then
		return
	end
	local pattern = ns:FormatPattern(INSTANCE_RESET_SUCCESS)
	local name = pattern and message:match(pattern)
	local store = name and Store()
	if store then
		store.resets[name] = time()
	end
end

local function LockoutLines()
	local lines = {}
	if not GetNumSavedInstances or not GetSavedInstanceInfo then
		return lines
	end
	for i = 1, GetNumSavedInstances() do
		local name, id, reset, _, locked = GetSavedInstanceInfo(i)
		if name and locked and reset and reset > 0 then
			local hours = math.floor(reset / 3600)
			local text = hours >= 24 and (math.floor(hours / 24) .. "d " .. (hours % 24) .. "h") or (hours .. "h " .. math.floor((reset % 3600) / 60) .. "m")
			lines[#lines + 1] = "  " .. name .. " (ID " .. tostring(id) .. "): resets in " .. text
		end
	end
	return lines
end

local function ReportLines()
	local store = Store()
	if not store then
		return { "Not ready." }
	end
	Prune(store)
	local lines = { CountLine(store) }
	for i = 1, #store.entries do
		local entry = store.entries[i]
		lines[#lines + 1] = "  " .. entry.name .. ", " .. Ago(time() - entry.t) .. " ago"
	end
	local lockouts = LockoutLines()
	if #lockouts > 0 then
		lines[#lines + 1] = "Raid lockouts:"
		for i = 1, #lockouts do
			lines[#lines + 1] = lockouts[i]
		end
	end
	lines[#lines + 1] = "Counted by Zephyr from when you enter; resetting from outside counts as new."
	return lines
end

-- For the button on the Progress page.
ns.Instances = { ReportLines = ReportLines }

ns:RegisterModule({
	key = "instances",
	name = "Instance limit",
	desc = "Counts the dungeons you entered this hour (Classic allows 5) and lists raid lockouts.",
	never = "It only counts and warns. Resetting instances is still your call.",
	default = true,
	options = {
		{ key = "warnAt", name = "Warn from the 4th instance in an hour", default = true },
	},
	commands = {
		instances = function()
			ns:PrintLines(ReportLines())
		end,
	},
	summary = function()
		local store = Store()
		if not store then
			return {}
		end
		Prune(store)
		if #store.entries == 0 then
			return {}
		end
		return { CountLine(store) }
	end,
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
		frame:RegisterEvent("CHAT_MSG_SYSTEM")
		frame:SetScript("OnEvent", function(_, event, message)
			if not ns:ModuleOn("instances") then
				return
			end
			if event == "CHAT_MSG_SYSTEM" then
				OnSystemMessage(message)
			else
				OnZone()
			end
		end)
	end,
})
