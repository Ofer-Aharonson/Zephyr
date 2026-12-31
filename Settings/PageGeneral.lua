local _, ns = ...

-- Home: the main switches, what happened this session, and the reports you open most.

local COLUMNS, CELL_HEIGHT = 3, 32

local function Report(title, method)
	return function()
		ns.UI.TextPopup(title, table.concat(ns.History[method](ns.History), "\n"), { editable = false })
	end
end

local function RightNow()
	local lines = {}
	local vendor = ns.Stats:Summary("vendor")
	local mail = ns.Stats:Summary("mail")
	if vendor then
		lines[#lines + 1] = "Last vendor: " .. vendor
	end
	if mail then
		lines[#lines + 1] = "Last mailbox: " .. mail
	end
	for _, line in ipairs(ns.Modules:SummaryLines()) do
		lines[#lines + 1] = line
	end
	return #lines > 0 and table.concat(lines, "\n") or "Nothing yet this session."
end

local function Switches(inner, y)
	local cells = {}
	local width = math.floor(math.max(inner:GetWidth() - 8, 540) / COLUMNS)
	for i, spec in ipairs(ns.Features.list) do
		local cell = ns.UI.SwitchCell(inner, width, CELL_HEIGHT, {
			name = spec.label,
			get = function()
				return ns.Features:IsOn(spec)
			end,
			set = function(on)
				ns.Features:Set(spec, on)
			end,
		})
		cell:SetPoint("TOPLEFT", ((i - 1) % COLUMNS) * width, y - math.floor((i - 1) / COLUMNS) * CELL_HEIGHT)
		cells[i] = cell
	end
	return math.ceil(#cells / COLUMNS) * CELL_HEIGHT + 6, { Sync = function()
		for i = 1, #cells do
			cells[i].Sync()
		end
	end }
end

ns.Layout:Page("general", "Home", {
	{ header = "Main switches" },
	{ custom = Switches },
	{ note = "Hold Shift to make Zephyr skip a window.", height = 20 },

	{ header = "Minimap" },
	{ check = { name = "Minimap button", desc = "Opens this window. Typing /zephyr does the same.",
		get = function()
			return ns.MinimapButton:IsOn()
		end,
		set = function(on)
			ns.MinimapButton:Set(on)
		end } },

	{ header = "Right now" },
	{ buttons = {
		{ text = "This session", width = 120, onClick = Report("This session", "SessionLines") },
		{ text = "What Zephyr did", width = 140, onClick = Report("What Zephyr did", "ActionLines") },
		{ text = "Loot log", width = 100, onClick = Report("Loot log", "LootLines") },
	} },
	{ text = RightNow, height = 128 },
}, { live = true })
