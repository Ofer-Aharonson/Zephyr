-- A small fake of the WoW client, enough to load every addon file and exercise its rules.
-- World.new() wipes the globals from the previous test, installs fresh stubs, loads the files
-- listed in Zephyr.toc and returns the world. Fixture data (items, bags, mail) lives on the world.

local World = {}

local pristine = {}
for key in pairs(_G) do
	pristine[key] = true
end

-- Frames ---------------------------------------------------------------------------------

-- Any method a test does not care about still has to exist. Create* returns another frame,
-- Get* returns 0, Is* returns false, everything else does nothing.
local function NewFrame(world, name, parent)
	local frame = { scripts = {}, events = {}, shown = true, name = name, parent = parent, text = "" }
	local methods = {}
	function methods:RegisterEvent(event)
		self.events[event] = true
	end
	function methods:UnregisterEvent(event)
		self.events[event] = nil
	end
	function methods:SetScript(kind, fn)
		self.scripts[kind] = fn
	end
	function methods:GetScript(kind)
		return self.scripts[kind]
	end
	function methods:HookScript(kind, fn)
		local old = self.scripts[kind]
		self.scripts[kind] = function(...)
			if old then
				old(...)
			end
			fn(...)
		end
	end
	function methods:Show()
		self.shown = true
	end
	function methods:Hide()
		self.shown = false
	end
	function methods:IsShown()
		return self.shown
	end
	function methods:SetShown(shown)
		self.shown = shown and true or false
	end
	function methods:SetText(text)
		self.text = text
	end
	function methods:GetText()
		return self.text
	end
	function methods:SetEnabled(on)
		self.enabled = on and true or false
	end
	function methods:IsEnabled()
		return self.enabled ~= false
	end
	function methods:GetName()
		return self.name
	end
	function methods:GetParent()
		return self.parent
	end
	function methods:SetPoint(...)
		self.point = { ... }
	end
	function methods:SetChecked(checked)
		self.checked = checked and true or false
	end
	function methods:GetChecked()
		return self.checked or false
	end
	function methods:GetFontString()
		return nil
	end
	function methods:GetPoint()
		return nil
	end
	function methods:Click()
		if self.scripts.OnClick then
			self.scripts.OnClick(self, "LeftButton")
		end
	end
	-- The game's dropdown: the generator describes the menu, MenuLines and Pick read and use it.
	function methods:SetupMenu(generator)
		self.menuGenerator = generator
	end
	function methods:MenuLines()
		local lines = {}
		self.menuGenerator(self, {
			SetScrollMode = function() end,
			CreateTitle = function(_, text)
				lines[#lines + 1] = { text = text }
			end,
			CreateRadio = function(_, text, isSelected, setSelected, key)
				lines[#lines + 1] = { text = text, key = key, selected = isSelected(key), pick = setSelected }
			end,
		})
		return lines
	end
	function methods:HasLine(text)
		for _, line in ipairs(self:MenuLines()) do
			if line.text == text then
				return line
			end
		end
	end
	function methods:Pick(text)
		local line = self:HasLine(text)
		assert(line and line.pick, "no menu line called " .. text)
		line.pick(line.key)
	end
	function methods:AddMessage(message)
		world.chat[#world.chat + 1] = tostring(message)
	end
	function methods:AddLine(text)
		world.tooltip[#world.tooltip + 1] = tostring(text)
	end
	function methods:AddDoubleLine(left, right)
		world.tooltip[#world.tooltip + 1] = tostring(left) .. " | " .. tostring(right)
	end
	setmetatable(frame, { __index = function(_, key)
		if methods[key] then
			return methods[key]
		end
		if type(key) ~= "string" then
			return nil
		end
		if key:find("^Create") then
			return function(self)
				return NewFrame(world, nil, self)
			end
		end
		if key:find("^Get") then
			return function()
				return 0
			end
		end
		if key:find("^Is") or key:find("^Has") then
			return function()
				return false
			end
		end
		-- Anything else capitalized may be a method (SetPoint) or a child region (Text):
		-- hand back a frame that can also be called, and keep it so it stays the same object.
		if key:find("^[A-Z]") and not key:find("^Zephyr") then
			local child = NewFrame(world, nil, frame)
			rawset(frame, key, child)
			return child
		end
		return nil
	end, __call = function() end })
	world.frames[#world.frames + 1] = frame
	return frame
end

-- Items and bags -------------------------------------------------------------------------

local function Link(world, itemID)
	local item = world.items[itemID] or {}
	return "|cffffffff|Hitem:" .. itemID .. "::::::::|h[" .. (item.name or ("item " .. itemID)) .. "]|h|r"
end

local function FreeSlot(world, bagIDs)
	for _, bag in ipairs(bagIDs) do
		local data = world.bags[bag]
		if data then
			for slot = 1, data.size do
				if not data.slots[slot] then
					return bag, slot
				end
			end
		end
	end
end

local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10 }

local function InstallItems(world, G)
	G.C_Item = {
		GetItemInfo = function(arg)
			local itemID = type(arg) == "number" and arg or tonumber(tostring(arg):match("item:(%d+)"))
			local item = itemID and world.items[itemID]
			if not item then
				return nil
			end
			return item.name, Link(world, itemID), item.quality or 1, 1, 1, "Type", "Sub", item.stack or 20, "", 134400,
				item.price or 0, item.classID or 15, 0
		end,
		GetItemInfoInstant = function(arg)
			local itemID = type(arg) == "number" and arg or tonumber(tostring(arg):match("item:(%d+)"))
			local item = itemID and world.items[itemID]
			if not item then
				return nil
			end
			return itemID, "Type", "Sub", "", 134400, item.classID or 15, 0
		end,
		GetItemIconByID = function()
			return 134400
		end,
		RequestLoadItemDataByID = function() end,
	}
	G.C_Container = {
		GetContainerNumSlots = function(bag)
			return world.bags[bag] and world.bags[bag].size or 0
		end,
		GetContainerNumFreeSlots = function(bag)
			local data = world.bags[bag]
			local free = 0
			if data then
				for slot = 1, data.size do
					if not data.slots[slot] then
						free = free + 1
					end
				end
			end
			return free, 0
		end,
		GetContainerItemInfo = function(bag, slot)
			local data = world.bags[bag]
			local stack = data and data.slots[slot]
			if not stack then
				return nil
			end
			local item = world.items[stack.id] or {}
			return {
				itemID = stack.id,
				stackCount = stack.count,
				quality = item.quality or 1,
				hyperlink = Link(world, stack.id),
				isLocked = false,
				hasNoValue = (item.price or 0) <= 0,
			}
		end,
		GetContainerItemLink = function(bag, slot)
			local data = world.bags[bag]
			local stack = data and data.slots[slot]
			return stack and Link(world, stack.id) or nil
		end,
		GetContainerItemID = function(bag, slot)
			local data = world.bags[bag]
			local stack = data and data.slots[slot]
			return stack and stack.id or nil
		end,
		UseContainerItem = function(bag, slot)
			local data = world.bags[bag]
			local stack = data and data.slots[slot]
			if not stack then
				return
			end
			if world.merchant then
				if world.refuses[stack.id] then
					world:fire("UI_ERROR_MESSAGE", 0, ERR_VENDOR_DOESNT_BUY)
					return
				end
				local item = world.items[stack.id] or {}
				world.money = world.money + (item.price or 0) * stack.count
				data.slots[slot] = nil
				world.log[#world.log + 1] = "sell:" .. stack.id
				world:fire("PLAYER_MONEY")
			elseif world.bankOpen then
				local toBank = bag >= 0 and bag <= 4
				local destBag, destSlot = FreeSlot(world, toBank and BANK or BAGS)
				if not destBag then
					world:fire("UI_ERROR_MESSAGE", 0, ERR_INV_FULL)
					return
				end
				world.bags[destBag].slots[destSlot] = stack
				data.slots[slot] = nil
				world.log[#world.log + 1] = (toBank and "deposit:" or "withdraw:") .. stack.id
			end
		end,
	}
end

-- Merchant, mail, quests ----------------------------------------------------------------

local function InstallMerchant(world, G)
	G.GetMerchantNumItems = function()
		return world.merchant and #world.merchant.items or 0
	end
	G.GetMerchantItemID = function(index)
		local entry = world.merchant and world.merchant.items[index]
		return entry and entry.id or nil
	end
	G.GetMerchantItemInfo = function(index)
		local entry = world.merchant and world.merchant.items[index]
		if not entry then
			return nil
		end
		local item = world.items[entry.id] or {}
		return item.name, 134400, entry.price, entry.stack or 1, entry.available or -1, true, true, entry.extended or false
	end
	G.BuyMerchantItem = function(index, batches)
		local entry = world.merchant and world.merchant.items[index]
		if not entry then
			return
		end
		batches = batches or 1
		world.log[#world.log + 1] = "buy:" .. entry.id .. ":" .. batches
		if world.buyFails then
			return
		end
		world.money = world.money - entry.price * batches
		world:give(entry.id, (entry.stack or 1) * batches)
	end
	G.CanMerchantRepair = function()
		return world.merchant and world.merchant.canRepair or false
	end
	G.GetRepairAllCost = function()
		local cost = world.merchant and world.merchant.repairCost or 0
		return cost, cost > 0
	end
	G.RepairAllItems = function()
		world.money = world.money - (world.merchant.repairCost or 0)
		world.merchant.repairCost = 0
		world.log[#world.log + 1] = "repair"
	end
	G.GetInventoryItemDurability = function(slot)
		local entry = world.durability[slot]
		if entry then
			return entry[1], entry[2]
		end
	end
end

local function CleanMail(world, index)
	local mail = world.inbox[index]
	if mail and (mail.money or 0) <= 0 and next(mail.items or {}) == nil and not mail.keep then
		table.remove(world.inbox, index)
	end
end

local function InstallMail(world, G)
	G.ATTACHMENTS_MAX_RECEIVE = 16
	G.GetInboxNumItems = function()
		return #world.inbox, #world.inbox
	end
	G.GetInboxHeaderInfo = function(index)
		local mail = world.inbox[index]
		if not mail then
			return nil
		end
		local count = 0
		for _ in pairs(mail.items or {}) do
			count = count + 1
		end
		return nil, nil, mail.sender or "Sender", mail.subject or "Subject", mail.money or 0, mail.cod or 0,
			mail.daysLeft or 30, count > 0 and count or nil, false, false, false, false, mail.isGM or false
	end
	G.GetInboxItem = function(index, attach)
		local mail = world.inbox[index]
		local entry = mail and mail.items and mail.items[attach]
		if not entry then
			return nil
		end
		local item = world.items[entry.id] or {}
		return item.name or ("item " .. entry.id), entry.id, 134400, entry.count or 1, item.quality or 1, true
	end
	G.TakeInboxMoney = function(index)
		local mail = world.inbox[index]
		if not mail then
			return
		end
		world.money = world.money + (mail.money or 0)
		mail.money = 0
		CleanMail(world, index)
		world:fire("MAIL_INBOX_UPDATE")
	end
	G.TakeInboxItem = function(index, attach)
		local mail = world.inbox[index]
		local entry = mail and mail.items and mail.items[attach]
		if not entry then
			return
		end
		if entry.unique then
			world:fire("UI_ERROR_MESSAGE", 0, ERR_ITEM_MAX_COUNT)
			return
		end
		if not FreeSlot(world, BAGS) then
			world:fire("UI_ERROR_MESSAGE", 0, ERR_INV_FULL)
			return
		end
		world:give(entry.id, entry.count or 1)
		mail.items[attach] = nil
		CleanMail(world, index)
		world:fire("MAIL_INBOX_UPDATE")
	end
	G.CheckInbox = function() end
end

local function InstallQuest(world, G)
	local function List(kind)
		local quest = world.quest or {}
		return (kind == "required" and quest.required) or (kind == "choice" and quest.choices) or {}
	end
	G.GetQuestMoneyToGet = function()
		return world.quest and world.quest.moneyToGet or 0
	end
	G.GetNumQuestItems = function()
		return #List("required")
	end
	G.GetNumQuestChoices = function()
		return #List("choice")
	end
	G.GetQuestItemInfo = function(kind, index)
		local entry = List(kind)[index]
		if not entry then
			return nil
		end
		local item = world.items[entry.id] or {}
		return item.name, 134400, entry.count or 1, item.quality or 1, true, entry.id
	end
	G.GetQuestItemLink = function(kind, index)
		local entry = List(kind)[index]
		return entry and Link(world, entry.id) or nil
	end
	G.IsQuestCompletable = function()
		return world.quest and world.quest.completable ~= false
	end
	G.CompleteQuest = function()
		world.log[#world.log + 1] = "continue"
	end
	G.GetQuestReward = function(choice)
		world.log[#world.log + 1] = "reward:" .. tostring(choice or 0)
	end
	G.GetTitleText = function()
		return world.quest and world.quest.title or "A quest"
	end
end

-- Everything else ------------------------------------------------------------------------

local function InstallBasics(world, G)
	G.strtrim = function(text)
		return (text:gsub("^%s+", ""):gsub("%s+$", ""))
	end
	G.strlenutf8 = function(text)
		return #text
	end
	G.wipe = function(tbl)
		for key in pairs(tbl) do
			tbl[key] = nil
		end
		return tbl
	end
	G.format = string.format
	G.tinsert = table.insert
	G.date = function(fmt, stamp)
		return os.date(fmt, stamp or math.floor(world.now))
	end
	G.time = function()
		return math.floor(world.now)
	end
	G.GetTime = function()
		return world.now
	end
	G.bit = { band = function(a, b)
		local result, value = 0, 1
		while a > 0 and b > 0 do
			if a % 2 == 1 and b % 2 == 1 then
				result = result + value
			end
			a, b, value = math.floor(a / 2), math.floor(b / 2), value * 2
		end
		return result
	end }
	G.C_Timer = { After = function(delay, fn)
		world.seq = world.seq + 1
		world.timers[#world.timers + 1] = { at = world.now + (delay or 0), fn = fn, seq = world.seq }
	end }
	G.CreateFrame = function(_, name, parent)
		local frame = NewFrame(world, name, parent)
		if name then
			_G[name] = frame
		end
		return frame
	end
	G.UIParent = NewFrame(world, "UIParent")
	G.Minimap = NewFrame(world, "Minimap")
	G.GetCursorInfo = function()
		if world.cursor then
			return "item", world.cursor, Link(world, world.cursor)
		end
	end
	G.ClearCursor = function()
		world.cursor = nil
	end
	G.DEFAULT_CHAT_FRAME = NewFrame(world, "ChatFrame1")
	G.GameTooltip = NewFrame(world, "GameTooltip")
	G.UIErrorsFrame = NewFrame(world, "UIErrorsFrame")
	G.UISpecialFrames = {}
	G.SlashCmdList = {}
	G.StaticPopupDialogs = {}
	G.StaticPopup_Show = function(which, ...)
		local dialog = { which = which, args = { ... } }
		world.popups[#world.popups + 1] = dialog
		return dialog
	end
	G.hooksecurefunc = function(a, b, c)
		local owner, name, fn = _G, a, b
		if type(a) == "table" then
			owner, name, fn = a, b, c
		end
		local old = owner[name]
		if type(old) ~= "function" then
			return
		end
		owner[name] = function(...)
			local results = { old(...) }
			fn(...)
			return unpack(results)
		end
	end
	G.geterrorhandler = function()
		return function(err)
			error(err, 0)
		end
	end
	G.Enum = { ItemQuality = { Poor = 0 }, ItemClass = { Tradegoods = 7, Questitem = 12 } }
	G.BANK_CONTAINER = -1
	G.NUM_BAG_SLOTS = 4
	G.NUM_BANKBAGSLOTS = 6
	G.RAID_CLASS_COLORS = { MAGE = { colorStr = "ff69ccf0" } }
	G.YES, G.NO, G.CANCEL = "Yes", "No", "Cancel"
	G.UNKNOWNOBJECT = "Unknown"
	G.ERR_INV_FULL = "Inventory is full."
	G.ERR_ITEM_MAX_COUNT = "You can't carry any more of those items."
	G.ERR_VENDOR_DOESNT_BUY = "The merchant doesn't want that item."
	G.ERR_TOO_MUCH_GOLD = "At gold limit."
	G.GetMoney = function()
		return world.money
	end
	G.GetBuildInfo = function()
		return "1.16.0", "60000", "Jan 1 2026", 16001
	end
	G.GetLocale = function()
		return "enUS"
	end
	G.GetRealmName = function()
		return "TestRealm"
	end
	G.IsLoggedIn = function()
		return true
	end
	G.UnitName = function()
		return world.playerName
	end
	G.UnitClass = function()
		return "Mage", "MAGE"
	end
	G.UnitLevel = function()
		return world.level
	end
	G.UnitXP = function()
		return world.xp
	end
	G.UnitXPMax = function()
		return world.xpMax
	end
	G.UnitIsAFK = function()
		return world.afk
	end
	G.IsControlKeyDown = function()
		return world.control or false
	end
	G.IsShiftKeyDown = function()
		return world.shift
	end
	G.IsModifiedClick = function()
		return false
	end
	G.GetCVarBool = function()
		return false
	end
	G.IsInGroup = function()
		return false
	end
	G.InCombatLockdown = function()
		return false
	end
	G.C_AddOns = { GetAddOnMetadata = function()
		return "@project-version@"
	end }
end

-- The world ------------------------------------------------------------------------------

local function TocFiles(root)
	local files = {}
	for line in io.lines(root .. "Zephyr.toc") do
		line = line:gsub("\r", "")
		if line ~= "" and not line:find("^#") then
			files[#files + 1] = (line:gsub("\\", "/"))
		end
	end
	return files
end

local methods = {}

function methods:fire(event, ...)
	local frames = {}
	for i = 1, #self.frames do
		frames[i] = self.frames[i]
	end
	for i = 1, #frames do
		local frame = frames[i]
		if frame.events[event] and frame.scripts.OnEvent then
			frame.scripts.OnEvent(frame, event, ...)
		end
	end
end

-- Moves the clock forward, running timers in the order they fall due.
function methods:advance(seconds)
	local target = self.now + (seconds or 0)
	while true do
		local best
		for i = 1, #self.timers do
			local timer = self.timers[i]
			if timer.at <= target and (not best or timer.at < self.timers[best].at
				or (timer.at == self.timers[best].at and timer.seq < self.timers[best].seq)) then
				best = i
			end
		end
		if not best then
			break
		end
		local timer = table.remove(self.timers, best)
		if timer.at > self.now then
			self.now = timer.at
		end
		timer.fn()
	end
	self.now = target
end

function methods:give(itemID, count, bank)
	local bag, slot = FreeSlot(self, bank and BANK or BAGS)
	assert(bag, "no free slot in the fake bags")
	self.bags[bag].slots[slot] = { id = itemID, count = count or 1 }
end

function methods:count(itemID, bank)
	local total = 0
	for _, bag in ipairs(bank and BANK or BAGS) do
		for _, stack in pairs(self.bags[bag].slots) do
			if stack.id == itemID then
				total = total + stack.count
			end
		end
	end
	return total
end

function methods:login()
	self:fire("PLAYER_LOGIN")
	self:fire("PLAYER_ENTERING_WORLD")
	self:advance(1)
end

function methods:openMerchant(merchant)
	self.merchant = merchant or {}
	self.merchant.items = self.merchant.items or {}
	self:fire("MERCHANT_SHOW")
	self:advance(5)
end

function methods:closeMerchant()
	self.merchant = nil
	self:fire("MERCHANT_CLOSED")
end

function methods:openMail(inbox)
	self.inbox = inbox or self.inbox
	self:fire("MAIL_SHOW")
	self:fire("MAIL_INBOX_UPDATE")
	self:advance(10)
end

function methods:closeMail()
	self:fire("MAIL_CLOSED")
end

function methods:openBank()
	self.bankOpen = true
	_G.BankFrame = _G.BankFrame or NewFrame(self, "BankFrame")
	_G.BankFrame:Show()
	self:fire("BANKFRAME_OPENED")
end

function methods:slash(message)
	SlashCmdList.ZEPHYR(message)
end

-- True when any chat line contains the text.
function methods:said(text)
	for i = 1, #self.chat do
		if self.chat[i]:find(text, 1, true) then
			return true
		end
	end
	return false
end

function methods:logged(text)
	for i = 1, #self.log do
		if self.log[i] == text then
			return i
		end
	end
	return nil
end

-- options: saved (ZephyrProfilesDB to start from), root (repo folder, with trailing slash).
function World.new(options)
	options = options or {}
	for key in pairs(_G) do
		if not pristine[key] then
			_G[key] = nil
		end
	end
	local world = setmetatable({
		now = 1700000000,
		seq = 0,
		timers = {},
		frames = {},
		chat = {},
		tooltip = {},
		log = {},
		popups = {},
		items = {},
		refuses = {},
		durability = {},
		inbox = {},
		money = 0,
		level = 10,
		xp = 0,
		xpMax = 1000,
		playerName = "Tester",
		bags = { [-1] = { size = 24, slots = {} }, [0] = { size = 16, slots = {} } },
	}, { __index = methods })
	for bag = 1, 10 do
		world.bags[bag] = { size = 0, slots = {} }
	end
	InstallBasics(world, _G)
	InstallItems(world, _G)
	InstallMerchant(world, _G)
	InstallMail(world, _G)
	InstallQuest(world, _G)
	_G.ZephyrProfilesDB = options.saved

	local root = options.root or World.root or ""
	local ns = {}
	for _, file in ipairs(TocFiles(root)) do
		local chunk, err = loadfile(root .. file)
		if not chunk then
			error("cannot load " .. file .. ": " .. tostring(err), 0)
		end
		chunk("Zephyr", ns)
	end
	world.ns = ns
	return world
end

return World
