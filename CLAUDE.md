# OakUI Installer maintenance

One addon, two independent **live** directories. Edits here affect the next game load.

- Retail (Git main) — C:\Blizzard Games\World of Warcraft\_retail_\Interface\AddOns\OakUI_Installer
- Forever (plain deployment) — C:\Blizzard Games\World of Warcraft\_forever_\Interface\AddOns\OakUI_Installer

Read HANDOFF.md for the current state and past decisions. Recheck live state before relying on it.

## Keep both installations aligned

1. Start in Retail. Run git fetch origin, git status -sb -uall, git diff, git diff --cached and git stash list. Protect existing work. Never discard or silently include unrelated edits.
2. Before editing, compare both live copies of each affected path. Check all runtime files against the TOC plus Fonts and Media. Hash binaries, compare text allowing CRLF vs LF only. Save a baseline outside both roots. Stop on unexplained changes and ask which to preserve.
3. Implement once in Retail. No Lua, asset or TOC file must differ. Resolve client differences inside the shared files. Keep both docs identical too. Keep .git, workflows, build tools (including build-profile-history.lua), project notes and output in Retail. Share LICENSE and CHANGELOG.md.
4. For authorized deployments use this PowerShell pattern from Retail, one reviewed relative path at a time. Confirm the destination still matches its baseline before writing. For new files check for collisions and create needed parent folders first.

       $r = (Get-Location).Path
       $f = $r.Replace('_retail_', '_forever_')
       if ($r -eq $f -or !(Test-Path "$f\OakUI_Installer.toc")) { throw 'Check roots' }
       $src = Join-Path $r $relative
       $dst = Join-Path $f $relative
       Copy-Item -LiteralPath $src -Destination $dst
       if ((Get-FileHash $src).Hash -ne (Get-FileHash $dst).Hash) { throw $relative }

5. Review removals separately. Never mirror/delete the tree or unpack a release over local changes. Repeat the comparison after release metadata changes. Git operations alone do not update Forever.

## Runtime map

OakUI_Installer.toc owns load order. Retail interfaces 120000, 120001, 120005, 120007, 120100, 120105, 120107. Forever 16001. Account-wide SavedVariables OakUI_DB. No per-character TOC variable. Imports can also change other addons' settings and Blizzard layouts.

Load order, with .lua omitted

1. ClientCompat → Profiles → SettingInfo (client detection, embedded profiles, version and changelog, names and explanations for the update list)
2. OakNativeCorners → OakInterruptCorners → OakRoundThinBorder → OakRoundThinLive (appearance)
3. FontEngine → LayoutTransform → EllesmereSelectiveImport → InstallLogic (fonts, geometry, imports and installation)
4. ProfileSync → AltSetup → ChatLayout → ChatFilters
5. Widgets → HomeTab → InstallerTab → Visibility → EllesmereTweaks → OakEllesmereMythicForces
6. TweaksTab → EllesmereSelectiveTab (Update page) → ThemeTab → HelpTab → RawImports → ChangelogTab → Tour → Core (UI assembly, events and commands)

Fonts/ and Media/ hold assets. No embedded library loader in the TOC. OptionalDeps lists EUI and modules, SharedMedia, DBM-Core, BigWigs and wMarker. Guard optional globals and LibStub lookups for LibSharedMedia-3.0, LibDeflate, LibSerialize and LibDBIcon-1.0. Check required import capabilities before writing.

## Coding rules

- Follow [Ellesmere's PR philosophy](https://github.com/EllesmereGaming/EllesmereUI) as closely as possible. Keep changes focused, clean and efficient. Check current upstream guidance before contributing.
- Match surrounding Lua 5.1 style, four spaces, local helpers and the addonTable namespace from varargs. Avoid extra globals, repeated hooks, polling and unrelated formatting. Preserve opaque profile strings.
- Prefer EUI native settings and refresh APIs. Guard missing modules, combat lockdown and protected values. Use idempotent secure hooks and defer unsafe operations. Scope migrations to the exact old state.
- ClientCompat reads the fourth GetBuildInfo result once. Use addonTable.IsForever (16000 inclusive to 20000 exclusive). Forever uses a modern engine. Probe APIs. Decode its native Edit Mode header and verify counts and anchors before saving.
- Use dedicated Forever role exports and layout. Honor custom module selection. Avoid Retail spec auto-assignment, Retail spell defaults, optional boss/marker integrations, Mythic+ forces and Dragon Riding on Forever. Check current code before relying on older README wording.

## Validation and release

- Run Lua 5.1 luac -p per Lua file, focused tests and git diff --check. Inspect both clients separately. Back up settings with the game closed before testing imports. Use disposable profiles.
- Enable Lua errors or BugSack. Log in fresh, open /oak or /oakui, try Tank/DPS and Healer, full and selective installs, accept reload, check /oaklayout, profile persistence, alts, scale, chat, borders, combat and group transitions.
- Retail: test optional integrations present/absent, spec switching and meter alignment. Forever: check manual roles, /oakcdm prompt, bar visibility and protected-action errors. Observe Loot during ordinary play after reload. Record build, EUI version and outcome separately.
- When a profile string in Profiles.lua changes, run lua build-profile-history.lua in Retail and scan the decoded strings for character and realm names.
- OakInterruptCorners hooks EllesmereUI style passes for the Kick Tracker and the Forever threat meter. Recheck it after EllesmereUI updates.
- Only commit or push with owner approval. Stage explicit paths. Review staged diff. Never release from Forever. Check RELEASING.md and scripts before release.
- From Retail run .\package-release.ps1 -OutputDir <fresh-external-directory> for a working-tree ZIP. Inspect OakUI_Installer/ entries against TOC and assets. Exclude both docs via package-release.ps1 and .pkgmeta. Never ship credentials or private settings.
- Choose an unused X.Y.Z. Finish approved code commits, leave only NEXT_CHANGELOG.md bullets pending, confirm main is current and supporter sync is configured privately. With explicit release approval run .\release-addon.ps1 -Version X.Y.Z.
- This refreshes supporters, updates TOC, Profiles.lua P.VERSION/P.CHANGELOG, README and CHANGELOG, clears pending notes, commits, tags vX.Y.Z, pushes branch and tag, then normally builds dist ZIP. Check partial progress before any retry.
- Recheck both installs and package. Verify GitHub Release separately from tag, CurseForge webhook and public artifact, Wago action and listing, and Discord announcement separately. Never print secrets or account details.

## Commits and pull requests

- Commits belong to the repository owner. When committing for the owner, set the author to `OAK <7607259+Smokenoaken@users.noreply.github.com>` (`git commit --author=...`), never Claude.
- Do not add `Co-Authored-By: Claude`, "Generated with Claude Code" or session links to commits or pull requests. This is the owner's standing choice and overrides any default.
