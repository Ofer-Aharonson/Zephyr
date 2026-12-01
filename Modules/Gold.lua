local _, ns = ...

-- Account gold: every character's gold, the total, and money earned and spent per day.

local Gold = {}
ns.Gold = Gold

local KEEP_DAYS = 30
local lastMoney

local function Today()
	return date("%Y-%m-%d")
end

local function Prune(days)
	local keys = {}
	for day in pairs(days) do
		keys[#keys + 1] = day
	end
	table.sort(keys)
	for i = 1, #keys - KEEP_DAYS do
		days[keys[i]] = nil
	end
end

local function Record()
	local char = ns:CharData()
	if not char or not GetMoney then
		return
	end
	local money = GetMoney()
	local _, classFile = UnitClass("player")
	char.class = classFile
	char.money = money
	if lastMoney and money ~= lastMoney then
		if type(char.days) ~= "table" then
			char.days = {}
		end
		local day = Today()
		local entry = char.days[day]
		if type(entry) ~= "table" then
			entry = { earned = 0, spent = 0 }
			char.days[day] = entry
		end
		if money > lastMoney then
			entry.earned = entry.earned + (money - lastMoney)
		else
			entry.spent = entry.spent + (lastMoney - money)
		end
		Prune(char.days)
	end
	lastMoney = money
end

local function Characters()
	local global = ns:AccountData()
	local rows = {}
	if not global then
		return rows, 0
	end
	local total = 0
	for key, char in pairs(global.chars) do
		if type(char) == "table" and type(char.money) == "number" then
			rows[#rows + 1] = { key = key, class = char.class, money = char.money }
			total = total + char.money
		end
	end
	table.sort(rows, function(a, b)
		return a.money > b.money
	end)
	return rows, total
end

-- Earned and spent across all characters for one day.
local function AccountDay(day)
	local global = ns:AccountData()
	local earned, spent = 0, 0
	if not global then
		return earned, spent
	end
	for _, char in pairs(global.chars) do
		local entry = type(char) == "table" and type(char.days) == "table" and char.days[day]
		if type(entry) == "table" then
			earned = earned + (entry.earned or 0)
			spent = spent + (entry.spent or 0)
		end
	end
	return earned, spent
end

local function Net(earned, spent)
	if earned >= spent then
		return "+" .. ns:CoinText(earned - spent)
	end
	return "-" .. ns:CoinText(spent - earned)
end

function Gold:TooltipLines()
	local rows, total = Characters()
	local lines = {}
	if #rows > 1 then
		lines[#lines + 1] = "Account gold: " .. ns:CoinText(total)
	end
	local earned, spent = AccountDay(Today())
	if earned > 0 or spent > 0 then
		lines[#lines + 1] = "Today: " .. Net(earned, spent)
	end
	return lines
end

function Gold:ReportLines()
	local rows, total = Characters()
	local lines = { "Gold on your characters:" }
	for i = 1, #rows do
		lines[#lines + 1] = "  " .. ns:ColoredName(rows[i].key, rows[i].class) .. "  " .. ns:CoinText(rows[i].money)
	end
	lines[#lines + 1] = "  Total  " .. ns:CoinText(total)
	lines[#lines + 1] = "Last 7 days (all characters, earned / spent / net):"
	local now = time()
	for back = 0, 6 do
		local stamp = now - back * 86400
		local day = date("%Y-%m-%d", stamp)
		local earned, spent = AccountDay(day)
		local label = back == 0 and "Today" or date("%a %d %b", stamp)
		lines[#lines + 1] = "  " .. label .. ":  " .. ns:CoinText(earned) .. " / " .. ns:CoinText(spent) .. " / " .. Net(earned, spent)
	end
	return lines
end

ns:RegisterModule({
	key = "gold",
	name = "Account gold",
	desc = "Remembers every character's gold, shows the account total, and keeps 30 days of money earned and spent.",
	never = "Counts only what each character has seen while logged in.",
	default = true,
	commands = {
		gold = function()
			local lines = Gold:ReportLines()
			if ns.UI and ns.UI.TextPopup then
				ns.UI.TextPopup("Gold", table.concat(lines, "\n"), { editable = false })
			else
				ns:PrintLines(lines)
			end
		end,
	},
	summary = function()
		return Gold:TooltipLines()
	end,
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:RegisterEvent("PLAYER_MONEY")
		frame:SetScript("OnEvent", function()
			if ns:ModuleOn("gold") then
				Record()
			else
				lastMoney = GetMoney and GetMoney() or lastMoney
			end
		end)
	end,
})
