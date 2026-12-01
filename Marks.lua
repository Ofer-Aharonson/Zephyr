local _, ns = ...

local Marks = {}
ns.Marks = Marks

local updatePending = false

local CORNERS = {
	TOPLEFT = { "TOPLEFT", 2, -2 },
	TOPRIGHT = { "TOPRIGHT", -2, -2 },
	BOTTOMLEFT = { "BOTTOMLEFT", 2, 2 },
	BOTTOMRIGHT = { "BOTTOMRIGHT", -2, 2 },
}

local function MarkAnchor()
	local corner = "TOPLEFT"
	if ns.db and ns.db.vendor and type(ns.db.vendor.markCorner) == "string" and CORNERS[ns.db.vendor.markCorner] then
		corner = ns.db.vendor.markCorner
	end
	local point = CORNERS[corner]
	return point[1], point[2], point[3]
end

local function MarkSize()
	local size = 16
	if ns.db and ns.db.vendor and tonumber(ns.db.vendor.markSize) then
		size = tonumber(ns.db.vendor.markSize)
	end
	size = math.floor(size)
	if size < 8 then
		size = 8
	end
	if size > 32 then
		size = 32
	end
	return size
end

local function PlaceMark(mark)
	local point, x, y = MarkAnchor()
	local size = MarkSize()
	mark:ClearAllPoints()
	mark:SetSize(size, size)
	mark:SetPoint(point, x, y)
end

local function EnsureMark(button, key, texture)
	local mark = button[key]
	if not mark then
		mark = button:CreateTexture(nil, "OVERLAY")
		mark:SetTexture(texture)
		button[key] = mark
	end
	PlaceMark(mark)
	return mark
end

local function Apply(button, bag, slot)
	if not button then
		return
	end
	local sell = false
	local keep = false
	if ns.db and bag and slot then
		local info = C_Container.GetContainerItemInfo(bag, slot)
		local itemID = info and info.itemID
		if itemID then
			local alwaysSell = ns.db.vendor.alwaysSell[itemID]
			local neverSell = ns.db.vendor.neverSell[itemID]
			if ns.db.vendor.bagMarks and ns.enabled.sell and alwaysSell and not neverSell then
				sell = true
			end
			if ns.db.vendor.keepMarks and neverSell and not alwaysSell then
				keep = true
			end
		end
	end
	if sell then
		EnsureMark(button, "ZephyrSellMark", "Interface\\Buttons\\UI-GroupLoot-Coin-Up"):Show()
	elseif button.ZephyrSellMark then
		button.ZephyrSellMark:Hide()
	end
	if keep then
		EnsureMark(button, "ZephyrKeepMark", "Interface\\Buttons\\UI-CheckBox-Check"):Show()
	elseif button.ZephyrKeepMark then
		button.ZephyrKeepMark:Hide()
	end
end

local function BagAndSlot(button, parent)
	if button.GetBagID and button.GetID then
		local ok, bag = pcall(button.GetBagID, button)
		if ok and type(bag) == "number" then
			return bag, button:GetID()
		end
	end
	if button.GetBag and button.GetID then
		local ok, bag = pcall(button.GetBag, button)
		if ok and type(bag) == "number" then
			return bag, button:GetID()
		end
	end
	if parent and parent.GetID and button.GetID then
		return parent:GetID(), button:GetID()
	end
	return nil, nil
end

local function WalkClassicFrame(frame)
	if not frame or not frame:IsShown() then
		return
	end
	local name = frame.GetName and frame:GetName()
	local size = frame.size or 36
	if name then
		for i = 1, size do
			local button = _G[name .. "Item" .. i]
			if button and button:IsShown() then
				Apply(button, BagAndSlot(button, frame))
			end
		end
	end
	if frame.Items then
		for _, button in pairs(frame.Items) do
			if button and button.IsShown and button:IsShown() then
				Apply(button, BagAndSlot(button, frame))
			end
		end
	end
end

function Marks:UpdateNow()
	if ContainerFrameCombinedBags then
		WalkClassicFrame(ContainerFrameCombinedBags)
	end
	for i = 1, NUM_CONTAINER_FRAMES or 13 do
		WalkClassicFrame(_G["ContainerFrame" .. i])
	end
end

function Marks:Update()
	if updatePending then
		return
	end
	updatePending = true
	C_Timer.After(0, function()
		updatePending = false
		Marks:UpdateNow()
	end)
end

function Marks:Start()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("BAG_UPDATE_DELAYED")
	frame:RegisterEvent("BAG_UPDATE")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:SetScript("OnEvent", function()
		self:Update()
	end)

	if ContainerFrame_Update then
		hooksecurefunc("ContainerFrame_Update", function()
			self:Update()
		end)
	end
	if ContainerFrame_UpdateAll then
		hooksecurefunc("ContainerFrame_UpdateAll", function()
			self:Update()
		end)
	end

	local mixin = _G.ContainerFrameItemButtonMixin
	if mixin and mixin.Update then
		hooksecurefunc(mixin, "Update", function(button)
			if button then
				Apply(button, BagAndSlot(button))
			end
		end)
	end
end
