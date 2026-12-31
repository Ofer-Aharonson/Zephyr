-- Every file in the toc loads, every module starts, and every settings page builds.

return function(T, World)
	T.test("all toc files load and log in", function()
		local w = World.new()
		w:login()
		T.ok(w.ns.db, "settings are bound after login")
		T.eq(w.ns.db.dbVersion, w.ns.DB_VERSION, "db version")
	end)

	T.test("every page of the window builds and refreshes", function()
		local w = World.new()
		w:login()
		local pages = w.ns.Settings.pages
		T.eq(#w.ns.Settings:MenuPages(), 10, "pages in the menu")
		for i = 1, #pages do
			w.ns.Settings:Open(pages[i].key)
			T.ok(pages[i].canvas and pages[i].canvas:IsShown(), pages[i].key .. " is on screen")
			w.ns:OnOptionsChanged()
		end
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
