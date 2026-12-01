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