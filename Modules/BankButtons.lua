local _, ns = ...

-- The row of Zephyr buttons under the bank window. They sit below it because the client puts
-- its bank tabs along the right edge and its own controls inside.

local BankButtons = {}
ns.BankButtons = BankButtons

local WIDTH, HEIGHT = 150, 22
local GAP = 6
local LEFT, BELOW = 12, -4

local row
local buttons = {}

local function EnsureRow(bank)
	if not row then
		row = CreateFrame("Frame", nil, bank)
		row:SetPoint("TOPLEFT", bank, "BOTTOMLEFT", LEFT, BELOW)
		-- A bank dragged to the bottom of the screen must not push the buttons off it.
		row:SetClampedToScreen(true)
	end
	return row
end

-- Lines up the buttons that are switched on, without gaps for the others.
local function Layout()
	local shown = 0
	for i = 1, #buttons do
		local button = buttons[i]
		local on = ns:ModuleOn(button.moduleKey)
		button:SetShown(on)
		if on then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", row, "TOPLEFT", shown * (WIDTH + GAP), 0)
			shown = shown + 1
		end
	end
	row:SetSize(math.max(shown * (WIDTH + GAP) - GAP, 1), HEIGHT)
end

local function Create(spec)
	local button = ns.UI.Button(row, spec.text, WIDTH)
	button.moduleKey = spec.module
	button:SetScript("OnClick", spec.onClick)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(spec.text)
		spec.tooltip(GameTooltip)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	buttons[#buttons + 1] = button
	return button
end

-- Adds a button that shows while its module is on. spec: module (key), text, onClick and
-- tooltip(gameTooltip), which adds the lines under the title.
function BankButtons:Register(spec)
	local button
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("BANKFRAME_OPENED")
	frame:SetScript("OnEvent", function()
		local bank = _G.BankFrame
		if not bank then
			return
		end
		EnsureRow(bank)
		button = button or Create(spec)
		Layout()
	end)
end

-- Applies a module being switched on or off while the bank is open.
function BankButtons:Refresh()
	if row then
		Layout()
	end
end
