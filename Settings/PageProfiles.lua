local _, ns = ...

local function Build(canvas)
	local anchor = CreateFrame("Frame", nil, canvas.inner)
	anchor:SetPoint("TOPLEFT", canvas.inner, "TOPLEFT", 0, 0)
	anchor:SetPoint("TOPRIGHT", canvas.inner, "TOPRIGHT", 0, 0)
	anchor:SetHeight(160)
	anchor.rows = {}
	canvas.anchor = anchor

	local current = anchor:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	current:SetPoint("TOPLEFT", 8, -10)
	current:SetPoint("RIGHT", anchor, "RIGHT", -12, 0)
	current:SetJustifyH("LEFT")
	current:SetWordWrap(false)
	ns.UI.Ink(current, "ink")
	anchor.current = current

	local box = CreateFrame("EditBox", nil, anchor, "InputBoxTemplate")
	box:SetSize(180, 20)
	box:SetPoint("TOPLEFT", 16, -32)
	box:SetAutoFocus(false)
	box:SetMaxLetters(50)
	anchor.box = box

	local function TypedName()
		return box:GetText() or ""
	end

	local labels = { "New", "Use", "Copy", "Delete", "Reset" }
	local buttons = {}
	for i = 1, #labels do
		local button = ns.UI.Button(anchor, labels[i], 64)
		if i == 1 then
			button:SetPoint("TOPLEFT", anchor, "TOPLEFT", 16, -58)
		else
			button:SetPoint("LEFT", buttons[i - 1], "RIGHT", 8, 0)
		end
		buttons[i] = button
	end

	buttons[1]:SetScript("OnClick", function()
		if ns:NewProfile(TypedName()) then
			box:SetText("")
			box:ClearFocus()
		end
	end)
	buttons[2]:SetScript("OnClick", function()
		if ns:UseProfile(TypedName()) then
			box:SetText("")
			box:ClearFocus()
		end
	end)
	buttons[3]:SetScript("OnClick", function()
		if ns:CopyProfile(TypedName()) then
			box:SetText("")
			box:ClearFocus()
		end
	end)
	buttons[4]:SetScript("OnClick", function()
		local name = TypedName()
		if name == "" or name == ns:CurrentProfile() then
			return
		end
		ns.UI.Confirm("Delete the " .. name .. " profile?", function()
			if ns:DeleteProfile(name) then
				box:SetText("")
				ns.Settings:Refresh()
			end
		end)
	end)
	buttons[5]:SetScript("OnClick", function()
		ns.UI.Confirm("Reset " .. ns:CurrentProfile() .. " to the defaults?", function()
			ns:ResetProfile()
		end)
	end)

	local hint = anchor:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	hint:SetPoint("TOPLEFT", 8, -88)
	hint:SetPoint("RIGHT", anchor, "RIGHT", -12, 0)
	hint:SetJustifyH("LEFT")
	hint:SetWordWrap(true)
	hint:SetText("Click a name to fill the box. New starts from the defaults. Use switches to one that exists. Copy replaces this one. Delete removes a profile this character is not using. Reset restores the defaults here.")
	ns.UI.Ink(hint, "soft")
	anchor.hint = hint
end

local function EnsureRow(anchor, index)
	local row = anchor.rows[index]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, anchor)
	row:SetHeight(22)
	row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.label:SetPoint("LEFT", 16, 0)
	row.label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	row:SetScript("OnClick", function(self)
		anchor.box:SetText(self.profileName or "")
		anchor.box:ClearFocus()
	end)
	anchor.rows[index] = row
	return row
end

local function Refresh(canvas)
	local anchor = canvas.anchor
	if not anchor or not ns.db then
		return
	end
	anchor.current:SetText("This character uses " .. ns:CurrentProfile() .. ".")
	local names = ns:ProfileNames()
	local hintHeight = anchor.hint:GetStringHeight()
	if not hintHeight or hintHeight < 14 then
		hintHeight = 32
	end
	local y = -88 - hintHeight - 8
	for i = 1, #names do
		local row = EnsureRow(anchor, i)
		row.profileName = names[i]
		row.label:SetText(names[i])
		if names[i] == ns:CurrentProfile() then
			ns.UI.Ink(row.label, "gold")
		else
			ns.UI.Ink(row.label, "ink")
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, y)
		row:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -8, y)
		row:Show()
		y = y - 24
	end
	for i = #names + 1, #anchor.rows do
		anchor.rows[i]:Hide()
	end
	anchor:SetHeight(-y + 8)
	canvas.inner:SetHeight(anchor:GetHeight() + 12)
end

ns.Settings:AddPage({
	key = "profiles",
	title = "Profiles",
	build = Build,
	refresh = Refresh,
})
