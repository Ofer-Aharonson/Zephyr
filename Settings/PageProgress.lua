local _, ns = ...

-- Experience, reputation, gold and dungeons.

-- owner is a module's table on ns, method the function on it that returns the lines.
local function Report(title, owner, method)
	return function()
		ns.Settings:ShowReport(title, function()
			return ns[owner][method](ns[owner])
		end)
	end
end

local function When(key)
	return function()
		return ns:ModuleOn(key)
	end
end

local function OtherCharacters()
	local items = {}
	for _, key in ipairs(ns.Characters:Keys()) do
		if key ~= ns:GetCharacterKey() then
			items[#items + 1] = { key = key, text = key }
		end
	end
	return items
end

ns.Layout:Page("progress", "Progress", {
	{ header = "Experience" },
	{ module = "xp" },
	{ buttons = { { text = "Show XP rate", width = 130, onClick = Report("XP rate", "XP", "Lines"), shown = When("xp") },
		{ text = "Reset XP rate", width = 130, onClick = function()
			ns.XP:Reset()
		end, shown = When("xp") } } },

	{ header = "Reputation" },
	{ module = "rep" },
	{ buttons = { { text = "This session's reputation", width = 200, onClick = Report("Reputation", "Reputation", "ReportLines"), shown = When("rep") } } },

	{ header = "Gold" },
	{ module = "gold" },
	{ buttons = { { text = "Gold on all characters", width = 180, onClick = Report("Gold", "Gold", "ReportLines"), shown = When("gold") } } },
	{ dropdown = { label = "Forget a character",
		desc = "For characters you deleted. Takes their gold and items out of the totals.",
		width = 200, empty = "Choose...",
		emptyMenu = "No other characters", items = OtherCharacters,
		get = function()
			return nil
		end,
		set = function(key)
			ns.Characters:ConfirmForget(key)
		end } },

	{ header = "Dungeons" },
	{ module = "instances" },
	{ buttons = { { text = "Instances and lockouts", width = 180, onClick = Report("Instances and lockouts", "Instances", "ReportLines"), shown = When("instances") } } },
}, { section = "Settings" })
