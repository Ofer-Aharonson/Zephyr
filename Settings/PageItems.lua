local _, ns = ...

-- My items: pick Keep, Sell or Restock, then click items to put them on that list. The three
-- lists are below, each item with a button to take it off.

local ICON, GAP = 40, 5
-- Icons shown at first, and added by each click on Show more.
local ICONS_STEP = 160

local SOURCES = {
	{ key = "bags", text = "My bags" },
	{ key = "bank", text = "My bank" },
	{ key = "all", text = "All my characters" },
}
local KINDS = {
	{ key = "all", text = "All" },
	{ key = "goods", text = "Trade goods" },
	{ key = "use", text = "Consumables" },
	{ key = "gear", text = "Gear" },
	{ key = "junk", text = "Junk" },
}

-- What the player last chose; kept while the game runs.
local picked = { mode = "keep", source = "bags", kind = "all", limit = ICONS_STEP }

local function Field(name)
	return function()
		return picked[name]
	end, function(key)
		picked[name] = key
		picked.limit = ICONS_STEP
		ns.Settings:Refresh()
	end
end

-- One letter and color per list an item is on.
local function MarksOf(itemID)
	local marks = {}
	for _, mode in ipairs(ns.ItemLists.MODES) do
		if ns.ItemLists:Has(mode.key, itemID) then
			marks[#marks + 1] = { letter = mode.text:sub(1, 1), color = ns.ItemSections:Color(mode.key) }
		end
	end
	return marks
end

-- Drops the item on the cursor onto the chosen list. True when there was one.
local function TakeCursor()
	local kind, itemID, link = GetCursorInfo()
	if kind ~= "item" then
		return false
	end
	itemID = ns:ItemIDFromArg(link) or itemID
	ClearCursor()
	if itemID and not ns.ItemLists:Has(picked.mode, itemID) then
		ns.ItemLists:Add(picked.mode, itemID)
	end
	return true
end

local function ClickItem(button)
	if TakeCursor() then
		return
	end
	if ns.ItemLists:Has(picked.mode, button.itemID) then
		ns.ItemLists:Remove(picked.mode, button.itemID)
	else
		ns.ItemLists:Add(picked.mode, button.itemID)
	end
	-- The tooltip still says what the click before this one would have done.
	if GameTooltip:IsOwned(button) then
		button:GetScript("OnEnter")(button)
	end
end

local function ItemHint(button)
	local lists, mode, itemID = ns.ItemLists, picked.mode, button.itemID
	local title = ns.ItemSections:Title(mode)
	if lists:Has(mode, itemID) then
		return "Click to take it off " .. title .. "."
	end
	local from = lists:Replaces(mode, itemID)
	if from then
		return "Click to move it from " .. ns.ItemSections:Title(from) .. " to " .. title .. "."
	end
	if mode == "restock" then
		return "Click to restock up to " .. lists:SuggestedCount(itemID) .. "."
	end
	return "Click to add it to " .. title .. "."
end

local function EmptyText()
	if picked.source == "bank" and not ns.ItemLists:BankSeen() then
		return "Zephyr hasn't seen this bank yet. Open it once with Alt inventory on (Bags and bank page)."
	end
	if #ns.ItemLists:Pickable(picked.source, "all") > 0 then
		return "Nothing of that kind here."
	end
	if picked.source == "all" then
		return "Nothing here yet. Log in to each character once, and open its bank."
	end
	return "Nothing here."
end

local function GridButton(canvas, index)
	local button = canvas.grid[index]
	if not button then
		button = ns.UI.ItemButton(canvas.inner, ICON)
		button.Hint = ItemHint
		button:SetScript("OnClick", ClickItem)
		button:SetScript("OnReceiveDrag", TakeCursor)
		canvas.grid[index] = button
	end
	return button
end

local function FillGrid(canvas, y)
	local items = ns.ItemLists:Pickable(picked.source, picked.kind)
	local shown = math.min(#items, picked.limit)
	local perRow = math.max(1, math.floor((canvas.inner:GetWidth() - 10) / (ICON + GAP)))
	for i = 1, shown do
		local button = GridButton(canvas, i)
		button:SetItem(items[i].itemID, items[i].count)
		button:SetMarks(MarksOf(items[i].itemID))
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", 10 + ((i - 1) % perRow) * (ICON + GAP), y - math.floor((i - 1) / perRow) * (ICON + GAP))
		button:Show()
	end
	for i = shown + 1, #canvas.grid do
		canvas.grid[i]:Hide()
	end
	y = y - math.max(1, math.ceil(shown / perRow)) * (ICON + GAP) - 4

	canvas.empty:SetShown(shown == 0)
	canvas.empty:SetText(shown == 0 and EmptyText() or "")
	canvas.hint:SetShown(shown > 0)
	canvas.hint:SetPoint("TOPLEFT", 10, y)
	canvas.more:SetShown(#items > shown)
	canvas.more:SetPoint("TOPRIGHT", -10, y + 4)
	canvas.hint:SetText(#items > shown and ("Showing " .. shown .. " of " .. #items .. " items.")
		or ("Click an item to put it on " .. ns.ItemSections:Title(picked.mode) .. ", again to take it off. You can also drop items here."))
	return y - 28
end

local function Refresh(canvas)
	canvas.modeChoice.Sync()
	canvas.sourceDrop.Sync()
	canvas.kindChoice.Sync()
	local y = ns.ItemSections:Fill(canvas, FillGrid(canvas, -8), TakeCursor)
	canvas.inner:SetHeight(-y)
end

local function Label(parent, text, y)
	local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	label:SetPoint("TOPLEFT", 20, y)
	label:SetText(text)
	ns.UI.Ink(label, "soft")
	return label
end

local function Items(list)
	return function()
		return list
	end
end

local function Build(canvas)
	local inner = canvas.inner
	canvas.grid = {}

	local modeGet, modeSet = Field("mode")
	local modeLabel = Label(canvas, "Clicking an item adds it to", -18)
	canvas.modeChoice = ns.UI.Choices(canvas, { items = Items(ns.ItemLists.MODES), get = modeGet, set = modeSet })
	canvas.modeChoice:SetPoint("LEFT", modeLabel, "RIGHT", 12, 0)

	local sourceGet, sourceSet = Field("source")
	local sourceLabel = Label(canvas, "Show", -50)
	canvas.sourceDrop = ns.UI.Dropdown(canvas, 150, { items = Items(SOURCES), get = sourceGet, set = sourceSet })
	canvas.sourceDrop:SetPoint("LEFT", sourceLabel, "RIGHT", 12, 0)
	local kindGet, kindSet = Field("kind")
	canvas.kindChoice = ns.UI.Choices(canvas, { items = Items(KINDS), get = kindGet, set = kindSet })
	canvas.kindChoice:SetPoint("LEFT", canvas.sourceDrop, "RIGHT", 14, 0)

	canvas.empty = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	canvas.empty:SetPoint("TOPLEFT", 10, -18)
	ns.UI.Ink(canvas.empty, "ink")
	canvas.hint = inner:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	ns.UI.Ink(canvas.hint, "soft")
	canvas.more = ns.UI.Button(inner, "Show more", 100)
	canvas.more:SetScript("OnClick", function()
		picked.limit = picked.limit + ICONS_STEP
		ns.Settings:Refresh()
	end)

	ns.ItemSections:Build(canvas)

	-- The whole page takes a dropped item, also the empty space below a short list.
	for _, area in ipairs({ inner, canvas.scroll }) do
		area:EnableMouse(true)
		area:SetScript("OnReceiveDrag", TakeCursor)
		area:SetScript("OnMouseUp", TakeCursor)
	end
end

ns.Settings:AddPage({
	key = "items",
	title = "My items",
	top = 84,
	live = true,
	build = Build,
	refresh = Refresh,
	-- Opened from another page with a list already chosen.
	open = function(_, mode)
		picked.mode = mode
	end,
})
