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

ns.Layout:Page("progress", "Progress", {
	{ header = "Experience" },
	{ module = "xp" },
	{ buttons = { { text = "Show XP rate", width = 130, onClick = Open("xp"), shown = When("xp") } } },

	{ header = "Reputation" },
	{ module = "rep" },
	{ buttons = { { text = "This session's reputation", width = 200, onClick = Open("rep"), shown = When("rep") } } },

	{ header = "Gold" },
	{ module = "gold" },
	{ buttons = { { text = "Gold on all characters", width = 180, onClick = Open("gold"), shown = When("gold") } } },

	{ header = "Dungeons" },
	{ module = "instances" },
	{ buttons = { { text = "Instances and lockouts", width = 180, onClick = Open("instances"), shown = When("instances") } } },
})
