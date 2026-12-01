# Zephyr Changelog

## Unreleased

- Saved settings are confirmed working on the live Forever client. The beta warning is gone from the settings pages.
- The About page is shorter. The version shown there now comes from the addon file.
- Removed leftover code from the beta.
- A new character gets its own profile, so keep, sell and restock lists are per character. Old settings from before profiles are imported once for each character, not just the first.
- Deleting a profile gives the characters that used it their own profile again.
- Welcoming Campfire is detected by spell ID, so camp rest works on every language.
- Train all asks first and shows how many skills it will train and what they cost.
- `/zephyr settings` opens the settings window more reliably.
- A merchant that refuses one item no longer stops the rest from selling.
- Selling that stops after 40 items now says so.
- The toggle commands (`mail`, `quest`, `gossip`, `cinematic`, `stand`, `delete`, `debug`) refresh an open settings page.
- The settings window is rebuilt: six pages instead of thirteen (General, Vendors, Lists, Restock, Profiles, About), each setting with a short description and tooltip, drawn on the game's own settings background.
- Profiles page has a dropdown, create, copy, delete, reset, and export/import of a profile as text.
- Lists page has a filter box, item icons, counts, an x button on every row, and moves an item between Keep and Sell.
- Restock page shows icons, how many you have, and saves a count when you click away.
- `/zephyr` opens a quick panel with the main toggles. `/zephyr help` prints the commands. There is also an entry in the addon list.
- `/zephyr status` prints version, client build, profile and feature state for bug reports; the About page has a Copy debug info button.
- `/zephyr last` and the Vendors page show what the last vendor and mail visits did.
- Chat messages for selling, repairs, restocking and mail can be chat, floating text or off (`/zephyr output`).
- Bag marks: an optional check mark on keep-list items, with a choice of corner and size.
- A Preview button at the merchant shows what would be sold. A sell limit skips always-sell items worth more than the gold amount you set (`/zephyr selllimit`).
- Loot windows get a 2.5 second safety timer so loot is never left hidden. Missing Blizzard frames no longer cause errors.
- Flight master wording corrected: a flight master stays up and Zephyr never picks a destination.
- Bag tooltips say what Zephyr will do with an item: "Zephyr sells this for 12s", or that it keeps it. Turn it off on the Vendors page or with `/zephyr tooltip`.
- `/zephyr session` (and This session on the About page) totals what you sold, repaired, restocked, took from mail, turned in and looted since you logged in.
- `/zephyr log` (What Zephyr did) lists the last 30 things Zephyr did, with the time.
- `/zephyr lootlog` (Loot log) lists the last 50 items you looted and where they came from.
- After two or more quest turn-ins in a row, one line sums up the XP and gold.
- New Modules page in settings. Every extra below can be switched off there or with `/zephyr module <name>`; `/zephyr modules` lists them.
- **Alt inventory:** item tooltips show how many each of your characters has in bags and bank. `/zephyr bank` lists every bank you've opened, `/zephyr find <name>` searches all characters.
- **Bag value:** what your bags are worth at a vendor and how much is junk (backpack tooltip, `/zephyr worth`).
- **Bank deposit button:** beside the bank, moves trade goods from your bags into it on your click. Restock items stay in your bags.
- **Account gold:** every character's gold, the total, and 30 days of earned and spent (`/zephyr gold`).
- **XP rate:** XP per hour, time to level, kills and quests to level, rested XP (XP bar tooltip, `/zephyr xp`), plus a summary line when you level up.
- **Reputation:** the faction you just gained with goes on your rep bar; `/zephyr rep` totals the session.
- **Instance limit:** counts the dungeons you entered this hour (5 allowed), warns from the 4th, lists raid lockouts (`/zephyr instances`).
- **Chat links and copy:** web addresses in chat become clickable to copy, and a small button copies the chat window (`/zephyr copychat`).
- **Player tooltip extras:** guild rank, and whether a player is your friend, in your guild, or ignored.
- **Party quest progress** (off by default) and **item and spell IDs** in tooltips (off by default).
- `/zephyr info` and the addon-list tooltip show a short summary from the modules that are on.
- Settings regrouped by what you are doing: Zephyr (home), Questing, Vendors and mail, Bags and bank, Progress, Chat and tooltips, Keep and sell lists, Restock, Profiles, About. The separate Modules page is gone; each extra sits with the settings it belongs to, its options indented and greyed out while it is off.

# 1.1.1 - Release

## Quests

- Finished quests turn in, including a single reward. That was the main idea that drove this addon to exist.
- New quests stay up and party-shared quests stay up. Otherwise it will break the group play immersion.
- A turn-in that costs gold stays up. Otherwise, it will eat your last copper.
- Zephyr opens no further quest on that person after a gold turn-in. To protect you.

## Gossip

- A lone vendor, binder, flight master, trainer, bank, or inn is opened. Zoom Zoom.
- A story line stays up. Do you want me to destroy your Forever immersion?
- A flight master opens the map and does not pick a destination. I can't read your mind dude.

## Loot

- Coin, quest items, and free loot that fits are taken. Loot that Gnoll faster!
- A locked roll stays up. I just can't steal that Robe of Arugal, nor would the game allow me.
- In a group, unlocked loot that fits is taken.
- Master loot and round robin stay on screen. Again, the game won't allow it.
- A full bag still takes coin and quest items, then stops. I still want that silver.

## Vendors

- Poor junk is sold. That poor junk.
- A poor item you marked to keep is not sold with it. Kinda the point.
- Repair uses your own coin, including at a camp merchant. But it does it quicker!
- Repair runs when the average of your worn gear is below the percent you set. Average across your gear, not per item!
- A broken piece is mended if you can pay the bill. This way, your boots can still protect your feet, when you forget it is red.
- Restock buys, in one purchase, the amount you are still short. Better keep a nice stack of Simple Wood for camps.

## Mail

- Gold and attachments are taken. Now you can go back to the Auction House faster!
- COD mail is left alone. Again, do you love your last copper? I do.
- An attachment that does not fit is not tried again. Prevents loops in the system.

## Camp, stand, and dismount

- Welcoming Campfire keeps you seated if you try to attack. This annoyed me a lot in Redridge, so I decided to put that in!
- Loot, a flight, or an interact that the game refused still stands you. I can't stop the game from actually playing.

## Other

- Zephyr does not release a corpse. Maybe you want a ress?
- Zephyr does not accept a resurrection, summon, duel, trade, or party invite. I want to limit how much you actually want the game to be automatic, and this is not it.
- Train all sits beside Train. Top to bottom, trains your skills instead of clicking train 30 times.
- Train all buys what you can afford when you press it. It will spend your money, be ready.
- A gold confirm stays up. I gotta keep some safeguard.
- Skip cinematics starts off for a new character. Because I heard the phrase, "The last day dawns on the Kingdom of Ascalon" enough times.

## Settings

- The plus icon opens one page per feature: Loot, Sell, Repair, Mail, Quests, Gossip, Cinematics, Stand, Delete, Debug, Restock, Lists, and Profiles. This looks messy, but it gives me a way to implement more features in the future.