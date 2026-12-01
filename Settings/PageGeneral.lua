local _, ns = ...

-- Home page: what Zephyr is, what it has done, and the windows you open most.

local function Popup(title, lines)
	ns.UI.TextPopup(title, table.concat(lines, "\n"), { editable = false })
end

local function RightNow()
	local lines = {}
	if ns.Stats then
		local vendor = ns.Stats:Summary("vendor")
		local mail = ns.Stats:Summary("mail")
		if vendor then
			lines[#lines + 1] = "Last vendor: " .. vendor
		end
		if mail then
			lines[#lines + 1] = "Last mailbox: " .. mail
		end
	end
	if ns.Modules then
		local summary = ns.Modules:SummaryLines()
		for i = 1, #summary do
			lines[#lines + 1] = summary[i]
		end
	end
	if #lines == 0 then
		return "Nothing yet this session."
	end
	return table.concat(lines, "\n")
end

local function FindBox(inner, y)
	local box = CreateFrame("EditBox", nil, inner, "InputBoxTemplate")
	box:SetSize(220, 20)
	box:SetPoint("TOPLEFT", inner, "TOPLEFT", 16, y - 2)
	box:SetAutoFocus(false)
	box:SetMaxLetters(60)
	local button = ns.UI.Button(inner, "Find", 70)
	button:SetPoint("LEFT", box, "RIGHT", 8, 0)
	local function Run()
		local text = box:GetText() or ""
		box:ClearFocus()
		if text ~= "" and ns.Modules then
			ns.Modules:HandleCommand("find", text)
		end
	end
	button:SetScript("OnClick", Run)
	box:SetScript("OnEnterPressed", Run)
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	return 30, { Sync = function()
		button:SetEnabled(ns:ModuleOn("inventory"))
	end }
end

ns.Layout:Page("general", "Zephyr", {
	{ note = "Zephyr takes the obvious click and leaves the real choices to you. Hold Shift to stop it for one window. The pages below are grouped by what you are doing: questing, vendors, bags, progress, chat.", height = 44 },
	{ header = "Right now" },
	{ text = RightNow, height = 96 },
	{ buttons = {
		{ text = "Quick panel", width = 110, onClick = function()
			if ns.QuickPanel then
				ns.QuickPanel:Toggle()
			end
		end },
		{ text = "This session", width = 110, onClick = function()
			if ns.History then
				Popup("This session", ns.History:SessionLines())
			end
		end },
		{ text = "What Zephyr did", width = 130, onClick = function()
			if ns.History then
				Popup("What Zephyr did", ns.History:ActionLines())
			end
		end },
		{ text = "Loot log", width = 90, onClick = function()
			if ns.History then
				Popup("Loot log", ns.History:LootLines())
			end
		end },
	} },
	{ header = "Find an item on any character" },
	{ custom = FindBox },
	{ note = "Searches the bags and banks of every character Zephyr has seen. Needs Alt inventory (Bags and bank page).", height = 30 },
}, { root = true, withIcon = true })
