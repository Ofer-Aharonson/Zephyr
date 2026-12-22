local _, ns = ...

-- The /zephyr slash command. Each word maps to one small function in COMMANDS; words that are
-- not here are offered to the optional modules (Modules.lua) before the help is printed.

local OUTPUT_KINDS = { sell = true, repair = true, restock = true, mail = true, info = true }
local OUTPUT_MODES = { chat = true, float = true, off = true }

local function OnOff(value)
	return value and "on" or "off"
end

local function CountKeys(tbl)
	local count = 0
	for _ in pairs(tbl) do
		count = count + 1
	end
	return count
end

local function PrintHelp()
	local db = ns.db
	ns:Print("v" .. ns.VERSION .. "  db v" .. tostring(db.dbVersion))
	ns:Print("loot: " .. OnOff(db.loot.enabled))
	ns:Print("sell: " .. OnOff(db.vendor.sellJunk))
	ns:Print("repair: " .. OnOff(db.vendor.repair))
	ns:Print("debug: " .. OnOff(db.debug) .. "  marks: " .. OnOff(db.vendor.bagMarks))
	ns:Print("mail " .. OnOff(db.mail.enabled) .. "  quest " .. OnOff(db.quest.enabled)
		.. "  gossip " .. OnOff(db.gossip.enabled) .. "  keys " .. OnOff(db.gossip.keys))
	ns:Print("cinematic " .. OnOff(db.cinematic.enabled))
	ns:Print("stand " .. OnOff(db.stand.enabled) .. "  delete " .. OnOff(db.delete.enabled))
	ns:Print("keep " .. CountKeys(db.vendor.neverSell) .. "  sellitem " .. CountKeys(db.vendor.alwaysSell))
	ns:Print("/zephyr opens the quick panel")
	ns:Print("/zephyr loot|sell|repair|mail|quest|gossip|keys|cinematic|stand|delete")
	ns:Print("/zephyr debug|marks|lists|settings")
	ns:Print("/zephyr keep|unkeep|sellitem|unsell [link|id]")
	ns:Print("/zephyr output <sell|repair|restock|mail|info> <chat|float|off>")
	ns:Print("/zephyr selllimit <gold> | goldfloor <gold>")
	ns:Print("/zephyr last|status|preview|keepmarks|tooltip")
	ns:Print("/zephyr session|log|lootlog")
	ns:Print("/zephyr characters | forget <name>")
	if ns.Modules then
		ns:PrintLines(ns.Modules:HelpLines())
	end
end

local function PrintList(title, tbl)
	ns:Print(title)
	local any = false
	for itemID in pairs(tbl) do
		any = true
		ns:Print("  " .. tostring(itemID) .. "  " .. ns:ItemLabel(itemID))
	end
	if not any then
		ns:Print("  (empty)")
	end
end

-- A command that flips ns.db[group][field]; group nil means ns.db itself.
local function Toggle(word, group, field)
	return function()
		local node = group and ns.db[group] or ns.db
		node[field] = not node[field]
		ns:OnOptionsChanged()
		ns:Print(word .. " " .. OnOff(node[field]))
	end
end

-- Reads a gold amount and returns copper, or nil after printing the usage line.
local function GoldArg(word, rest)
	local gold = tonumber(rest)
	if gold == nil or gold < 0 then
		ns:Print("usage: /zephyr " .. word .. " <gold>")
		return nil
	end
	return math.floor(gold * 10000 + 0.5)
end

-- A command that puts an item on one of the lists, or takes it off. Adding to one list
-- removes it from the other, the same as the Lists page does.
local function ListCommand(word, listField, otherField, add, message)
	return function(rest)
		local itemID = ns:ItemIDFromArg(rest)
		if not itemID then
			ns:Print("usage: /zephyr " .. word .. " [link|id]")
			return
		end
		ns.db.vendor[listField][itemID] = add or nil
		if add then
			ns.db.vendor[otherField][itemID] = nil
		end
		if ns.Marks then
			ns.Marks:Update()
		end
		ns:Print(message .. ns:ItemLabel(itemID))
	end
end

local function HistoryCommand(method)
	return function()
		if ns.History then
			ns:PrintLines(ns.History[method](ns.History))
		end
	end
end

local function LeaveIt()
	ns:Print("Zephyr leaves that for you.")
end

