local _, ns = ...

local QuickPanel = {}
ns.QuickPanel = QuickPanel

local frame
local boxes = {}

local FEATURES = {
	{ label = "Faster autoloot", group = "loot", field = "enabled" },
	{ label = "Sell junk", group = "vendor", field = "sellJunk" },
	{ label = "Repair", group = "vendor", field = "repair" },
	{ label = "Open mail", group = "mail", field = "enabled" },
	{ label = "Quests", group = "quest", field = "enabled" },
	{ label = "Single gossip", group = "gossip", field = "enabled" },
	{ label = "Skip cinematics", group = "cinematic", field = "enabled" },
	{ label = "Dismount and stand", group = "stand", field = "enabled" },
	{ label = "Confirm grey deletes", group = "delete", field = "enabled" },
}

local PANEL_WIDTH = 240
local ROW_HEIGHT = 26
local ROW_TOP = 34
local PANEL_HEIGHT = ROW_TOP + (#FEATURES * ROW_HEIGHT) + 50
local FRAME_NAME = "ZephyrQuickPanel"

local function ReadFeature(spec)
	local node = ns.db[spec.group]
	if type(node) ~= "table" then
		return false
	end
	return node[spec.field] and true or false
end

local function WriteFeature(spec, value)
	local node = ns.db[spec.group]
	if type(node) ~= "table" then
		return
	end
	node[spec.field] = value and true or false
end

local function SavePosition(target)
	if not ns.db then
		return
	end
	local point, _, relPoint, x, y = target:GetPoint(1)
	if not point then
		return
	end
	if type(ns.db.quickPanel) ~= "table" then
		ns.db.quickPanel = {}
	end
	ns.db.quickPanel.point = point
	ns.db.quickPanel.relPoint = relPoint
	ns.db.quickPanel.x = x
	ns.db.quickPanel.y = y
end

local function ApplyPosition(target)
	target:ClearAllPoints()
	local pos = ns.db and ns.db.quickPanel
	if type(pos) == "table" and type(pos.point) == "string" then
		target:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
	else
		target:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
	-- StartMoving marks the frame user-placed; keep the saved point in charge.
	target:SetUserPlaced(false)
end

local function AddSpecialFrame(name)
	if type(UISpecialFrames) ~= "table" then
		return
	end
	for index = 1, #UISpecialFrames do
		if UISpecialFrames[index] == name then
			return
		end
	end
	UISpecialFrames[#UISpecialFrames + 1] = name
end

local function AddToggle(parent, spec, y)
	local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	box:SetSize(26, 26)
	box:SetPoint("TOPLEFT", 14, y)
	if box.Text then
		box.Text:SetText("")
		box.Text:Hide()
	end

	local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("LEFT", box, "RIGHT", 2, 0)
	label:SetJustifyH("LEFT")
	label:SetWordWrap(false)
	label:SetText(spec.label)

	box:SetScript("OnClick", function(self)
		if not ns.db then
			return
		end
		WriteFeature(spec, self:GetChecked())
		ns:OnOptionsChanged()
	end)
	return box
end

local function Build()
	frame = CreateFrame("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
	frame:Hide()
	frame:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
	frame:SetFrameStrata("DIALOG")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetBackdrop({
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true,
		tileSize = 32,
		edgeSize = 16,
		insets = { left = 5, right = 5, top = 5, bottom = 5 },
	})
	frame:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self:SetUserPlaced(false)
		SavePosition(self)
	end)

	local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOP", 0, -12)
	title:SetText("Zephyr")

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

	AddSpecialFrame(FRAME_NAME)

	for index, spec in ipairs(FEATURES) do
		boxes[index] = AddToggle(frame, spec, -ROW_TOP - ((index - 1) * ROW_HEIGHT))
	end

	local settings = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	settings:SetSize(100, 22)
	settings:SetPoint("BOTTOM", 0, 16)
	settings:SetText("Settings")
	settings:SetScript("OnClick", function()
		if ns.Settings and ns.Settings.Open then
			ns.Settings:Open()
		end
	end)
end

function QuickPanel:Refresh()
	if not frame or not ns.db then
		return
	end
	for index, spec in ipairs(FEATURES) do
		local box = boxes[index]
		if box then
			box:SetChecked(ReadFeature(spec))
		end
	end
end

function QuickPanel:Hide()
	if frame then
		frame:Hide()
	end
end

function QuickPanel:Show()
	if not ns.db then
		return
	end
	if not frame then
		Build()
	end
	ApplyPosition(frame)
	self:Refresh()
	frame:Show()
end

function QuickPanel:Toggle()
	if not ns.db then
		return
	end
	if frame and frame:IsShown() then
		self:Hide()
	else
		self:Show()
	end
end
