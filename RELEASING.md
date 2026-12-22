# Releasing

Nothing in the files carries the version. The version is the git tag. `Zephyr.toc` contains `## Version: @project-version@`, and the packager replaces that token from the tag when it builds the zip. `.pkgmeta` names the package `Zephyr` and points the packager at `CHANGELOG.md`, which is maintained by hand.

## Steps

1. Update `CHANGELOG.md`. Put the notes for this release under a heading for the version you are shipping.
2. Commit that changelog on the branch you release from.
3. Tag that commit `vX.Y.Z` (for example `v1.2.0`) and push the tag.

```
git tag vX.Y.Z
git push origin vX.Y.Z
```

A tag that matches `v*` runs `.github/workflows/release.yml`. The workflow checks out the full history (`fetch-depth: 0`) and runs `BigWigsMods/packager@v2`. That action reads `.pkgmeta` and the `@project-version@` token in `Zephyr.toc`. There is no other trigger. A normal push does not publish a release.

The workflow runs luacheck and the tests first. If either fails, nothing is published.

## Secrets

Set these repository secrets or the upload step has nothing to authenticate with:

| Secret | Passed to the packager as | Used for |
| --- | --- | --- |
| `CF_API_KEY` | `CF_API_KEY` | CurseForge |
| `WAGO_API_TOKEN` | `WAGO_API_TOKEN` | Wago |
| `GITHUB_TOKEN` | `GITHUB_OAUTH` | The GitHub release |

`GITHUB_TOKEN` is provided by Actions. `CF_API_KEY` and `WAGO_API_TOKEN` are added on the repository.
