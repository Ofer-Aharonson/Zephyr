local _, ns = ...

-- Puts the faction you just gained reputation with on your reputation bar, and keeps a
-- session total per faction (/zephyr rep).

local gained = {}
local patterns

local function Patterns()
	if not patterns then
		patterns = {}
		local up = ns:FormatPattern(FACTION_STANDING_INCREASED)
		if up then
			patterns[#patterns + 1] = { pattern = up, sign = 1 }
		end
		local down = ns:FormatPattern(FACTION_STANDING_DECREASED)
		if down then
			patterns[#patterns + 1] = { pattern = down, sign = -1 }
		end
	end
	return patterns
end

local function Parse(message)
	if type(message) ~= "string" or ns:IsSecret(message) then
		return nil
	end
	local list = Patterns()
	for i = 1, #list do
		local faction, amount = message:match(list[i].pattern)
		if faction then
			return faction, (tonumber(amount) or 0) * list[i].sign
		end
	end
	return nil
end

local function FactionAt(index)
	if C_Reputation and C_Reputation.GetFactionDataByIndex then
		local data = C_Reputation.GetFactionDataByIndex(index)
		if type(data) == "table" then
			return data.name, data.isHeader and not data.isHeaderWithRep
		end
		return nil
	end
	if GetFactionInfo then
		local name, _, _, _, _, _, _, _, isHeader, _, hasRep = GetFactionInfo(index)
		return name, isHeader and not hasRep
	end
	return nil
end

local function NumFactions()
	if C_Reputation and C_Reputation.GetNumFactions then
		return C_Reputation.GetNumFactions() or 0
	end
	return GetNumFactions and GetNumFactions() or 0
end

local function Watch(faction)
	if InCombatLockdown and InCombatLockdown() then
		return
	end
	for index = 1, NumFactions() do
		local name, headerOnly = FactionAt(index)
		if name == faction and not headerOnly then
			if C_Reputation and C_Reputation.SetWatchedFactionByIndex then
				C_Reputation.SetWatchedFactionByIndex(index)
			elseif SetWatchedFactionIndex then
				SetWatchedFactionIndex(index)
			end
			return
		end
	end
end

local function ReportLines()
	local names = {}
	for name in pairs(gained) do
		names[#names + 1] = name
	end
	if #names == 0 then
		return { "No reputation gained this session." }
	end
	table.sort(names, function(a, b)
		return gained[a] > gained[b]
	end)
	local lines = { "Reputation this session:" }
	for i = 1, #names do
		local amount = gained[names[i]]
		lines[#lines + 1] = "  " .. names[i] .. ": " .. (amount >= 0 and "+" or "") .. amount
	end
	return lines
end

-- For the button on the Progress page.
ns.Reputation = { ReportLines = ReportLines }

ns:RegisterModule({
	key = "rep",
	name = "Reputation",
	desc = "Shows the faction you just gained reputation with on your bar, and totals reputation for the session.",
	never = "Switching the watched faction is the only thing it changes.",
	default = true,
	options = {
		{ key = "autoWatch", name = "Watch the faction you just gained with", default = true },
	},
	commands = {
		rep = function()
			ns:PrintLines(ReportLines())
		end,
	},
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("CHAT_MSG_COMBAT_FACTION_CHANGE")
		frame:SetScript("OnEvent", function(_, _, message)
			if not ns:ModuleOn("rep") then
				return
			end
			local faction, amount = Parse(message)
			if not faction then
				return
			end
			gained[faction] = (gained[faction] or 0) + amount
			if amount > 0 and ns:ModuleOption("rep", "autoWatch") then
				Watch(faction)
			end
		end)
	end,
})
