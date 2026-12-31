local _, ns = ...

-- The round button on the edge of the minimap. Click opens or closes the Zephyr window, drag
-- moves it around the edge. Its place and whether it shows are saved for the whole account.

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local DEFAULT_ANGLE = 200
local EDGE = 8

local button

local function Saved()
	local global = ns:AccountData()
	if not global then
		return {}
	end
	if type(global.minimap) ~= "table" then
		global.minimap = {}
	end
	return global.minimap
end

local function Place()
	local angle = math.rad(tonumber(Saved().angle) or DEFAULT_ANGLE)
	local radius = (Minimap:GetWidth() or 0) / 2 + EDGE
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

-- Runs only while the button is being dragged.
local function FollowCursor()
	local centerX, centerY = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	if not centerX or not scale or scale == 0 then
		return
	end
	local cursorX, cursorY = GetCursorPosition()
	Saved().angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360
	Place()
end

local function Create()
	button = CreateFrame("Button", "ZephyrMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("AnyUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(21, 21)
	icon:SetPoint("CENTER", 0, 0)
	icon:SetTexture("Interface\\AddOns\\Zephyr\\Media\\icon")
	local mask = button:CreateMaskTexture()
	mask:SetAllPoints(icon)
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	icon:AddMaskTexture(mask)

	-- The ring art is off-center in its file, so it hangs from the top left corner.
	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT", 0, 0)
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	button:SetScript("OnClick", function()
		ns.Settings:Toggle()
	end)
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", FollowCursor)
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
	end)
	button:SetScript("OnEnter", function(self)
		ns.Features:ShowTooltip(self, "ANCHOR_LEFT", "Click to open Zephyr. Drag to move this button.")
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

function MinimapButton:IsOn()
	return not Saved().hidden
end

function MinimapButton:Set(on)
	Saved().hidden = not on or nil
	self:Refresh()
end

function MinimapButton:Refresh()
	if not Minimap then
		return
	end
	if not self:IsOn() then
		if button then
			button:Hide()
		end
		return
	end
	if not button then
		Create()
	end
	Place()
	button:Show()
end

function MinimapButton:Start()
	self:Refresh()
end
