# Zephyr

Quality-of-life clicks for World of Warcraft: Forever. Zephyr takes the click you were already going to make.

Most options start on.

Tested on the live World of Warcraft: Forever client (`Interface 16001`).

## Features

- **Faster autoloot** — takes coin, quest items, and free loot that fits. Shift and a locked roll leave the window up
- **Sell junk** — sells coin-marked junk at a merchant
- **Repair** — repairs your gear with your own gold, before restocking
- **Restock** — buys your Restock list back up to the amounts you set, never below your gold floor
- **Mark always-sell** — puts a coin on items you added to the always-sell list
- **Open mail** — takes gold and attachments; leaves COD mail
- **Quests** — hands in a finished quest, including one reward. A new quest, a party-shared quest, or a turn-in that takes gold or trade goods stays on screen
- **Single gossip** — clicks a lone vendor, binder, trainer, bank, or inn. A story line stays up. A flight master stays up and Zephyr never picks the destination
- **Number keys in dialogs** — starts off. Press 1 to 9 to pick that line at an NPC or quest giver; the lines get numbers. Out of combat only. Accepting a quest and picking a reward stay a click
- **Skip cinematics** — starts off for a new character. Stops in-game movies and talking-head popups. Shift leaves a talking head up
- **Dismount and stand** — stands when loot, a flight, or an interact was refused. Camp rest keeps you seated
- **Confirm grey deletes** — clicks OK when you destroy a poor-quality item

### Modules (each one can be switched off)

- **Alt inventory** — item tooltips show what every character has in bags and bank; `/zephyr find` opens a search window, `/zephyr bank` shows banks only
- **Alt mail** — remembers what is waiting in each mailbox and warns you before it expires; `/zephyr mailbox`
- **Bag value** — what your bags are worth at a vendor, and the junk part
- **Bank buttons** — one moves trade goods into the bank, one tops up your Restock list from it, when you click them
- **Best-selling reward** — a coin on the quest reward that sells for the most
- **Account gold** — all characters' gold, the total, and 30 days of earned and spent
- **XP rate** — XP per hour without AFK time, time to level, kills and quests to level, and a level-up summary
- **Reputation** — watches the faction you just gained with; session totals
- **Instance limit** — counts dungeons entered this hour (5 allowed) and lists raid lockouts
- **Chat links and copy** — clickable web addresses and a copy-chat button
- **Player tooltip extras** — guild rank, friend, same guild, ignored
- **Party quest progress** and **item and spell IDs** — off unless you turn them on

## Settings

Open **Options → AddOns → Zephyr**, or type `/zephyr settings`.

Pages are grouped by what you are doing: **Zephyr** (what it did this session, quick buttons, find an item), **Questing**, **Vendors and mail**, **Bags and bank**, **Progress**, **Chat and tooltips**, then **Keep and sell lists**, **Restock**, **Profiles** and **About**. Optional extras sit next to the related settings, with their own options indented under them. Every option has a one-line summary, and hovering it tells you what it never does. On the Lists page, click a bag icon to keep it (left) or sell it (right), or drop an item on the page.

## Commands

```
/zephyr            (opens the quick panel)
/zephyr help
/zephyr settings
/zephyr loot|sell|repair|mail|quest|gossip|keys|cinematic|stand|delete
/zephyr debug|marks|keepmarks|lists
/zephyr status|last|preview|session|log|lootlog|tooltip
/zephyr output <sell|repair|restock|mail|info> <chat|float|off>
/zephyr selllimit <gold>
/zephyr goldfloor <gold>
/zephyr characters | forget <name>
/zephyr modules | module <name> | info
/zephyr find [name] | bank [name] | mailbox | worth | gold | xp [reset] | rep | instances | copychat
/zephyr keep [link|id]
/zephyr unkeep [link|id]
/zephyr sellitem [link|id]
/zephyr unsell [link|id]
```

Keep, always-sell and restock lists are per character. A character new to Zephyr gets its own
profile. A character already on the shared `Default` profile keeps it until you pick another one
on the Profiles page. The Copy button on that page copies another profile into this character's.

## Install

1. In CurseForge, select the live World of Warcraft: Forever client and install Zephyr.
2. For a manual install, copy the `Zephyr` folder into `Interface\AddOns` inside your
   World of Warcraft: Forever client folder you launch.
3. Restart the game or type `/reload`, then confirm Zephyr is enabled on the character-select addon list.

The folder name must be `Zephyr`, and it must contain `Zephyr.toc`.

## CurseForge listing copy

**Summary**

Fast loot, vendors, mail, quests, and the other obvious clicks. Plus alt inventory, account gold, XP rate and more, each one optional.

**Description**

Zephyr takes the obvious click and leaves the real choices up.

What it does

- Finished quests turn in, including a single reward. New quests stay up. That was the whole idea.
- A turn-in that costs gold or takes trade goods stays up. Your last copper stays yours, and so does your cloth.
- A lone vendor, binder, trainer, bank, or inn is opened. A story line stays up.
- The flight master stays up. I can't read your mind.
- Coin, quest items, and free loot that fits are taken. A locked roll stays up.
- Poor junk is sold. A poor item you marked to keep is not sold with it. Hover an item to see what Zephyr will do with it.
- Repair uses your own coin. Restock buys the amount you are still short, in one purchase, and never goes below your gold floor.
- Mail takes gold and attachments. COD mail stays.
- Welcoming Campfire keeps you seated. Loot, a flight, or a refused interact still stands you.
- A poor item is confirmed when you delete it.
- Zephyr does not release a corpse, and does not accept a resurrection, summon, duel, trade, or party invite.
- Train all sits beside Train. It asks first and tells you what it will cost.

Extras, each one can be turned off

- Alt inventory: tooltips show what every character has in bags, bank and mail. Search them all with `/zephyr find`, and get a warning before an alt's mail expires.
- Account gold, with 30 days of earned and spent.
- XP per hour and time to level, plus a summary when you ding.
- Instance limit: counts your 5 dungeons an hour and warns you from the 4th.
- Bag value, a bank deposit button, reputation bar that follows what you just gained, clickable links in chat, and guild rank on player tooltips.

Settings

Options → AddOns → Zephyr, or `/zephyr settings`. Pages are grouped by what you're doing: questing, vendors and mail, bags and bank, progress, chat and tooltips.

Commands

- `/zephyr` opens a quick panel with the main switches.
- `/zephyr help` lists every command.
- `/zephyr settings`
- `/zephyr status` gives what to paste in a bug report.

## License

MIT. See [LICENSE](LICENSE).

World of Warcraft and related marks are trademarks of Blizzard Entertainment.
