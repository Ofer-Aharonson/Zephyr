local _, ns = ...

-- Bag value: what your bags would fetch at a vendor, and how much of that is junk.
-- Bank deposit: one button at the bank that moves trade goods out of your bags.

local POOR = (Enum and Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
local TRADE_GOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7

local function BagWorth()
	local total, junk, junkItems = 0, 0, 0
	ns.Containers.Each(ns.Containers.BagIDs(), function(_, _, info)
		if info.hasNoValue then
			return
		end
		local _, _, quality, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(info.hyperlink or info.itemID)
		if price and price > 0 then
			local value = price * (info.stackCount or 1)
			total = total + value
			if (quality or info.quality) == POOR then
				junk = junk + value
				junkItems = junkItems + (info.stackCount or 1)
			end
		end
	end)
	return total, junk, junkItems
end

local function WorthLines()
	local total, junk, junkItems = BagWorth()
	local lines = { "Bags worth " .. ns:CoinText(total) .. " at a vendor" }
	if junk > 0 then
		lines[#lines + 1] = "Junk: " .. junkItems .. " items, " .. ns:CoinText(junk)
	end
	return lines
end

local hookedBackpack = false

local function HookBackpack()
	if hookedBackpack then
		return
	end
	local button = _G.MainMenuBarBackpackButton
	if not button or not button.HookScript then
		return
	end
	hookedBackpack = true
	button:HookScript("OnEnter", function(self)
		if not ns:ModuleOn("bagvalue") then
			return
		end
		if not GameTooltip:IsOwned(self) then
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		end
		local lines = WorthLines()
		for i = 1, #lines do
			GameTooltip:AddLine(lines[i], 1, 0.82, 0)
		end
		if ns.Gold and ns:ModuleOn("gold") then
			local goldLines = ns.Gold:TooltipLines()
			for i = 1, #goldLines do
				GameTooltip:AddLine(goldLines[i], 1, 1, 1)
			end
		end
		GameTooltip:Show()
	end)
end

ns:RegisterModule({
	key = "bagvalue",
	name = "Bag value",
	desc = "Shows what your bags are worth at a vendor, and how much of it is junk.",
	never = "Only a number. Nothing is sold until you open a merchant.",
	default = true,
	commands = {
		worth = function()
			ns:PrintLines(WorthLines())
		end,
	},
	summary = function()
		return WorthLines()
	end,
	start = HookBackpack,
})

-- Bank deposit ---------------------------------------------------------------------------

local function DepositCandidates()
	local found = {}
	if not C_Item or not C_Item.GetItemInfoInstant then
		return found
	end
	ns.Containers.Each(ns.Containers.BagIDs(), function(bag, slot, info)
		if info.isLocked then
			return
		end
		local classID = select(6, C_Item.GetItemInfoInstant(info.itemID))
		local keep = ns:ModuleOption("deposit", "skipRestock") and ns:RestockCount(info.itemID)
		if classID == TRADE_GOODS and not keep then
			found[#found + 1] = { bag = bag, slot = slot, itemID = info.itemID }
		end
	end)
	return found
end

local function Deposit()
	local queue = DepositCandidates()
	if #queue == 0 then
		ns:Print("No trade goods in your bags.")
		return
	end
	ns.Containers.Move(queue, function(moved)
		ns:Say("info", "Moved " .. moved .. " stacks of trade goods to the bank.")
	end)
end

local depositButton

local function ShowDepositButton()
	local bankFrame = _G.BankFrame
	if not bankFrame then
		return
	end
	if not depositButton then
		depositButton = CreateFrame("Button", nil, bankFrame, "UIPanelButtonTemplate")
		depositButton:SetSize(150, 22)
		depositButton:SetPoint("TOPLEFT", bankFrame, "TOPRIGHT", -30, -40)
		depositButton:SetText("Deposit trade goods")
		depositButton:SetScript("OnClick", Deposit)
		depositButton:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText("Deposit trade goods")
			GameTooltip:AddLine("Moves cloth, herbs, ore, leather and other trade goods from your bags into the bank.", 1, 1, 1, true)
			if ns:ModuleOption("deposit", "skipRestock") then
				GameTooltip:AddLine("Items on your Restock list stay in your bags.", 0.72, 0.72, 0.72, true)
			end
			GameTooltip:Show()
		end)
		depositButton:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
	end
	if ns:ModuleOn("deposit") then
		depositButton:Show()
	else
		depositButton:Hide()
	end
end

ns:RegisterModule({
	key = "deposit",
	name = "Bank deposit button",
	desc = "A button beside the bank that moves trade goods from your bags into it.",
	never = "Only when you click it, never in combat, and it stops if the bank closes.",
	default = true,
	options = {
		{ key = "skipRestock", name = "Keep Restock items in bags", default = true },
	},
	start = function()
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("BANKFRAME_OPENED")
		frame:SetScript("OnEvent", ShowDepositButton)
	end,
	refresh = function()
		if depositButton then
			ShowDepositButton()
		end
	end,
})
