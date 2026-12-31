# OakUI Installer → Claude Code
Snapshot taken 2026-12-31 before handoff edits. See CLAUDE.md for live paths and procedures.

## Resolved after the audit (2026-12-31)

These owner decisions supersede the snapshot sections below, which describe the state before them.

- Forever profiles: the owner made the newer P.ELLESMERE_PROFILE_FOREVER and P.ELLESMERE_PROFILE_FOREVER_HEALS exports (EUI 10.2.9) in Retail Profiles.lua and approved them for both clients. Copied to Forever and committed separately. Not yet in a release.
- Loot chat: the owner reports it fixed. Client not specified. ChatLayout.lua is identical in both installs and committed separately. Not yet in a release.
- Stash: the October 12 profile edits were mostly shipped in v2.7.7. The owner approved deleting the stash. Not carried forward: an older Beast Mastery Hunter cooldown list, bag ordering and a minimap zoom value.
- After these changes, shared files differ between clients only in line endings.

## Start here

The guided installer applies OakUI role profiles, Blizzard Edit Mode layouts, EUI styling, fonts, chat, visibility and optional integrations. It supports selective imports and alt setup. Both clients report 2.7.16. Both also contain the Loot positioning fix and the newer Forever profiles, which are committed but not in the v2.7.16 release.

## Git and filesystem audit (before the changes above)

- Retail is an ordinary directory with its own .git checkout. Neither root nor its ancestors showed a junction or symbolic link. Origin fetch succeeded. Fetch/push URL https://github.com/Smokenoaken/OakUI_Installer.git
- main tracks origin/main, 0 ahead and 0 behind. HEAD b1b6ff9965fa7c61d7d7c6160e41899c80c4c7f0 (Release v2.7.16, tag v2.7.16). Local codex/release-2.6.22 at b445fa3 also matches its upstream. No local branch commits missing from remote refs.
- Nothing staged. Only unstaged ChatLayout.lua (+20 / -6). No nonignored untracked files. One stash, stash@{0} on main, “Preserve local profile edits during 12.1.5 TOC release”. Leave intact. Its relevance to current profiles is unknown.
- Forever is a plain independent directory outside Git. No repository, remote, branch, HEAD, index, Git status, stash or push history applies. No automatic link to Retail. No sync was performed.
- This migration adds identical HANDOFF.md and CLAUDE.md at both roots and only exclusion entries in Retail .pkgmeta (packager) and package-release.ps1 (local ZIP). No runtime change. Keep ChatLayout.lua out of that commit.

## What shipped and why

- Changelog and source show one TOC and runtime selection. Forever has its own EUI profiles and layout. Assuming Retail export headers can decode wrong anchors. ClientCompat validates native decoding before saving. Earlier icon overrides risked taint. Smart Player moved to native Show When Health Missing.
- v2.7.10 records chat/input and meter placement fixes across UI scales. v2.7.11 removed Bar 6 coupling to CDM visibility and repaired gamepad-hide flags. Disabling bars 6–10 prevented selection, so v2.7.12 keeps them enabled with Never visibility. Repair only the old disabled combination.
- v2.7.13 addressed rounded borders returning after opt-out or delayed refresh. v2.7.14 added Retail 120107 compatibility. v2.7.15 refreshed Forever roles and used native EUI appearance controls. Resource cast bars read cornerRadius, unit cast bars read castbarCornerRadius and compatible castBorderStyle. A single generic setting misses one renderer. Preserve native meter and tracking styles.
- v2.7.16 fixed the reappearing minimize button. A guessed global name missed Blizzard parentKey children. Resolve frame.buttonFrame.minimizeButton with fallbacks and suppress re-show without duplicate hooks.
- Prior Codex release record (historical, not rechecked online) reports GitHub and Wago success, CurseForge webhook HTTP 200 with public availability unconfirmed and Discord HTTP 504. Verify delivery before retrying any announcement.

