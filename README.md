# Zephyr

I got tired of clicking Train 30 times, waiting on the loot window, and selling greys one at a time, so I made an addon that does those clicks for me. It's for World of Warcraft: Forever, and it's tested on the live client (`Interface 16001`).

It only does the boring clicks. Anything where you'd actually stop and think stays on screen. Hold **Shift** to make it skip a window.

## What it does

Most of this is on from the start. You can switch off anything except the Train all button, which does nothing until you click it.

- **Loot:** takes coin, quest items, and whatever fits in your bags. Locked rolls stay up.
- **Quests:** turns in finished ones, and takes the reward if there's only one. New quests, shared quests, and turn-ins that want gold or trade goods wait for you.
- **NPCs with one option:** clicks it if it's a vendor, trainer, banker, innkeeper or hearth binder. Story dialogue and flight masters are left alone.
- **Selling:** greys go, except what's on your Keep list. Items on your Sell list go too, and get a coin on them in your bags so it's not a surprise.
- **Repair and restock:** repairs first, with your own gold. Then it buys what you're short of on your Restock list, down to your gold floor if you set one.
- **Mail:** takes gold and attachments. COD mail stays where it is.
- **Standing up:** when the game says you can't do that while sitting or mounted, you stand or dismount. At a Welcoming Campfire it won't make you stand up to attack something.
- **Deleting greys:** clicks OK on the popup.
- **Train all:** a button next to Train. It shows you the bill first.
- **Number keys at NPCs:** 1 to 9 picks that line. Off until you turn it on.
- **Skipping cinematics:** also off until you turn it on.

## Extras

- **Item search:** `/zephyr find` searches the bags, bank and mail of all your characters. Item tooltips show the same numbers.
- **Alt mail:** remembers what's in each mailbox and nags you when something has 3 days left.
- **Bank buttons:** Deposit puts your trade goods in the bank, Restock takes what you're short of back out.
- **Reward coin:** marks the quest reward that vendors for the most. It has no idea what's good for your class.
- **Account gold:** every character, the total, and 30 days of earned and spent.
- **XP rate:** XP per hour, time to level, and a summary when you ding. AFK time doesn't count.
- **Instance counter:** the game allows 5 dungeons an hour. It warns you on the 4th and lists raid lockouts.
- **Bag value:** what your bags would sell for, and how much of that is junk.
- **Rep bar:** follows whichever faction you just gained rep with.
- **Chat:** clickable web addresses, and a button to copy the chat window.
- **Player tooltips:** guild rank, friends, guildmates, people you're ignoring.
- **Party quest progress** and **item and spell IDs** are in there too, but off.

## What it won't do

- Release your spirit
- Accept resurrections, summons, duels, trades or party invites
- Pick a flight path or a quest reward
- Spend gold without telling you what it spent
- Click anything in a window you didn't open

## Install

Get it from CurseForge, on the World of Warcraft: Forever client.

By hand: copy the `Zephyr` folder into `Interface\AddOns` inside your Forever client folder, then restart the game. The folder has to be called `Zephyr` and have `Zephyr.toc` directly inside it.

## Settings

**Options → AddOns → Zephyr**, or `/zephyr settings`. The pages are sorted by what you're doing: questing, vendors and mail, bags and bank, and so on. Hover an option and it tells you what it does and what it never does.

On the **Keep and sell lists** page, left-click a bag icon to keep the item and right-click to sell it, or drop an item on the page.

Those lists and the Restock list are per character. A new character gets its own profile. One that was already on the shared `Default` profile stays there until you pick another on the **Profiles** page, which can also copy a profile from another character.

## Commands

`/zephyr` on its own opens a small panel with the main switches.

```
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

## Something broke?

Have a look at [Troubleshooting](docs/TROUBLESHOOTING.md) and the [FAQ](docs/FAQ.md) first. If that doesn't help, [open an issue](https://github.com/Ofer-Aharonson/Zephyr/issues/new?template=bug_report.md) and paste what `/zephyr status` says.

If you want to change the code, start with [CONTRIBUTING](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).

World of Warcraft and related marks are trademarks of Blizzard Entertainment.
