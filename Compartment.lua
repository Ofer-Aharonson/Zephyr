local _, ns = ...

-- Zephyr's line in the game's addon list by the minimap. Click opens or closes the window.

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	if not AddonCompartmentFrame or not AddonCompartmentFrame.RegisterAddon then
		return
	end
	AddonCompartmentFrame:RegisterAddon({
		text = "Zephyr",
		icon = "Interface\\AddOns\\Zephyr\\Media\\icon",
		notCheckable = true,
		func = function()
			ns.Settings:Toggle()
		end,
		funcOnEnter = function(menuItem)
			ns.Features:ShowTooltip(menuItem, "ANCHOR_LEFT", "Click to open Zephyr.")
		end,
		funcOnLeave = function()
			GameTooltip:Hide()
		end,
	})
end)
