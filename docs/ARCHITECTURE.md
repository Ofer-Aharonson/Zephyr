# Architecture

Zephyr is a World of Warcraft: Forever addon (Interface 16001). `Zephyr.toc` lists the Lua files. They share one private table, `ns`.

## Module pattern

Every file starts with `local _, ns = ...`, then a short comment that says what the file is for. `Zephyr.lua` also keeps the addon name (`local addonName, ns = ...`) so it can read its own metadata. Feature code hangs off `ns`. The files avoid globals; the few Zephyr does write (slash command, saved variables, popup names) are listed under `globals` in `.luacheckrc`.

Each feature is a table on `ns` with a `Start()` method. `Zephyr.lua` listens for `PLAYER_LOGIN`, binds the saved variables (`ns:InitDB()` in `ProfileStore.lua`) and refreshes the cached toggles. It waits for login because the surname in the character key may not be known earlier. It calls `Start()` on each feature in the order of its `START_ORDER` list, each inside a pcall so one failing feature cannot stop the rest.

Top-level code builds those tables. Work that reacts to the game waits for `Start()`. `Loot.lua` is the exception at load time: it creates a hidden holder frame while the file is loading, and reparents the loot window to it during a pass.

`ns:HoldSkip()` is `IsShiftKeyDown()`. While Shift is held, the modules that take a click leave the window up. `ns:Print` and `ns:Debug` write to `DEFAULT_CHAT_FRAME`. Debug lines show only when `ns.db.debug` is set.

## Saved variables

`Zephyr.toc` declares two saved variables.

`ZephyrProfilesDB` is account-wide. After login it has three fields:

| Field | Role |
| --- | --- |
| `profiles` | One settings table per profile name |
| `profileKeys` | Character key to the profile name that character uses |
| `global` | Account bookkeeping. `global.legacyImported` records which characters already copied the old per-character DB |

`ZephyrDB` is per character (`SavedVariablesPerCharacter`). It is the layout from before profiles. Zephyr reads it once for a character that has no profile yet, when the table has a `vendor` field and has no `profiles` field. Those fields are copied onto the new profile, then `global.legacyImported[characterKey]` is set so the copy does not run again.

The live settings are `ns.db`, which points at the current profile inside `ZephyrProfilesDB.profiles`.

## Profile model

The character key is `UnitName("player") .. " - " .. realm`. An empty name or `UNKNOWNOBJECT` waits. When the interface number (the fourth return of `GetBuildInfo()`) is greater than 16000 and less than 20000, and `C_GameRules` and `Enum.GameRule` exist, the realm part is the ruleset: Hardcore, RP, PvP, or otherwise PvE.

A character with no profile key gets a profile named after that key, so keep, always-sell, and restock lists start per character. A character that already has a key, including the shared name `Default`, keeps that key.

A profile name is trimmed, non-empty, and at most 50 characters (`strlenutf8` when that function exists).

| Action | Effect |
| --- | --- |
| New | Creates an empty profile and switches this character to it |
| Use | Points this character at a profile that already exists |
| Copy | Replaces this character's profile data with a deep copy of another profile |
| Delete | Removes a profile this character is not using, and clears the key on every character that used it so each gets their own profile at the next login |
| Reset | Writes the defaults back onto the current profile and prints a line |

Defaults (`ns.DB_VERSION` is 4): loot, sell junk, repair, bag marks, mail, quest, gossip, stand, delete, and restock start on. Skip cinematics starts off. Debug starts off. `repairBelow` defaults to 100. `MigrateDB` fills fields added in db versions 2, 3, and 4. Version 4 clears the old `quest.accept` field.

`ns:RefreshEnabled()` copies loot, sell junk, and repair into `ns.enabled`. Mail, quest, gossip, cinematic, stand, and delete read `ns.db` on each event.

Account-wide data about characters (bags, bank, mail, gold, level stats) lives in `ZephyrProfilesDB.global.chars`, keyed by character. `Characters.lua` lists and forgets entries.

## Slash commands

`Commands.lua` maps each `/zephyr` word to one function. `/zephyr` alone opens or closes the Zephyr window. A word that is not in the table goes to the optional modules (`Modules:HandleCommand`), and an unknown word prints the help.

## Settings UI

Zephyr has one window of its own, in the `Settings` folder. The game's Options → AddOns page for Zephyr only holds a button that opens it.

- `Core.lua` keeps the page registry on `ns.Settings` (`AddPage`, `GetPage`) and registers the options button.
- `Window.lua` draws the window and the side menu: `Open(key, ...)`, `Select`, `Hide`, `Toggle`, `Refresh`. Its place on screen is saved in `global.window`.
- `UI.lua` has the page canvas, headers, checkbox rows and buttons. `Controls.lua` and `Dropdown.lua` have the things to pick from, `Fields.lua` the few places to type, `Popup.lua` the confirm question, `TextPopup.lua` the small box for copying and pasting text.
- `Layout.lua` builds a page from a plain list of rows.
- Each `Page*.lua` file registers one page.
- `Report.lua` is a page that is not in the menu. `ShowReport(title, lines)` shows text to read there, with a Back button.

The window is built when it is first opened, and each page when it is first chosen. `Refresh` only redraws the page on screen.

The code is loaded at login with the rest of the addon. A separate load-on-demand addon was measured and left out: the whole folder is about 200 KB and 5 ms, and the split needs a second folder and a public global to share `ns`.

