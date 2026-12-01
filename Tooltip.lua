local _, ns = ...

-- Adds one line to bag item tooltips: what Zephyr will do with this item at a merchant.

local Tooltip = {}
ns.Tooltip = Tooltip

local POOR = (Enum and Enum.ItemQuality and Enum.ItemQuality.Poor) or 0

local function AddLine(tip, bag, slot)
	if not tip or not ns.db or type(ns.db.vendor) ~= "table" or ns.db.vendor.tooltip == false then
		return
	end
	if not ns.enabled.sell or not C_Container or not C_Container.GetContainerItemInfo then
		return
	end
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local itemID = info and info.itemID
	if not itemID then
		return
	end
	local vendor = ns.db.vendor
	local count = info.stackCount or 1
	local quality, sellPrice
	if C_Item and C_Item.GetItemInfo then
		local _
		_, _, quality, _, _, _, _, _, _, _, sellPrice = C_Item.GetItemInfo(info.hyperlink or itemID)
	end
	quality = quality or info.quality

	if vendor.neverSell and vendor.neverSell[itemID] then
		if quality == POOR or (vendor.alwaysSell and vendor.alwaysSell[itemID]) then
			tip:AddLine("Zephyr keeps this (Keep list).", 0.45, 0.7, 0.35)
			tip:Show()
		end
		return
	end

	if not ns.Vendor or not ns.Vendor.Evaluate or not sellPrice or sellPrice <= 0 then
		return
	end
	if not ns.Vendor:Evaluate(bag, slot) then
		return
	end
	local value = sellPrice * count
	local limit = tonumber(vendor.sellWarnAbove) or 0
	if limit > 0 and quality ~= POOR and value > limit then
		tip:AddLine("Zephyr skips this: worth more than your sell limit.", 0.72, 0.72, 0.72)
	else
		tip:AddLine("Zephyr sells this for " .. ns:CoinText(value) .. ".", 1, 0.82, 0)
	end
	tip:Show()
end

function Tooltip:Start()
	if GameTooltip and GameTooltip.SetBagItem and hooksecurefunc then
		hooksecurefunc(GameTooltip, "SetBagItem", function(tip, bag, slot)
			AddLine(tip, bag, slot)
		end)
	end
end
