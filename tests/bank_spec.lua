-- Bank buttons: restocking from the bank and depositing trade goods.

return function(T, World)
	local WATER, HERB = 400, 200

	local function Setup()
		local w = World.new()
		w.items[WATER] = { name = "Spring Water", price = 1 }
		w.items[HERB] = { name = "Peacebloom", price = 5, classID = 7 }
		w:login()
		w.ns:SetRestock(WATER, 20)
		return w
	end

	T.test("takes the smallest stack that covers what is short", function()
		local w = Setup()
		w:give(WATER, 12)
		w:give(WATER, 20, true)
		w:give(WATER, 9, true)
		w:give(WATER, 3, true)
		w:openBank()
		w.ns.BankRestock:Run()
		w:advance(5)
		T.eq(w:count(WATER), 21, "12 + the stack of 9")
		T.ok(w:said("From the bank: "), "reported")
	end)

	T.test("combines stacks and says what is still short", function()
		local w = Setup()
		w:give(WATER, 5, true)
		w:give(WATER, 8, true)
		w:openBank()
		w.ns.BankRestock:Run()
		w:advance(5)
		T.eq(w:count(WATER), 13, "both stacks")
		T.ok(w:said("Still short"), "shortfall reported")
	end)

	T.test("finds items in bank tabs too", function()
		local w = Setup()
		Enum.BagIndex = { CharacterBankTab_9 = 14 }
		w.bags[14] = { size = 4, slots = { [2] = { id = WATER, count = 20 } } }
		w:openBank()
		w.ns.BankRestock:Run()
		w:advance(5)
		T.eq(w:count(WATER), 20, "from the tab")
	end)

	T.test("does nothing when nothing is short or the bank is closed", function()
		local w = Setup()
		w:give(WATER, 20)
		w:give(WATER, 20, true)
		w:openBank()
		w.ns.BankRestock:Run()
		w:advance(5)
		T.eq(#w.log, 0, "already stocked")
		w = Setup()
		w:give(WATER, 20, true)
		w.ns.BankRestock:Run()
		w:advance(5)
		T.eq(#w.log, 0, "bank closed")
	end)

	T.test("stops moving the moment the bank closes", function()
		local w = Setup()
		w.ns:SetRestock(WATER, 200)
		for _ = 1, 6 do
			w:give(WATER, 5, true)
		end
		w:openBank()
		w.ns.BankRestock:Run()
		BankFrame:Hide()
		w:advance(5)
		T.eq(#w.log, 1, "only the first stack moved")
	end)

	T.test("both buttons sit in a row inside the bank, without gaps", function()
		local w = Setup()
		w:openBank()
		local function Button(text)
			for _, frame in ipairs(w.frames) do
				if frame.text == text then
					return frame
				end
			end
		end
		local deposit, restock = Button("Deposit"), Button("Restock")
		T.eq(deposit.parent, restock.parent, "same row")
		T.eq(deposit.parent.point[2], BankFrame, "attached to the bank")
		T.eq(deposit.parent.point[3], "TOPLEFT", "at its top")
		T.ok(deposit.parent.point[5] < 0, "inside it")
		T.eq(deposit.point[4], 0, "deposit first")
		T.ok(restock.point[4] >= 90, "restock beside it")
		w:slash("module deposit")
		T.no(deposit:IsShown(), "deposit switched off")
		T.eq(restock.point[4], 0, "restock takes its place")
	end)

	T.test("deposit moves trade goods and leaves Restock items", function()
		local w = Setup()
		w.items[WATER].classID = 7
		w:give(HERB, 10)
		w:give(WATER, 5)
		w:openBank()
		local clicked
		for _, frame in ipairs(w.frames) do
			if frame.text == "Deposit" then
				frame:Click()
				clicked = true
			end
		end
		w:advance(5)
		T.ok(clicked, "button exists")
		T.eq(w:count(HERB, true), 10, "herbs in the bank")
		T.eq(w:count(WATER), 5, "restock item stays")
	end)
end
