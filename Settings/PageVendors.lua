local _, ns = ...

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
	y = y - ns.UI.Header(inner, "Bags", y)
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
	key = "vendors",
	title = "Vendors",
	build = Build,
	refresh = Refresh,
})
