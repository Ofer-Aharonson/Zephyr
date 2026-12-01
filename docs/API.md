# WoW: Forever API reference

Zephyr is built against the WoW: Forever client (Interface 16001, a modern engine with secret
values in instances). Its API differs from both Classic Era and retail, so check calls against a
reference generated from this client instead of guessing.

## Where it lives

`docs/api/` on your machine, **not in git**. It is a copy of the generated reference from
[Atraeau/WoW-Addons](https://github.com/Atraeau/WoW-Addons) (the client's own `/api`
documentation, dumped and turned into Markdown). That repository has no license, so it is not
redistributed here; each developer fetches it locally.

What is in it:

| Path | Contents |
|---|---|
| `docs/api/<Category>/<Namespace>.md` | Functions, events (with payloads), enums, per namespace |
| `docs/api/README.md` | Index of all namespaces by category |
| `docs/api/api.json` | Everything above as one machine-readable file |
| `docs/api/types/WowForeverAPI.lua` | Lua language-server definitions for this client |
| `docs/api/types/luacheck-globals.lua` | Every global the client exposes |
| `docs/api/SOURCE.md` | Upstream commit and fetch date |

Not covered: Blizzard's own UI code (FrameXML), such as `TooltipDataProcessor`, `LinkUtil`,
`GameTooltip` methods and named frames. Those are not part of the client API dump; guard them
with existence checks.

## Fetch or refresh

```powershell
$tmp = Join-Path $env:TEMP 'wowapi'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
git clone --depth 1 --filter=blob:none --sparse https://github.com/Atraeau/WoW-Addons.git $tmp
git -C $tmp sparse-checkout set docs/api types
New-Item -ItemType Directory docs\api\types -Force | Out-Null
Copy-Item "$tmp\docs\api\*" docs\api -Recurse -Force
Copy-Item "$tmp\docs\api.json", "$tmp\docs\categories.json", "$tmp\docs\console-commands.md" docs\api -Force
Copy-Item "$tmp\types\*" docs\api\types -Force
```

Then add `docs/api/` to `.git/info/exclude` (once) so it is never committed, and update the
commit and date in `docs/api/SOURCE.md`.

## How to use it

- Before calling a function or registering an event, search `docs/api/api.json` or the
  namespace's Markdown file for its exact name, arguments, and event payload.
- Something missing from the reference either does not exist on this client or is FrameXML;
  guard it (`if X then`) and never assume it.
