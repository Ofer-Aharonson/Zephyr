local _, ns = ...

-- Repairs gear with the player's own gold, once per merchant visit, when durability is below
-- the "Repair below" setting or a piece is broken.

local Vendor = ns.Vendor or {}
ns.Vendor = Vendor

local visit = Vendor.visit
local LAST_GEAR_SLOT = 18

function Vendor:ShouldRepair()
	local threshold = ns.db.vendor.repairBelow or 100
	local sum, count, broken = 0, 0, false
	for slot = 1, LAST_GEAR_SLOT do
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

-- Returns the copper spent, or nil when nothing was repaired.
function Vendor:RepairNow(quiet)
	if visit.repaired then
		return
	end
	if not ns.enabled.repair then
		ns:Debug("repair skipped: module off")
		return
	end
	if not visit.open then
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
		if not quiet and not visit.brokePrinted then
			visit.brokePrinted = true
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
	visit.repaired = true
	if RepairAllItems then
		RepairAllItems(false)
	else
		C_MerchantFrame.RepairAllItems()
	end
	ns:Say("repair", "Mended for " .. ns:CoinText(cost))
	ns:Debug("RepairAllItems(player) cost=" .. cost)
	return cost
end