local COMMANDS = {
	help = PrintHelp,
	loot = Toggle("loot", "loot", "enabled"),
	sell = Toggle("sell", "vendor", "sellJunk"),
	repair = Toggle("repair", "vendor", "repair"),
	mail = Toggle("mail", "mail", "enabled"),
	quest = Toggle("quest", "quest", "enabled"),
	gossip = Toggle("gossip", "gossip", "enabled"),
	keys = Toggle("keys", "gossip", "keys"),
	cinematic = Toggle("cinematic", "cinematic", "enabled"),
	stand = Toggle("stand", "stand", "enabled"),
	delete = Toggle("delete", "delete", "enabled"),
	debug = Toggle("debug", nil, "debug"),
	marks = Toggle("marks", "vendor", "bagMarks"),
	keepmarks = Toggle("keepmarks", "vendor", "keepMarks"),
	tooltip = Toggle("tooltip", "vendor", "tooltip"),
	release = LeaveIt,
	rez = LeaveIt,
	session = HistoryCommand("SessionLines"),
	log = HistoryCommand("ActionLines"),
	lootlog = HistoryCommand("LootLines"),
	keep = ListCommand("keep", "neverSell", "alwaysSell", true, "will not sell "),
	unkeep = ListCommand("unkeep", "neverSell", "alwaysSell", false, "removed from never-sell: "),
	sellitem = ListCommand("sellitem", "alwaysSell", "neverSell", true, "will sell "),
	unsell = ListCommand("unsell", "alwaysSell", "neverSell", false, "removed from always-sell: "),
}

function COMMANDS.output(rest)
	local kind, mode = rest:lower():match("^(%S+)%s+(%S+)$")
	if not OUTPUT_KINDS[kind or ""] or not OUTPUT_MODES[mode or ""] then
		ns:Print("usage: /zephyr output <sell|repair|restock|mail|info> <chat|float|off>")
		return
	end
	if type(ns.db.output) ~= "table" then
		ns.db.output = {}
	end
	ns.db.output[kind] = mode
	ns:Print("output " .. kind .. " " .. mode)
end

function COMMANDS.selllimit(rest)
	local copper = GoldArg("selllimit", rest)
	if copper then
		ns.db.vendor.sellWarnAbove = copper
		ns:Print(copper > 0 and ("sell limit " .. ns:CoinText(copper)) or "sell limit off")
	end
end

function COMMANDS.goldfloor(rest)
	local copper = GoldArg("goldfloor", rest)
	if copper then
		ns.db.vendor.restock.keepGold = copper
		ns:OnOptionsChanged()
		ns:Print(copper > 0 and ("restocking leaves you at least " .. ns:CoinText(copper)) or "gold floor off")
	end
end

function COMMANDS.last()
	local vendorLine = ns.Stats and ns.Stats:Summary("vendor")
	local mailLine = ns.Stats and ns.Stats:Summary("mail")
	if not vendorLine and not mailLine then
		ns:Print("nothing yet this session")
		return
	end
	if vendorLine then
		ns:Print(vendorLine)
	end
	if mailLine then
		ns:Print(mailLine)
	end
end

function COMMANDS.status()
	ns:PrintLines(ns:DebugReport())
end

function COMMANDS.keycheck()
	if ns.GossipKeys and ns.GossipKeys.Report then
		ns:PrintLines(ns.GossipKeys:Report())
	else
		ns:Print("Number keys are not loaded. Quit the game fully and start it again.")
	end
end

function COMMANDS.preview()
	if ns.Vendor and ns.Vendor.PreviewLines then
		ns:PrintLines(ns.Vendor:PreviewLines())
	else
		ns:Print("Nothing to sell.")
	end
end

function COMMANDS.settings()
	if ns.Settings and ns.Settings.Open then
		ns.Settings:Open()
	else
		ns:Print("settings panel is not available on this client")
	end
end

function COMMANDS.lists()
	PrintList("never-sell", ns.db.vendor.neverSell)
	PrintList("always-sell", ns.db.vendor.alwaysSell)
end

function COMMANDS.characters()
	ns:PrintLines(ns.Characters:Lines())
end

function COMMANDS.forget(rest)
	ns.Characters:ForgetCommand(rest)
end

SLASH_ZEPHYR1 = "/zephyr"
SlashCmdList.ZEPHYR = function(msg)
	if not ns.db then
		return
	end
	msg = strtrim(msg or "")
	local cmd, rest = msg:match("^(%S+)%s*(.*)$")
	cmd = cmd and cmd:lower() or ""
	if cmd == "" then
		if ns.QuickPanel and ns.QuickPanel.Toggle then
			ns.QuickPanel:Toggle()
		else
			PrintHelp()
		end
		return
	end
	if COMMANDS[cmd] then
		COMMANDS[cmd](rest or "")
		return
	end
	if ns.Modules and ns.Modules:HandleCommand(cmd, rest) then
		return
	end
	PrintHelp()
end
