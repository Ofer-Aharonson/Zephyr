local _, ns = ...

-- Out in the world: looting, quest givers and NPCs, getting around.

local function Toggle(group, field)
	return function()
		return ns.db[group][field]
	end, function(value)
		ns.db[group][field] = value
	end
end

local function Check(name, desc, never, group, field)
	local get, set = Toggle(group, field)
	return { check = { name = name, desc = desc, never = never, get = get, set = set } }
end

ns.Layout:Page("questing", "Questing", {
	{ header = "Looting" },
	Check("Faster autoloot", "Takes coin, quest items and free loot that fits.",
		"Never takes a locked roll or master loot. Hold Shift to keep the window up.", "loot", "enabled"),
	Check("Confirm grey deletes", "Clicks OK when you destroy a poor-quality item.",
		"Only grey items. Anything better still asks you.", "delete", "enabled"),

	{ header = "Quests and NPCs" },
	Check("Turn in quests", "Turns in finished quests, including a single reward.",
		"New quests, shared quests, reward choices and turn-ins that cost gold stay up.", "quest", "enabled"),
	Check("Leave trade goods to me", "A turn-in that takes cloth, ore, herbs or other trade goods waits for your click.",
		"Once you click Continue, Zephyr finishes the turn-in as usual.", "quest", "protectGoods"),
	Check("Skip lone gossip", "Clicks a lone vendor, binder, trainer, bank or inn option.",
		"Story lines stay up. A flight master stays up too; Zephyr never picks a destination.", "gossip", "enabled"),
	Check("Number keys in dialogs", "Press 1 to 9 to pick that line at an NPC or quest giver.",
		"Only your own key press, out of combat. Accepting a quest and picking a reward stay a click.", "gossip", "keys"),
	{ module = "rewards" },
	{ module = "partyquests" },

	{ header = "Getting around" },
	Check("Skip cinematics", "Skips in-game movies and talking heads.",
		"Hold Shift to leave a talking head up. Off for a new character.", "cinematic", "enabled"),
	Check("Dismount and stand", "Stands or dismounts when the game refuses an action.",
		"Welcoming Campfire keeps you seated.", "stand", "enabled"),
}, { section = "Settings" })