Pages: Home, Find an item, My items, Questing, Vendors and mail, Bags and bank, Progress, Chat and tooltips, Profiles, About and help.

My items shows the items in your bags, your bank or on all your characters. Clicking one puts it on the chosen list or takes it off: Keep (`vendor.neverSell`), Sell (`vendor.alwaysSell`) or Restock (`{ id, count }` rows). Sell excludes the other two, since Restock never buys back something on the Sell list. A new Restock amount comes from this character's bags only, whatever list of items is shown. Profiles can be shared as text (`Profiles.lua`, parsed by hand, never run as code).

## Modules

| Module | File | What it does |
| --- | --- | --- |
| Core | `Zephyr.lua` | Defaults, shared helpers, and the `PLAYER_LOGIN` `Start()` calls |
| Profile store | `ProfileStore.lua` | The character key, saved variables, and the profile actions |
| Commands | `Commands.lua` | The `/zephyr` command table |
| Characters | `Characters.lua` | Lists the remembered characters and forgets one after asking |
| Welcome | `Welcome.lua` | One chat line on a new install |
| Containers | `Containers.lua` | Bag and bank ids (bank bags and bank tabs), and the paced mover the bank buttons use |
| Loot | `Loot.lua` | Takes coin, quest items, and unlocked loot that fits; shows the window again for a locked roll, a full bag, leftovers, or Shift |
| Vendor | `Vendor.lua` | Runs one merchant visit: sell, repair, restock, then the session record |
| Vendor parts | `SellPlan.lua`, `Sell.lua`, `Repair.lua`, `Restock.lua` | What would be sold, selling it, repairing, and restocking. They share `Vendor.visit` |
| Marks | `Marks.lua` | Draws a coin on bag slots that are on always-sell and not on the keep list |
| Mail | `Mail.lua` | Takes inbox gold and attachments, leaves COD and GM mail. Full bags leave the items and still take gold; an item you can't carry more of is skipped. Each case is said in chat |
| Quest | `Quest.lua` | Turns in a finished quest with at most one reward when it costs no gold and takes no trade goods, and clicks one safe gossip service |
| GossipKeys | `GossipKeys.lua` | Off by default. Number keys 1 to 9 click that line in the gossip window or a quest giver's list, out of combat, and the lines are numbered |
| Trainer | `Trainer.lua` | Adds Train all beside Train and asks, with the skill count and the cost, before it buys |
| Cinematic | `Cinematic.lua` | Stops in-game movies and hides talking-head popups when that option is on (it starts off) |
| Stand | `Stand.lua` | Dismounts or stands when loot, a flight, or an interact was refused; Welcoming Campfire (spell 1229739) keeps you seated |
| Delete | `Delete.lua` | Confirms the delete popup for a poor-quality item on the cursor |
| Settings | `Settings/*.lua` | The Zephyr window and its pages, described above |
| Features | `Features.lua` | The main switches, shared by Home and the minimap tooltip |
| Item lists | `ItemLists.lua` | Reads and changes the Keep, Sell and Restock lists, and lists the items there are to pick from |
| Output, Stats | `Output.lua`, `Stats.lua` | Chat message modes, last-visit summaries, and the `/zephyr status` report |
| Profiles | `Profiles.lua` | Export and import of a profile as text (hand-parsed, never run as code) |
| Optional modules | `Modules.lua`, `Modules/*.lua` | The registry and the switchable extras: alt inventory and its search, alt mail, bag value, bank buttons, best-selling reward, gold, XP, reputation, instances, party quests, chat, tooltips |
| MinimapButton, Compartment | `MinimapButton.lua`, `Compartment.lua` | The minimap button and the addon-list entry. Both open the window |

Quest and gossip details that the table line compresses: a new quest (`QUEST_DETAIL`), a shared quest (`QUEST_ACCEPT_CONFIRM`), and a reward list with more than one choice stay on screen. `GetQuestMoneyToGet() > 0`, or a required item of the trade goods class while `quest.protectGoods` is on, leaves the turn-in up and stops further quest clicks on that NPC. A single gossip option is selected only for vendor, trainer, binder, banker, innkeeper, mailbox or mail, or stable or stablemaster. Taxi, battlemaster, healer, and spirit healer stay on the gossip window. Zephyr does not choose a flight destination.

Vendor details: poor junk goes through `C_MerchantFrame.SellAllJunkItems` when no kept poor item is in the bags, and otherwise one slot at a time. Always-sell is its own pass. A slot sold one at a time is skipped if that merchant will not buy it. Too much gold stops the pass. Each pass stops after 40 items and says so. Repair calls `RepairAllItems(false)` when the merchant can repair, you can pay, and average durability is under `repairBelow` or a worn piece is broken. Restock runs after the repair. It calls `BuyMerchantItem` for the amount you are still short, skips an extended-cost row, buys only what you can afford above the gold floor (`vendor.restock.keepGold`), and then compares the bags to report what arrived. A "Restock this" button is added on the merchant frame.

## Tests

`tests/run.lua` runs every spec on plain Lua 5.1. `tests/wow.lua` fakes the parts of the client the addon touches: frames and events, a clock for `C_Timer`, bags and bank, a merchant, the mailbox and quest windows. `World.new()` loads the files in `Zephyr.toc` order into a clean world, so tests share no state. The tests are not packaged.
