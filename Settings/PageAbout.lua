local _, ns = ...

local function DebugText()
	local lines = ns:DebugReport()
	if type(lines) ~= "table" then
		return nil
	end
	local parts = {}
	for i = 1, #lines do
		parts[#parts + 1] = tostring(lines[i])
	end
	return table.concat(parts, "\n")
end

local function Build(canvas)
	local inner = canvas.inner

	local title = inner:CreateFontString(nil, "ARTWORK", "QuestFont_Huge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Zephyr")
	ns.UI.Ink(title, "gold")

	local notes = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	notes:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	notes:SetPoint("RIGHT", inner, "RIGHT", -16, 0)
	notes:SetJustifyH("LEFT")
	notes:SetWordWrap(true)
	notes:SetText("Fast loot, vendors, mail, quests, and other obvious clicks.")
	ns.UI.Ink(notes, "ink")

	local y = -70
	local function AboutLine(label, value)
		local name = inner:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		name:SetPoint("TOPLEFT", 16, y)
		name:SetWidth(110)
		name:SetJustifyH("LEFT")
		name:SetText(label)
		ns.UI.Ink(name, "gold")
		local text = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		text:SetPoint("LEFT", name, "RIGHT", 8, 0)
		text:SetPoint("RIGHT", inner, "RIGHT", -16, 0)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		text:SetText(value)
		ns.UI.Ink(text, "ink")
		y = y - 18
	end
	AboutLine("Version", ns.VERSION)
	AboutLine("Author", "Ofer Aharonson")
	AboutLine("Category", "Inventory")
	AboutLine("Website", "curseforge.com/wow/addons/zephyr")

	local header = inner:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	header:SetPoint("TOPLEFT", 16, y - 16)
	header:SetText("About")
	ns.UI.Ink(header, "gold")

	local body = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -8)
	body:SetPoint("RIGHT", inner, "RIGHT", -16, 0)
	body:SetJustifyH("LEFT")
	body:SetJustifyV("TOP")
	body:SetWordWrap(true)
	body:SetText("Zephyr takes the obvious click and leaves the real choices up.\n\nFull changelog and the latest version: curseforge.com/wow/addons/zephyr")
	ns.UI.Ink(body, "ink")
	canvas.aboutBody = body
	canvas.aboutY = y

	local debugButton = ns.UI.Button(inner, "Copy debug info", 160)
	debugButton:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -12)
	debugButton:SetScript("OnClick", function()
		if type(ns.DebugReport) ~= "function" then
			ns:Print("Debug info is not available.")
			return
		end
		local text = DebugText()
		if not text then
			ns:Print("Debug info is not available.")
			return
		end
		ns.UI.TextPopup("Debug info", text, { editable = false })
	end)
	canvas.debugButton = debugButton

	local function HistoryButton(text, popupTitle, linesOf, anchor)
		local button = ns.UI.Button(inner, text, 160)
		button:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
		button:SetScript("OnClick", function()
			if not ns.History then
				ns:Print("History is not available.")
				return
			end
			ns.UI.TextPopup(popupTitle, table.concat(linesOf(ns.History), "\n"), { editable = false })
		end)
		return button
	end
	local sessionButton = HistoryButton("This session", "This session", function(h)
		return h:SessionLines()
	end, debugButton)
	local logButton = ns.UI.Button(inner, "What Zephyr did", 160)
	logButton:SetPoint("TOPLEFT", debugButton, "BOTTOMLEFT", 0, -6)
	logButton:SetScript("OnClick", function()
		if ns.History then
			ns.UI.TextPopup("What Zephyr did", table.concat(ns.History:ActionLines(), "\n"), { editable = false })
		end
	end)
	HistoryButton("Loot log", "Loot log", function(h)
		return h:LootLines()
	end, logButton)
	canvas.sessionButton = sessionButton
end

local function Refresh(canvas)
	local body = canvas.aboutBody
	if not body then
		return
	end
	local bodyHeight = body:GetStringHeight()
	if not bodyHeight or bodyHeight < 1 then
		bodyHeight = 48
	end
	local y = canvas.aboutY or -142
	canvas.inner:SetHeight(-(y - 16) + 28 + bodyHeight + 12 + 22 + 6 + 22 + 24)
end

ns.Settings:AddPage({
	key = "about",
	title = "About",
	build = Build,
	refresh = Refresh,
})
