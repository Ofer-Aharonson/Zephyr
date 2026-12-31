-- The Zephyr window: opening it, the item picker, and the controls that replaced text boxes.

return function(T, World)
	local CLOTH, SWORD, FANG = 500, 501, 502

	local function Setup()
		local w = World.new()
		w.items[CLOTH] = { name = "Linen Cloth", classID = 7 }
		w.items[SWORD] = { name = "Iron Sword", classID = 2 }
		w.items[FANG] = { name = "Cracked Fang", quality = 0 }
		w:login()
		w:give(CLOTH, 12)
		w:give(SWORD, 1)
		w:give(FANG, 3)
		return w
	end

	local function Canvas(w, key)
		return w.ns.Settings:GetPage(key).canvas
	end

	-- The picker icon for an item, or nil when it is not on screen.
	local function Icon(w, itemID)
		for _, button in ipairs(Canvas(w, "items").grid) do
			if button:IsShown() and button.itemID == itemID then
				return button
			end
		end
	end

	local function Choose(choices, text)
		for _, button in ipairs(choices.buttons) do
			if button.choiceText == text then
				button:Click()
				return
			end
		end
		error("no choice called " .. text, 2)
	end

	-- Every dropdown on screen or not, by the text it shows its lines for.
	local function DropdownWith(w, text)
		for _, frame in ipairs(w.frames) do
			if frame.menuGenerator then
				for _, line in ipairs(frame:MenuLines()) do
					if line.text == text then
						return frame
					end
				end
			end
		end
	end

	T.test("nothing is built until it is opened", function()
		local w = Setup()
		T.eq(ZephyrWindow, nil, "no window at login")
		w:slash("")
		T.ok(ZephyrWindow:IsShown(), "open")
		T.ok(Canvas(w, "general"), "home is built")
		T.eq(Canvas(w, "items"), nil, "the others are not")
		w:slash("")
		T.no(ZephyrWindow:IsShown(), "the same command closes it")
	end)

	T.test("it reopens on the page you left", function()
		local w = Setup()
		w.ns.Settings:Open("bags")
		w.ns.Settings:Hide()
		w.ns.Settings:Toggle()
		T.ok(Canvas(w, "bags"):IsShown(), "bags page")
		T.eq(Canvas(w, "general"), nil, "home was never needed")
	end)

	T.test("the game's options page only opens the window", function()
		local w = Setup()
		w.ns.Settings.optionsPage.openButton:Click()
		T.ok(ZephyrWindow:IsShown(), "open")
	end)

	T.test("the minimap button opens the window and can be hidden", function()
		local w = Setup()
		ZephyrMinimapButton:Click()
		T.ok(ZephyrWindow:IsShown(), "open")
		w.ns.MinimapButton:Set(false)
		T.no(ZephyrMinimapButton:IsShown(), "hidden")
		T.ok(ZephyrProfilesDB.global.minimap.hidden, "saved for the account")
	end)

	T.test("clicking an item adds it to the chosen list and takes it off again", function()
		local w = Setup()
		w.ns.Settings:Open("items", "keep")
		Icon(w, CLOTH):Click()
		T.ok(w.ns.db.vendor.neverSell[CLOTH], "kept")
		Icon(w, CLOTH):Click()
		T.eq(w.ns.db.vendor.neverSell[CLOTH], nil, "off again")
	end)

	T.test("Sell excludes Keep and Restock, which go together", function()
		local w = Setup()
		w.ns.Settings:Open("items", "keep")
		local page = Canvas(w, "items")
		Icon(w, CLOTH):Click()
		Choose(page.modeChoice, "Restock")
		Icon(w, CLOTH):Click()
		T.eq(w.ns:RestockCount(CLOTH), 12, "restocks what you hold")
		T.ok(w.ns.db.vendor.neverSell[CLOTH], "still kept")
		Choose(page.modeChoice, "Sell")
		Icon(w, CLOTH):Click()
		T.ok(w.ns.db.vendor.alwaysSell[CLOTH], "on Sell")
		T.eq(w.ns.db.vendor.neverSell[CLOTH], nil, "off Keep")
		T.eq(w.ns:RestockCount(CLOTH), nil, "off Restock")
		Choose(page.modeChoice, "Restock")
		Icon(w, CLOTH):Click()
		T.eq(w.ns.db.vendor.alwaysSell[CLOTH], nil, "off Sell")
	end)

	T.test("an alt's stock never becomes the amount to buy", function()
		local w = Setup()
		w.ns:AccountData().chars["Bo - TestRealm"] = { bags = { [CLOTH] = 600, [777] = 40 } }
		w.items[777] = { name = "Rough Arrow", classID = 6 }
		w.ns.Settings:Open("items", "restock")
		Canvas(w, "items").sourceDrop:Pick("All my characters")
		Icon(w, CLOTH):Click()
		Icon(w, 777):Click()
		T.eq(w.ns:RestockCount(CLOTH), 12, "only what this character carries")
		T.eq(w.ns:RestockCount(777), 1, "one when it carries none")
	end)

	T.test("a restock amount comes back after a wrong click", function()
		local w = Setup()
		w.ns:SetRestock(CLOTH, 200)
		w.ns.Settings:Open("items", "restock")
		Icon(w, CLOTH):Click()
		T.eq(w.ns:RestockCount(CLOTH), nil, "off")
		Icon(w, CLOTH):Click()
		T.eq(w.ns:RestockCount(CLOTH), 200, "same amount again")
	end)

	T.test("the empty bank and the unseen bank say different things", function()
		local w = Setup()
		w.ns.Settings:Open("items", "keep")
		local page = Canvas(w, "items")
		w.ns:CharData().bank = nil
		page.sourceDrop:Pick("My bank")
		Choose(page.kindChoice, "Gear")
		T.ok(page.empty:GetText():find("hasn't seen this bank"), "unseen")
		w.ns:CharData().bank = {}
		w.ns.Settings:Refresh()
		T.eq(page.empty:GetText(), "Nothing here.", "empty")
	end)

	T.test("a percent sign in a question is only text", function()
		local w = Setup()
		w.ns.UI.Confirm("Delete the 100% mine profile?", function() end)
		T.eq(StaticPopupDialogs.ZEPHYR_CONFIRM.text, "%s", "pattern")
		T.eq(w.popups[#w.popups].args[1], "Delete the 100% mine profile?", "message")
	end)

	T.test("the kinds narrow the items down", function()
		local w = Setup()
		w.ns.Settings:Open("items", "keep")
		local page = Canvas(w, "items")
		Choose(page.kindChoice, "Gear")
		T.ok(Icon(w, SWORD), "sword")
		T.no(Icon(w, CLOTH), "no cloth")
		Choose(page.kindChoice, "Junk")
		T.ok(Icon(w, FANG), "fang")
		T.no(Icon(w, SWORD), "no sword")
	end)

	T.test("a dropped item goes on the chosen list", function()
		local w = Setup()
		w.ns.Settings:Open("items", "sell")
		w.cursor = SWORD
		local page = Canvas(w, "items")
		page.inner:GetScript("OnReceiveDrag")(page.inner)
		T.ok(w.ns.db.vendor.alwaysSell[SWORD], "on Sell")
		T.eq(w.cursor, nil, "cursor is empty")
	end)

	T.test("restock amounts: plus, minus, Shift for ten, and the dropdown", function()
		local w = Setup()
		w.ns:SetRestock(CLOTH, 12)
		w.ns.Settings:Open("items", "restock")
		local row = Canvas(w, "items").lists.restock.rows[1]
		row.more:Click()
		T.eq(w.ns:RestockCount(CLOTH), 13, "one more")
		w.shift = true
		row.less:Click()
		row.less:Click()
		T.eq(w.ns:RestockCount(CLOTH), 1, "never below one")
		row.amount:Pick("200")
		T.eq(w.ns:RestockCount(CLOTH), 200, "picked")
		w.ns:SetRestock(CLOTH, 13)
		T.ok(row.amount:HasLine("13"), "an unusual amount is listed too")
		row.remove:Click()
		T.eq(w.ns:RestockCount(CLOTH), nil, "removed")
	end)

	T.test("the sell limit keeps an amount that is not in the list", function()
		local w = Setup()
		w:slash("selllimit 7")
		w.ns.Settings:Open("vendors")
		local drop = DropdownWith(w, "No limit")
		local selected = {}
		for _, line in ipairs(drop:MenuLines()) do
			if line.selected then
				selected[#selected + 1] = line.key
			end
		end
		T.eq(table.concat(selected, ","), "70000", "7 gold is selected")
		drop:Pick("25 gold")
		T.eq(w.ns.db.vendor.sellWarnAbove, 250000, "saved in copper")
		drop:Pick("No limit")
		T.eq(w.ns.db.vendor.sellWarnAbove, 0, "off")
	end)

	T.test("opening the vendors page does not round the repair setting", function()
		local w = Setup()
		w.ns.db.vendor.repairBelow = 33
		w.ns.Settings:Open("vendors")
		T.eq(w.ns.db.vendor.repairBelow, 33, "untouched")
		local slider
		for _, frame in ipairs(w.frames) do
			if frame.scripts.OnValueChanged then
				slider = frame
			end
		end
		slider.scripts.OnValueChanged(slider, 48)
		T.eq(w.ns.db.vendor.repairBelow, 50, "a move snaps to 5s")
	end)

	T.test("a new profile gets a free name without typing", function()
		local w = Setup()
		T.eq(w.ns:FreeProfileName("Tester"), "Tester", "free as it is")
		w.ns:NewProfile("Tester")
		T.eq(w.ns:FreeProfileName("Tester"), "Tester 2", "taken")
	end)

	T.test("importing twice makes two profiles", function()
		local w = Setup()
		local text = w.ns:ExportProfile()
		for _ = 1, 2 do
			T.ok(w.ns:ImportProfile(text, w.ns:FreeProfileName("Imported")), "imported")
		end
		T.eq(w.ns:CurrentProfile(), "Imported 2", "second one")
	end)

	T.test("a report opens inside the window and goes back", function()
		local w = Setup()
		w.ns.Settings:Open("general")
		w.ns.Settings:ShowReport("Loot log", function()
			return { "one", "two" }
		end)
		local report = Canvas(w, "report")
		T.ok(report:IsShown(), "report is on screen")
		T.no(Canvas(w, "general"):IsShown(), "in place of the page")
		T.eq(report.text:GetText(), "one\ntwo", "lines")
		T.eq(ZephyrTextPopup, nil, "no text box")
		report.back:Click()
		T.ok(Canvas(w, "general"):IsShown(), "back")
	end)

	T.test("a report opened by command still has a way back", function()
		local w = Setup()
		w:slash("gold")
		local report = Canvas(w, "report")
		T.ok(report.text:GetText():find("Gold on your characters"), "gold report")
		w.ns.Settings:Hide()
		w.ns.Settings:Toggle()
		T.no(report:IsShown(), "reopening does not bring an old report back")
		T.ok(Canvas(w, "general"):IsShown(), "home")
	end)

	T.test("the copy box keeps its text and closes after Ctrl+C", function()
		local w = Setup()
		w.ns.UI.CopyPopup("Copy link", "https://example.com")
		local edit = ZephyrTextPopup.edit
		edit:SetText("oops")
		edit.scripts.OnTextChanged(edit, true)
		T.eq(edit:GetText(), "https://example.com", "typing does not change it")
		w.control = true
		edit.scripts.OnKeyDown(edit, "C")
		w:advance(1)
		T.no(ZephyrTextPopup:IsShown(), "closed")
	end)

	T.test("the paste box hands over what was pasted", function()
		local w = Setup()
		local got
		w.ns.UI.CopyPopup("Copy link", "old")
		w.ns.UI.PastePopup("Import profile", "Import", function(text)
			got = text
		end)
		T.eq(ZephyrTextPopup.edit:GetText(), "", "starts empty")
		ZephyrTextPopup.edit:SetText("pasted")
		ZephyrTextPopup.accept:Click()
		T.eq(got, "pasted", "text")
		T.no(ZephyrTextPopup:IsShown(), "closed")
	end)

	T.test("copied text keeps coin units and drops color codes", function()
		local w = Setup()
		local coins = "12|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 34|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
		T.eq(w.ns.UI.PlainText(coins), "12g 34s", "coins")
		T.eq(w.ns.UI.PlainText("|cff1eff00|Hitem:1|h[Sword]|h|r"), "[Sword]", "hex color")
		T.eq(w.ns.UI.PlainText("|cnIQ2:|Hitem:1|h[Sword]|h|r"), "[Sword]", "named color")
	end)

	T.test("every report button opens its report", function()
		local w = Setup()
		local reports = {
			general = { "This session", "What Zephyr did", "Loot log" },
			vendors = { "Preview what would be sold", "Mail on all characters" },
			progress = { "Show XP rate", "This session's reputation", "Gold on all characters", "Instances and lockouts" },
		}
		for key, names in pairs(reports) do
			for _, name in ipairs(names) do
				w.ns.Settings:Open(key)
				local before = #w.chat
				for _, frame in ipairs(w.frames) do
					if frame.text == name and frame.scripts.OnClick then
						frame:Click()
						break
					end
				end
				T.ok(Canvas(w, "report") and Canvas(w, "report"):IsShown(), name)
				T.ok(#Canvas(w, "report").text:GetText() > 0, name .. " has text")
				T.eq(#w.chat, before, name .. " prints nothing")
			end
		end
	end)

	T.test("an old restock amount does not follow you to another profile or past a reset", function()
		local w = Setup()
		local lists = w.ns.ItemLists
		w.ns:SetRestock(CLOTH, 200)
		lists:Remove("restock", CLOTH)
		T.eq(lists:SuggestedCount(CLOTH), 200, "same profile")
		w.ns:ResetProfile()
		T.eq(lists:SuggestedCount(CLOTH), 12, "after a reset")
	end)

	T.test("Show more reaches every item", function()
		local w = Setup()
		local bags = {}
		for itemID = 1000, 1199 do
			bags[itemID] = 1
			w.items[itemID] = { name = "Thing " .. itemID, classID = 7 }
		end
		w.ns:AccountData().chars["Bo - TestRealm"] = { bags = bags }
		w.ns.Settings:Open("items", "keep")
		local page = Canvas(w, "items")
		T.ok(not page.more:IsShown(), "no button for a few items")
		page.sourceDrop:Pick("All my characters")
		T.eq(Icon(w, 1199), nil, "the last one is not there yet")
		page.more:Click()
		T.ok(Icon(w, 1199), "now it is")
		T.ok(not page.more:IsShown(), "nothing more to show")
	end)

	T.test("an open page follows the bank, mail and reputation", function()
		local w = Setup()
		w.ns.Settings:Open("items", "keep")
		for _, event in ipairs({ "BANKFRAME_OPENED", "MAIL_INBOX_UPDATE", "CHAT_MSG_COMBAT_FACTION_CHANGE" }) do
			local refreshed = 0
			local page = w.ns.Settings:GetPage("items")
			local before = page.refresh
			page.refresh = function(...)
				refreshed = refreshed + 1
				return before(...)
			end
			w:fire(event, "")
			w:advance(1)
			page.refresh = before
			T.ok(refreshed > 0, event)
		end
	end)
end
