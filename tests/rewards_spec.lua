-- The coin on the best-selling quest reward.

return function(T, World)
	local function Setup(choices)
		local w = World.new()
		w.items[1] = { name = "Cloth Cap", price = 100 }
		w.items[2] = { name = "Iron Sword", price = 900 }
		w.items[3] = { name = "Healing Potion", price = 250 }
		w:login()
		w.quest = { choices = choices }
		local buttons = {}
		for i = 1, #choices do
			local button = CreateFrame("Button")
			button.type = "choice"
			function button:GetID()
				return i
			end
			buttons[i] = button
		end
		_G.QuestInfoRewardsFrame = { RewardButtons = buttons }
		return w, buttons
	end

	local function Marked(button)
		return button.ZephyrBestMark and button.ZephyrBestMark:IsShown() or false
	end

	T.test("marks the choice that sells for the most, counting the stack", function()
		local w, buttons = Setup({ { id = 1 }, { id = 2 }, { id = 3, count = 5 } })
		w:fire("QUEST_COMPLETE")
		w:advance(0.1)
		T.no(Marked(buttons[1]), "cap")
		T.no(Marked(buttons[2]), "sword at 900")
		T.ok(Marked(buttons[3]), "five potions at 1250")
		T.eq(#w.log, 0, "no reward was picked")
	end)

	T.test("no mark on a tie, with one reward, or when switched off", function()
		local w = Setup({ { id = 1 }, { id = 1 } })
		T.no(w.ns.Rewards:Best(), "tie")
		w = Setup({ { id = 1 } })
		T.no(w.ns.Rewards:Best(), "single reward")
		local off, buttons = Setup({ { id = 1 }, { id = 2 } })
		off:slash("module rewards")
		off:fire("QUEST_COMPLETE")
		off:advance(0.1)
		T.no(Marked(buttons[2]), "switched off")
	end)

	T.test("waits for item data, and clears when the quest closes", function()
		local w, buttons = Setup({ { id = 1 }, { id = 9 } })
		w:fire("QUEST_COMPLETE")
		w:advance(0.1)
		T.no(Marked(buttons[2]), "unknown item")
		w.items[9] = { name = "Rare Staff", price = 5000 }
		w:fire("GET_ITEM_INFO_RECEIVED", 9, true)
		w:advance(0.1)
		T.ok(Marked(buttons[2]), "marked once loaded")
		w:fire("QUEST_FINISHED")
		w:advance(0.1)
		T.no(Marked(buttons[2]), "cleared")
	end)
end
