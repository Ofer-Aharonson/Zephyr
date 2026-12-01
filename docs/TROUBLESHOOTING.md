# Troubleshooting

## Loot window does not show

Zephyr takes coin, quest items, and free unlocked loot that fits, then closes the loot window when that pass is finished. The window is put back on screen when a locked roll is still there, something does not fit, an item is left over, or you are holding Shift.

If loot is still on the corpse and the window is gone:

1. Type `/zephyr` and confirm the line says `loot: on`.
2. Loot the corpse again with Shift released. Holding Shift keeps the window on screen for the whole pass.
3. A full bag still takes coin and quest items. The window should come back for whatever is left.
4. Type `/reload`. That rebuilds the frame Zephyr parents the loot window to during a pass.

In a group, master loot and round robin stay on screen. Zephyr still takes coin and quest items.

## Vendor did not sell

The sell pass runs when a merchant opens, sell is on, and Shift is not held.

1. Type `/zephyr` and confirm `sell: on`.
2. Release Shift and talk to the merchant again. Shift skips the whole pass.
3. A poor item on the Keep list is left in the bag. Anything that is not poor sells only if it is on the always-sell list and the merchant pays for it.
4. If chat says `Stopped selling after 40 items`, open the merchant again to sell the rest.
5. A slot Zephyr sells one at a time is skipped if that merchant will not buy it. Too much gold stops the pass. Repair and restock are separate: repair needs a merchant who can repair and enough gold, and restock buys only items on the restock list.

## Addon not in the list

The folder must be named `Zephyr` and it must contain `Zephyr.toc`. It belongs in `Interface\AddOns\Zephyr` inside the Forever client you launch. Enable Zephyr on the addon list at character select.

A file the client has never loaded shows up after a full restart. `/reload` is enough for a change to a file that was already loaded.

## Settings not saved

Settings for this character live on a profile inside the account saved variable `ZephyrProfilesDB`. `ZephyrDB` is only the old per-character copy, and it is imported once.

1. Change an option, type `/reload`, and open `/zephyr settings` again.
2. If you added a new file, restart the client fully, then `/reload`.
3. Reset on the Profiles page writes the defaults back on purpose.
4. If the options still come back empty, type `/zephyr status` and include that text with the report. It prints the addon version, the db version, and whether each feature is on.

## How to report

Open a bug report and include:

- The output of `/zephyr status`
- What you clicked (loot, vendor, mail, quest, gossip, or settings)
- The steps, what you expected, and what happened

Use the bug report template in the issue tracker. Leave out account data. A feature idea goes on the feature template: the click, why it is the obvious one, and which never-do promises it still respects.
