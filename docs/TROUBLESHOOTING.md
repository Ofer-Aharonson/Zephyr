# Troubleshooting

Start with `/zephyr status`. It shows your Zephyr version, the game build, your profile, and which features are on.

## The loot window disappeared and loot is still on the body

Zephyr hides the window while it loots, then brings it back if something is left: a roll, an item that doesn't fit, or anything it skipped. If it doesn't come back within a few seconds, loot the body again. Holding Shift keeps the window up the whole time.

In a group with master loot or round robin, the window stays up and Zephyr only takes coin and quest items.

## The vendor didn't sell my junk

- Check that **Sell junk** is on (type `/zephyr`, it's on the first page).
- Don't hold Shift when you open the merchant.
- Items on your Keep list are never sold. Non-grey items sell only if they're on your Sell list.
- If chat says it stopped after 40 items, talk to the merchant again.

## Some mail is still in the mailbox

Zephyr says why in chat. COD mail always stays. With full bags the items stay and the gold is taken. An item you can't carry more of stays, and the rest is taken.

## It didn't restock everything

Chat says what is still short and why: the merchant ran out, you ran out of gold, or your gold floor was reached.

## Zephyr isn't in my addon list

The folder has to be called `Zephyr` and sit in `Interface\AddOns` of the Forever client you actually launch, with `Zephyr.toc` directly inside it. Then tick it on the AddOns list at character select. After installing or updating, restart the game rather than using `/reload`.

## My settings don't stick

Change something, `/reload`, and check again. If it's gone, restart the game fully and check once more. If it still resets, send us `/zephyr status`.

## Reporting a bug

Open an issue and paste:
- the text from `/zephyr status`
- what you were doing (looting, at a vendor, mailbox, quest, settings)
- what you expected and what happened
- any Lua error text, if you got one
