local _, ns = ...

local Vendor = {}
ns.Vendor = Vendor

local POOR = (Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
local FIRST_BAG = 0
local LAST_BAG = 4

local merchantOpen = false
local repairedThisVisit = false
local brokePrinted = false
local sellHalted = false
local sellWaves = 0
local refusedItems = {}
local skippedLimit = {}
local lastSellID

local function PaceSell(sellOne)
	sellWaves = sellWaves + 1
	local tries = 0
	local function step()
		if not merchantOpen or sellHalted or tries >= 40 then
			local hitCap = tries >= 40 and merchantOpen and not sellHalted
			sellWaves = sellWaves - 1
			if hitCap and sellOne(true) then
				ns:Say("sell", "Stopped selling after 40 items. Talk to the merchant again to sell the rest.")
			end
			return
		end
		tries = tries + 1
		if sellOne() then
			C_Timer.After(0.2, step)
		else
			sellWaves = sellWaves - 1
		end
	end
	step()
end

local function WhenSellingDone(done)
	if sellWaves > 0 and merchantOpen then
		C_Timer.After(0.2, function()
			WhenSellingDone(done)
		end)
		return
	end
	C_Timer.After(0.6, done)
end
local confirmHooked = false

local function ItemInfo(linkOrID)
	if not linkOrID then
		return
	end
	if C_Item and C_Item.GetItemInfo then
		return C_Item.GetItemInfo(linkOrID)
	end
	if GetItemInfo then
		return GetItemInfo(linkOrID)
	end
end

local function ContainerInfo(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if type(info) == "table" then
		return info
	end
	local link = C_Container.GetContainerItemLink(bag, slot)
	local itemID = C_Container.GetContainerItemID(bag, slot)
	if not itemID and not link then
		return nil
	end
	return { hyperlink = link, itemID = itemID }
end

local function IsBlizzardJunk(bag, slot)
	local info = ContainerInfo(bag, slot)
	if not info or info.isLocked then
		return false
	end
	local itemID = info.itemID
	local link = info.hyperlink
	if not itemID and link then
		itemID = tonumber(link:match("item:(%d+)"))
	end
	if not itemID or ns.db.vendor.neverSell[itemID] then
		return false
	end
	local name, _, quality, _, _, _, _, _, _, _, sellPrice = ItemInfo(link or itemID)
	quality = quality or info.quality
	if quality ~= POOR then
		return false
	end
	if info.hasNoValue then
		return false
	end
	if name and sellPrice and sellPrice <= 0 then
		return false
	end
	return true, itemID, link or name
end

function Vendor:Evaluate(bag, slot)
	local info = ContainerInfo(bag, slot)
	if not info then
		return false, "empty"
	end
	local itemID = info.itemID
	local link = info.hyperlink
	if not itemID and link then
		itemID = tonumber(link:match("item:(%d+)"))
	end
	if itemID and ns.db.vendor.alwaysSell[itemID] then
		local name, _, _, _, _, _, _, _, _, _, sellPrice = ItemInfo(link or itemID)
		if name and sellPrice and sellPrice > 0 then
			return true, "always-sell", itemID, link or name
		end
	end
	if IsBlizzardJunk(bag, slot) then
		return true, "junk", itemID, link
	end
	return false, "skip"
end

local function ClickIfReady(button)
	if not button or not button.IsShown or not button:IsShown() then
		return false
	end
	if button.IsEnabled and not button:IsEnabled() then
		return false
	end
	button:Click()
	return true
end

local function ConfirmJunkPopup()
	local needle = _G.SELL_ALL_JUNK_ITEMS_POPUP or _G.SELL_ALL_JUNK_ITEMS
	for i = 1, STATICPOPUP_NUMDIALOGS or 4 do
		local popup = _G["StaticPopup" .. i]
		if popup and popup:IsShown() and popup.button1 then
			local data = popup.data
			local text = popup.text and popup.text.GetText and popup.text:GetText()
			local match = false
			if type(data) == "table" and needle and data.text == needle then
				match = true
			elseif type(data) == "string" and needle and data == needle then
				match = true
			elseif text and needle and text:find(needle, 1, true) then
				match = true
			elseif popup.which and tostring(popup.which):find("JUNK", 1, true) then
				match = true
			end
			if match then
				popup.button1:Click()
				ns:Debug("confirmed sell-all-junk popup")
				return
			end
		end
	end
end

local function HookJunkConfirm()
	if confirmHooked then
		return
	end
	confirmHooked = true
	for i = 1, STATICPOPUP_NUMDIALOGS or 4 do
		local popup = _G["StaticPopup" .. i]
		if popup then
			popup:HookScript("OnShow", function()
				if ns.enabled.sell and merchantOpen then
					ConfirmJunkPopup()
					C_Timer.After(0, ConfirmJunkPopup)
				end
			end)
		end
	end
	hooksecurefunc("StaticPopup_Show", function(which)
		if merchantOpen and ns.enabled.sell and which and tostring(which):find("JUNK", 1, true) then
			ConfirmJunkPopup()
			C_Timer.After(0, ConfirmJunkPopup)
		end
	end)
end

local function BagHasKeptPoor()
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = ContainerInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID and ns.db.vendor.neverSell[itemID] then
				local _, _, quality = ItemInfo(info.hyperlink or itemID)
				quality = quality or info.quality
				if quality == nil or quality == POOR then
					return true
				end
			end
		end
	end
	return false
end

local function SellOneKeptSafeJunk(dry)
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local junk, itemID = IsBlizzardJunk(bag, slot)
			if junk and not refusedItems[itemID] then
				if not dry and C_Container.UseContainerItem then
					lastSellID = itemID
					C_Container.UseContainerItem(bag, slot)
				end
				return true
			end
		end
	end
	return false
end

local function SellJunkRespectingKeep()
	PaceSell(SellOneKeptSafeJunk)
end

local function SellBlizzardJunk()
	if BagHasKeptPoor() then
		ns:Debug("selling junk around the keep list")
		SellJunkRespectingKeep()
		return true
	end
	if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems then
		local enabled = true
		if C_MerchantFrame.IsSellAllJunkEnabled then
			enabled = C_MerchantFrame.IsSellAllJunkEnabled()
		end
		if enabled then
			C_MerchantFrame.SellAllJunkItems()
			ns:Debug("SellAllJunkItems()")
			ConfirmJunkPopup()
			C_Timer.After(0, ConfirmJunkPopup)
			return true
		end
	end
	if ClickIfReady(_G.MerchantSellAllJunkButton) then
		ns:Debug("clicked MerchantSellAllJunkButton")
		ConfirmJunkPopup()
		C_Timer.After(0, ConfirmJunkPopup)
		return true
	end
	ns:Debug("blizzard junk sell not available")
	return false
end

local function StackSaleValue(sellPrice, stackCount)
	return (sellPrice or 0) * (stackCount or 1)
end

local function StackOverLimit(sellPrice, stackCount)
	local limit = 0
	if ns.db and ns.db.vendor then
		limit = tonumber(ns.db.vendor.sellWarnAbove) or 0
	end
	if limit <= 0 then
		return false
	end
	return StackSaleValue(sellPrice, stackCount) > limit
end

local function CollectSales()
	local grouped = {}
	local order = {}
	local blocked = {}
	local function add(itemID, label, count, sellPrice)
		if not grouped[itemID] then
			grouped[itemID] = { label = label, count = 0 }
			order[#order + 1] = itemID
		end
		local entry = grouped[itemID]
		entry.count = entry.count + (count or 1)
		if sellPrice and sellPrice > 0 then
			entry.price = sellPrice
		end
	end
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = ContainerInfo(bag, slot)
			local junk, itemID, label = IsBlizzardJunk(bag, slot)
			if junk and itemID then
				local _, _, _, _, _, _, _, _, _, _, sellPrice = ItemInfo((info and info.hyperlink) or itemID)
				add(itemID, label or ns:ItemLabel(itemID), info and info.stackCount or 1, sellPrice)
			elseif info and info.itemID and ns.db.vendor.alwaysSell[info.itemID] and not ns.db.vendor.neverSell[info.itemID] then
				local name, _, quality, _, _, _, _, _, _, _, sellPrice = ItemInfo(info.hyperlink or info.itemID)
				local stack = info.stackCount or 1
				if quality ~= POOR and name and sellPrice and sellPrice > 0 then
					if StackOverLimit(sellPrice, stack) then
						blocked[info.itemID] = true
					elseif not blocked[info.itemID] then
						add(info.itemID, info.hyperlink or name, stack, sellPrice)
					end
				end
			end
		end
	end
	local entries = {}
	local total = 0
	local soldItems = 0
	for i = 1, #order do
		local entry = grouped[order[i]]
		entries[#entries + 1] = entry
		soldItems = soldItems + entry.count
		if entry.price and entry.price > 0 then
			total = total + (entry.price * entry.count)
		end
	end
	return entries, total, soldItems
end

local function PlannedSales()
	local entries, total, soldItems = CollectSales()
	local parts = {}
	local shown = math.min(#entries, 8)
	for i = 1, shown do
		local entry = entries[i]
		parts[i] = entry.label .. (entry.count > 1 and (" x" .. entry.count) or "")
	end
	if #entries > shown then
		parts[#parts + 1] = "and " .. (#entries - shown) .. " more"
	end
	return table.concat(parts, ", "), total, soldItems
end

function Vendor:PreviewLines()
	local entries, total = CollectSales()
	if #entries == 0 then
		return { "Nothing to sell." }
	end
	local lines = {}
	for i = 1, #entries do
		local entry = entries[i]
		lines[#lines + 1] = entry.label .. " x" .. entry.count
	end
	lines[#lines + 1] = "Worth about " .. ns:CoinText(total) .. "."
	return lines
end

local function SellOneAlways(dry)
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = ContainerInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID and ns.db.vendor.alwaysSell[itemID] and not ns.db.vendor.neverSell[itemID] and not refusedItems[itemID] and not skippedLimit[itemID] then
				local name, _, quality, _, _, _, _, _, _, _, sellPrice = ItemInfo(info.hyperlink or itemID)
				local stack = info.stackCount or 1
				if quality ~= POOR and name and sellPrice and sellPrice > 0 then
					if StackOverLimit(sellPrice, stack) then
						skippedLimit[itemID] = true
						local link = info.hyperlink or name
						ns:Say("sell", "Skipped " .. link .. ": worth " .. ns:CoinText(StackSaleValue(sellPrice, stack)) .. ", above your sell limit.")
					else
						if not dry then
							ns:Debug("selling always-sell " .. (info.hyperlink or name))
							if C_Container.UseContainerItem then
								lastSellID = itemID
								C_Container.UseContainerItem(bag, slot)
							end
						end
						return true
					end
				end
			end
		end
	end
	return false
end

local function SellAlwaysList()
	if not ns.enabled.sell then
		return
	end
	PaceSell(SellOneAlways)
end

function Vendor:RepairNow(quiet)
	if repairedThisVisit then
		return
	end
	if not ns.enabled.repair then
		ns:Debug("repair skipped: module off")
		return
	end
	if not merchantOpen then
		ns:Debug("repair skipped: merchant closed")
		return
	end

	local cost = GetRepairAllCost and (GetRepairAllCost() or 0) or 0
	if CanMerchantRepair and not CanMerchantRepair() then
		ns:Debug("repair skipped: merchant cannot repair")
		return
	end
	if cost <= 0 then
		ns:Debug("repair skipped: nothing to repair")
		return
	end
	if not Vendor:ShouldRepair() then
		ns:Debug("repair skipped: above threshold")
		return
	end
	if GetMoney() < cost then
		if not quiet and not brokePrinted then
			brokePrinted = true
			ns:Say("repair", "cannot afford repair (" .. ns:CoinText(cost) .. ")")
		end
		ns:Debug("repair skipped: not enough gold, cost " .. cost)
		return
	end
	local repairAll = RepairAllItems or (C_MerchantFrame and C_MerchantFrame.RepairAllItems)
	if not repairAll then
		ns:Debug("repair skipped: no repair API")
		return
	end
	repairedThisVisit = true
	if RepairAllItems then
		RepairAllItems(false)
	else
		C_MerchantFrame.RepairAllItems()
	end
	ns:Say("repair", "Mended for " .. ns:CoinText(cost))
	ns:Debug("RepairAllItems(player) cost=" .. cost)
	return cost
end

function Vendor:ShouldRepair()
	local threshold = ns.db.vendor.repairBelow or 100
	local sum, count, broken = 0, 0, false
	for slot = 1, 18 do
		if GetInventoryItemDurability then
			local current, max = GetInventoryItemDurability(slot)
			if current and max and max > 0 then
				sum = sum + (current / max)
				count = count + 1
				if current <= 0 then
					broken = true
				end
			end
		end
	end
	if count == 0 then
		return false
	end
	if broken then
		return true
	end
	return (sum / count) * 100 < threshold
end

local function StartVendorPass()
	if not merchantOpen then
		return
	end
	if ns:HoldSkip() then
		ns:Debug("vendor pass skipped: waiting")
		return
	end
	ns:RefreshEnabled()
	local restockOn = ns.db.vendor.restock and ns.db.vendor.restock.enabled ~= false and ns:RestockList()[1]
	if not ns.enabled.sell and not ns.enabled.repair and not restockOn then
		ns:Debug("vendor pass skipped: sell and repair off")
		return
	end

	ns:Debug("vendor pass start sell=" .. tostring(ns.enabled.sell) .. " repair=" .. tostring(ns.enabled.repair))

	local moneyBefore = GetMoney and GetMoney() or 0
	local soldText = ""
	local soldItems = 0
	if ns.enabled.sell then
		local text, _, count = PlannedSales()
		soldText = text or ""
		soldItems = count or 0
		SellBlizzardJunk()
		SellAlwaysList()
	end
	WhenSellingDone(function()
		if not merchantOpen then
			return
		end
		local gained = (GetMoney and GetMoney() or 0) - moneyBefore
		if gained < 0 then
			gained = 0
		end
		if gained > 0 then
			if soldText ~= "" then
				ns:Say("sell", "Sold " .. soldText .. " for " .. ns:CoinText(gained))
			else
				ns:Say("sell", "Sold for " .. ns:CoinText(gained))
			end
			ns:Say("sell", "The Buyback tab has them if you change your mind.")
		end
		local restocked, restockCopper = Vendor:Restock()
		ConfirmJunkPopup()
		local repairCopper = Vendor:RepairNow()
		restocked = restocked or 0
		restockCopper = restockCopper or 0
		repairCopper = repairCopper or 0
		if ns.Stats and (gained > 0 or restocked > 0 or repairCopper > 0) then
			local recordedItems = 0
			if gained > 0 then
				recordedItems = soldItems or 0
			end
			ns.Stats:Record("vendor", {
				soldItems = recordedItems,
				soldCopper = gained,
				repairCopper = repairCopper,
				restocked = restocked,
				restockCopper = restockCopper,
			})
		end
	end)
end

local function CountInBags(itemID)
	local count = 0
	for bag = FIRST_BAG, LAST_BAG do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = ContainerInfo(bag, slot)
			if info and info.itemID == itemID then
				count = count + (info.stackCount or 1)
			end
		end
	end
	return count
end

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

function Vendor:Restock()
	local boughtItems = 0
	local spent = 0
	local restock = ns.db.vendor.restock
	if not restock or restock.enabled == false then
		return boughtItems, spent
	end
	if not GetMerchantNumItems or not GetMerchantItemID or not BuyMerchantItem then
		return boughtItems, spent
	end
	local num = GetMerchantNumItems() or 0
	for _, entry in ipairs(ns:RestockList()) do
		local itemID = entry.id
		local want = tonumber(entry.count) or 0
		if want > 0 and not ns.db.vendor.alwaysSell[itemID] then
			local need = want - CountInBags(itemID)
			for index = 1, num do
				if need <= 0 then
					break
				end
				if GetMerchantItemID(index) == itemID then
					local _, _, price, stack, available, _, _, extended = MerchantItemInfo(index)
					price = price or 0
					stack = (stack and stack > 0) and stack or 1
					if extended then
						break
					end
					local batches = math.ceil(need / stack)
					if type(available) == "number" and available >= 0 and available < batches then
						batches = available
					end
					if price > 0 then
						local affordable = math.floor(GetMoney() / price)
						if affordable < batches then
							batches = affordable
						end
					end
					if price <= 0 or batches < 1 then
						ns:Say("restock", "Cannot restock " .. ns:ItemLabel(itemID) .. " (" .. ns:CoinText(price) .. ")")
						break
					end
					BuyMerchantItem(index, batches)
					local bought = math.min(need, batches * stack)
					local cost = price * batches
					boughtItems = boughtItems + bought
					spent = spent + cost
					ns:Say("restock", "Restocked " .. ns:ItemLabel(itemID) .. " x" .. bought .. " for " .. ns:CoinText(cost))
					if bought < need then
						ns:Say("restock", "Cannot restock " .. ns:ItemLabel(itemID) .. " (" .. ns:CoinText(price) .. ")")
					end
					break
				end
			end
		end
	end
	return boughtItems, spent
end

function Vendor:OnMerchantShow()
	if merchantOpen then
		return
	end
	merchantOpen = true
	repairedThisVisit = false
	brokePrinted = false
	sellHalted = false
	wipe(refusedItems)
	wipe(skippedLimit)
	lastSellID = nil
	HookJunkConfirm()
	ns:Debug("merchant opened")
	C_Timer.After(0, StartVendorPass)
end

function Vendor:OnMerchantClosed()
	merchantOpen = false
	ns:Debug("merchant closed")
	if ns.Marks then
		ns.Marks:Update()
	end
end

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

local function HookMerchantRestock()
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
		local lines = Vendor:PreviewLines()
		for i = 1, #lines do
			ns:Print(lines[i])
		end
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

function Vendor:Start()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("MERCHANT_SHOW")
	frame:RegisterEvent("ADDON_LOADED")
	frame:RegisterEvent("MERCHANT_CLOSED")
	frame:RegisterEvent("UI_ERROR_MESSAGE")
	if Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant then
		frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
	frame:SetScript("OnEvent", function(_, event, arg1, arg2)
		if event == "UI_ERROR_MESSAGE" then
			if merchantOpen and arg2 == ERR_VENDOR_DOESNT_BUY and lastSellID then
				-- This merchant will not take that one item; keep selling the rest.
				refusedItems[lastSellID] = true
				ns:Debug("vendor refused item " .. lastSellID .. ", skipping it")
			elseif merchantOpen and (arg2 == ERR_VENDOR_DOESNT_BUY or arg2 == ERR_TOO_MUCH_GOLD) then
				sellHalted = true
				ns:Debug("sell halted: vendor refused or gold capped")
			end
			return
		end
		if event == "ADDON_LOADED" and arg1 == "Blizzard_MerchantFrame" then
			HookMerchantRestock()
			return
		end
		if event == "MERCHANT_SHOW" then
			HookMerchantRestock()
			self:OnMerchantShow()
		elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and arg1 == Enum.PlayerInteractionType.Merchant then
			self:OnMerchantShow()
		elseif event == "MERCHANT_CLOSED" then
			self:OnMerchantClosed()
		end
	end)
end