## Next work

1. Loot shifting during play is reported fixed by the owner. The cause was believed to be a one-time UIParent coordinate snapshot going stale when General moves. The patch anchors Loot BOTTOMLEFT to General TOPLEFT and queues Loot-only repairs after FCF_RestorePositionAndDimensions and FCF_StopDragging. If it returns, capture screenshots and errors before reload.
2. Add release notes for the Loot fix and Forever profiles to NEXT_CHANGELOG.md before the next release. It currently has template comments only.
3. Reconcile README with current behavior before the next release. It describes shared layout and spell exclusions, while later changelog entries describe dedicated Forever layout and complete native imports. Verify actual spell preservation with a backed-up test profile.

## Evidence and gaps

- Retail: v2.7.10 changelog records placement validation across install presets without specifying the test environment. No confirmed current-build in-game pass found for either Loot fix, roles, combat or spec transitions.
- Forever: README explicitly confirms in-game install and Edit Mode import on 1.60.1.70009 / 16001 with EUI 9.2.8. Later scale placement was marked pending. No confirmed current live regression pass found for bars, new role exports, CDM, combat or either Loot fix.
- Client unspecified: owner confirmed cast-bar fix worked and reported intermittent Loot movement. Do not credit both clients for those observations.
- Prior software tests: Lua syntax and focused checks covered native corners, button lookup, re-show, repeated hooks, absent controls, following General and ignoring unrelated chat windows. These do not prove stability during play. No game launched for this handoff.

## Owner questions

- Which client confirmed the cast-bar fix and the Loot fix?
- Should the historical Discord failure be revisited if the announcement is missing?

## Complete comparison before documentation changes

172 Retail files excluding internal .git data, 58 Forever files. All 58 shared. 41 byte-identical. The following 17 differ only by Retail CRLF vs Forever LF. Classified as incidental formatting drift (inference), no client requirement. No substantive drift or Forever-only paths.

~~~
AltSetup.lua
CHANGELOG.md
ChangelogTab.lua
ChatFilters.lua
ClientCompat.lua
Core.lua
EllesmereSelectiveImport.lua
InstallerTab.lua
InstallLogic.lua
LICENSE
OakNativeCorners.lua
OakRoundThinBorder.lua
OakUI_Installer.toc
Profiles.lua
RawImports.lua
Visibility.lua
Widgets.lua
~~~

Retail-only .git/ is intentional repository metadata, excluded from file counts. The following 10 tracked files are intentional checkout infrastructure (inferred from their roles). None is a client-specific runtime variant.

~~~
.github/workflows/discord-release.yml
.github/workflows/wago-release.yml
.gitignore
.pkgmeta
NEXT_CHANGELOG.md
README.md
RELEASING.md
package-release.ps1
release-addon.ps1
sync-patreon-supporters.ps1
~~~

Remaining 104 Retail-only files are ignored local tooling, generated cache and package artifacts (inferred). Keep local. No need to deploy or delete them.

<details><summary>Every ignored path</summary>

