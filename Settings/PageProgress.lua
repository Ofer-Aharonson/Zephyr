local _, ns = ...

-- Experience, reputation, gold and dungeons.

local function Open(command)
	return function()
		ns.Modules:HandleCommand(command, "")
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
	{ buttons = { { text = "Show XP rate", width = 130, onClick = Open("xp"), shown = When("xp") },
		{ text = "Reset XP rate", width = 130, onClick = function()
			ns.XP:Reset()
		end, shown = When("xp") } } },

	{ header = "Reputation" },
	{ module = "rep" },
	{ buttons = { { text = "This session's reputation", width = 200, onClick = Open("rep"), shown = When("rep") } } },

	{ header = "Gold" },
	{ module = "gold" },
	{ buttons = { { text = "Gold on all characters", width = 180, onClick = Open("gold"), shown = When("gold") } } },
	{ dropdown = { label = "Forget a character", width = 200, empty = "Choose...",
		emptyMenu = "No other characters", items = OtherCharacters,
		get = function()
			return nil
		end,
		set = function(key)
			ns.Characters:ConfirmForget(key)
		end } },
	{ note = "For characters you deleted. Zephyr asks first, then drops their gold, bags, bank and mail from its totals.", height = 30 },

	{ header = "Dungeons" },
	{ module = "instances" },
	{ buttons = { { text = "Instances and lockouts", width = 180, onClick = Open("instances"), shown = When("instances") } } },
})
