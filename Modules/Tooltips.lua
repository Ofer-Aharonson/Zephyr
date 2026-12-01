local _, ns = ...

-- Tooltip extras: item and spell IDs, and guild rank plus friend/ignore status on players.

ns:RegisterModule({
	key = "ids",
	name = "Item and spell IDs",
	desc = "Adds the item or spell ID to tooltips. Handy for bug reports, lists and macros.",
	never = "",
	default = false,
	start = function()
		ns:OnItemTooltip(function(tooltip, itemID)
			if itemID and ns:ModuleOn("ids") then
				tooltip:AddLine("Item ID: " .. itemID, 0.6, 0.6, 0.6)
				tooltip:Show()
			end
		end)
		ns:OnSpellTooltip(function(tooltip, spellID)
			if spellID and ns:ModuleOn("ids") then
				tooltip:AddLine("Spell ID: " .. spellID, 0.6, 0.6, 0.6)
				tooltip:Show()
			end
		end)
	end,
})

local function IsFriend(unit)
	local guid = UnitGUID and UnitGUID(unit)
	if guid and not ns:IsSecret(guid) and C_FriendList and C_FriendList.IsFriend then
		return C_FriendList.IsFriend(guid)
	end
	return false
end

local function IsIgnored(unit)
	local name = UnitName(unit)
	if name and not ns:IsSecret(name) and C_FriendList and C_FriendList.IsIgnored then
		return C_FriendList.IsIgnored(name)
	end
	return false
end

ns:RegisterModule({
	key = "playertip",
	name = "Player tooltip extras",
	desc = "Player tooltips show their guild rank, and whether they are your friend, in your guild, or ignored.",
	never = "Skipped inside instances, where the game keeps this data private.",
	default = true,
	start = function()
		ns:OnUnitTooltip(function(tooltip, unit)
			if not unit or not ns:ModuleOn("playertip") or ns:IsSecret(unit) then
				return
			end
			if IsInInstance and IsInInstance() then
				return
			end
			if not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then
				return
			end
			local added = false
			local guild, rank = GetGuildInfo(unit)
			if guild and rank and not ns:IsSecret(guild) and not ns:IsSecret(rank) then
				local mine = GetGuildInfo("player")
				if mine and guild == mine then
					tooltip:AddLine("Your guild, " .. rank, 0.25, 1, 0.25)
				else
					tooltip:AddLine("Guild rank: " .. rank, 0.8, 0.8, 0.8)
				end
				added = true
			end
			if IsFriend(unit) then
				tooltip:AddLine("Friend", 0.35, 0.75, 1)
				added = true
			end
			if IsIgnored(unit) then
				tooltip:AddLine("Ignored", 1, 0.3, 0.3)
				added = true
			end
			if added then
				tooltip:Show()
			end
		end)
	end,
})
