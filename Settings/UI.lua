local _, ns = ...

-- Shared look and small widgets for every Zephyr page and window: text colors, the page canvas,
-- headers, checkbox rows and buttons. Things to pick from are in Controls.lua and Dropdown.lua,
-- places to type in Fields.lua, windows on top in Popup.lua.

ns.UI = {}

-- Text colors on the dark window.
local INK = { 1, 1, 1 }
local SOFT = { 0.72, 0.72, 0.72 }
local GOLD = { 1, 0.82, 0 }

local fonts = setmetatable({}, { __mode = "k" })

local function PaintFont(fontString, role)
	local tint = fontString.zephyrTint
	if tint then
		fontString:SetTextColor(tint[1], tint[2], tint[3])
		return
	end
	local color = INK
	if role == "soft" then
		color = SOFT
	elseif role == "gold" then
		color = GOLD
	end
	fontString:SetTextColor(color[1], color[2], color[3])
end

function ns.UI.ApplyStyle()
	for fontString, role in pairs(fonts) do
		PaintFont(fontString, role)
	end
end

function ns.UI.Ink(fontString, role)
	role = role or "ink"
	fonts[fontString] = role
	PaintFont(fontString, role)
end

function ns.UI.Tint(fontString, r, g, b)
	if not fontString then
		return
	end
	fontString.zephyrTint = { r, g, b }
	PaintFont(fontString, fonts[fontString] or "ink")
end

local function FitCanvas(frame)
	local width = frame:GetWidth()
	if width and width > 40 then
		frame.inner:SetWidth(width - 44)
	end
end

-- A page: a scrolling area whose content goes on .inner. top leaves room above it for
-- controls that stay put.
function ns.UI.NewCanvas(parent, top)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetAllPoints()
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 12, -(top or 12))
	scroll:SetPoint("BOTTOMRIGHT", -30, 8)
	frame.scroll = scroll

	local inner = CreateFrame("Frame", nil, scroll)
	inner:SetHeight(1)
	scroll:SetScrollChild(inner)
	frame.inner = inner

	frame:SetScript("OnSizeChanged", FitCanvas)
	FitCanvas(frame)
	return frame
end

function ns.UI.Header(parent, text, y)
	local header = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	header:SetPoint("TOPLEFT", 8, y)
	header:SetJustifyH("LEFT")
	header:SetText(text)
	ns.UI.Ink(header, "gold")

	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.45)
	line:SetPoint("LEFT", header, "RIGHT", 12, 0)
	line:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
	line:SetHeight(1)

	parent.uiHeaders = parent.uiHeaders or {}
	parent.uiHeaders[#parent.uiHeaders + 1] = header
	return 22
end

-- Wraps a text to a width and returns how tall it gets, so the next row starts below it.
function ns.UI.WrapHeight(text, width)
	text:SetWordWrap(true)
	text:SetWidth(math.max(width, 80))
	return math.max(math.ceil(text:GetStringHeight()), 12)
end

-- spec.indent (pixels) nests a row under another; spec.enabled() greys it out when its parent is off.
-- A row without a description is short.
function ns.UI.CheckRow(parent, spec, y)
	local hasDesc = spec.desc and spec.desc ~= ""
	local row = CreateFrame("Button", nil, parent)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
	row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)

	local hover = row:CreateTexture(nil, "BACKGROUND")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.06)
	hover:Hide()

	local box = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	box:SetPoint("TOPLEFT", 2 + (spec.indent or 0), -1)
	box:SetSize(26, 26)
	if box.Text then
		box.Text:SetText("")
		box.Text:Hide()
	end

	local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	name:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, -4)
	name:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	name:SetText(spec.name)
	ns.UI.Ink(name, "ink")

	local desc = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
	desc:SetJustifyH("LEFT")
	desc:SetJustifyV("TOP")
	desc:SetText(spec.desc or "")
	ns.UI.Ink(desc, "soft")
	-- 50: the box and the gaps around it. 32: the name line and the space under the row.
	local height = hasDesc and 32 + ns.UI.WrapHeight(desc, parent:GetWidth() - 50 - (spec.indent or 0)) or 28
	row:SetHeight(height)

	local function Usable()
		return not spec.enabled or spec.enabled()
	end

	local function Sync()
		if not ns.db then
			return
		end
		box:SetChecked(spec.get() and true or false)
		local usable = Usable()
		box:SetEnabled(usable)
		ns.UI.Ink(name, usable and "ink" or "soft")
	end

	local function Toggle()
		if not Usable() then
			return
		end
		spec.set(not spec.get())
		Sync()
		ns:OnOptionsChanged()
	end

	box:SetScript("OnClick", function()
		spec.set(box:GetChecked() and true or false)
		ns:OnOptionsChanged()
	end)
	row:SetScript("OnClick", function()
		if box:IsMouseOver() then
			return
		end
		Toggle()
	end)
	row:SetScript("OnEnter", function()
		hover:Show()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(spec.name)
		if spec.desc and spec.desc ~= "" then
			GameTooltip:AddLine(spec.desc, 1, 1, 1, true)
		end
		if spec.never and spec.never ~= "" then
			GameTooltip:AddLine(spec.never, 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function()
		hover:Hide()
		GameTooltip:Hide()
	end)

	row.Sync = Sync
	row.nameText = name
	row.descText = desc
	Sync()
	return height, row
end

-- A checkbox with its name, for a grid of switches. spec: name, get(), set(on).
function ns.UI.SwitchCell(parent, width, height, spec)
	local cell = CreateFrame("Button", nil, parent)
	cell:SetSize(width, height)
	local hover = cell:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints()
	hover:SetColorTexture(1, 1, 1, 0.06)
	local box = CreateFrame("CheckButton", nil, cell, "UICheckButtonTemplate")
	box:SetSize(26, 26)
	box:SetPoint("LEFT", 2, 0)
	-- The whole cell is the button; the box only shows the state.
	box:EnableMouse(false)
	local label = cell:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("LEFT", box, "RIGHT", 4, 0)
	label:SetText(spec.name)
	ns.UI.Ink(label, "ink")
	cell:SetScript("OnClick", function()
		spec.set(not spec.get())
		cell.Sync()
	end)
	function cell.Sync()
		box:SetChecked(spec.get())
	end
	cell.Sync()
	return cell
end

function ns.UI.Button(parent, text, width)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetText(text)
	return button
end
