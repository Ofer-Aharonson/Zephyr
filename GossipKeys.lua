local _, ns = ...

-- Number keys pick a line in an NPC's gossip window or a quest giver's quest list.
-- Every pick is the player's own key press on a window they opened. Nothing is picked on a timer
-- or an event; the timer below only draws the numbers. Out of combat only.

local Keys = {}
ns.GossipKeys = Keys

local KEY_INDEX = {}
for i = 1, 9 do
	KEY_INDEX[tostring(i)] = i
	KEY_INDEX["NUMPAD" .. i] = i
end

-- Buttons we have numbered, and the text each had before.
local labeled = setmetatable({}, { __mode = "k" })

local function Enabled()
	return ns.db and ns.db.gossip and ns.db.gossip.keys
end

local function GossipUp()
	return GossipFrame and GossipFrame.IsShown and GossipFrame:IsShown()
end

local function GreetingUp()
	return QuestFrame and QuestFrame.IsShown and QuestFrame:IsShown()
		and QuestFrameGreetingPanel and QuestFrameGreetingPanel:IsShown()
end

local function Add(list, button)
	if type(button) == "table" and button.IsObjectType and button:IsObjectType("Button")
		and button:IsVisible() and button:IsEnabled() and button:GetTop() then
		list[#list + 1] = button
	end
end

local function AddNamed(list, prefix)
	for i = 1, 40 do
		local button = _G[prefix .. i]
		if not button then
			break
		end
		Add(list, button)
	end
end

local function ByTop(a, b)
	return a:GetTop() > b:GetTop()
end

-- The clickable lines on screen, top to bottom. The window layout is Blizzard UI code and differs
-- between clients, so both the scroll-list and the named-button layouts are tried.
local function CollectButtons()
	local list = {}
	local layout = "no window"
	if GossipUp() then
		local panel = GossipFrame.GreetingPanel
		local box = panel and panel.ScrollBox
		if box and box.ForEachFrame then
			layout = "gossip scroll list"
			box:ForEachFrame(function(button)
				Add(list, button)
			end)
		else
			layout = "gossip named buttons"
			AddNamed(list, "GossipTitleButton")
		end
	elseif GreetingUp() then
		local pool = QuestFrameGreetingPanel.titleButtonPool
		if pool and pool.EnumerateActive then
			layout = "quest button pool"
			for button in pool:EnumerateActive() do
				Add(list, button)
			end
		else
			layout = "quest named buttons"
			AddNamed(list, "QuestTitleButton")
		end
	end
	table.sort(list, ByTop)
	return list, layout
end

local lastError

local function Buttons()
	local ok, list, layout = pcall(CollectButtons)
	if ok and type(list) == "table" then
		return list, layout
	end
	lastError = tostring(list)
	return {}, "lookup failed"
end

local function GossipTable(getter)
	if not getter then
		return {}
	end
	local ok, result = pcall(getter)
	if ok and type(result) == "table" then
		return result
	end
	return {}
end

local function ByOrder(a, b)
	return (a.orderIndex or 0) < (b.orderIndex or 0)
end

-- Used only when the buttons could not be found: the same order the windows list their lines in.
local function SelectByAPI(index)
	if GossipUp() and C_GossipInfo then
		local available = GossipTable(C_GossipInfo.GetAvailableQuests)
		if index <= #available then
			C_GossipInfo.SelectAvailableQuest(available[index].questID)
			return true
		end
		index = index - #available
		local active = GossipTable(C_GossipInfo.GetActiveQuests)
		if index <= #active then
			C_GossipInfo.SelectActiveQuest(active[index].questID)
			return true
		end
		index = index - #active
		local options = GossipTable(C_GossipInfo.GetOptions)
		table.sort(options, ByOrder)
		local option = options[index]
		if option and option.gossipOptionID then
			C_GossipInfo.SelectOption(option.gossipOptionID)
			return true
		end
		return false
	end
	if GreetingUp() and GetNumActiveQuests and GetNumAvailableQuests then
		local active = GetNumActiveQuests() or 0
		if index <= active then
			SelectActiveQuest(index)
			return true
		end
		index = index - active
		if index <= (GetNumAvailableQuests() or 0) then
			SelectAvailableQuest(index)
			return true
		end
	end
	return false
end

local function Press(index)
	local buttons = Buttons()
	if #buttons > 0 then
		local button = buttons[index]
		if not button then
			return false
		end
		ns:Debug("key " .. index .. ": " .. tostring(button.GetText and button:GetText()))
		button:Click()
		return true
	end
	ns:Debug("key " .. index .. ": buttons not found, picking by order")
	return SelectByAPI(index)
end

-- Writes "1. ", "2. " in front of each line so the key to press is visible.
local function LabelButtons()
	local buttons = Buttons()
	for index = 1, math.min(#buttons, 9) do
		local button = buttons[index]
		if button.GetText and button.SetText then
			local text = button:GetText()
			local state = labeled[button]
			if type(text) == "string" and text ~= "" and not (state and state.shown == text) then
				local shown = index .. ". " .. text
				button:SetText(shown)
				labeled[button] = { shown = shown }
				if button.Resize then
					button:Resize()
				end
			end
		end
	end
end

-- /zephyr keycheck: what the shortcut sees right now, for when it does not work.
function Keys:Report()
	local lines = {}
	lines[#lines + 1] = "keys " .. (Enabled() and "on" or "off (turn on with /zephyr keys)")
		.. "  combat " .. (InCombatLockdown() and "yes" or "no")
		.. "  started " .. (self.catcher and "yes" or "no")
	local buttons, layout = Buttons()
	lines[#lines + 1] = "window: " .. tostring(layout) .. "  lines found: " .. #buttons
	for index = 1, math.min(#buttons, 9) do
		local button = buttons[index]
		lines[#lines + 1] = "  " .. index .. ": " .. tostring(button.GetText and button:GetText())
	end
	if lastError then
		lines[#lines + 1] = "last error: " .. lastError
	end
	return lines
end

function Keys:Start()
	local catcher = CreateFrame("Frame", nil, UIParent)
	catcher:Hide()
	catcher:SetFrameStrata("DIALOG")
	catcher:EnableKeyboard(true)
	self.catcher = catcher
	catcher:SetPropagateKeyboardInput(true)

	catcher:SetScript("OnKeyDown", function(frame, key)
		-- Key propagation cannot change in combat; it is always "pass through" by then.
		if InCombatLockdown() then
			return
		end
		local handled = false
		local index = KEY_INDEX[key]
		if index and Enabled() and not IsModifierKeyDown() then
			local ok, result = pcall(Press, index)
			if ok then
				handled = result and true or false
			else
				lastError = tostring(result)
				geterrorhandler()(result)
			end
		end
		frame:SetPropagateKeyboardInput(not handled)
	end)

	local sinceCheck = 0
	catcher:SetScript("OnUpdate", function(frame, elapsed)
		sinceCheck = sinceCheck + elapsed
		if sinceCheck < 0.1 then
			return
		end
		sinceCheck = 0
		if not GossipUp() and not GreetingUp() then
			frame:Hide()
			return
		end
		if Enabled() then
			local ok, err = pcall(LabelButtons)
			if not ok then
				lastError = tostring(err)
			end
		end
	end)

	local events = CreateFrame("Frame")
	events:RegisterEvent("GOSSIP_SHOW")
	events:RegisterEvent("QUEST_GREETING")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			-- Last moment this may be set: make sure no key is held back during the fight.
			catcher:SetPropagateKeyboardInput(true)
			return
		end
		if Enabled() then
			sinceCheck = 0
			catcher:Show()
		end
	end)
end
