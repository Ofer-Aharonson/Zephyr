# <span style="color:#f1c40f">Zephyr</span>

I got tired of clicking Train 30 times, waiting on the loot window, and selling greys one at a time, so I made Zephyr do those clicks for me.

It only does the boring ones. Anything where you'd actually stop and think stays on screen. Hold <span style="color:#2ecc71">**Shift**</span> to make it skip a window.

---

## <span style="color:#f1c40f">What it does</span>

*   Turns in finished quests. If there's only one reward, it takes it.
*   Quests that cost gold or eat your cloth, ore or herbs wait for you. It used to just hand the cloth over.
*   New quests wait too. Read them or don't, but you're the one clicking Accept.
*   Clicks the option when an NPC has only one: vendor, trainer, banker, innkeeper or hearth binder. Story dialogue is left alone.
*   Flight masters are left alone too. I can't guess where you're going.
*   Loots coin, quest items, and whatever fits in your bags. Group rolls work as normal.
*   Sells grey items at vendors, except anything on your Keep list. Bag tooltips show what's going to be sold and for how much.
*   Repairs your gear with your own gold, then buys whatever you're short of on your Restock list. You can set a gold floor so it stops before you're broke.
*   Takes gold and attachments from your mail. COD mail is skipped, for obvious reasons.
*   Stands you up or dismounts you when the game says you can't do that while sitting or mounted. At a Welcoming Campfire it won't make you stand up to attack something.
*   Confirms the delete popup for grey items.
*   Adds a Train all button next to Train. It shows you the bill first.
*   Number keys in NPC windows, 1 to 9, if you turn them on.

---

## <span style="color:#f1c40f">Extras</span>

You can turn off any of these.

*   <span style="color:#2ecc71">**Item search**</span> - `/zephyr find` opens a window that searches the bags, bank and mail of all your characters. Item tooltips show the same numbers.
*   <span style="color:#3498db">**Alt mail**</span> - remembers what's sitting in each character's mailbox and nags you when something has 3 days left.
*   <span style="color:#9b59b6">**Bank buttons**</span> - Deposit puts your trade goods in the bank. Restock takes what you're short of back out.
*   <span style="color:#f1c40f">**Reward coin**</span> - puts a coin on the quest reward that vendors for the most. It has no idea what's good for your class.
*   <span style="color:#e67e22">**Account gold**</span> - gold on every character, the total, and what you earned and spent over the last 30 days.
*   <span style="color:#1abc9c">**XP rate**</span> - XP per hour, a guess at when you'll level, and a summary when you do. Time spent AFK doesn't count.
*   <span style="color:#e74c3c">**Instance counter**</span> - the game allows 5 dungeons an hour. This tells you when you're on the 4th, and lists your raid lockouts.
*   <span style="color:#1abc9c">**Bag value**</span> - what your bags would sell for, and how much of that is junk.
*   <span style="color:#e67e22">**Rep bar**</span> - follows whichever faction you just gained rep with.
*   <span style="color:#e84393">**Chat links**</span> - web addresses in chat become clickable, and there's a button to copy the chat window.
*   <span style="color:#3498db">**Player tooltips**</span> - guild rank, plus a mark for friends, guildmates and people you're ignoring.
*   There's also a loot log, session totals, and a list of what Zephyr did lately, in case you want to blame it for something.
*   Off until you turn them on: party quest progress in party chat, and item and spell IDs in tooltips.

---

## <span style="color:#f1c40f">What it won't do</span>

*   Release your spirit.
*   Accept resurrections, summons, duels, trades or party invites.
*   Pick a flight path or a quest reward.
*   Spend gold without telling you what it spent.
*   Click anything in a window you didn't open.

---

## <span style="color:#f1c40f">Settings</span>

Options → AddOns → Zephyr, or `/zephyr settings`. The pages are sorted by what you're doing: questing, vendors and mail, bags and bank, and so on. Hover an option and it tells you what it does and what it never does.

---

## <span style="color:#f1c40f">Commands</span>

*   `/zephyr` opens a small panel with the main switches.
*   `/zephyr find <item>` searches all your characters. `/zephyr bank` only looks in banks.
*   `/zephyr mailbox` lists the mail waiting on your alts.
*   `/zephyr keep [link or id]` and `/zephyr sellitem [link or id]` add an item to your Keep or Sell list.
*   `/zephyr settings` opens the settings.
*   `/zephyr help` lists the rest. There are a lot.

---

## <span style="color:#f1c40f">Links</span>

*   🐞 [**Report a bug**](https://github.com/Ofer-Aharonson/Zephyr/issues/new?template=bug_report.md) - type `/zephyr status` in game and paste what it says.
*   💡 [**Suggest a feature**](https://github.com/Ofer-Aharonson/Zephyr/issues/new?template=feature_request.md)
*   📜 [**Changelog**](https://github.com/Ofer-Aharonson/Zephyr/blob/master/CHANGELOG.md)
*   💻 [**Source code**](https://github.com/Ofer-Aharonson/Zephyr) - MIT licensed.
