local _, ns = ...

local CORNERS = {
	{ key = "TOPLEFT", text = "Top left" },
	{ key = "TOPRIGHT", text = "Top right" },
	{ key = "BOTTOMLEFT", text = "Bottom left" },
	{ key = "BOTTOMRIGHT", text = "Bottom right" },
}

local function CornerItems()
	return CORNERS
end

local function CornerValue()
	local vendor = (ns.db and ns.db.vendor) or {}
	local corner = vendor.markCorner
	if corner == "TOPLEFT" or corner == "TOPRIGHT" or corner == "BOTTOMLEFT" or corner == "BOTTOMRIGHT" then
		return corner
	end
	return "TOPLEFT"
end

local function VisitLine(kind)
	if type(ns.Stats) ~= "table" or type(ns.Stats.Summary) ~= "function" then
		return nil
	end
	local line = ns.Stats:Summary(kind)
	if type(line) ~= "string" or line == "" then
		return nil
	end
	return line
end

local function VisitText()
	local vendorLine = VisitLine("vendor")
	local mailLine = VisitLine("mail")
	if not vendorLine and not mailLine then
		return "Nothing yet this session."
	end
	if vendorLine and mailLine then
		return vendorLine .. "\n" .. mailLine
	end
	return vendorLine or mailLine
end

local function PreviewSell()
	if type(ns.Vendor) ~= "table" or type(ns.Vendor.PreviewLines) ~= "function" then
		ns:Print("Preview is not available.")
		return
	end
	local lines = ns.Vendor:PreviewLines()
	if type(lines) ~= "table" then
		ns:Print("Preview is not available.")
		return
	end
	for i = 1, #lines do
		ns:Print(lines[i])
	end
end

