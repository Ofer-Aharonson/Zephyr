local _, ns = ...

-- The characters Zephyr remembers for alt inventory and account gold, and a way to forget
-- one that was deleted or renamed. Forgetting removes only what Zephyr stored about it.

local Characters = {}
ns.Characters = Characters

-- Sorted keys of every remembered character, e.g. "Mira Stone - PvE".
function Characters:Keys()
	local global = ns:AccountData()
	local keys = {}
	if global then
		for key in pairs(global.chars) do
			keys[#keys + 1] = key
		end
	end
	table.sort(keys)
	return keys
end

function Characters:Lines()
	local global = ns:AccountData()
	local me = ns:GetCharacterKey()
	local lines = { "Characters Zephyr remembers:" }
	for _, key in ipairs(self:Keys()) do
		local char = global.chars[key]
		local text = "  " .. ns:ColoredName(key, char.class) .. (char.level and (" (level " .. char.level .. ")") or "")
		if key == me then
			text = text .. ", this one"
		elseif char.updated then
			text = text .. ", last seen " .. date("%d %b %Y", char.updated)
		end
		lines[#lines + 1] = text
	end
	lines[#lines + 1] = "/zephyr forget <name> removes one that is gone."
	return lines
end

-- Finds a remembered character by full key or by name, ignoring case. The second return is
-- true when the name fits more than one.
function Characters:Match(text)
	text = strtrim(text or ""):lower()
	if text == "" then
		return nil
	end
	local found
	for _, key in ipairs(self:Keys()) do
		if key:lower() == text then
			return key
		end
		if ns:ShortName(key):lower() == text then
			if found then
				return nil, true
			end
			found = key
		end
	end
	return found
end

-- Drops everything Zephyr stored about one character: bags, bank, mail, gold and level data.
-- Its settings profile stays (delete that on the Profiles page). Never this character.
function Characters:Forget(key)
	local global = ns:AccountData()
	if not global or not key or key == ns:GetCharacterKey() or global.chars[key] == nil then
		return false
	end
	global.chars[key] = nil
	ns:OnOptionsChanged()
	return true
end

-- Asks first, because it cannot be undone except by logging in to that character again.
function Characters:ConfirmForget(key)
	if key == ns:GetCharacterKey() then
		ns:Print("That is the character you are playing.")
		return
	end
	local name = ns:ShortName(key)
	ns.UI.Confirm("Forget " .. name .. "? Zephyr removes its bags, bank, mail and gold from tooltips and totals. "
		.. "If the character still exists, it comes back the next time you log in to it.", function()
		if Characters:Forget(key) then
			ns:Print("Forgot " .. name .. ".")
		end
	end)
end

function Characters:ForgetCommand(rest)
	local key, ambiguous = self:Match(rest)
	if key then
		self:ConfirmForget(key)
	elseif ambiguous then
		ns:Print("More than one character is called that. Use the full name, for example \"" .. self:Keys()[1] .. "\".")
	else
		ns:PrintLines(self:Lines())
	end
end
