local _, ns = ...

-- Something to read: a report shown inside the Zephyr window in place of the page it was
-- opened from. Plain text, so nothing is selected and the keyboard stays with the game.

local LINE_SPACING = 5

-- What is on show: a title and a function that returns the lines.
local title, source = "", nil

local function Lines()
	return source and source() or {}
end

local function CopyReport()
	ns.UI.CopyPopup(title, ns.UI.PlainText(table.concat(Lines(), "\n")))
end

local function Build(canvas)
	canvas.back = ns.UI.Button(canvas, "Back", 80)
	canvas.back:SetPoint("TOPLEFT", 20, -14)
	canvas.back:SetScript("OnClick", function()
		ns.Settings:Back()
	end)
	canvas.copy = ns.UI.Button(canvas, "Copy text", 90)
	canvas.copy:SetPoint("TOPRIGHT", -30, -14)
	canvas.copy:SetScript("OnClick", CopyReport)

	canvas.title = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	canvas.title:SetPoint("LEFT", canvas.back, "RIGHT", 14, 0)
	ns.UI.Ink(canvas.title, "gold")

	canvas.text = canvas.inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	canvas.text:SetPoint("TOPLEFT", 10, -6)
	canvas.text:SetJustifyH("LEFT")
	canvas.text:SetJustifyV("TOP")
	canvas.text:SetSpacing(LINE_SPACING)
	ns.UI.Ink(canvas.text, "ink")
end

local function Refresh(canvas)
	canvas.title:SetText(title)
	canvas.text:SetText(table.concat(Lines(), "\n"))
	canvas.inner:SetHeight(ns.UI.WrapHeight(canvas.text, canvas.inner:GetWidth() - 24) + 20)
end

ns.Settings:AddPage({
	key = "report",
	title = "Report",
	hidden = true,
	top = 50,
	live = true,
	build = Build,
	refresh = Refresh,
	open = function(canvas)
		canvas.scroll:SetVerticalScroll(0)
	end,
})

-- lines is a function, so the report keeps up while it is open.
function ns.Settings:ShowReport(name, lines)
	title, source = name, lines
	self:Open("report", true)
end
