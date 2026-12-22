-- Merchant visits: selling, repair before restock, the gold floor, and honest restock lines.

return function(T, World)
	local JUNK, HERB, ARROW, WATER = 100, 200, 300, 400

	local function Setup()
		local w = World.new()
		w.items[JUNK] = { name = "Broken Fang", quality = 0, price = 10 }
		w.items[HERB] = { name = "Peacebloom", quality = 1, price = 50, classID = 7 }
		w.items[ARROW] = { name = "Sharp Arrow", quality = 1, price = 1 }
		w.items[WATER] = { name = "Spring Water", quality = 1, price = 1 }
		w:login()
		return w
	end

	T.test("sells junk and Sell-list items, keeps the Keep list", function()
		local w = Setup()
		w:give(JUNK, 3)
		w:give(JUNK, 1)
		w:give(HERB, 5)
		w.ns.db.vendor.alwaysSell[HERB] = true
		w:openMerchant()
		T.eq(w:count(JUNK), 0, "junk left")
		T.eq(w:count(HERB), 0, "sell-list herbs left")
		T.eq(w.money, 4 * 10 + 5 * 50, "gold from sales")
		T.ok(w:said("Sold "), "sale is reported")
	end)

	T.test("a grey item on the Keep list is not sold", function()
		local w = Setup()
		w:give(JUNK, 2)
		w.ns.db.vendor.neverSell[JUNK] = true
		w:openMerchant()
		T.eq(w:count(JUNK), 2, "kept junk")
	end)

	T.test("the sell limit keeps an expensive Sell-list stack", function()
		local w = Setup()
		w:give(HERB, 20)
		w.ns.db.vendor.alwaysSell[HERB] = true
		w.ns.db.vendor.sellWarnAbove = 500
		w:openMerchant()
		T.eq(w:count(HERB), 20, "stack above the limit")
		T.ok(w:said("above your sell limit"), "skip is explained")
	end)

	T.test("one refused item does not stop the rest", function()
		local w = Setup()
		w.items[101] = { name = "Odd Tooth", quality = 0, price = 5 }
		w:give(101, 1)
		w:give(JUNK, 1)
		w.refuses[101] = true
		w.ns.db.vendor.neverSell[999] = true
		w:openMerchant()
		T.eq(w:count(101), 1, "refused item stays")
		T.eq(w:count(JUNK), 0, "other junk sold")
	end)

	T.test("holding Shift skips the visit", function()
		local w = Setup()
		w:give(JUNK, 1)
		w.shift = true
		w:openMerchant()
		T.eq(w:count(JUNK), 1, "nothing sold")
	end)

	T.test("repairs before restocking, so a tight purse mends first", function()
		local w = Setup()
		w.money = 100
		w.durability[1] = { 10, 100 }
		w.ns:SetRestock(ARROW, 200)
		w:openMerchant({ canRepair = true, repairCost = 80, items = { { id = ARROW, price = 1, stack = 1 } } })
		T.ok(w:logged("repair"), "repaired")
		T.ok(w:logged("repair") < w:logged("buy:" .. ARROW .. ":20"), "repair came before the purchase")
		T.eq(w:count(ARROW), 20, "arrows bought with what was left")
		T.eq(w.money, 0, "gold left")
		T.ok(w:said("Still short 180"), "shortfall is reported")
	end)

	T.test("restock tops up to the wanted amount", function()
		local w = Setup()
		w.money = 10000
		w:give(WATER, 5)
		w.ns:SetRestock(WATER, 20)
		w:openMerchant({ items = { { id = WATER, price = 25, stack = 5 } } })
		T.eq(w:count(WATER), 20, "water after restock")
		T.eq(w.money, 10000 - 3 * 25, "three stacks paid")
		T.ok(w:said("x15 for"), "reports what arrived")
		T.eq(w.ns.Stats.last.vendor.restocked, 15, "session log")
	end)

	T.test("the gold floor is never crossed", function()
		local w = Setup()
		w.money = 1000
		w.ns.db.vendor.restock.keepGold = 900
		w.ns:SetRestock(WATER, 20)
		w:openMerchant({ items = { { id = WATER, price = 30, stack = 1 } } })
		T.eq(w:count(WATER), 3, "only what fits above the floor")
		T.eq(w.money, 910, "gold stays above the floor")
		T.ok(w:said("your gold floor"), "floor is named as the reason")
	end)

	T.test("the gold floor can block restock completely", function()
		local w = Setup()
		w.money = 500
		w.ns.db.vendor.restock.keepGold = 500
		w.ns:SetRestock(WATER, 5)
		w:openMerchant({ items = { { id = WATER, price = 30, stack = 1 } } })
		T.eq(w.money, 500, "nothing spent")
		T.no(w:logged("buy:" .. WATER .. ":1"), "no purchase")
		T.ok(w:said("Cannot restock"), "says why")
	end)

	T.test("does not claim a restock that never arrived", function()
		local w = Setup()
		w.money = 10000
		w.buyFails = true
		w.ns:SetRestock(WATER, 5)
		w:openMerchant({ items = { { id = WATER, price = 30, stack = 1 } } })
		T.ok(w:said("Could not restock"), "failure is reported")
		T.no(w:said("Restocked"), "no false success")
		T.no(w.ns.Stats.last.vendor, "nothing recorded")
	end)

	T.test("/zephyr goldfloor sets the floor", function()
		local w = Setup()
		w:slash("goldfloor 2")
		T.eq(w.ns:GoldFloor(), 20000, "floor in copper")
		w:slash("goldfloor 0")
		T.eq(w.ns:GoldFloor(), 0, "floor off")
	end)
end
