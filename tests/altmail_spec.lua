-- Alt mail: remembering mailboxes, counting them in tooltips, and warning before expiry.

return function(T, World)
	local CLOTH = 500
	local NOW = 1700000000
	local DAY = 86400

	local function Setup(chars)
		local w = World.new({ saved = { profiles = {}, profileKeys = {}, global = { chars = chars or {} } } })
		w.items[CLOTH] = { name = "Linen Cloth", price = 5 }
		w:login()
		return w
	end

	T.test("remembers what is left in the mailbox, without COD or empty letters", function()
		local w = Setup()
		w.ns.db.mail.enabled = false
		w:openMail({
			{ money = 40, daysLeft = 10 },
			{ items = { { id = CLOTH, count = 7 } }, daysLeft = 20 },
			{ cod = 100, items = { { id = CLOTH, count = 50 } } },
			{ subject = "Just a letter" },
		})
		local char = w.ns:CharData()
		T.eq(#char.mail, 2, "mails stored")
		T.eq(w.ns.AltMail:Items(char)[CLOTH], 7, "cloth waiting")
		T.eq(w.ns.Inventory:Holders(CLOTH)[1].mail, 7, "counted by alt inventory")
	end)

	T.test("mail that was taken is no longer waiting", function()
		local w = Setup()
		w:openMail({ { items = { { id = CLOTH, count = 7 } } } })
		T.eq(#w.ns:CharData().mail, 0, "nothing waiting")
	end)

	T.test("warns at login about another character's mail that is about to expire", function()
		local w = Setup({
			["Bo - PvE"] = { mail = { { expires = NOW + 2 * DAY + 3600, money = 0, items = { [CLOTH] = 3 } } } },
			["Mira - PvE"] = { mail = { { expires = NOW + 20 * DAY, money = 5, items = {} } } },
			["Old - PvE"] = { mail = { { expires = NOW - DAY, money = 5, items = { [CLOTH] = 9 } } } },
		})
		w:advance(10)
		T.ok(w:said("Mail for Bo expires in 2 days: 3 items."), "Bo is warned about")
		T.no(w:said("Mail for Mira"), "Mira has time")
		T.no(w:said("Mail for Old"), "expired mail is gone")
		T.eq(#w.ns.Inventory:Holders(CLOTH), 1, "expired mail is not counted")
	end)

	T.test("the warning can be switched off, and /zephyr mailbox lists everyone", function()
		local w = Setup({ ["Bo - PvE"] = { mail = { { expires = NOW + DAY + 60, money = 5, items = {} } } } })
		w.ns:SetModuleOption("altmail", "warn", false)
		w:advance(10)
		T.no(w:said("expires in 1 day:"), "no warning")
		w:slash("mailbox")
		T.ok(w:said("Bo: 5 copper, first expires in"), "listed")
	end)
end
