local _, ns = ...

-- Bag value: what your bags would fetch at a vendor, and how much of that is junk.
-- Bank deposit: one button at the bank that moves trade goods out of your bags.

local POOR = (Enum and Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
local TRADE_GOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local DEPOSIT_PACE = 0.15
local DEPOSIT_MAX = 80

local function BagIDs()
	local ids = {}
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
		ids[#ids + 1] = bag
	end
	return ids
end

local function BagWorth()
	local total, junk, junkItems = 0, 0, 0
	if not C_Container or not C_Container.GetContainerItemInfo then
		return total, junk, junkItems
	end
	local bags = BagIDs()
	for i = 1, #bags do
		local slots = C_Container.GetContainerNumSlots(bags[i]) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bags[i], slot)
			if info and info.itemID and not info.hasNoValue then
				local _, _, quality, _, _, _, _, _, _, _, price = C_Item.GetItemInfo(info.hyperlink or info.itemID)
				if price and price > 0 then
					local value = price * (info.stackCount or 1)
					total = total + value
					if (quality or info.quality) == POOR then
						junk = junk + value
						junkItems = junkItems + (info.stackCount or 1)
					end
				end
			end
		end
	end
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

local depositing = false

local function DepositCandidates()
	local found = {}
	local restock = ns.RestockCount
	if not C_Item or not C_Item.GetItemInfoInstant or not C_Container or not C_Container.GetContainerItemInfo then
		return found
	end
	local bags = BagIDs()
	for i = 1, #bags do
		local slots = C_Container.GetContainerNumSlots(bags[i]) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bags[i], slot)
			local itemID = info and info.itemID
			if itemID and not info.isLocked then
				local classID = select(6, C_Item.GetItemInfoInstant(itemID))
				local keep = ns:ModuleOption("deposit", "skipRestock") and restock and ns:RestockCount(itemID)
				if classID == TRADE_GOODS and not keep then
					found[#found + 1] = { bag = bags[i], slot = slot }
				end
			end
		end
	end
	return found
end

local function Deposit()
	if depositing then
		return
	end
	if InCombatLockdown and InCombatLockdown() then
		ns:Print("Not in combat.")
		return
	end
	local queue = DepositCandidates()
	if #queue == 0 then
		ns:Print("No trade goods in your bags.")
		return
	end
	depositing = true
	local index, moved = 0, 0
	local function Step()
		index = index + 1
		local entry = queue[index]
		local bankFrame = _G.BankFrame
		if not entry or index > DEPOSIT_MAX or not (bankFrame and bankFrame:IsShown()) or (InCombatLockdown and InCombatLockdown()) then
			depositing = false
			ns:Say("info", "Moved " .. moved .. " stacks of trade goods to the bank.")
			return
		end
		local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
		if info and info.itemID then
			C_Container.UseContainerItem(entry.bag, entry.slot)
			moved = moved + 1
		end
		C_Timer.After(DEPOSIT_PACE, Step)
	end
	Step()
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
