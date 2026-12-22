# Contributing

Zephyr is a UI convenience for World of Warcraft: Forever (Interface 16001, Lua 5.1). It takes a click you were already going to make. The player stays at the keyboard.

## Run luacheck

Config lives in `.luacheckrc` (`std = "lua51"`). From the repo root:

```
luacheck .
```

GitHub Actions runs the same check on pushes to `master` and on pull requests (`.github/workflows/lint.yml`). It must pass with 0 warnings. If you use a new WoW global, add it to `read_globals` (or `globals` if the addon writes it) in `.luacheckrc`.

## Run the tests

The tests load every file in `Zephyr.toc` into a small fake of the game (`tests/wow.lua`) and check the rules: what is sold, bought, taken from the mail, turned in and remembered. They need plain Lua 5.1 and nothing else:

```
lua5.1 tests/run.lua
```

GitHub runs them with luacheck on every pull request, and again before a release is published. Add a test when you change a rule. A new spec file goes in the `SPECS` list in `tests/run.lua`. The fake shows that the logic is right, not that the game agrees, so still test in game.

## Code style

- Lua 5.1 only. Indent with tabs.
- No `continue`, no `!=`, no `+=`.
- Every file starts with `local _, ns = ...`. `Zephyr.lua` also keeps the addon name: `local addonName, ns = ...`.
- Put new feature state on `ns`. Do not add globals. The ones that exist are listed under `globals` in `.luacheckrc`.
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
