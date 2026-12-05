# Zephyr Changelog - 1.4.0 - Release

Number keys for NPC dialogs.

## New

- **Number keys in dialogs:** press 1 to 9 to pick that line at an NPC or a quest giver. Each line gets its number in front, so you can see which key to press. The numpad works too.
- It starts off. Turn it on under **Questing** in the settings, or with `/zephyr keys`. The setting is saved per profile.
- A key with no matching line still goes to your action bar. Nothing happens in combat, or while Shift, Ctrl or Alt is held.
- Accepting a quest and picking a reward stay a click.

## For bug reports

- `/zephyr keycheck` shows whether the number keys are on and which lines they see.

# 1.3.0 - Release

The big one. A new settings window, a lot of new extras, and every extra can be switched off.

## Settings

- New settings window, grouped by what you're doing: **Zephyr** (what it did this session, find an item), **Questing**, **Vendors and mail**, **Bags and bank**, **Progress**, **Chat and tooltips**, plus **Keep and sell lists**, **Restock**, **Profiles** and **About**.
- Every option has a one-line summary, and hovering it tells you what Zephyr never does.
- Extras sit next to the settings they belong to. Their options are greyed out while they're off.
- `/zephyr` opens a small quick panel with the main switches. `/zephyr help` lists the commands. Zephyr is in the addon list too.

## New extras (all can be turned off)

- **Alt inventory:** item tooltips show how many each of your characters has, in bags and bank. `/zephyr bank` shows every bank you've opened, `/zephyr find <name>` searches all your characters.
- **Bag value:** what your bags are worth at a vendor, and how much of it is junk.
- **Bank deposit button:** one click moves trade goods into the bank. Restock items stay in your bags.
- **Account gold:** gold on every character, the total, and 30 days of earned and spent.
- **XP rate:** XP per hour, time to level, about how many kills or quests to go, and a summary when you level up.
- **Reputation:** the faction you just gained with goes on your rep bar.
- **Instance limit:** counts the dungeons you entered this hour (Classic allows 5) and warns you from the 4th. Lists raid lockouts.
- **Chat links and copy:** web addresses in chat become clickable to copy, and a small button copies the chat window.
- **Player tooltips:** guild rank, and whether they're a friend, in your guild, or ignored.
- **Party quest progress** and **item and spell IDs** are there too, off unless you turn them on.

## Vendors, bags and mail

- Bag tooltips say what Zephyr will do with an item: "Zephyr sells this for 12s", or that it keeps it.
- Preview what would be sold before it happens. A sell limit keeps expensive sell-list items.
- A merchant that refuses one item no longer stops the rest from selling.
- Optional check mark on keep-list items, with your choice of corner and size.
- After a vendor or mailbox visit, one line says what was sold, repaired, restocked or taken.
- Choose where each kind of message goes: chat, floating text, or nowhere.

## Quests and loot

- Two or more turn-ins in a row get one line with the total XP and gold.
- Loot log: the last 50 things you looted and where from.
- A safety timer makes sure the loot window always comes back if something is left.

## Profiles

- Keep, sell and restock lists are now per character. Characters already on the shared Default profile keep it until you pick another.
- Profiles can be copied, reset, and shared as text (export and import).

## Fixes

- Welcoming Campfire works on every game language.
- Train all asks first and shows the count and the cost.
- `/zephyr settings` opens the window reliably.
- Old settings from before profiles are imported for every character, not just the first one.
- Repairs no longer get skipped for a whole visit by a missing game function.
- Flight masters: the text said Zephyr opens the map. It never did; the flight master stays up for you.

## For bug reports

- `/zephyr status`, or **Copy debug info** on the About page, gives the version, game build and settings in one block.
- **What Zephyr did** on the Zephyr page lists its last 30 actions.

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