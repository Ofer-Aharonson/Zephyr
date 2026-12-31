local _, ns = ...

-- Places to type. Every one is light with dark text, so what you type stands out from the
-- dark window around it.

local PAPER = { 0.93, 0.89, 0.79 }
local PAPER_FOCUS = { 1, 0.98, 0.93 }
local TEXT = { 0.1, 0.07, 0.03 }
local HINT = { 0.38, 0.33, 0.24 }
local EDGE = { 0.55, 0.44, 0.2 }
local EDGE_FOCUS = { 1, 0.82, 0 }

-- Gives a frame the light background and an edge. Returns fn(focused) to recolor it.
function ns.UI.Paper(frame)
	local edge = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	local fill = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	fill:SetPoint("TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", -1, 1)
	local function Paint(focused)
		local edgeColor = focused and EDGE_FOCUS or EDGE
		local fillColor = focused and PAPER_FOCUS or PAPER
		edge:SetColorTexture(edgeColor[1], edgeColor[2], edgeColor[3], 1)
		fill:SetColorTexture(fillColor[1], fillColor[2], fillColor[3], 1)
	end
	Paint(false)
	return Paint
end

-- Dark text without the shadow the chat font has; on a light background it only smears.
function ns.UI.PaperText(edit)
	edit:SetFontObject(ChatFontNormal)
	edit:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	edit:SetShadowColor(0, 0, 0, 0)
end

-- A one-line box. Enter and Escape leave it; hint shows while it is empty.
function ns.UI.TextField(parent, width, hint)
	local edit = CreateFrame("EditBox", nil, parent)
	edit:SetSize(width, 24)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(60)
	edit:SetTextInsets(8, 8, 0, 0)
	ns.UI.PaperText(edit)
	local Paint = ns.UI.Paper(edit)

	local hintText = edit:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	hintText:SetPoint("LEFT", 8, 0)
	hintText:SetText(hint or "")
	hintText:SetTextColor(HINT[1], HINT[2], HINT[3])
	hintText:SetShadowColor(0, 0, 0, 0)

	local function UpdateHint()
		hintText:SetShown((edit:GetText() or "") == "")
	end
	edit:SetScript("OnTextChanged", UpdateHint)
	edit:SetScript("OnEditFocusGained", function()
		Paint(true)
	end)
	edit:SetScript("OnEditFocusLost", function()
		Paint(false)
	end)
	edit:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	edit:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	UpdateHint()
	return edit
end

-- onChange() runs as the player types, not when code fills the box in.
function ns.UI.SearchBox(parent, width, onChange, hint)
	local edit = ns.UI.TextField(parent, width, hint)
	edit:HookScript("OnTextChanged", function(_, byPlayer)
		if byPlayer then
			onChange()
		end
	end)
	return edit
end
