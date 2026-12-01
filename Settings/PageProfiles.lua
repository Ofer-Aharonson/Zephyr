local _, ns = ...

local function AllProfiles()
	local names = ns:ProfileNames()
	local items = {}
	for i = 1, #names do
		items[#items + 1] = { key = names[i], text = names[i] }
	end
	return items
end

local function OtherProfiles()
	local current = ns:CurrentProfile()
	local names = ns:ProfileNames()
	local items = {}
	for i = 1, #names do
		if names[i] ~= current then
			items[#items + 1] = { key = names[i], text = names[i] }
		end
	end
	return items
end

local function Build(canvas)
	local inner = canvas.inner
	local y = -8

	y = y - ns.UI.Header(inner, "This character", y)
	y = y - 4

	local profileLabel = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	profileLabel:SetPoint("TOPLEFT", 8, y)
	profileLabel:SetText("Profile")
	ns.UI.Ink(profileLabel, "ink")

	local profileDrop = ns.UI.Dropdown(inner, 220, {
		items = AllProfiles,
		empty = "No profiles",
		onSelect = function(key)
			ns:UseProfile(key)
			if ns.Settings and ns.Settings.Refresh then
				ns.Settings:Refresh()
			end
		end,
	})
	profileDrop:SetPoint("LEFT", profileLabel, "RIGHT", 12, 0)
	canvas.profileDrop = profileDrop
	y = y - 28

	local explain = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	explain:SetPoint("TOPLEFT", 8, y)
	explain:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
	explain:SetJustifyH("LEFT")
	explain:SetJustifyV("TOP")
	explain:SetWordWrap(true)
	explain:SetHeight(48)
	explain:SetText("New characters get their own profile, so keep, sell and restock lists are per character. Pick a shared profile here to share them.")
	ns.UI.Ink(explain, "soft")
	y = y - 54

	y = y - ns.UI.Header(inner, "Create", y)
	y = y - 4

	local newBox = CreateFrame("EditBox", nil, inner, "InputBoxTemplate")
	newBox:SetSize(180, 20)
	newBox:SetPoint("TOPLEFT", 16, y)
	newBox:SetAutoFocus(false)
	newBox:SetMaxLetters(50)
	local newButton = ns.UI.Button(inner, "New", 64)
	newButton:SetPoint("LEFT", newBox, "RIGHT", 8, 0)
	local function CreateNew()
		if ns:NewProfile(newBox:GetText() or "") then
			newBox:SetText("")
			newBox:ClearFocus()
		end
	end
	newButton:SetScript("OnClick", CreateNew)
	newBox:SetScript("OnEnterPressed", function(self)
		CreateNew()
		self:ClearFocus()
	end)
	newBox:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	y = y - 32

	y = y - ns.UI.Header(inner, "Copy settings from", y)
	y = y - 4

	local copyDrop = ns.UI.Dropdown(inner, 220, {
		items = OtherProfiles,
		empty = "No other profiles",
	})
	copyDrop:SetPoint("TOPLEFT", 8, y)
	canvas.copyDrop = copyDrop
	local copyButton = ns.UI.Button(inner, "Copy", 72)
	copyButton:SetPoint("LEFT", copyDrop, "RIGHT", 8, 0)
	copyButton:SetScript("OnClick", function()
		local name = copyDrop:GetValue()
		if type(name) ~= "string" or name == "" then
			return
		end
		local current = ns:CurrentProfile()
		ns.UI.Confirm("Replace the settings of " .. current .. " with those of " .. name .. "?", function()
			ns:CopyProfile(name)
		end)
	end)
	y = y - 32

	y = y - ns.UI.Header(inner, "Remove", y)
	y = y - 4

	local deleteDrop = ns.UI.Dropdown(inner, 220, {
		items = OtherProfiles,
		empty = "No other profiles",
	})
	deleteDrop:SetPoint("TOPLEFT", 8, y)
	canvas.deleteDrop = deleteDrop
	local deleteButton = ns.UI.Button(inner, "Delete", 72)
	deleteButton:SetPoint("LEFT", deleteDrop, "RIGHT", 8, 0)
	deleteButton:SetScript("OnClick", function()
		local name = deleteDrop:GetValue()
		if type(name) ~= "string" or name == "" or name == ns:CurrentProfile() then
			return
		end
		ns.UI.Confirm("Delete the " .. name .. " profile?", function()
			if ns:DeleteProfile(name) and ns.Settings and ns.Settings.Refresh then
				ns.Settings:Refresh()
			end
		end)
	end)
	y = y - 30

	local resetButton = ns.UI.Button(inner, "Reset", 72)
	resetButton:SetPoint("TOPLEFT", 8, y)
	resetButton:SetScript("OnClick", function()
		local current = ns:CurrentProfile()
		ns.UI.Confirm("Reset " .. current .. " to the defaults?", function()
			ns:ResetProfile()
		end)
	end)
	y = y - 32

	y = y - ns.UI.Header(inner, "Share", y)
	y = y - 4

	local nameLabel = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	nameLabel:SetPoint("TOPLEFT", 8, y)
	nameLabel:SetText("Name")
	ns.UI.Ink(nameLabel, "ink")
	local nameBox = CreateFrame("EditBox", nil, inner, "InputBoxTemplate")
	nameBox:SetSize(180, 20)
	nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 12, 0)
	nameBox:SetAutoFocus(false)
	nameBox:SetMaxLetters(50)
	nameBox:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	canvas.importName = nameBox
	y = y - 28

	local exportButton = ns.UI.Button(inner, "Export", 80)
	exportButton:SetPoint("TOPLEFT", 8, y)
	exportButton:SetScript("OnClick", function()
		ns.UI.TextPopup("Export profile", ns:ExportProfile(), { editable = false })
	end)
	local importButton = ns.UI.Button(inner, "Import", 80)
	importButton:SetPoint("LEFT", exportButton, "RIGHT", 8, 0)
	importButton:SetScript("OnClick", function()
		ns.UI.TextPopup("Import profile", "", {
			editable = true,
			button = "Import",
			onAccept = function(text)
				local ok, message = ns:ImportProfile(text, nameBox:GetText() or "")
				if message and message ~= "" then
					ns:Print(message)
				elseif ok then
					ns:Print("Imported.")
				else
					ns:Print("Import failed.")
				end
			end,
		})
	end)
	y = y - 28

	local importHint = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	importHint:SetPoint("TOPLEFT", 8, y)
	importHint:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
	importHint:SetJustifyH("LEFT")
	importHint:SetWordWrap(true)
	importHint:SetText("Leave the name blank to call the profile Imported.")
	ns.UI.Ink(importHint, "soft")
	y = y - 24

	inner:SetHeight(-y + 16)
end

local function Refresh(canvas)
	if not canvas.profileDrop or not ns.db then
		return
	end
	canvas.profileDrop:SetValue(ns:CurrentProfile())
	if canvas.copyDrop then
		canvas.copyDrop:Refresh()
	end
	if canvas.deleteDrop then
		canvas.deleteDrop:Refresh()
	end
end

ns.Settings:AddPage({
	key = "profiles",
	title = "Profiles",
	build = Build,
	refresh = Refresh,
})
