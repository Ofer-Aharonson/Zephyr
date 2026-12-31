local _, ns = ...

-- The list of pages in the Zephyr window, and Zephyr's entry in the game's own options, which
-- only holds a button that opens the window. Window.lua draws the window.
--
-- A page is { key, title, build(canvas), refresh(canvas) } plus, when it needs them:
--   section  heading above it in the menu
--   top      pixels above the scrolling part, for controls that stay put
--   live     refresh when bags, money or XP change, or an item name arrives
--   open     open(canvas, ...) runs when the page is opened with arguments
--   hidden   not in the menu; opened by other pages, with Back to return
--   focus    focus(canvas) runs when the player picks the page from the menu

local SettingsUI = { pages = {} }
ns.Settings = SettingsUI

function SettingsUI:AddPage(page)
	self.pages[#self.pages + 1] = page
end

function SettingsUI:GetPage(key)
	for i = 1, #self.pages do
		if self.pages[i].key == key then
			return self.pages[i]
		end
	end
end

function SettingsUI:MenuPages()
	local shown = {}
	for _, page in ipairs(self.pages) do
		if not page.hidden then
			shown[#shown + 1] = page
		end
	end
	return shown
end

local function OptionsPage()
	local frame = CreateFrame("Frame")
	frame.name = "Zephyr"
	frame:Hide()
	local text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetPoint("TOPLEFT", 16, -20)
	text:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
	text:SetJustifyH("LEFT")
	text:SetText("Zephyr has its own window. You can also type /zephyr or click the minimap button.")
	local button = ns.UI.Button(frame, "Open Zephyr", 140)
	button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
	button:SetScript("OnClick", function()
		SettingsUI:Open()
	end)
	frame.openButton = button
	return frame
end

function SettingsUI:Start()
	if self.optionsPage then
		return
	end
	self.optionsPage = OptionsPage()
	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local category = Settings.RegisterCanvasLayoutCategory(self.optionsPage, "Zephyr")
		Settings.RegisterAddOnCategory(category)
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(self.optionsPage)
	end
end
