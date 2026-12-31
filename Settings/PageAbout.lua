local _, ns = ...

-- About and help: the version, and what to send when something is broken.

local function AboutText()
	return "Version " .. ns.VERSION .. ", by Ofer Aharonson\ncurseforge.com/wow/addons/zephyr"
end

local function CopyDebugInfo()
	ns.UI.CopyPopup("Debug info", ns.UI.PlainText(table.concat(ns:DebugReport(), "\n")))
end

ns.Layout:Page("about", "About and help", {
	{ header = "Zephyr" },
	{ text = AboutText, height = 36 },

	{ header = "Troubleshooting" },
	{ check = { name = "Debug messages", desc = "Prints what Zephyr is doing to chat, for bug reports.",
		get = function()
			return ns.db.debug
		end,
		set = function(value)
			ns.db.debug = value
		end } },
	{ buttons = { { text = "Copy debug info", width = 150, onClick = CopyDebugInfo } } },
}, { section = "Settings" })
