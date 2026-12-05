# Architecture

Zephyr is a World of Warcraft: Forever addon (Interface 16001). `Zephyr.toc` lists the Lua files. They share one private table, `ns`.

## Module pattern

Every file starts with `local _, ns = ...`. `Zephyr.lua` also keeps the addon name (`local addonName, ns = ...`) so it can read its own metadata. Feature code hangs off `ns`. The files avoid globals; the few Zephyr does write (slash command, saved variables, popup names) are listed under `globals` in `.luacheckrc`.

Each feature is a table on `ns` with a `Start()` method. `Zephyr.lua` listens for `ADDON_LOADED` and `PLAYER_LOGIN`. On `ADDON_LOADED` for this addon it binds saved variables. On `PLAYER_LOGIN` it refreshes the cached toggles and calls `Start()` on each module that loaded, in this order: Loot, Vendor, Marks, Settings, Mail, Quest, Cinematic, Stand, Delete, Trainer, each inside a pcall so one failing module cannot stop the rest.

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

`/zephyr` with no extra word prints the addon version, the db version, and each toggle. The same text is what an unknown subcommand prints, including `/zephyr status`. Subcommands flip the toggles, edit the keep and always-sell lists, print those lists, and open settings. `release` and `rez` print `Zephyr leaves that for you.`

## Settings UI

The settings UI lives in the `Settings` folder. `Settings/Core.lua` keeps the page registry on `ns.Settings` (`AddPage`, `Start`, `Open`, `Refresh`). `Settings/UI.lua` holds the shared helpers on `ns.UI` (rows, dropdown, text popup, confirm popup, styles). Each `Settings/Page*.lua` file registers one page (General, Vendors, Lists, Restock, Profiles, About) that is built the first time it is shown. `Start()` builds only empty canvases. `/zephyr settings` calls `Open()`.

When `Settings.RegisterCanvasLayoutCategory` is present, the General page is registered as the Zephyr category and every other page is a subcategory (`RegisterCanvasLayoutSubcategory`), then `RegisterAddOnCategory`. `Open()` calls `Settings.OpenToCategory` with the category id, the category object, or the name `Zephyr`. When that API is missing and `InterfaceOptions_AddCategory` exists, the general panel is registered the old way and `Open()` calls `InterfaceOptionsFrame_OpenToCategory`.

Pages: General (the feature toggles, chat message modes, quick panel button), Vendors (sell, repair and the repair threshold, bag marks, sell limit, last visit, preview), Lists, Restock, Profiles and About. Pages draw no background of their own; they sit on the game's settings window.

Lists shows your bag items, the keep list (`vendor.neverSell`) and the sell list (`vendor.alwaysSell`), with a filter box. Left-click a bag icon to keep it, right-click to sell it (it moves off the other list), use the x or right-click a row to remove it, or drop an item on the page. Restock stores `{ id, count }` rows and shows how many you have. Profiles has a profile dropdown, create, copy, delete, reset, and text export/import (`Profiles.lua`, parsed by hand, never run as code).

## Modules

| Module | File | What it does |
| --- | --- | --- |
| Core | `Zephyr.lua` | Profiles, saved variables, slash commands, and the `PLAYER_LOGIN` `Start()` calls |
| Loot | `Loot.lua` | Takes coin, quest items, and unlocked loot that fits; shows the window again for a locked roll, a full bag, leftovers, or Shift |
| Vendor | `Vendor.lua` | Sells poor junk (keeping the keep list) and always-sell items, repairs with your gold, and restocks |
| Marks | `Marks.lua` | Draws a coin on bag slots that are on always-sell and not on the keep list |
| Mail | `Mail.lua` | Takes inbox gold and attachments, leaves COD and GM mail, and stops if an attachment does not move or the bag is full |
| Quest | `Quest.lua` | Turns in a finished quest with at most one reward when it costs no gold, and clicks one safe gossip service |
| GossipKeys | `GossipKeys.lua` | Off by default. Number keys 1 to 9 click that line in the gossip window or a quest giver's list, out of combat, and the lines are numbered |
| Trainer | `Trainer.lua` | Adds Train all beside Train and asks, with the skill count and the cost, before it buys |
| Cinematic | `Cinematic.lua` | Stops in-game movies and hides talking-head popups when that option is on (it starts off) |
| Stand | `Stand.lua` | Dismounts or stands when loot, a flight, or an interact was refused; Welcoming Campfire (spell 1229739) keeps you seated |
| Delete | `Delete.lua` | Confirms the delete popup for a poor-quality item on the cursor |
| Settings | `Settings/*.lua` | The options pages above |
| Output, Stats | `Output.lua`, `Stats.lua` | Chat message modes, last-visit summaries, and the `/zephyr status` report |
| Profiles | `Profiles.lua` | Export and import of a profile as text (hand-parsed, never run as code) |
| QuickPanel, Compartment | `QuickPanel.lua`, `Compartment.lua` | The quick toggle panel and the addon-list entry |

Quest and gossip details that the table line compresses: a new quest (`QUEST_DETAIL`), a shared quest (`QUEST_ACCEPT_CONFIRM`), and a reward list with more than one choice stay on screen. `GetQuestMoneyToGet() > 0` leaves the turn-in up and stops further quest clicks on that NPC. A single gossip option is selected only for vendor, trainer, binder, banker, innkeeper, mailbox or mail, or stable or stablemaster. Taxi, battlemaster, healer, and spirit healer stay on the gossip window. Zephyr does not choose a flight destination.

Vendor details: poor junk goes through `C_MerchantFrame.SellAllJunkItems` when no kept poor item is in the bags, and otherwise one slot at a time. Always-sell is its own pass. A slot sold one at a time is skipped if that merchant will not buy it. Too much gold stops the pass. Each pass stops after 40 items and says so. Repair calls `RepairAllItems(false)` when the merchant can repair, you can pay, and average durability is under `repairBelow` or a worn piece is broken. Restock calls `BuyMerchantItem` for the amount you are still short, skips an extended-cost row, and buys only what you can afford. A "Restock this" button is added on the merchant frame.
