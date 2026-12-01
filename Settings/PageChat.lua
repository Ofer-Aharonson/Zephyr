local _, ns = ...

-- Where Zephyr's messages go, chat extras, tooltip extras, and debug.

local MODES = {
	{ key = "chat", text = "Chat" },
	{ key = "float", text = "Floating text" },
	{ key = "off", text = "Nowhere" },
}

local function Output(kind, label)
	return { dropdown = {
		label = label,
		items = function()
			return MODES
		end,
		get = function()
			local output = ns.db.output or {}
			local value = output[kind]
			if value == "chat" or value == "float" or value == "off" then
				return value
			end
			return "chat"
		end,
		set = function(value)
			if type(ns.db.output) ~= "table" then
				ns.db.output = {}
			end
			ns.db.output[kind] = value
		end,
	} }
end

ns.Layout:Page("chat", "Chat and tooltips", {
	{ header = "Zephyr's messages" },
	{ note = "Choose where each kind of message shows up. Nowhere still records it under What Zephyr did.", height = 30 },
	Output("sell", "Selling"),
	Output("repair", "Repairs"),
	Output("restock", "Restocking"),
	Output("mail", "Mail"),
	Output("info", "Everything else"),

	{ header = "Chat" },
	{ module = "chat" },
	{ buttons = { { text = "Copy chat now", width = 140, onClick = function()
		ns.Modules:HandleCommand("copychat", "")
	end, shown = function()
		return ns:ModuleOn("chat")
	end } } },

	{ header = "Tooltips" },
	{ module = "playertip" },
	{ module = "ids" },

	{ header = "Troubleshooting" },
	{ check = { name = "Debug messages", desc = "Prints what Zephyr is doing to chat. Useful when reporting a bug.",
		get = function()
			return ns.db.debug
		end,
		set = function(value)
			ns.db.debug = value
		end } },
})
