local _, ns = ...

-- Builds a settings page from a plain list, so every page reads top to bottom the same way.
-- Entries (one key each):
--   { header = "Title" }
--   { note = "Static text", height = 30 }
--   { text = function() return "live text" end, height = 60 }
--   { check = { name, desc, never, get, set, indent, enabled } }
--   { module = "key" }      -- module switch, its options indented and greyed while it is off
--   { number = { label, suffix, min, max, letters, get, set } }
--   { dropdown = { label, width, items, get, set } }
--   { buttons = { { text, width, onClick, shown }, ... } }
--   { custom = function(inner, y) return height, rowWithSync end }

local Layout = {}
ns.Layout = Layout

local SUB_INDENT = 26
local LABEL_WIDTH = 140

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

local function Dropdown(inner, y, spec)
	local label = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 10, y - 4)
	label:SetWidth(LABEL_WIDTH)
	label:SetJustifyH("LEFT")
	label:SetText(spec.label)
	ns.UI.Ink(label, "ink")
	local drop = ns.UI.Dropdown(inner, spec.width or 170, {
		items = spec.items,
		empty = spec.empty or "",
		emptyMenu = spec.emptyMenu,
		onSelect = function(key)
			spec.set(key)
			ns:OnOptionsChanged()
		end,
	})
	drop:SetPoint("TOPLEFT", inner, "TOPLEFT", LABEL_WIDTH + 18, y)
	return { Sync = function()
		drop:SetValue(spec.get())
	end }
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
		elseif item.number then
			local height, row = ns.UI.NumberRow(inner, item.number, y)
			rows[#rows + 1] = row
			y = y - height
		elseif item.dropdown then
			rows[#rows + 1] = Dropdown(inner, y, item.dropdown)
			y = y - 30
		elseif item.buttons then
			rows[#rows + 1] = Buttons(inner, y, item.buttons)
			y = y - 30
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
