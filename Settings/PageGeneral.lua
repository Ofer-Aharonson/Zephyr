local _, ns = ...

local function StyleName()
	local ui = ns.db and ns.db.ui
	if ui and ui.style == "plain" then
		return "plain"
	end
	return "parchment"
end

local function SetStyle(style)
	if type(ns.db.ui) ~= "table" then
		ns.db.ui = {}
	end
	ns.db.ui.style = style
	ns.UI.ApplyStyle()
	ns.Settings:Refresh()
end

local function AddCheck(parent, spec, y, rows)
	local height, row = ns.UI.CheckRow(parent, spec, y)
	rows[#rows + 1] = row
	return height
end

local function Build(canvas)
	local inner = canvas.inner
	local rows = {}
	canvas.rows = rows
	local y = -8

	y = y - ns.UI.Header(inner, "What Zephyr does", y)
	y = y - 4

	local checks = {
		{
			name = "Faster autoloot",
			desc = "Takes coin, quest items and free loot that fits.",
			never = "Never takes a locked roll or master loot. Hold Shift to keep the window up.",
			get = function()
				return ns.db.loot.enabled
			end,
			set = function(value)
				ns.db.loot.enabled = value
			end,
		},
		{
			name = "Open mail",
			desc = "Takes gold and attachments from your mailbox.",
			never = "Leaves COD mail alone.",
			get = function()
				return ns.db.mail.enabled
			end,
			set = function(value)
				ns.db.mail.enabled = value
			end,
		},
		{
			name = "Quests",
			desc = "Turns in finished quests, including one reward.",
			never = "New quests, shared quests, reward choices and turn-ins that cost gold stay up.",
			get = function()
				return ns.db.quest.enabled
			end,
			set = function(value)
				ns.db.quest.enabled = value
			end,
		},
		{
			name = "Single gossip",
			desc = "Clicks a lone vendor, binder, trainer, bank or inn option.",
			never = "Story lines stay up. A flight master opens the map and does not pick a destination.",
			get = function()
				return ns.db.gossip.enabled
			end,
			set = function(value)
				ns.db.gossip.enabled = value
			end,
		},
		{
			name = "Skip cinematics",
			desc = "Skips in-game movies and talking heads.",
			never = "Hold Shift to leave a talking head up. Off for a new character.",
			get = function()
				return ns.db.cinematic.enabled
			end,
			set = function(value)
				ns.db.cinematic.enabled = value
			end,
		},
		{
			name = "Dismount and stand",
			desc = "Stands or dismounts when the game refuses an action.",
			never = "Welcoming Campfire keeps you seated.",
			get = function()
				return ns.db.stand.enabled
			end,
			set = function(value)
				ns.db.stand.enabled = value
			end,
		},
		{
			name = "Confirm grey deletes",
			desc = "Clicks OK when you destroy a poor-quality item.",
			never = "Only grey items. Anything better still asks you.",
			get = function()
				return ns.db.delete.enabled
			end,
			set = function(value)
				ns.db.delete.enabled = value
			end,
		},
		{
			name = "Debug",
			desc = "Prints what Zephyr is doing to chat.",
			never = "",
			get = function()
				return ns.db.debug
			end,
			set = function(value)
				ns.db.debug = value
			end,
		},
	}

	for i = 1, #checks do
		y = y - AddCheck(inner, checks[i], y, rows)
	end

	y = y - 8
	y = y - ns.UI.Header(inner, "Look", y)
	y = y - 6

	local parchment = ns.UI.Button(inner, "Parchment", 176)
	parchment:SetPoint("TOPLEFT", inner, "TOPLEFT", 8, y)
	parchment:SetScript("OnClick", function()
		SetStyle("parchment")
	end)
	local plain = ns.UI.Button(inner, "Plain", 176)
	plain:SetPoint("LEFT", parchment, "RIGHT", 8, 0)
	plain:SetScript("OnClick", function()
		SetStyle("plain")
	end)
	canvas.parchmentButton = parchment
	canvas.plainButton = plain
	y = y - 22

	inner:SetHeight(-y + 16)
end

local function Refresh(canvas)
	if canvas.rows then
		for i = 1, #canvas.rows do
			canvas.rows[i]:Sync()
		end
	end
	if not canvas.parchmentButton then
		return
	end
	if StyleName() == "plain" then
		canvas.parchmentButton:SetText("Parchment")
		canvas.plainButton:SetText("Plain (current)")
	else
		canvas.parchmentButton:SetText("Parchment (current)")
		canvas.plainButton:SetText("Plain")
	end
end

ns.Settings:AddPage({
	key = "general",
	title = "Zephyr",
	root = true,
	withIcon = true,
	build = Build,
	refresh = Refresh,
})
