-- Every file in the toc loads, every module starts, and every settings page builds.

return function(T, World)
	T.test("all toc files load and log in", function()
		local w = World.new()
		w:login()
		T.ok(w.ns.db, "settings are bound after login")
		T.eq(w.ns.db.dbVersion, w.ns.DB_VERSION, "db version")
	end)

	T.test("every settings page builds and refreshes", function()
		local w = World.new()
		w:login()
		local pages = w.ns.Settings.pages
		T.ok(#pages >= 10, "settings pages registered")
		for i = 1, #pages do
			local page = pages[i]
			T.ok(page.canvas, "canvas for " .. page.key)
			page.build(page.canvas)
			page.built = true
			if page.refresh then
				page.refresh(page.canvas)
			end
		end
	end)

	T.test("a blank or untouched number box keeps the setting", function()
		local w = World.new()
		w:login()
		local saved
		local value = 0
		local _, row = w.ns.UI.NumberRow(UIParent, { label = "Test", min = 0, max = 100000, letters = 6,
			get = function()
				return value
			end,
			set = function(number)
				saved = number
			end }, 0)
		T.ok(row, "row built")
		local edit
		for _, frame in ipairs(w.frames) do
			if frame.parent == row and frame.scripts.OnEditFocusLost then
				edit = frame
			end
		end
		edit:SetText("")
		edit.scripts.OnEditFocusLost(edit)
		T.eq(saved, nil, "blank is not saved")
		T.eq(edit:GetText(), "0", "old value is back")
		edit.scripts.OnEditFocusLost(edit)
		T.eq(saved, nil, "untouched is not saved")
		edit:SetText("250000")
		edit.scripts.OnEditFocusLost(edit)
		T.eq(saved, 100000, "a real edit is saved within the limits")
	end)

	T.test("slash commands answer", function()
		local w = World.new()
		w:login()
		w:slash("help")
		T.ok(w:said("/zephyr"), "help lists commands")
		w:slash("status")
		T.ok(w:said("profile "), "status shows the profile")
		w:slash("sell")
		T.eq(w.ns.db.vendor.sellJunk, false, "sell toggled off")
	end)
end
