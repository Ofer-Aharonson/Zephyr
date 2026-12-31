-- The item search and its page in the Zephyr window.

return function(T, World)
	local CLOTH, SWORD, SILK = 500, 501, 502

	local world

	local function Setup()
		local w = World.new({ saved = { profiles = {}, profileKeys = {}, global = { chars = {
			["Bo - PvE"] = { class = "MAGE", bags = { [CLOTH] = 4 }, bank = { [CLOTH] = 40, [SILK] = 2 }, bankUpdated = 1690000000 },
			["Mira - PvE"] = { bags = { [CLOTH] = 10, [SWORD] = 1 } },
		} } } })
		w.items[CLOTH] = { name = "Linen Cloth" }
		w.items[SWORD] = { name = "Iron Sword" }
		w.items[SILK] = { name = "Silk Cloth" }
		w:login()
		world = w
		return w
	end

	local function Page()
		return world.ns.Settings:GetPage("find").canvas
	end

	local function Visible()
		local names = {}
		for _, row in ipairs(Page().rows) do
			if row:IsShown() then
				names[#names + 1] = row.name:GetText()
			end
		end
		return table.concat(names, ",")
	end

	T.test("search adds up every character, sorted by name", function()
		local results = Setup().ns.Inventory:Search("cloth")
		T.eq(#results, 2, "matches")
		T.eq(results[1].name, "Linen Cloth", "first by name")
		T.eq(results[1].total, 54, "total")
		T.eq(results[1].holders[1].key, "Bo - PvE", "biggest holder first")
		T.eq(results[1].holders[1].total, 44, "Bo")
	end)

	T.test("banks only leaves the bags out", function()
		local results = Setup().ns.Inventory:Search("", true)
		T.eq(#results, 2, "items in banks")
		T.eq(results[1].total, 40, "bank cloth only")
	end)

	T.test("/zephyr find opens the window with the search filled in", function()
		local w = Setup()
		w:slash("find sword")
		T.ok(ZephyrWindow:IsShown(), "open")
		T.eq(Visible(), "Iron Sword", "rows")
		w:slash("find")
		T.eq(Visible(), "Iron Sword,Linen Cloth,Silk Cloth", "everything")
	end)

	T.test("/zephyr bank shows banks and when they were seen", function()
		local w = Setup()
		w:slash("bank")
		T.eq(Visible(), "Linen Cloth,Silk Cloth", "rows")
		T.ok(Page().status:GetText():find("Banks last seen: Bo", 1, true), "dates")
	end)

	T.test("an empty result says what to do", function()
		local w = Setup()
		w:slash("find zzz")
		T.eq(Visible(), "", "no rows")
		T.ok(Page().empty:GetText():find("Nothing called \"zzz\"", 1, true), "message")
	end)

	T.test("says names are loading instead of claiming an item does not exist", function()
		local w = Setup()
		local requests = 0
		C_Item.RequestLoadItemDataByID = function()
			requests = requests + 1
		end
		local char = ZephyrProfilesDB.global.chars["Bo - PvE"]
		char.bags[777] = 1
		w:slash("find rare")
		T.eq(Page().empty:GetText(), "Loading item names...", "while loading")
		w:fire("GET_ITEM_INFO_RECEIVED", 777, false)
		w:advance(5)
		T.ok(Page().empty:GetText():find("Nothing called", 1, true), "once the game gave up")
		T.eq(requests, 1, "asked once")
		char.bags[888] = 1
		w:slash("find rare")
		w.items[888] = { name = "Rare Gem" }
		w:fire("GET_ITEM_INFO_RECEIVED", 888, true)
		w:advance(5)
		T.eq(Visible(), "Rare Gem", "appears by itself")
	end)

	T.test("one Escape in the search box closes the window", function()
		local w = Setup()
		w:slash("find")
		local box = Page().search
		box:GetScript("OnEscapePressed")(box)
		T.no(ZephyrWindow:IsShown(), "closed")
	end)

	T.test("special characters in a search are plain text", function()
		T.eq(#Setup().ns.Inventory:Search("%["), 0, "no pattern error")
	end)
end
