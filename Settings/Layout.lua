local _, ns = ...

-- Builds a settings page from a plain list, so every page reads top to bottom the same way.
-- Entries (one key each):
--   { header = "Title" }
--   { note = "Static text", height = 30 }
--   { text = function() return "live text" end, height = 60 }
--   { check = { name, desc, never, get, set, indent, enabled } }
--   { module = "key" }      -- module switch, its options indented and greyed while it is off
--   { dropdown = { label, desc, width, items, get, set, empty, emptyMenu } }
--   { choices = { label, desc, items, get, set } }          -- a few options, all in view
--   { slider = { label, desc, min, max, step, get, set, format } }
--   { buttons = { { text, width, onClick, shown }, ... } }
--   { custom = function(inner, y) return height, rowWithSync end }

local Layout = {}
ns.Layout = Layout

local SUB_INDENT = 26
local CONTROL_WIDTH = 170

local function ModuleRows(key)
	local module = ns.Modules and ns.Modules.byKey[key]
	if not module then
		return {}
	end
	local rows = {
		{
			name = module.name,
			desc = module.desc,
			never = module.never,
			get = function()
				return ns:ModuleOn(key)
			end,
			set = function(value)
				ns:SetModule(key, value)
			end,
		},
	}
	if type(module.options) == "table" then
		for i = 1, #module.options do
			local option = module.options[i]
			rows[#rows + 1] = {
				name = option.name,
				indent = SUB_INDENT,
				get = function()
					return ns:ModuleOption(key, option.key) and true or false
				end,
				set = function(value)
					ns:SetModuleOption(key, option.key, value and true or false)
				end,
				enabled = function()
					return ns:ModuleOn(key)
				end,
			}
		end
	end
	return rows
end

local function TextBlock(inner, y, height, role)
	local text = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetPoint("TOPLEFT", 10, y)
	text:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
	text:SetHeight(height)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetWordWrap(true)
	ns.UI.Ink(text, role)
	return text
end

-- Saves a choice, then lets every feature and the page catch up.
local function Saving(spec)
	return setmetatable({ set = function(value)
		spec.set(value)
		ns:OnOptionsChanged()
	end }, { __index = spec })
end

-- Name and explanation on the left, the control on the right.
local function SettingRow(inner, y, item)
	local spec = Saving(item.dropdown or item.choices or item.slider)
	local row = CreateFrame("Frame", nil, inner)
	row:SetPoint("TOPLEFT", 0, y)
	row:SetPoint("RIGHT", inner, "RIGHT", -8, 0)

	local control
	local right = 2
	if item.dropdown then
		control = ns.UI.Dropdown(row, spec.width or CONTROL_WIDTH, spec)
		control:SetPoint("RIGHT", -2, 0)
	elseif item.choices then
		control = ns.UI.Choices(row, spec)
		control:SetPoint("RIGHT", -2, 0)
	else
		control = ns.UI.Slider(row, 210, spec)
		-- Room for the value shown beside the slider.
		right = 56
		control:SetPoint("RIGHT", -right, 0)
	end

	local height = 32
	local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	if spec.desc then
		label:SetPoint("TOPLEFT", 10, -6)
		local desc = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
		desc:SetJustifyH("LEFT")
		desc:SetText(spec.desc)
		ns.UI.Ink(desc, "soft")
		height = 32 + ns.UI.WrapHeight(desc, inner:GetWidth() - control:GetWidth() - right - 30)
	else
		label:SetPoint("LEFT", 10, 0)
	end
	label:SetText(spec.label)
	ns.UI.Ink(label, "ink")
	row:SetHeight(height)
	return height, control
end

local function Buttons(inner, y, list)
	local made = {}
	local previous
	for i = 1, #list do
		local spec = list[i]
		local button = ns.UI.Button(inner, spec.text, spec.width or 130)
		if previous then
			button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
		else
			button:SetPoint("TOPLEFT", inner, "TOPLEFT", 10, y)
		end
		button:SetScript("OnClick", spec.onClick)
		made[#made + 1] = { button = button, shown = spec.shown }
		previous = button
	end
	return { Sync = function()
		for i = 1, #made do
			local entry = made[i]
			if entry.shown then
				entry.button:SetEnabled(entry.shown() and true or false)
			end
		end
	end }
end

function Layout:Build(canvas, items)
	local inner = canvas.inner
	local rows = {}
	canvas.layoutRows = rows
	local y = -8
	local first = true
	for i = 1, #items do
		local item = items[i]
		if item.header then
			if not first then
				y = y - 12
			end
			y = y - ns.UI.Header(inner, item.header, y)
			y = y - 4
		elseif item.note then
			local height = item.height or 30
			TextBlock(inner, y, height, "soft"):SetText(item.note)
			y = y - height
		elseif item.text then
			local height = item.height or 60
			local block = TextBlock(inner, y, height, "ink")
			local source = item.text
			rows[#rows + 1] = { Sync = function()
				local ok, value = pcall(source)
				block:SetText(ok and value or "")
			end }
			y = y - height
		elseif item.check then
			local height, row = ns.UI.CheckRow(inner, item.check, y)
			rows[#rows + 1] = row
			y = y - height
		elseif item.module then
			local specs = ModuleRows(item.module)
			for j = 1, #specs do
				local height, row = ns.UI.CheckRow(inner, specs[j], y)
				rows[#rows + 1] = row
				y = y - height
			end
		elseif item.dropdown or item.choices or item.slider then
			local height, row = SettingRow(inner, y, item)
			rows[#rows + 1] = row
			y = y - height
		elseif item.buttons then
			rows[#rows + 1] = Buttons(inner, y - 5, item.buttons)
			y = y - 35
		elseif item.custom then
			local height, row = item.custom(inner, y)
			if row then
				rows[#rows + 1] = row
			end
			y = y - (height or 0)
		end
		first = false
	end
	inner:SetHeight(-y + 16)
end

function Layout:Refresh(canvas)
	local rows = canvas.layoutRows
	if not rows then
		return
	end
	for i = 1, #rows do
		local row = rows[i]
		if row.Sync then
			row.Sync(row)
		end
	end
end

-- Shorthand for a page made only of a Layout list.
function Layout:Page(key, title, items, extra)
	local page = {
		key = key,
		title = title,
		build = function(canvas)
			Layout:Build(canvas, type(items) == "function" and items() or items)
		end,
		refresh = function(canvas)
			Layout:Refresh(canvas)
		end,
	}
	if type(extra) == "table" then
		for field, value in pairs(extra) do
			page[field] = value
		end
	end
	ns.Settings:AddPage(page)
end
