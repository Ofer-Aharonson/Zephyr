# Contributing

Zephyr is a UI convenience for World of Warcraft: Forever (Interface 16001, Lua 5.1). It takes a click you were already going to make. The player stays at the keyboard.

## Run luacheck

Config lives in `.luacheckrc` (`std = "lua51"`). From the repo root:

```
luacheck .
```

GitHub Actions runs the same check with `lunarmodules/luacheck@v1` on pushes to `master` and on pull requests (`.github/workflows/lint.yml`). That job is allowed to fail open until the existing warnings are gone. After a clean run, drop `continue-on-error` so lint failures block the branch.

## Code style

- Lua 5.1 only. Indent with tabs.
- No `continue`, no `!=`, no `+=`.
- Every file starts with `local _, ns = ...`. `Zephyr.lua` also keeps the addon name: `local addonName, ns = ...`.
- Put new feature state on `ns`. Do not add globals. The names the addon already assigns are `SLASH_ZEPHYR1`, `SlashCmdList`, `ZephyrDB`, `ZephyrProfilesDB`, and `StaticPopupDialogs`, plus a field each on `MerchantFrame` and `ClassTrainerFrame`.
- Define every local function above its first use.
- Use a WoW API that already appears in this repo, or a standard Classic API you are sure exists on Interface 16001. Guard anything uncertain with `if API then`.

## What this addon is allowed to do

Zephyr is a UI convenience. You are present, and you opened the window.

- It does not play the game for you. No movement, no targeting, no casting, no combat logic.
- It does not call protected functions.
- It does not collect data or open a network connection.
- It has no paywall and no ads.
- It never accepts an invite, a trade, a duel, a summon, or a resurrection.
- It never releases a corpse.
- It never picks a flight destination.
- It never picks a quest reward.
- An action that spends gold needs a visible click. Repair and restock run because you opened the merchant. Train all waits for Yes on a popup that shows how many skills and what they cost.

## Test in game

1. Copy the `Zephyr` folder to `Interface\AddOns\Zephyr` in the Forever client you launch.
2. The folder must be named `Zephyr` and must contain `Zephyr.toc`. Enable Zephyr on the addon list at character select.
3. Type `/reload`.
4. A file the client has never loaded needs a full restart. `/reload` picks up edits to files that were already in the toc.
5. Open settings with `/zephyr settings`. Try loot, a vendor, mail, a quest, and a gossip window. `/reload` again and confirm the settings are still there.
