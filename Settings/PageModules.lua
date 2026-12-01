local _, ns = ...

-- One switch per optional module, its options under it, and buttons for the module windows.

local SHORTCUTS = {
	{ text = "Banks", command = "bank", module = "inventory" },
	{ text = "Gold", command = "gold", module = "gold" },
	{ text = "Instances", command = "instances", module = "instances" },
	{ text = "Copy chat", command = "copychat", module = "chat" },
}

local function AddCheck(parent, spec, y, rows)
	local height, row = ns.UI.CheckRow(parent, spec, y)
	rows[#rows + 1] = row
	return height
end

local function RunCommand(word)
	if ns.Modules then
		ns.Modules:HandleCommand(word, "")
	end
end

local function Build(canvas)
	local inner = canvas.inner
	local rows = {}
	canvas.rows = rows
	local y = -8

	y = y - ns.UI.Header(inner, "Open", y)
	y = y - 6
	local previous
	for i = 1, #SHORTCUTS do
		local shortcut = SHORTCUTS[i]
		local button = ns.UI.Button(inner, shortcut.text, 110)
		if previous then
			button:SetPoint("LEFT", previous, "RIGHT", 8, 0)
		else
			button:SetPoint("TOPLEFT", inner, "TOPLEFT", 8, y)
		end
		button:SetScript("OnClick", function()
			RunCommand(shortcut.command)
		end)
		previous = button
	end
	y = y - 30

	local list = ns.Modules and ns.Modules.list or {}
	for i = 1, #list do
		local module = list[i]
		y = y - 6
		y = y - ns.UI.Header(inner, module.name, y)
		y = y - 2
		y = y - AddCheck(inner, {
			name = "On",
			desc = module.desc,
			never = module.never,
			get = function()
				return ns:ModuleOn(module.key)
			end,
			set = function(value)
				ns:SetModule(module.key, value)
			end,
		}, y, rows)
		if type(module.options) == "table" then
			for j = 1, #module.options do
				local option = module.options[j]
				y = y - AddCheck(inner, {
					name = option.name,
					desc = "",
					never = "",
					get = function()
						return ns:ModuleOption(module.key, option.key) and true or false
					end,
					set = function(value)
						ns:SetModuleOption(module.key, option.key, value and true or false)
					end,
				}, y, rows)
			end
		end
	end

	inner:SetHeight(-y + 16)
end

local function Refresh(canvas)
	if not canvas.rows then
		return
	end
	for i = 1, #canvas.rows do
		canvas.rows[i]:Sync()
	end
end

ns.Settings:AddPage({
	key = "modules",
	title = "Modules",
	build = Build,
	refresh = Refresh,
})
