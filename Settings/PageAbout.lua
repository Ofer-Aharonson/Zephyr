local _, ns = ...

-- About and help: the version, and what to send when something is broken.

local function AboutText()
	return "Version " .. ns.VERSION .. ", by Ofer Aharonson\ncurseforge.com/wow/addons/zephyr"
end

local function ShowDebugInfo()
	ns.UI.TextPopup("Debug info", table.concat(ns:DebugReport(), "\n"), { editable = false })
end

ns.Layout:Page("about", "About and help", {
	{ header = "Zephyr" },
	{ text = AboutText, height = 36 },

	{ header = "Troubleshooting" },
	{ check = { name = "Debug messages", desc = "Prints what Zephyr is doing to chat. Useful when reporting a bug.",
		get = function()
			return ns.db.debug
		end,
		set = function(value)
			ns.db.debug = value
		end } },
	{ buttons = { { text = "Copy debug info", width = 150, onClick = ShowDebugInfo } } },
}, { section = "Settings" })
