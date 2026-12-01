local _, ns = ...

local FEATURES = {
	{ label = "Faster autoloot", group = "loot", field = "enabled" },
	{ label = "Sell junk", group = "vendor", field = "sellJunk" },
	{ label = "Repair", group = "vendor", field = "repair" },
	{ label = "Open mail", group = "mail", field = "enabled" },
	{ label = "Quests", group = "quest", field = "enabled" },
	{ label = "Single gossip", group = "gossip", field = "enabled" },
	{ label = "Skip cinematics", group = "cinematic", field = "enabled" },
	{ label = "Dismount and stand", group = "stand", field = "enabled" },
	{ label = "Confirm grey deletes", group = "delete", field = "enabled" },
}

local function FeatureOn(spec)
	local node = ns.db[spec.group]
	if type(node) ~= "table" then
		return false
	end
	return node[spec.field] and true or false
end

local function ClickedButton(inputData)
	if type(inputData) == "table" then
		if type(inputData.buttonName) == "string" then
			return inputData.buttonName
		end
		if type(inputData.button) == "string" then
			return inputData.button
		end
	end
	if GetMouseButtonClicked then
		return GetMouseButtonClicked()
	end
end

local function OnCompartmentClick(_, inputData, menu)
	if not ns.db then
		return
	end
	if ClickedButton(inputData) == "RightButton" then
		if ns.QuickPanel and ns.QuickPanel.Toggle then
			ns.QuickPanel:Toggle()
		end
		return
	end
	if ns.Settings and ns.Settings.Open then
		ns.Settings:Open()
	end
end

local function OnCompartmentEnter(menuItem)
	if not ns.db or not menuItem then
		return
	end
	GameTooltip:SetOwner(menuItem, "ANCHOR_LEFT")
	GameTooltip:SetText("Zephyr")
	for _, spec in ipairs(FEATURES) do
		if FeatureOn(spec) then
			GameTooltip:AddLine(spec.label .. ": on", 0.35, 1, 0.35)
		else
			GameTooltip:AddLine(spec.label .. ": off", 1, 0.35, 0.35)
		end
	end
	local summary = ns.Modules and ns.Modules:SummaryLines() or {}
	if #summary > 0 then
		GameTooltip:AddLine(" ")
		for i = 1, #summary do
			GameTooltip:AddLine(summary[i], 1, 0.82, 0, true)
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("Left-click: settings. Right-click: quick panel.", 0.8, 0.8, 0.8, true)
	GameTooltip:Show()
end

local function RegisterCompartment()
	if not AddonCompartmentFrame or not AddonCompartmentFrame.RegisterAddon then
		return
	end
	pcall(function()
		AddonCompartmentFrame:RegisterAddon({
			text = "Zephyr",
			icon = "Interface\\AddOns\\Zephyr\\Media\\icon",
			notCheckable = true,
			registerForAnyClick = true,
			func = OnCompartmentClick,
			funcOnEnter = OnCompartmentEnter,
			funcOnLeave = function()
				GameTooltip:Hide()
			end,
		})
	end)
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	RegisterCompartment()
end)
