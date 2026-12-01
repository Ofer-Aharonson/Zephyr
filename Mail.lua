local _, ns = ...

local Mail = {}
ns.Mail = Mail

local busy = false
local open = false
local halted = false
local lastTake
local repeats = 0
local takenCopper = 0
local takenItems = 0
local countedTake = {}

local function ResetTaken()
	takenCopper = 0
	takenItems = 0
	countedTake = {}
end

local function RememberTake(key)
	if key == lastTake then
		repeats = repeats + 1
		if repeats >= 2 then
			halted = true
			ns:Debug("mail halted: attachment did not move")
			return false
		end
	else
		lastTake = key
		repeats = 0
	end
	return true
end

local function ProcessInbox()
	if not open or halted or not ns.db.mail.enabled or ns:HoldSkip() then
		return
	end

	local num = GetInboxNumItems()
	if not num or num == 0 then
		ns:Debug("mail inbox empty")
		return
	end

	for index = num, 1, -1 do
		local _, _, _, _, money, cod, _, hasItem, _, _, _, _, isGM = GetInboxHeaderInfo(index)
		if not isGM and (not cod or cod == 0) then
			if money and money > 0 then
				local key = "gold:" .. index
				if not RememberTake(key) then
					return
				end
				if not countedTake[key] then
					countedTake[key] = true
					takenCopper = takenCopper + (tonumber(money) or 0)
				end
				ns:Debug("mail take gold #" .. index)
				TakeInboxMoney(index)
				return
			end
			if hasItem then
				for attach = ATTACHMENTS_MAX_RECEIVE or 16, 1, -1 do
					local itemName, _, _, itemCount = GetInboxItem(index, attach)
					if itemName then
						local key = "item:" .. index .. ":" .. attach
						if not RememberTake(key) then
							return
						end
						if not countedTake[key] then
							countedTake[key] = true
							local amount = tonumber(itemCount) or 1
							if amount < 1 then
								amount = 1
							end
							takenItems = takenItems + amount
						end
						ns:Debug("mail take item #" .. index .. ":" .. attach)
						TakeInboxItem(index, attach)
						return
					end
				end
			end
		elseif (cod or 0) > 0 then
			ns:Debug("mail skip COD #" .. index)
		end
	end
end

local function Kick()
	if busy or not open then
		return
	end
	busy = true
	C_Timer.After(0.15, function()
		busy = false
		ProcessInbox()
	end)
end

function Mail:Start()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("MAIL_SHOW")
	frame:RegisterEvent("MAIL_CLOSED")
	frame:RegisterEvent("MAIL_INBOX_UPDATE")
	frame:RegisterEvent("UI_ERROR_MESSAGE")
	if Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo then
		frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
	frame:SetScript("OnEvent", function(_, event, arg1, arg2)
		if event == "UI_ERROR_MESSAGE" then
			if open and (arg2 == ERR_INV_FULL or arg2 == ERR_ITEM_MAX_COUNT) then
				halted = true
				ns:Debug("mail halted: bag full")
			end
			return
		end
		if event == "MAIL_SHOW" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and arg1 == Enum.PlayerInteractionType.MailInfo) then
			if not open or event == "MAIL_SHOW" then
				ResetTaken()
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
		elseif event == "MAIL_CLOSED" then
			open = false
			if (takenCopper > 0 or takenItems > 0) and ns.Stats then
				ns.Stats:Record("mail", { copper = takenCopper, items = takenItems })
				local summary = ns.Stats:Summary("mail")
				if summary then
					ns:Say("mail", summary)
				end
			end
			ResetTaken()
		elseif event == "MAIL_INBOX_UPDATE" and open then
			Kick()
		end
	end)
end
