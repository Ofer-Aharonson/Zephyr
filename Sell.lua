local _, ns = ...

-- Sells what SellPlan.lua picked: junk first (the game's own "sell all junk" when nothing grey
-- is on the Keep list), then the Sell list, one item every 0.2 seconds.

local Vendor = ns.Vendor or {}
ns.Vendor = Vendor

local MAX_PER_WAVE = 40
local PACE = 0.2
local visit = Vendor.visit
local confirmHooked = false

-- Runs sellOne() until it has nothing left, the merchant closes, or 40 items went.
local function PaceSell(sellOne)
	visit.waves = visit.waves + 1
	local tries = 0
	local function step()
		if not visit.open or visit.halted or tries >= MAX_PER_WAVE then
			local hitCap = tries >= MAX_PER_WAVE and visit.open and not visit.halted
			visit.waves = visit.waves - 1
			if hitCap and sellOne(true) then
				ns:Say("sell", "Stopped selling after 40 items. Talk to the merchant again to sell the rest.")
			end
			return
		end
		tries = tries + 1
		if sellOne() then
			C_Timer.After(PACE, step)
		else
			visit.waves = visit.waves - 1
		end
	end
	step()
end

-- Calls done() once every selling wave has finished and the gold has had time to arrive.
function Vendor.WhenSellingDone(done)
	if visit.waves > 0 and visit.open then
		C_Timer.After(PACE, function()
			Vendor.WhenSellingDone(done)
		end)
		return
	end
	C_Timer.After(0.6, done)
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

function Vendor.ConfirmJunkPopup()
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

local function ConfirmNowAndNextFrame()
	Vendor.ConfirmJunkPopup()
	C_Timer.After(0, Vendor.ConfirmJunkPopup)
end

function Vendor.HookJunkConfirm()
	if confirmHooked then
		return
	end
	confirmHooked = true
	for i = 1, STATICPOPUP_NUMDIALOGS or 4 do
		local popup = _G["StaticPopup" .. i]
		if popup then
			popup:HookScript("OnShow", function()
				if ns.enabled.sell and visit.open then
					ConfirmNowAndNextFrame()
				end
			end)
		end
	end
	hooksecurefunc("StaticPopup_Show", function(which)
		if visit.open and ns.enabled.sell and which and tostring(which):find("JUNK", 1, true) then
			ConfirmNowAndNextFrame()
		end
	end)
end

local function UseSlot(bag, slot, itemID)
	if C_Container.UseContainerItem then
		visit.lastSellID = itemID
		C_Container.UseContainerItem(bag, slot)
	end
end

-- Sells one grey item that is not on the Keep list. dry only reports whether one is left.
local function SellOneJunk(dry)
	return Vendor.EachBagItem(function(bag, slot)
		local junk, itemID = Vendor.IsJunk(bag, slot)
		if junk and not visit.refused[itemID] then
			if not dry then
				UseSlot(bag, slot, itemID)
			end
			return true
		end
		return false
	end)
end

local function SellJunk()
	if Vendor.BagHasKeptPoor() then
		ns:Debug("selling junk around the keep list")
		PaceSell(SellOneJunk)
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
			ConfirmNowAndNextFrame()
			return true
		end
	end
	if ClickIfReady(_G.MerchantSellAllJunkButton) then
		ns:Debug("clicked MerchantSellAllJunkButton")
		ConfirmNowAndNextFrame()
		return true
	end
	-- No "sell all junk" on this client: sell the grey items one at a time.
	ns:Debug("selling junk one item at a time")
	PaceSell(SellOneJunk)
	return true
end

-- Sells one Sell-list item, skipping stacks above the sell limit.
local function SellOneListed(dry)
	return Vendor.EachBagItem(function(bag, slot, info)
		local itemID = info.itemID
		if not itemID or visit.refused[itemID] or visit.skippedLimit[itemID] then
			return false
		end
		local name, sellPrice, stack = Vendor.SellListItem(info)
		if not name then
			return false
		end
		if Vendor.OverLimit(sellPrice, stack) then
			visit.skippedLimit[itemID] = true
			ns:Say("sell", "Skipped " .. (info.hyperlink or name) .. ": worth "
				.. ns:CoinText(Vendor.StackValue(sellPrice, stack)) .. ", above your sell limit.")
			return false
		end
		if not dry then
			ns:Debug("selling always-sell " .. (info.hyperlink or name))
			UseSlot(bag, slot, itemID)
		end
		return true
	end)
end

-- Starts selling junk and the Sell list. Use Vendor.WhenSellingDone to wait for it.
function Vendor.SellAll()
	if not ns.enabled.sell then
		return
	end
	SellJunk()
	PaceSell(SellOneListed)
end
