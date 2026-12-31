local _, ns = ...

-- Profiles: which one this character uses, copying and deleting them, and sharing one as text.

local function ProfileItems(withCurrent)
	return function()
		local items = {}
		for _, name in ipairs(ns:ProfileNames()) do
			if withCurrent or name ~= ns:CurrentProfile() then
				items[#items + 1] = { key = name, text = name }
			end
		end
		return items
	end
end

local function Nothing()
	return nil
end

local function ConfirmCopy(name)
	ns.UI.Confirm("Replace the settings of " .. ns:CurrentProfile() .. " with those of " .. name .. "?", function()
		ns:CopyProfile(name)
	end)
end

local function ConfirmDelete(name)
	ns.UI.Confirm("Delete the " .. name .. " profile?", function()
		if ns:DeleteProfile(name) then
			ns.Settings:Refresh()
		end
	end)
end

local function SuggestedName()
	return ns:FreeProfileName(ns:ShortName(ns:GetCharacterKey()))
end

-- The name is filled in, so Create works without typing anything.
local function NewProfileRow(inner, y)
	local box = ns.UI.TextField(inner, 230, "Profile name")
	box:SetPoint("TOPLEFT", 10, y)
	box:SetMaxLetters(50)
	local suggested
	local function Create()
		local name = strtrim(box:GetText() or "")
		if not ns:NewProfile(name) then
			ns:Print(name == "" and "Type a name for the new profile." or ("There is already a profile called " .. name .. "."))
			return
		end
		box:ClearFocus()
		box:SetText("")
		ns.Settings:Refresh()
	end
	local button = ns.UI.Button(inner, "Create", 80)
	button:SetPoint("LEFT", box, "RIGHT", 10, 0)
	button:SetScript("OnClick", Create)
	box:SetScript("OnEnterPressed", Create)
	return 34, { Sync = function()
		local text = box:GetText()
		-- Leave a name the player is typing alone.
		if not box:HasFocus() and (text == "" or text == suggested) then
			suggested = SuggestedName()
			box:SetText(suggested)
		end
	end }
end

local function Export()
	ns.UI.TextPopup("Export profile", ns:ExportProfile(), { editable = false })
end

local function Import()
	ns.UI.TextPopup("Import profile", "", {
		editable = true,
		button = "Import",
		onAccept = function(text)
			local _, message = ns:ImportProfile(text, ns:FreeProfileName("Imported"))
			ns:Print(message)
		end,
	})
end

local function Reset()
	ns.UI.Confirm("Reset " .. ns:CurrentProfile() .. " to the defaults?", function()
		ns:ResetProfile()
	end)
end

ns.Layout:Page("profiles", "Profiles", {
	{ header = "This character" },
	{ dropdown = { label = "Profile", desc = "Each character starts with its own. Pick the same one on two characters to share it.",
		width = 220, items = ProfileItems(true),
		get = function()
			return ns:CurrentProfile()
		end,
		set = function(name)
			ns:UseProfile(name)
		end } },
	{ dropdown = { label = "Copy settings from", desc = "Replaces this profile's settings. Zephyr asks first.",
		width = 220, items = ProfileItems(false), empty = "Choose...", emptyMenu = "No other profiles",
		get = Nothing, set = ConfirmCopy } },
	{ dropdown = { label = "Delete a profile", desc = "Zephyr asks first.",
		width = 220, items = ProfileItems(false), empty = "Choose...", emptyMenu = "No other profiles",
		get = Nothing, set = ConfirmDelete } },

	{ header = "New profile" },
	{ note = "Starts with the default settings, and this character switches to it.", height = 22 },
	{ custom = NewProfileRow },

	{ header = "Share and reset" },
	{ note = "Export gives you text to copy. Import makes a new profile from it.", height = 22 },
	{ buttons = {
		{ text = "Export", width = 90, onClick = Export },
		{ text = "Import", width = 90, onClick = Import },
		{ text = "Reset to defaults", width = 150, onClick = Reset },
	} },
}, { section = "Settings" })
