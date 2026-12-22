local _, ns = ...

-- One merchant visit, in order: sell (Sell.lua), repair (Repair.lua), restock (Restock.lua),
-- then one summary for the session log. Repair goes before restock so a tight purse mends
-- the gear first. Holding Shift when the merchant opens skips the whole visit.

local Vendor = ns.Vendor or {}
ns.Vendor = Vendor

local visit = Vendor.visit

local function RestockOn()
	local restock = ns.db.vendor.restock
	return restock and restock.enabled ~= false and ns:RestockList()[1] ~= nil
end

local function StartVendorPass()
	if not visit.open then
		return
	end
	if ns:HoldSkip() then
		ns:Debug("vendor pass skipped: waiting")
		return
	end
	ns:RefreshEnabled()
	if not ns.enabled.sell and not ns.enabled.repair and not RestockOn() then
		ns:Debug("vendor pass skipped: sell and repair off")
		return
	end

	ns:Debug("vendor pass start sell=" .. tostring(ns.enabled.sell) .. " repair=" .. tostring(ns.enabled.repair))

	local moneyBefore = GetMoney and GetMoney() or 0
	local soldText = ""
	local soldItems = 0
	if ns.enabled.sell then
		local text, _, count = Vendor.PlannedSales()
		soldText = text or ""
		soldItems = count or 0
		Vendor.SellAll()
	end
	Vendor.WhenSellingDone(function()
		if not visit.open then
			return
		end
		local gained = math.max((GetMoney and GetMoney() or 0) - moneyBefore, 0)
		if gained > 0 then
			if soldText ~= "" then
				ns:Say("sell", "Sold " .. soldText .. " for " .. ns:CoinText(gained))
			else
				ns:Say("sell", "Sold for " .. ns:CoinText(gained))
			end
			ns:Say("sell", "The Buyback tab has them if you change your mind.")
		end
		Vendor.ConfirmJunkPopup()
		local repairCopper = Vendor:RepairNow() or 0
		Vendor:Restock(function(restocked, restockCopper)
			if ns.Stats and (gained > 0 or restocked > 0 or repairCopper > 0) then
				ns.Stats:Record("vendor", {
					soldItems = gained > 0 and soldItems or 0,
					soldCopper = gained,
					repairCopper = repairCopper,
					restocked = restocked,
					restockCopper = restockCopper,
				})
			end
		end)
	end)
end

function Vendor:OnMerchantShow()
	if visit.open then
		return
	end
	visit.open = true
	visit.repaired = false
	visit.brokePrinted = false
	visit.halted = false
	wipe(visit.refused)
	wipe(visit.skippedLimit)
	visit.lastSellID = nil
	Vendor.HookJunkConfirm()
	ns:Debug("merchant opened")
	C_Timer.After(0, StartVendorPass)
end

function Vendor:OnMerchantClosed()
	visit.open = false
	ns:Debug("merchant closed")
	if ns.Marks then
		ns.Marks:Update()
	end
end

local function OnSellError(message)
	if not visit.open then
		return
	end
	if message == ERR_VENDOR_DOESNT_BUY and visit.lastSellID then
		-- This merchant will not take that one item; keep selling the rest.
		visit.refused[visit.lastSellID] = true
		ns:Debug("vendor refused item " .. visit.lastSellID .. ", skipping it")
	elseif message == ERR_VENDOR_DOESNT_BUY or message == ERR_TOO_MUCH_GOLD then
		visit.halted = true
		ns:Debug("sell halted: vendor refused or gold capped")
	end
end

function Vendor:Start()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("MERCHANT_SHOW")
	frame:RegisterEvent("ADDON_LOADED")
	frame:RegisterEvent("MERCHANT_CLOSED")
	frame:RegisterEvent("UI_ERROR_MESSAGE")
	local merchantType = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
	if merchantType then
		frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
	end
	frame:SetScript("OnEvent", function(_, event, arg1, arg2)
		if event == "UI_ERROR_MESSAGE" then
			OnSellError(arg2)
		elseif event == "ADDON_LOADED" then
			if arg1 == "Blizzard_MerchantFrame" then
				Vendor.HookMerchantButtons()
			end
		elseif event == "MERCHANT_SHOW" then
			Vendor.HookMerchantButtons()
			self:OnMerchantShow()
		elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
			if arg1 == merchantType then
				self:OnMerchantShow()
			end
		elseif event == "MERCHANT_CLOSED" then
			self:OnMerchantClosed()
		end
	end)
end
