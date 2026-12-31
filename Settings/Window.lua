local _, ns = ...

-- The Zephyr window: a menu on the left, one page on the right. Built the first time it is
-- opened, and each page the first time it is chosen. Its place is saved for the account.

local SettingsUI = ns.Settings

local WINDOW_NAME = "ZephyrWindow"
local WIDTH, HEIGHT = 840, 600
local MENU_WIDTH = 176
local MENU_ROW = 26
local REFRESH_DELAY = 0.5

local window, current
local refreshPending = false

local function SavePlace()
	local global = ns:AccountData()
	local point, _, relPoint, x, y = window:GetPoint(1)
	if global and point then
		global.window = { point = point, relPoint = relPoint, x = x, y = y }
	end
end

local function RestorePlace()
	local global = ns:AccountData()
	local place = global and global.window
	window:ClearAllPoints()
	if type(place) == "table" and type(place.point) == "string" then
		window:SetPoint(place.point, UIParent, place.relPoint or place.point, place.x or 0, place.y or 0)
	else
		window:SetPoint("CENTER")
	end
end

local function MenuButton(menu, page, y)
	local button = CreateFrame("Button", nil, menu)
	button:SetPoint("TOPLEFT", 6, y)
	button:SetPoint("RIGHT", menu, "RIGHT", -6, 0)
	button:SetHeight(MENU_ROW)
	button.active = button:CreateTexture(nil, "BACKGROUND")
	button.active:SetAllPoints()
	button.active:SetColorTexture(1, 0.75, 0.1, 0.28)
	button.active:Hide()
	local hover = button:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.08)
	button.label = button:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	button.label:SetPoint("LEFT", 10, 0)
	button.label:SetText(page.title)
	button:SetScript("OnClick", function()
		SettingsUI:Select(page.key)
		if page.focus then
			page.focus(page.canvas)
		end
	end)
	return button
end

local function BuildMenu()
	local menu = CreateFrame("Frame", nil, window)
	menu:SetPoint("TOPLEFT", 9, -26)
	menu:SetPoint("BOTTOMLEFT", 9, 8)
	menu:SetWidth(MENU_WIDTH)
	local shade = menu:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetColorTexture(0, 0, 0, 0.55)
	menu.buttons = {}
	local y = -8
	local section
	for _, page in ipairs(SettingsUI:MenuPages()) do
		if page.section and page.section ~= section then
			section = page.section
			local heading = menu:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			heading:SetPoint("TOPLEFT", 16, y - 12)
			heading:SetText(section)
			ns.UI.Ink(heading, "soft")
			y = y - 32
		end
		menu.buttons[page.key] = MenuButton(menu, page, y)
		y = y - MENU_ROW - 2
	end
	return menu
end

-- These events arrive in bursts; refresh once for each burst.
local function QueueRefresh()
	if refreshPending or not window:IsShown() or not current or not current.live then
		return
	end
	refreshPending = true
	C_Timer.After(REFRESH_DELAY, function()
		refreshPending = false
		SettingsUI:Refresh()
	end)
end

local function Build()
	window = CreateFrame("Frame", WINDOW_NAME, UIParent, "DefaultPanelTemplate")
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	-- Below popups (DIALOG), level with the game's options, so its questions show on top.
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:SetTitle("Zephyr")
	ns.UI.MakeMovable(window, SavePlace)
	UISpecialFrames[#UISpecialFrames + 1] = WINDOW_NAME

	local logo = window.TitleContainer:CreateTexture(nil, "OVERLAY")
	logo:SetSize(16, 16)
	logo:SetPoint("LEFT", window, "TOPLEFT", 12, -11)
	logo:SetTexture("Interface\\AddOns\\Zephyr\\Media\\icon")

	local close = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
	close:SetScript("OnClick", function()
		window:Hide()
	end)

	window.menu = BuildMenu()
	window.content = CreateFrame("Frame", nil, window)
	window.content:SetPoint("TOPLEFT", window.menu, "TOPRIGHT", 0, 0)
	window.content:SetPoint("BOTTOMRIGHT", -5, 8)
	local shade = window.content:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetColorTexture(0, 0, 0, 0.35)

	window:RegisterEvent("BAG_UPDATE_DELAYED")
	window:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	window:RegisterEvent("PLAYER_MONEY")
	window:RegisterEvent("PLAYER_XP_UPDATE")
	window:RegisterEvent("BANKFRAME_OPENED")
	window:RegisterEvent("MAIL_INBOX_UPDATE")
	window:RegisterEvent("CHAT_MSG_COMBAT_FACTION_CHANGE")
	window:SetScript("OnEvent", QueueRefresh)
end

-- Shows one page. Anything after the key goes to the page's open function.
function SettingsUI:Select(key, ...)
	local page = self:GetPage(key)
	if not page or not window then
		return
	end
	if page.hidden and not (current and current.hidden) then
		page.from = current and current.key or self.pages[1].key
	end
	if current and current ~= page then
		current.canvas:Hide()
	end
	current = page
	local menuKey = page.hidden and page.from or key
	for buttonKey, button in pairs(window.menu.buttons) do
		button.active:SetShown(buttonKey == menuKey)
		ns.UI.Ink(button.label, buttonKey == menuKey and "gold" or "ink")
	end
	if not page.canvas then
		page.canvas = ns.UI.NewCanvas(window.content, page.top)
		page.build(page.canvas)
	end
	page.canvas:Show()
	if page.open and select("#", ...) > 0 then
		page.open(page.canvas, ...)
	end
	self:Refresh()
end

-- Opens the window on a page, or where it was last time.
function SettingsUI:Open(key, ...)
	if not ns.db then
		return
	end
	if not window then
		Build()
	end
	if not window:IsShown() then
		RestorePlace()
		window:Show()
	end
	window:Raise()
	self:Select(key or (current and (current.from or current.key)) or self.pages[1].key, ...)
end

-- From a page that is not in the menu to the one it was opened from.
function SettingsUI:Back()
	if current and current.from then
		self:Select(current.from)
	end
end

function SettingsUI:Hide()
	if window then
		window:Hide()
	end
end

function SettingsUI:Toggle()
	if window and window:IsShown() then
		self:Hide()
	else
		self:Open()
	end
end

-- Redraws the page on screen. The others catch up when they are chosen.
function SettingsUI:Refresh()
	if window and window:IsShown() and current then
		current.refresh(current.canvas)
	end
end
