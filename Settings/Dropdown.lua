local _, ns = ...

-- The game's own dropdown with Zephyr's way of filling it. spec:
--   items()    returns { { key, text }, ... }
--   get()      the key that is selected now, or nil
--   set(key)   runs when the player picks a line
--   empty      text while nothing is selected
--   emptyMenu  the menu's only line when there is nothing to pick

local MAX_MENU_HEIGHT = 360

function ns.UI.Dropdown(parent, width, spec)
	local drop = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
	drop:SetWidth(width)
	-- The game changes the selection on mouse wheel. Scrolling a page must not change settings.
	drop:EnableMouseWheel(false)
	drop:SetDefaultText(spec.empty or "")

	local function IsSelected(key)
		return spec.get() == key
	end
	local function Select(key)
		spec.set(key)
		return MenuResponse and MenuResponse.Close
	end

	drop:SetupMenu(function(_, root)
		root:SetScrollMode(MAX_MENU_HEIGHT)
		local items = spec.items()
		if #items == 0 then
			root:CreateTitle(spec.emptyMenu or spec.empty or "")
			return
		end
		for i = 1, #items do
			root:CreateRadio(items[i].text, IsSelected, Select, items[i].key)
		end
	end)

	-- An open menu updates itself when it closes; rebuilding it under the cursor would not help.
	function drop.Sync()
		if not drop:IsMenuOpen() then
			drop:GenerateMenu()
		end
	end
	return drop
end
