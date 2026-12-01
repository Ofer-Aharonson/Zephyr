local _, ns = ...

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
	canvas.inner:SetHeight(-(y - 16) + 28 + bodyHeight + 24)
end

ns.Settings:AddPage({
	key = "about",
	title = "About",
	build = Build,
	refresh = Refresh,
})
