-- Mailbox: takes gold and items, leaves COD, and explains what it left behind.

return function(T, World)
	local CLOTH, TRINKET = 500, 501

	local function Setup()
		local w = World.new()
		w.items[CLOTH] = { name = "Linen Cloth", quality = 1, price = 5, classID = 7 }
		w.items[TRINKET] = { name = "Lucky Charm", quality = 2, price = 5 }
		w:login()
		return w
	end

	T.test("takes gold and attachments and says so on close", function()
		local w = Setup()
		w:openMail({ { money = 150 }, { items = { { id = CLOTH, count = 5 } } } })
		w:closeMail()
		T.eq(w.money, 150, "gold")
		T.eq(w:count(CLOTH), 5, "cloth")
		T.ok(w:said("5 items from the mailbox"), "summary")
	end)

	T.test("leaves COD and GM mail alone", function()
		local w = Setup()
		w:openMail({ { cod = 100, items = { { id = CLOTH } } }, { isGM = true, items = { { id = CLOTH } } } })
		T.eq(w:count(CLOTH), 0, "nothing taken")
		T.eq(#w.inbox, 2, "mails left")
	end)

	T.test("full bags: says why, still takes gold, does not count what stayed", function()
		local w = Setup()
		w.bags[0].size = 1
		w:openMail({ { money = 70 }, { items = { { id = CLOTH, count = 3 }, { id = CLOTH, count = 4 } } } })
		w:closeMail()
		T.eq(w.money, 70, "gold from the mail behind the full bags")
		T.eq(w:count(CLOTH), 4, "one stack fitted")
		T.ok(w:said("bags are full"), "reason is shown")
		T.eq(w.ns.Stats.last.mail.items, 4, "only counts what arrived")
	end)

	T.test("an item you can't carry more of does not block the rest", function()
		local w = Setup()
		w:openMail({
			{ items = { { id = CLOTH, count = 2 } } },
			{ items = { { id = TRINKET, unique = true } } },
			{ items = { { id = TRINKET, unique = true }, { id = CLOTH, count = 1 } } },
		})
		w:closeMail()
		T.eq(w:count(CLOTH), 3, "all cloth taken")
		T.eq(w:count(TRINKET), 0, "trinket left")
		T.ok(w:said("can't carry any more"), "reason is shown")
		T.eq(w.ns.Stats.last.mail.items, 3, "count")
	end)

	T.test("nothing is taken while Shift is held or the feature is off", function()
		local w = Setup()
		w.shift = true
		w:openMail({ { money = 10 } })
		w:closeMail()
		w.shift = false
		w.ns.db.mail.enabled = false
		w:openMail()
		T.eq(w.money, 0, "gold")
	end)
end
