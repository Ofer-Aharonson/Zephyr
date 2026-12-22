local _, ns = ...

-- Remembers what is waiting in each character's mailbox, adds it to alt inventory, and warns
-- at login before any of it expires. It only knows a mailbox as of the last time it was open.
-- COD mail is left out: those items are not yours until you pay.

local AltMail = {}
ns.AltMail = AltMail

local DAY = 86400
local WARN_DAYS = 3
local LOGIN_DELAY = 8

local open = false

local function ReadMail(index)
	local _, _, _, _, money, cod, daysLeft, hasItem = GetInboxHeaderInfo(index)
	if (cod or 0) > 0 or ((money or 0) <= 0 and not hasItem) then
		return nil
	end
	local mail = { expires = time() + math.floor((tonumber(daysLeft) or 0) * DAY), money = money or 0, items = {} }
	if hasItem then
		for attach = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
			local name, itemID, _, count = GetInboxItem(index, attach)
			if name and type(itemID) == "number" then
				mail.items[itemID] = (mail.items[itemID] or 0) + math.max(tonumber(count) or 1, 1)
			end
		end
	end
	return mail
end

-- Stores the open mailbox. Letters with nothing in them are ignored.
function AltMail:Scan()
	local char = ns:CharData()
	if not char or not open then
		return
	end
	local mails = {}
	for index = 1, GetInboxNumItems() or 0 do
		mails[#mails + 1] = ReadMail(index)
	end
	char.mail = mails
	char.mailUpdated = time()
end

-- Mail that has not expired yet. After that date the game has returned or deleted it.
local function Waiting(char)
	local mails = {}
	if type(char.mail) == "table" then
		for i = 1, #char.mail do
			if char.mail[i].expires > time() then
				mails[#mails + 1] = char.mail[i]
			end
		end
	end
	return mails
end

-- Items waiting in one character's mailbox, as itemID -> count.
function AltMail:Items(char)
	local counts = {}
	for _, mail in ipairs(Waiting(char)) do
		for itemID, count in pairs(mail.items) do
			counts[itemID] = (counts[itemID] or 0) + count
		end
	end
	return counts
end

-- Mail count, item count, copper, and when the first of it expires. With a limit, only mail
-- expiring within that many seconds is counted.
local function Totals(char, limit)
	local count, items, copper, soonest = 0, 0, 0, nil
	for _, mail in ipairs(Waiting(char)) do
		if not limit or mail.expires - time() <= limit then
			count = count + 1
			copper = copper + (mail.money or 0)
			for _, amount in pairs(mail.items) do
				items = items + amount
			end
			if not soonest or mail.expires < soonest then
				soonest = mail.expires
			end
		end
	end
	return count, items, copper, soonest
end

local function TimeLeft(expires)
	local left = expires - time()
	if left < DAY then
		return "in less than a day"
	end
	local days = math.floor(left / DAY)
	return "in " .. days .. (days == 1 and " day" or " days")
end

local function Contents(items, copper)
	local parts = {}
	if items > 0 then
		parts[#parts + 1] = items .. (items == 1 and " item" or " items")
	end
	if copper > 0 then
		parts[#parts + 1] = ns:CoinText(copper)
	end
	return table.concat(parts, " and ")
end

local function EachMailbox(limit, fn)
	local global = ns:AccountData()
	for _, key in ipairs(ns.Characters:Keys()) do
		local char = global.chars[key]
		local count, items, copper, soonest = Totals(char, limit)
		if count > 0 then
			fn(ns:ColoredName(key, char.class), items, copper, soonest)
		end
	end
end

function AltMail:WarningLines()
	local lines = {}
	EachMailbox(WARN_DAYS * DAY, function(name, items, copper, soonest)
		lines[#lines + 1] = "Mail for " .. name .. " expires " .. TimeLeft(soonest) .. ": " .. Contents(items, copper) .. "."
	end)
	return lines
end

function AltMail:ReportLines()
	local lines = {}
	EachMailbox(nil, function(name, items, copper, soonest)
		lines[#lines + 1] = "  " .. name .. ": " .. Contents(items, copper) .. ", first expires " .. TimeLeft(soonest)
	end)
	if #lines == 0 then
		return { "No mail waiting that Zephyr has seen. Open the mailbox once on each character." }
	end
	table.insert(lines, 1, "Waiting in mailboxes, as of each character's last visit:")
	return lines
end

ns:RegisterModule({
	key = "altmail",
	name = "Alt mail",
	desc = "Remembers what is waiting in each character's mailbox, and warns you at login before it expires.",
	never = "Only knows a mailbox as of the last time that character opened it. COD mail is not counted.",
	default = true,
	options = {
		{ key = "warn", name = "Warn at login 3 days before mail expires", default = true },
	},
	commands = {
		mailbox = function()
			ns:PrintLines(AltMail:ReportLines())
		end,
	},
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("MAIL_SHOW")
		frame:RegisterEvent("MAIL_CLOSED")
		frame:RegisterEvent("MAIL_INBOX_UPDATE")
		frame:SetScript("OnEvent", function(_, event)
			if event == "MAIL_SHOW" then
				open = true
			elseif event == "MAIL_CLOSED" then
				open = false
			elseif ns:ModuleOn("altmail") then
				AltMail:Scan()
			end
		end)
		C_Timer.After(LOGIN_DELAY, function()
			if ns:ModuleOn("altmail") and ns:ModuleOption("altmail", "warn") then
				local lines = AltMail:WarningLines()
				for i = 1, #lines do
					ns:Say("mail", lines[i])
				end
			end
		end)
	end,
})
