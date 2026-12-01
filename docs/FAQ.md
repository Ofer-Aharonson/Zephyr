# FAQ

## Does Zephyr release my corpse?

No. There is no release call. `/zephyr release` answers `Zephyr leaves that for you.`

## Does Zephyr accept invites, trades, duels, summons, or resurrections?

No. Nothing in the addon accepts a party invite, a trade, a duel, a summon, or a resurrection. `/zephyr rez` answers `Zephyr leaves that for you.`

## Does Zephyr pick a flight destination?

No. A gossip option of type taxi is left on the gossip window. Zephyr does not choose a flight path.

## Does Zephyr take a COD?

No. Inbox mail with a cash-on-delivery amount is skipped. Gold and attachments are taken only from mail that is not COD.

## Why does a turn-in that costs gold stay up?

If `GetQuestMoneyToGet()` is greater than zero, the quest window stays up. Zephyr also stops opening further quests on that NPC, so the turn-in cannot spend your gold. A choice of more than one reward stays up as well. A new quest and a quest shared by the party stay up.

## Why does Shift leave windows up?

Shift is the hold. `ns:HoldSkip()` is `IsShiftKeyDown()`. While it is down, loot, the vendor pass, mail, quests, gossip, cinematics, stand, and the poor-item delete confirmation all wait, and the window stays on screen.

## Why does Train all ask first?

Train all spends gold. The button counts the skills you can afford and their cost, then opens a popup (`Train N skills for ...?`). `BuyTrainerService` runs only after you press Yes.
