local _, ns = ...

-- Buys items on the Restock list back up to their wanted amount when a merchant sells them.
-- It never spends below the gold floor, and it reports what actually reached the bags.

local Vendor = ns.Vendor or {}
ns.Vendor = Vendor

local CHECK_DELAY = 0.5
local MAX_CHECKS = 4

local function MerchantItemInfo(index)
	if GetMerchantItemInfo then
		return GetMerchantItemInfo(index)
	end
	if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
		local info = C_MerchantFrame.GetItemInfo(index)
		if info then
			return info.name, info.texture, info.price, info.stackCount, info.numAvailable, info.isPurchasable, info.isUsable, info.hasExtendedCost
		end
	end
end

-- Copper that restocking must leave in the player's purse.
function ns:GoldFloor()
	local restock = ns.db and ns.db.vendor and ns.db.vendor.restock
	local floor = restock and tonumber(restock.keepGold) or 0
	if floor < 0 then
		floor = 0
	end
	return floor
end

local function MerchantIndex(itemID)
	for index = 1, GetMerchantNumItems() or 0 do
		if GetMerchantItemID(index) == itemID then
			return index
		end
	end
end

-- Buys one list entry. Returns a purchase record to check later, or nil when nothing was
-- ordered, plus the copper committed.
local function BuyEntry(itemID, need, budget)
	local index = MerchantIndex(itemID)
	if not index then
		return nil, 0
	end
	local _, _, price, stack, available, _, _, extended = MerchantItemInfo(index)
	price = price or 0
	stack = (stack and stack > 0) and stack or 1
	if extended then
		return nil, 0
	end
	local batches = math.ceil(need / stack)
	local reason
	if type(available) == "number" and available >= 0 and available < batches then
		batches = available
		reason = "the merchant has no more"
	end
	if price > 0 then
		local affordable = math.floor(math.max(budget, 0) / price)
		if affordable < batches then
			batches = affordable
			reason = ns:GoldFloor() > 0 and "your gold floor" or "not enough gold"
		end
	end
	if price <= 0 or batches < 1 then
		ns:Say("restock", "Cannot restock " .. ns:ItemLabel(itemID) .. ": " .. (reason or "it has no price") .. ".")
		return nil, 0
	end
	local before = Vendor.CountInBags(itemID)
	BuyMerchantItem(index, batches)
	return { itemID = itemID, before = before, need = need, price = price, stack = stack, batches = batches, reason = reason },
		price * batches
end

local function Arrived(purchase)
	return Vendor.CountInBags(purchase.itemID) - purchase.before
end

-- Says what really arrived for each purchase and returns the totals.
local function Report(purchases)
	local boughtItems, spent = 0, 0
	for i = 1, #purchases do
		local purchase = purchases[i]
		local got = math.max(Arrived(purchase), 0)
		local label = ns:ItemLabel(purchase.itemID)
		if got <= 0 then
			ns:Say("restock", "Could not restock " .. label .. ". Nothing arrived in your bags.")
		else
			local paidBatches = math.min(math.ceil(got / purchase.stack), purchase.batches)
			local cost = purchase.price * paidBatches
			boughtItems = boughtItems + got
			spent = spent + cost
			ns:Say("restock", "Restocked " .. label .. " x" .. got .. " for " .. ns:CoinText(cost))
			if got < purchase.need then
				ns:Say("restock", "Still short " .. (purchase.need - got) .. " " .. label
					.. (purchase.reason and (": " .. purchase.reason) or "") .. ".")
			end
		end
	end
	return boughtItems, spent
end

local function AllArrived(purchases)
	for i = 1, #purchases do
		local purchase = purchases[i]
		if Arrived(purchase) < math.min(purchase.need, purchase.batches * purchase.stack) then
			return false
		end
	end
	return true
end

-- Orders everything that is short, then calls done(itemsBought, copperSpent) once the bags
-- show what arrived (or after about two seconds).
function Vendor:Restock(done)
	done = done or function() end
	local restock = ns.db.vendor.restock
	if not restock or restock.enabled == false or not GetMerchantNumItems or not GetMerchantItemID or not BuyMerchantItem then
		done(0, 0)
		return
	end
	local budget = GetMoney() - ns:GoldFloor()
	local purchases = {}
	for _, entry in ipairs(ns:RestockList()) do
		local itemID = entry.id
		local want = tonumber(entry.count) or 0
		if want > 0 and not ns.db.vendor.alwaysSell[itemID] then
			local need = want - Vendor.CountInBags(itemID)
			if need > 0 then
				local purchase, committed = BuyEntry(itemID, need, budget)
				if purchase then
					purchases[#purchases + 1] = purchase
					budget = budget - committed
				end
			end
		end
	end
	if #purchases == 0 then
		done(0, 0)
		return
	end
	local checks = 0
	local function Check()
		checks = checks + 1
		if checks < MAX_CHECKS and not AllArrived(purchases) then
			C_Timer.After(CHECK_DELAY, Check)
			return
		end
		done(Report(purchases))
	end
	C_Timer.After(CHECK_DELAY, Check)
end

-- "Restock this" and "Preview" buttons on the merchant window ------------------------------

local hoveredMerchant

local function AddHoveredRestock()
	if not hoveredMerchant or not GetMerchantItemID then
		return
	end
	local itemID = GetMerchantItemID(hoveredMerchant)
	if not itemID then
		return
	end
	if ns:RestockCount(itemID) then
		ns:Print("Already restocking " .. ns:ItemLabel(itemID))
		return
	end
	local _, _, _, stack = MerchantItemInfo(hoveredMerchant)
	ns:SetRestock(itemID, (stack and stack > 0) and stack or 1)
	ns:Print("Will restock " .. ns:ItemLabel(itemID))
	if ns.Settings and ns.Settings.Refresh then
		ns.Settings:Refresh()
	end
end

function Vendor.HookMerchantButtons()
	if not MerchantFrame or MerchantFrame.ZephyrRestock then
		return
	end
	local button = CreateFrame("Button", nil, MerchantFrame, "UIPanelButtonTemplate")
	button:SetSize(120, 22)
	button:SetPoint("TOPRIGHT", MerchantFrame, "TOPRIGHT", -40, -32)
	button:SetText("Restock this")
	button:SetScript("OnClick", AddHoveredRestock)
	MerchantFrame.ZephyrRestock = button
	local preview = CreateFrame("Button", nil, MerchantFrame, "UIPanelButtonTemplate")
	preview:SetSize(80, 22)
	preview:SetPoint("RIGHT", button, "LEFT", -6, 0)
	preview:SetText("Preview")
	preview:SetScript("OnClick", function()
		ns:PrintLines(Vendor:PreviewLines())
	end)
	preview:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local lines = Vendor:PreviewLines()
		for i = 1, #lines do
			GameTooltip:AddLine(lines[i], 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	preview:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	MerchantFrame.ZephyrPreview = preview
	for i = 1, 12 do
		local slot = _G["MerchantItem" .. i .. "ItemButton"]
		if slot and not slot.ZephyrRestock then
			slot.ZephyrRestock = true
			slot:HookScript("OnEnter", function(self)
				local page = MerchantFrame.page or 1
				local per = MERCHANT_ITEMS_PER_PAGE or 10
				hoveredMerchant = self:GetID() + ((page - 1) * per)
			end)
		end
	end
end
