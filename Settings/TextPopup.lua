local _, ns = ...

-- The small window for copying text out of the game and pasting text into it. An addon can not
-- put text on the clipboard, so copying needs a selected text box and the player's Ctrl+C.
-- Anything that is only for reading goes to Report.lua instead.

local WIDTH = 460
local MIN_HEIGHT, MAX_HEIGHT = 130, 420
local PASTE_HEIGHT = 260
local LINE_HEIGHT = 14
-- Title, instruction line and the margins around the box.
local CHROME = 92
local CLOSE_DELAY = 0.2

local popup

-- Text without the game's color codes, links and icons. Coin icons become g, s and c.
function ns.UI.PlainText(text)
	text = text:gsub("|T[^|]-UI%-GoldIcon[^|]*|t", "g"):gsub("|T[^|]-UI%-SilverIcon[^|]*|t", "s")
	text = text:gsub("|T[^|]-UI%-CopperIcon[^|]*|t", "c")
	text = text:gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	return text
end

local function LineCount(text)
	local _, breaks = text:gsub("\n", "\n")
	return breaks + 1
end

local function FitEdit(edit)
	local height = LineCount(edit:GetText() or "") * LINE_HEIGHT + 12
	edit:SetHeight(math.max(height, popup.scroll:GetHeight() or 0))
end

-- In a box for copying, typing would lose the text: put it back and select it again.
local function OnTextChanged(edit, byPlayer)
	if popup.copyText and byPlayer then
		edit:SetText(popup.copyText)
		edit:HighlightText()
	end
	FitEdit(edit)
end

local function OnKeyDown(_, key)
	if popup.copyText and key == "C" and (IsControlKeyDown() or IsMetaKeyDown and IsMetaKeyDown()) then
		-- The game copies on this same key press, so close a moment later.
		C_Timer.After(CLOSE_DELAY, function()
			popup:Hide()
		end)
	end
end

-- A plain click or an arrow key drops the selection, and Ctrl+C would copy nothing. Select
-- everything again, but leave a part the player dragged over alone.
local function KeepSelected(edit)
	edit:SetScript("OnMouseDown", function(self)
		self.clickedAt = self:GetCursorPosition()
	end)
	edit:SetScript("OnMouseUp", function(self)
		if popup.copyText and self:GetCursorPosition() == self.clickedAt then
			self:HighlightText()
		end
	end)
	edit:SetScript("OnArrowPressed", function(self)
		if popup.copyText then
			self:HighlightText()
		end
	end)
end

local function BuildBox()
	-- Made first, so it stays behind the text.
	popup.paper = CreateFrame("Frame", nil, popup)
	local scroll = CreateFrame("ScrollFrame", nil, popup, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 20, -56)
	popup.scroll = scroll
	popup.paper:SetPoint("TOPLEFT", scroll, "TOPLEFT", -4, 4)
	popup.paper:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 4, -4)
	ns.UI.Paper(popup.paper)(true)

	local edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetWidth(WIDTH - 62)
	edit:SetTextInsets(4, 4, 4, 4)
	edit:SetMaxLetters(999999)
	ns.UI.PaperText(edit)
	scroll:SetScrollChild(edit)
	edit:SetScript("OnTextChanged", OnTextChanged)
	edit:SetScript("OnKeyDown", OnKeyDown)
	KeepSelected(edit)
	edit:SetScript("OnEscapePressed", function()
		popup:Hide()
	end)
	edit:SetScript("OnEditFocusGained", function(self)
		if popup.copyText then
			self:HighlightText()
		end
	end)
	popup.edit = edit
end

local function Build()
	popup = ns.UI.Window("ZephyrTextPopup", WIDTH, MIN_HEIGHT)
	popup.note = popup:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	popup.note:SetPoint("TOPLEFT", 18, -32)
	ns.UI.Ink(popup.note, "soft")
	BuildBox()

	popup.accept = ns.UI.Button(popup, "", 90)
	popup.accept:SetPoint("BOTTOMRIGHT", -14, 12)
	popup.accept:SetScript("OnClick", function()
		local text = popup.edit:GetText() or ""
		popup:Hide()
		popup.onAccept(text)
	end)
	popup:SetScript("OnHide", function(self)
		self.edit:ClearFocus()
	end)
end

local function Show(title, note, text, height, bottom)
	popup:SetTitle(title)
	popup.note:SetText(note)
	popup:SetHeight(height)
	popup.scroll:SetPoint("BOTTOMRIGHT", -34, bottom)
	popup.scroll:SetVerticalScroll(0)
	popup.edit:SetText(text)
	popup:Show()
	popup:Raise()
	FitEdit(popup.edit)
	popup.edit:SetFocus()
end

-- text comes up selected; Ctrl+C copies it and closes the window.
function ns.UI.CopyPopup(title, text)
	if not popup then
		Build()
	end
	popup.copyText = text
	popup.accept:Hide()
	local height = math.max(MIN_HEIGHT, math.min(MAX_HEIGHT, LineCount(text) * LINE_HEIGHT + CHROME))
	Show(title, "Press Ctrl+C to copy.", text, height, 20)
	popup.edit:HighlightText()
end

-- An empty box to paste into. onAccept(text) runs on a click on the button.
function ns.UI.PastePopup(title, buttonText, onAccept)
	if not popup then
		Build()
	end
	popup.copyText = nil
	popup.onAccept = onAccept
	popup.accept:SetText(buttonText)
	popup.accept:Show()
	Show(title, "Paste the text with Ctrl+V, then click " .. buttonText .. ".", "", PASTE_HEIGHT, 48)
end
