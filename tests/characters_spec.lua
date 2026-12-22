-- Remembered characters: forgetting one, and the first-login note.

return function(T, World)
	local function Saved()
		return {
			profiles = {},
			profileKeys = { ["Bo - PvE"] = "Bo - PvE" },
			global = { chars = {
				["Bo - PvE"] = { class = "MAGE", level = 12, money = 500, bags = { [1] = 2 }, updated = 1690000000 },
				["Mira - PvE"] = { money = 300 },
				["Mira - Hardcore"] = { money = 100 },
			} },
		}
	end

	local function Setup()
		local w = World.new({ saved = Saved() })
		w:login()
		return w
	end

	local function Accept()
		StaticPopupDialogs.ZEPHYR_CONFIRM.OnAccept({}, nil)
	end

	T.test("forget asks first, then drops the character from the totals", function()
		local w = Setup()
		local chars = ZephyrProfilesDB.global.chars
		w:slash("forget bo")
		T.ok(chars["Bo - PvE"], "still there before Yes")
		T.eq(#w.popups, 1, "asked")
		Accept()
		T.no(chars["Bo - PvE"], "gone after Yes")
		T.ok(ZephyrProfilesDB.profileKeys["Bo - PvE"], "its settings stay")
		T.ok(w:said("Forgot Bo"), "confirmed in chat")
	end)

	T.test("a name shared by two characters needs the full name", function()
		local w = Setup()
		w:slash("forget mira")
		T.eq(#w.popups, 0, "did not guess")
		w:slash("forget Mira - Hardcore")
		Accept()
		T.no(ZephyrProfilesDB.global.chars["Mira - Hardcore"], "the named one is gone")
		T.ok(ZephyrProfilesDB.global.chars["Mira - PvE"], "the other one stays")
	end)

	T.test("the current character cannot be forgotten", function()
		local w = Setup()
		w:slash("forget Tester")
		T.eq(#w.popups, 0, "no question")
		T.no(w.ns.Characters:Forget(w.ns:GetCharacterKey()), "refused")
	end)

	T.test("the first-login note shows once, for new installs only", function()
		local w = World.new()
		w:login()
		w:advance(10)
		T.ok(w:said("Hold Shift to pause"), "new install is greeted")
		local again = World.new({ saved = ZephyrProfilesDB })
		again:login()
		again:advance(10)
		T.no(again:said("Hold Shift to pause"), "not a second time")
		local existing = Setup()
		existing:advance(10)
		T.no(existing:said("Hold Shift to pause"), "existing users are not greeted")
	end)

	T.test("adding an item to one list takes it off the other", function()
		local w = Setup()
		w:slash("keep 42")
		w:slash("sellitem 42")
		T.no(w.ns.db.vendor.neverSell[42], "off the Keep list")
		T.ok(w.ns.db.vendor.alwaysSell[42], "on the Sell list")
		w:slash("unsell 42")
		T.no(w.ns.db.vendor.alwaysSell[42], "off the Sell list")
	end)
end
