local _, ns = ...

-- Windows that open on top: a yes/no question, the shared dialog shell, and a text window
-- for reports and profile import and export.

local DIALOG_BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

function ns.UI.Confirm(text, onAccept)
	if not StaticPopupDialogs.ZEPHYR_CONFIRM then
		StaticPopupDialogs.ZEPHYR_CONFIRM = {
			-- The message goes in as an argument: a % in a profile name would break the pattern.
			text = "%s",
			button1 = YES,
			button2 = CANCEL,
			OnAccept = function(dialog, data)
				local fn = StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept
				if not fn and type(data) == "table" then
					fn = data.onAccept
				end
				if not fn and dialog and dialog.data then
					fn = dialog.data.onAccept
				end
				StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = nil
				if fn then
					fn()
				end
			end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
			preferredIndex = 3,
		}
	end
	StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = onAccept
	local dialog = StaticPopup_Show("ZEPHYR_CONFIRM", text)
	if dialog then
		dialog.data = { onAccept = onAccept }
	end
end

-- Drag anywhere to move. onMoved runs when the player lets go.
function ns.UI.MakeMovable(window, onMoved)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	window:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		-- StartMoving hands the position to the game's layout file; Zephyr places it itself.
		self:SetUserPlaced(false)
		if onMoved then
			onMoved()
		end
	end)
end

-- An empty movable dialog with a title and a Close button. Escape closes it, which is why it
-- needs a global name. Starts hidden.
function ns.UI.Window(name, width, height)
	local window = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	window:SetSize(width, height)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetBackdrop(DIALOG_BACKDROP)
	ns.UI.MakeMovable(window)
	if window.SetToplevel then
		window:SetToplevel(true)
	end
	if UISpecialFrames then
		UISpecialFrames[#UISpecialFrames + 1] = name
	end

	local close = ns.UI.Button(window, "Close", 70)
	close:SetPoint("TOPRIGHT", -16, -14)
	close:SetScript("OnClick", function()
		window:Hide()
	end)

	window.title = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	window.title:SetPoint("TOPLEFT", 18, -16)
	window.title:SetPoint("RIGHT", close, "LEFT", -8, 0)
	window.title:SetJustifyH("LEFT")
	window.title:SetWordWrap(false)
	ns.UI.Ink(window.title, "gold")
	window:Hide()
	return window
end

local textPopup

local function FitEdit(edit)
	local text = edit:GetText() or ""
	local _, breaks = text:gsub("\n", "\n")
	local height = (breaks + 1) * 14 + 12
	if height < 180 then
		height = 180
	elseif height > 4000 then
		height = 4000
	end
	edit:SetHeight(height)
end

local function EnsureTextPopup()
	if textPopup then
		return textPopup
	end
	local popup = ns.UI.Window("ZephyrTextPopup", 480, 320)

	local scroll = CreateFrame("ScrollFrame", nil, popup, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 18, -46)
	scroll:SetPoint("BOTTOMRIGHT", -32, 16)
	popup.scroll = scroll

	-- Only for typing or pasting. Reports keep the dark background their colors are made for.
	popup.paper = CreateFrame("Frame", nil, popup)
	popup.paper:SetPoint("TOPLEFT", scroll, "TOPLEFT", -4, 4)
	popup.paper:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 4, -4)
	ns.UI.Paper(popup.paper)(true)

	local edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetWidth(420)
	edit:SetHeight(180)
	edit:SetFontObject(ChatFontNormal or GameFontHighlight)
	edit:SetTextInsets(6, 6, 6, 6)
	edit:SetMaxLetters(999999)
	scroll:SetScrollChild(edit)
	popup.edit = edit

	edit:SetScript("OnEscapePressed", function()
		popup:Hide()
	end)
	edit:SetScript("OnTextChanged", function(self)
		if popup.editGuard then
			return
		end
		if popup.readOnly then
			popup.editGuard = true
			self:SetText(popup.saved or "")
			self:HighlightText()
			popup.editGuard = false
			return
		end
		FitEdit(self)
	end)

	local accept = ns.UI.Button(popup, "Import", 90)
	accept:SetPoint("BOTTOMRIGHT", -16, 14)
	accept:Hide()
	accept:SetScript("OnClick", function()
		local fn = popup.onAccept
		local value = popup.edit:GetText() or ""
		if fn then
			fn(value)
		end
		popup:Hide()
	end)
	popup.accept = accept

	popup:SetScript("OnShow", function(self)
		local w = self.scroll:GetWidth()
		if w and w > 40 then
			self.edit:SetWidth(w - 8)
		end
		FitEdit(self.edit)
		self.edit:SetFocus()
		if self.readOnly then
			self.edit:HighlightText()
		end
	end)
	popup:SetScript("OnHide", function(self)
		self.edit:ClearFocus()
	end)

	textPopup = popup
	popup:Hide()
	return popup
end

function ns.UI.TextPopup(title, text, spec)
	spec = spec or {}
	local popup = EnsureTextPopup()
	popup.readOnly = not spec.editable
	popup.saved = text or ""
	popup.onAccept = spec.onAccept
	popup.title:SetText(title or "")
	popup.editGuard = true
	popup.edit:SetText(popup.saved)
	popup.paper:SetShown(not popup.readOnly)
	if popup.readOnly then
		popup.edit:SetTextColor(1, 0.95, 0.82)
	else
		ns.UI.PaperText(popup.edit)
	end
	popup.editGuard = false
	FitEdit(popup.edit)
	if spec.editable and spec.button then
		popup.accept:SetText(spec.button)
		popup.accept:Show()
		popup.scroll:SetPoint("BOTTOMRIGHT", -32, 46)
	else
		popup.accept:Hide()
		popup.scroll:SetPoint("BOTTOMRIGHT", -32, 16)
	end
	popup:Show()
	return popup
end