~~~
__pycache__/merge_oakfont_global.cpython-314.pyc
dist-test/OakUI_Installer-v2.6.12-EllesmereEdition.zip
dist-test/OakUI_Installer-v2.6.18-EllesmereEdition-test-20260725-224709.zip
dist/OakUI_Installer-v1.41.2.zip
dist/OakUI_Installer-v1.41.3-alpha1.zip
dist/OakUI_Installer-v1.41.3-alpha2.zip
dist/OakUI_Installer-v1.5.0.zip
dist/OakUI_Installer-v1.5.1.zip
dist/OakUI_Installer-v1.5.2.zip
dist/OakUI_Installer-v1.5.3.zip
dist/OakUI_Installer-v1.5.4.zip
dist/OakUI_Installer-v2.0.0-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.0-beta1.zip
dist/OakUI_Installer-v2.0.0-ellesmere-alpha1.zip
dist/OakUI_Installer-v2.0.0-ellesmere-alpha2.zip
dist/OakUI_Installer-v2.0.0-ellesmere-alpha3.1.zip
dist/OakUI_Installer-v2.0.0-ellesmere-alpha3.zip
dist/OakUI_Installer-v2.0.1-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.2-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.3-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.4-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.5-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.6-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.7-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.8-EllesmereEdition.zip
dist/OakUI_Installer-v2.0.9-EllesmereEdition.zip
dist/OakUI_Installer-v2.5-EllesmereEdition.zip
dist/OakUI_Installer-v2.5.1-EllesmereEdition.zip
dist/OakUI_Installer-v2.5.2-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.0-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.1-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.10-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.11-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.12-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.13-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.14-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.15-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.16-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.17-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.18-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.19-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.2-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.20-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.21-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.22-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.23-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.24-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.25-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.26-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.27-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.28.zip
dist/OakUI_Installer-v2.6.29.zip
dist/OakUI_Installer-v2.6.3-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.30.zip
dist/OakUI_Installer-v2.6.31.zip
dist/OakUI_Installer-v2.6.32.zip
dist/OakUI_Installer-v2.6.33.zip
dist/OakUI_Installer-v2.6.34.zip
dist/OakUI_Installer-v2.6.35.zip
dist/OakUI_Installer-v2.6.36.zip
dist/OakUI_Installer-v2.6.37.zip
dist/OakUI_Installer-v2.6.38.zip
dist/OakUI_Installer-v2.6.39.zip
dist/OakUI_Installer-v2.6.4-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.40.zip
dist/OakUI_Installer-v2.6.41.zip
dist/OakUI_Installer-v2.6.42.zip
dist/OakUI_Installer-v2.6.43.zip
dist/OakUI_Installer-v2.6.44.zip
dist/OakUI_Installer-v2.6.45.zip
dist/OakUI_Installer-v2.6.5-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.6-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.7-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.8-EllesmereEdition.zip
dist/OakUI_Installer-v2.6.9-EllesmereEdition.zip
dist/OakUI_Installer-v2.7.0.zip
dist/OakUI_Installer-v2.7.1.zip
dist/OakUI_Installer-v2.7.10.zip
dist/OakUI_Installer-v2.7.11.zip
dist/OakUI_Installer-v2.7.12.zip
dist/OakUI_Installer-v2.7.13.zip
dist/OakUI_Installer-v2.7.15.zip
dist/OakUI_Installer-v2.7.16.zip
dist/OakUI_Installer-v2.7.2.zip
dist/OakUI_Installer-v2.7.3.zip
dist/OakUI_Installer-v2.7.4.zip
dist/OakUI_Installer-v2.7.5.zip
dist/OakUI_Installer-v2.7.6.zip
dist/OakUI_Installer-v2.7.7.zip
dist/OakUI_Installer-v2.7.8-preflight.zip
dist/OakUI_Installer-v2.7.8.zip
dist/OakUI_Installer-v2.7.9.zip
dist/before-extra-bars-fix-20261107-090019/ClientCompat.lua
dist/before-extra-bars-fix-20261107-090019/Visibility.lua
dist/forever-before-visibility-fix-20261106-103721/ClientCompat.lua
dist/forever-before-visibility-fix-20261106-103721/EllesmereSelectiveImport.lua
dist/forever-before-visibility-fix-20261106-103721/InstallerTab.lua
dist/forever-before-visibility-fix-20261106-103721/Visibility.lua
dist/forever-visibility-checks/ELLESMERE_PROFILE_FOREVER.lua
dist/forever-visibility-checks/ELLESMERE_PROFILE_FOREVER_HEALS.lua
dist/forever-visibility-checks/forever-visibility-tests.lua
dist/release-notes-2.7.11.md
dist/release-notes-2.7.12.md
merge_oakfont_global.py
~~~
</details>
