-- Turn-ins: finished free quests go through; gold, trade goods and reward choices wait.

return function(T, World)
	local CLOTH, TOOTH = 500, 600

	local function Setup(quest)
		local w = World.new()
		w.items[CLOTH] = { name = "Linen Cloth", quality = 1, price = 5, classID = 7 }
		w.items[TOOTH] = { name = "Kobold Tooth", quality = 1, classID = 12 }
		w:login()
		w.quest = quest
		return w
	end

	T.test("hands in a finished quest that takes quest items", function()
		local w = Setup({ required = { { id = TOOTH, count = 8 } } })
		w:fire("QUEST_PROGRESS")
		T.ok(w:logged("continue"), "continued")
		w:fire("QUEST_COMPLETE")
		T.ok(w:logged("reward:0"), "turned in")
	end)

	T.test("a turn-in that takes trade goods waits and says why", function()
		local w = Setup({ required = { { id = CLOTH, count = 20 } } })
		w:fire("QUEST_PROGRESS")
		T.no(w:logged("continue"), "left up")
		T.ok(w:said("Left this turn-in for you"), "reason is shown")
	end)

	T.test("an unfinished trade-goods quest stays quiet", function()
		local w = Setup({ required = { { id = CLOTH, count = 20 } }, completable = false })
		w:fire("QUEST_PROGRESS")
		T.no(w:said("Left this turn-in"), "no message")
	end)

	T.test("trade goods go through when the option is off", function()
		local w = Setup({ required = { { id = CLOTH, count = 20 } } })
		w.ns.db.quest.protectGoods = false
		w:fire("QUEST_PROGRESS")
		T.ok(w:logged("continue"), "continued")
	end)

	T.test("a turn-in that costs gold waits", function()
		local w = Setup({ moneyToGet = 100 })
		w:fire("QUEST_PROGRESS")
		w:fire("QUEST_COMPLETE")
		T.eq(#w.log, 0, "nothing clicked")
	end)

	T.test("one reward is taken, two are left to the player", function()
		local w = Setup({ choices = { { id = TOOTH } } })
		w:fire("QUEST_COMPLETE")
		T.ok(w:logged("reward:1"), "single reward")
		w = Setup({ choices = { { id = TOOTH }, { id = CLOTH } } })
		w:fire("QUEST_COMPLETE")
		T.eq(#w.log, 0, "choice left up")
	end)

	T.test("a left-up quest is not picked again until the window closes", function()
		local w = Setup({ required = { { id = CLOTH, count = 20 } } })
		local picked = 0
		_G.C_GossipInfo = {
			GetActiveQuests = function()
				return { { questID = 7, isComplete = true } }
			end,
			SelectActiveQuest = function()
				picked = picked + 1
			end,
		}
		w:fire("GOSSIP_SHOW")
		w:fire("QUEST_PROGRESS")
		w:fire("GOSSIP_SHOW")
		T.eq(picked, 1, "picked once")
		w:fire("GOSSIP_CLOSED")
		w:fire("GOSSIP_SHOW")
		T.eq(picked, 2, "picked again after closing")
	end)
end
