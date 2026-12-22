local _, ns = ...

-- Empties the mailbox: gold first, then attachments, one take at a time from the last mail to
-- the first. COD and GM mail are never touched. When something has to stay, it says why.

local Mail = {}
ns.Mail = Mail

local TAKE_DELAY = 0.15
local MAX_REPEATS = 2

local busy = false
local open = false
local halted = false
-- Bags are full: items stay, gold is still taken.
local bagsFull = false
-- Items this character cannot carry more of. Keyed by item, because mail positions shift.
local blocked = {}
-- The attachment asked for last, until the next take or an error about it.
local pending
local lastTake
local repeats = 0
local takenCopper = 0
local takenItems = 0
local countedTake = {}

local function ResetVisit()
	takenCopper = 0
	takenItems = 0
	wipe(countedTake)
	wipe(blocked)
	bagsFull = false
	pending = nil
end

local function RememberTake(key)
	if key == lastTake then
		repeats = repeats + 1
		if repeats >= MAX_REPEATS then
			halted = true
			ns:Say("mail", "Stopped: the mailbox is not answering. Close it and open it again for the rest.")
			return false
		end
	else
		lastTake = key
		repeats = 0
	end
	return true
end

local function TakeGold(index, money)
	local key = "gold:" .. index
	if not RememberTake(key) then
		return
	end
	if not countedTake[key] then
		countedTake[key] = true
		takenCopper = takenCopper + (tonumber(money) or 0)
	end
	pending = nil
	ns:Debug("mail take gold #" .. index)
	TakeInboxMoney(index)
end

local function TakeItem(index, attach, item, count)
	local key = "item:" .. index .. ":" .. attach
	if not RememberTake(key) then
		return
	end
	local amount = 0
	if not countedTake[key] then
		countedTake[key] = true
		amount = math.max(tonumber(count) or 1, 1)
		takenItems = takenItems + amount
	end
	pending = { item = item, amount = amount, key = key }
	ns:Debug("mail take item #" .. index .. ":" .. attach)
	TakeInboxItem(index, attach)
end

-- Takes the first allowed attachment of one mail. Returns true when it asked for one.
local function TakeFromMail(index)
	for attach = ATTACHMENTS_MAX_RECEIVE or 16, 1, -1 do
		local name, itemID, _, count = GetInboxItem(index, attach)
		local item = itemID or name
		if name and not blocked[item] then
			TakeItem(index, attach, item, count)
			return true
		end
	end
	return false
end

local function ProcessInbox()
	if not open or halted or not ns.db.mail.enabled or ns:HoldSkip() then
		return
	end
	for index = GetInboxNumItems() or 0, 1, -1 do
		local _, _, _, _, money, cod, _, hasItem, _, _, _, _, isGM = GetInboxHeaderInfo(index)
		if (cod or 0) > 0 then
			ns:Debug("mail skip COD #" .. index)
		elseif not isGM then
			if money and money > 0 then
				TakeGold(index, money)
				return
			end
			if hasItem and not bagsFull and TakeFromMail(index) then
				return
			end
		end
	end
end

local function Kick()
	if busy or not open then
		return
	end
	busy = true
	C_Timer.After(TAKE_DELAY, function()
		busy = false
		ProcessInbox()
	end)
end

-- The game refused the attachment we just asked for: leave it, say why, and carry on.
local function OnTakeRefused(message)
	local full = message == ERR_INV_FULL
	if not open or not pending or not (full or message == ERR_ITEM_MAX_COUNT) then
		return
	end
	takenItems = takenItems - pending.amount
	countedTake[pending.key] = nil
	if full then
		if not bagsFull then
			ns:Say("mail", "Your bags are full. The other items stay in the mailbox.")
		end
		bagsFull = true
	else
		if not blocked[pending.item] then
			local label = type(pending.item) == "number" and ns:ItemLabel(pending.item) or pending.item
			ns:Say("mail", "Left " .. label .. " in the mailbox: you can't carry any more of it.")
		end
		blocked[pending.item] = true
	end
	pending = nil
	Kick()
end

local function OnOpened(isMailShow)
	if not open or isMailShow then
		ResetVisit()
	end
	open = true
	halted = false
	lastTake = nil
	repeats = 0
	if CheckInbox then
		CheckInbox()
	end
	ns:Debug("mailbox opened")
	Kick()
end

local function OnClosed()
	open = false
	if (takenCopper > 0 or takenItems > 0) and ns.Stats then
		ns.Stats:Record("mail", { copper = takenCopper, items = takenItems })
		local summary = ns.Stats:Summary("mail")
		if summary then
			ns:Say("mail", summary)
		end
	end
	ResetVisit()
end

function Mail:Start()
	local mailType = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("MAIL_SHOW")
	frame:RegisterEvent("MAIL_CLOSED")
	frame:RegisterEvent("MAIL_INBOX_UPDATE")
	frame:RegisterEvent("UI_ERROR_MESSAGE")
	if mailType then
		frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
	frame:SetScript("OnEvent", function(_, event, arg1, arg2)
		if event == "UI_ERROR_MESSAGE" then
			OnTakeRefused(arg2)
		elseif event == "MAIL_SHOW" then
			OnOpened(true)
		elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
			if arg1 == mailType then
				OnOpened(false)
			end
		elseif event == "MAIL_CLOSED" then
			OnClosed()
		elseif event == "MAIL_INBOX_UPDATE" and open then
			Kick()
		end
	end)
end
