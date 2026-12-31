local _, ns = ...

-- The nine main switches, and the tooltip that sums Zephyr up. Shared by the Home page, the
-- minimap button and the addon list entry.

local Features = {}
ns.Features = Features

Features.list = {
	{ label = "Faster autoloot", group = "loot", field = "enabled" },
	{ label = "Sell junk", group = "vendor", field = "sellJunk" },
	{ label = "Repair", group = "vendor", field = "repair" },
	{ label = "Open mail", group = "mail", field = "enabled" },
	{ label = "Turn in quests", group = "quest", field = "enabled" },
	{ label = "Skip lone gossip", group = "gossip", field = "enabled" },
	{ label = "Skip cinematics", group = "cinematic", field = "enabled" },
	{ label = "Dismount and stand", group = "stand", field = "enabled" },
	{ label = "Confirm grey deletes", group = "delete", field = "enabled" },
}

function Features:IsOn(spec)
	local node = ns.db and ns.db[spec.group]
	return type(node) == "table" and node[spec.field] and true or false
end

function Features:Set(spec, on)
	local node = ns.db and ns.db[spec.group]
	if type(node) ~= "table" then
		return
	end
	node[spec.field] = on and true or false
	ns:OnOptionsChanged()
end

-- Which switches are on, this session's numbers, and what a click does (hint).
function Features:ShowTooltip(owner, anchor, hint)
	if not ns.db or not owner then
		return
	end
	GameTooltip:SetOwner(owner, anchor)
	GameTooltip:SetText("Zephyr")
	for _, spec in ipairs(self.list) do
		if self:IsOn(spec) then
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
	GameTooltip:AddLine(hint, 0.8, 0.8, 0.8, true)
	GameTooltip:Show()
end