local Refresh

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

	y = y - ns.UI.Header(inner, "At a merchant", y)
	y = y - 4

	local checks = {
		{
			name = "Sell junk",
			desc = "Sells grey items at a merchant.",
			never = "Items on your keep list are never sold.",
			get = function()
				return ns.db.vendor.sellJunk
			end,
			set = function(value)
				ns.db.vendor.sellJunk = value
			end,
		},
		{
			name = "Repair",
			desc = "Repairs your gear with your own gold at a merchant.",
			never = "Never uses guild funds. Never repairs if you cannot pay.",
			get = function()
				return ns.db.vendor.repair
			end,
			set = function(value)
				ns.db.vendor.repair = value
			end,
		},
	}
	for i = 1, #checks do
		y = y - AddCheck(inner, checks[i], y, rows)
	end

	y = y - 4
	local numberHeight, numberRow = ns.UI.NumberRow(inner, {
		label = "Repair below",
		suffix = "% average durability. A broken piece is mended regardless if you can pay.",
		min = 1,
		max = 100,
		get = function()
			return ns.db.vendor.repairBelow
		end,
		set = function(value)
			ns.db.vendor.repairBelow = value
		end,
	}, y)
	rows[#rows + 1] = numberRow
	y = y - numberHeight

	y = y - 8
	y = y - ns.UI.Header(inner, "Bag marks", y)
	y = y - 4
	y = y - AddCheck(inner, {
		name = "Mark always-sell",
		desc = "Puts a coin on bag items on your sell list.",
		never = "",
		get = function()
			return ns.db.vendor.bagMarks
		end,
		set = function(value)
			ns.db.vendor.bagMarks = value
		end,
	}, y, rows)
	y = y - 4
	y = y - AddCheck(inner, {
		name = "Mark keep items",
		desc = "Puts a check mark on bag items on your keep list.",
		never = "",
		get = function()
			local vendor = (ns.db and ns.db.vendor) or {}
			return vendor.keepMarks and true or false
		end,
		set = function(value)
			if type(ns.db.vendor) ~= "table" then
				ns.db.vendor = {}
			end
			ns.db.vendor.keepMarks = value and true or false
		end,
	}, y, rows)
	y = y - 4
	y = y - AddCheck(inner, {
		name = "Sell value in tooltips",
		desc = "Bag tooltips say what Zephyr will sell an item for, or that it keeps it.",
		never = "",
		get = function()
			local vendor = (ns.db and ns.db.vendor) or {}
			return vendor.tooltip ~= false
		end,
		set = function(value)
			if type(ns.db.vendor) ~= "table" then
				ns.db.vendor = {}
			end
			ns.db.vendor.tooltip = value and true or false
		end,
	}, y, rows)

	y = y - 4
	local cornerLabel = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	cornerLabel:SetPoint("TOPLEFT", 8, y)
	cornerLabel:SetText("Corner")
	ns.UI.Ink(cornerLabel, "ink")
	local cornerDrop = ns.UI.Dropdown(inner, 160, {
		items = CornerItems,
		empty = "Top left",
		onSelect = function(key)
			if type(ns.db.vendor) ~= "table" then
				ns.db.vendor = {}
			end
			ns.db.vendor.markCorner = key
			ns:OnOptionsChanged()
		end,
	})
	cornerDrop:SetPoint("LEFT", cornerLabel, "RIGHT", 12, 0)
	canvas.cornerDrop = cornerDrop
	y = y - 30

	local sizeHeight, sizeRow = ns.UI.NumberRow(inner, {
		label = "Mark size",
		suffix = "pixels.",
		min = 8,
		max = 32,
		get = function()
			local vendor = (ns.db and ns.db.vendor) or {}
			local size = math.floor(tonumber(vendor.markSize) or 16)
			if size < 8 then
				size = 8
			elseif size > 32 then
				size = 32
			end
			return size
		end,
		set = function(value)
			if type(ns.db.vendor) ~= "table" then
				ns.db.vendor = {}
			end
			ns.db.vendor.markSize = value
			ns:OnOptionsChanged()
		end,
	}, y)
	rows[#rows + 1] = sizeRow
	y = y - sizeHeight

	y = y - 8
	y = y - ns.UI.Header(inner, "Safety", y)
	y = y - 4
	local limitHeight, limitRow = ns.UI.NumberRow(inner, {
		label = "Sell limit",
		suffix = "gold. Always-sell items worth more than this are skipped. 0 turns it off.",
		min = 0,
		max = 100000,
		letters = 6,
		get = function()
			local vendor = (ns.db and ns.db.vendor) or {}
			local copper = tonumber(vendor.sellWarnAbove) or 0
			if copper < 0 then
				copper = 0
			end
			return math.floor(copper / 10000)
		end,
		set = function(value)
			if type(ns.db.vendor) ~= "table" then
				ns.db.vendor = {}
			end
			ns.db.vendor.sellWarnAbove = math.floor((tonumber(value) or 0) * 10000)
			ns:OnOptionsChanged()
		end,
	}, y)
	rows[#rows + 1] = limitRow
	y = y - limitHeight

	y = y - 8
	y = y - ns.UI.Header(inner, "Last visit", y)
	y = y - 4
	local summary = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	summary:SetPoint("TOPLEFT", 8, y)
	summary:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
	summary:SetJustifyH("LEFT")
	summary:SetJustifyV("TOP")
	summary:SetWordWrap(true)
	summary:SetText(VisitText())
	ns.UI.Ink(summary, "soft")
	canvas.summary = summary
	canvas.summaryY = y

	local preview = ns.UI.Button(inner, "Preview what would be sold", 200)
	preview:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -8)
	preview:SetScript("OnClick", PreviewSell)
	canvas.preview = preview

	local textHeight = summary:GetStringHeight()
	if not textHeight or textHeight < 14 then
		textHeight = 14
	end
	inner:SetHeight(-(y - textHeight - 8 - 22) + 20)

	canvas:SetScript("OnEvent", function(self)
		if self:IsShown() then
			Refresh(self)
		end
	end)
	canvas:RegisterEvent("MERCHANT_CLOSED")
	canvas:RegisterEvent("MAIL_CLOSED")
end

Refresh = function(canvas)
	if canvas.rows then
		for i = 1, #canvas.rows do
			canvas.rows[i]:Sync()
		end
	end
	if canvas.cornerDrop then
		canvas.cornerDrop:SetValue(CornerValue())
	end
	if not canvas.summary then
		return
	end
	canvas.summary:SetText(VisitText())
	local textHeight = canvas.summary:GetStringHeight()
	if not textHeight or textHeight < 14 then
		textHeight = 14
	end
	local top = canvas.summaryY or -8
	canvas.inner:SetHeight(-(top - textHeight - 8 - 22) + 20)
end

ns.Settings:AddPage({
	key = "vendors",
	title = "Vendors",
	build = Build,
	refresh = Refresh,
})
