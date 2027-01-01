# OakUI Installer → Claude Code
Updated 2027-01-01. See CLAUDE.md for live paths and procedures. The full 2026-12-31 migration audit is in git history at 21d0f4b.

## Current state

- The redesign below ships as v2.8.0, which the owner approved for release on 2027-01-01.
- The owner used it in both clients during development and confirmed the new window look in game.
- Retail and Forever hold the same runtime files. Retail alone has the files listed under Keep both installations aligned in CLAUDE.md, plus build-profile-history.lua.
- A push to main published nothing on 2026-12-31: CurseForge showed no file for it. Tags publish to CurseForge, Wago and Discord.

## What the redesign changed

- Window: built to look like OAK LFG Sorter's modern theme, at the owner's request: icon rail, header art with a tree, flat boxes and a see-through background. Widgets.lua holds the shared parts and the themes. The styles, accents, header art and most icons come from LFG Sorter (its Init.lua, Modern.lua and Media), so compare the two when that addon's theme changes. Color everything through Kit.Tint or Kit.Shape, never SetTextColor or SetColorTexture, or it will not follow a theme change. The choice is saved in OakUI_DB.theme.
- Pages are Home, Install, Update, Alts, Tweaks, Theme, Help and Changelog, with a tour after the first install. New picture files need a full game restart, not a reload.
- Tweaks come from one list, GetOakTweaks in Visibility.lua. Each is tagged as an OakUI exclusive, an EllesmereUI setting, both, or a WoW setting. Keep the tags true when EllesmereUI gains a setting.
- Chat: the player picks a separate Loot window, a Loot tab or the WoW default. With a Loot window the input box stays on the main window. Do not hook Blizzard FCF_ functions, because that breaks whisper windows and tab menus. Do not rewrite EllesmereUI chat settings at login. The one exception upgrades the old CENTER chat position that had no saved size.
- Screen fit: only an install sets the UI scale. A later change of resolution or scale offers a refit.
- Blizzi Party Tools support was removed at the owner's request.
- Rounded corners: one Corner radius drives everything. Icons use EllesmereUI's own Appearance setting. OakInterruptCorners.lua rounds EllesmereUI's Kick Tracker (Retail) and threat meter (Forever), which have no corner setting. It hooks EllesmereUI style passes, so recheck it after EllesmereUI updates. The Kick Tracker broke once when EllesmereUI moved from ApplyModuleFont to ApplyModuleFontFamily. Stock EllesmereUI styles stay square.
- Installing turns off WoW adding new spells to the action bars (AutoPushSpellToActionBar), with a choice.

## Updates and profile strings

- Update and Install compare three versions of each setting: what OakUI shipped at the last install, what it ships now, and what the player has. GetOakUpdate in EllesmereSelectiveImport.lua does this. EllesmereSelectiveTab.lua draws the list for both pages.
- Run `lua build-profile-history.lua` from Retail whenever a profile string in Profiles.lua changes. Otherwise first updates from v2.7.16 or older show whole parts.
- SettingInfo.lua holds EllesmereUI option names and our own explanations. A few hundred rarer settings have no explanation and say so.
- Settings OakUI never shipped are not listed. Friends List is skipped because EllesmereUI 10.2.9 retired that module. Its data is still in the strings and can go at the next rebuild.
- Tank/DPS and Healer differ only in party and raid frames. Players can opt out of keeping them the same.
- Never set EllesmereUIDB.activeProfile without EllesmereUI.SwitchProfile first. EllesmereUI saves the positions on screen into the active profile, so naming another one early put the Healer party and raid places into Tank/DPS. Update offers the right places to a Tank/DPS profile that still has the Healer ones. The owner confirmed them back in place on Retail on 2027-01-01.
- Strings must not hold Mythic+ times, recently used consumables, or bag contents, order or categories. Scan decoded strings for character and realm names before committing new ones.

## Next work

1. v2.8.0 was approved before these were tested one by one. Watch user reports, and test in both clients what has no specific in-game report: a full install, a selective update with the section buttons and color rows, alt setup, the talent switch on Forever, the refit prompt, the Kick Tracker and threat meter corners in a real fight, and the quest tracker placement on Forever (on 2027-01-01 the owner reported it fixed in game, without saying which client; the screenshots were from Retail). LayoutTransform.lua saves it as a TOPRIGHT `customPos` in EllesmereUI's quest tracker settings; any other saved point is the player's own, except the place EllesmereUI takes from Blizzard's tracker and the old fixed Forever one.
2. Rebuild the strings from the owner's saved settings when the owner asks. Open question: whether Cooldown Manager spell lists belong in them.

## What shipped and why

- Changelog and source show one TOC and runtime selection. Forever has its own EUI profiles and layout. Assuming Retail export headers can decode wrong anchors. ClientCompat validates native decoding before saving. Earlier icon overrides risked taint. Smart Player moved to native Show When Health Missing.
- v2.7.10 records chat/input and meter placement fixes across UI scales. v2.7.11 removed Bar 6 coupling to CDM visibility and repaired gamepad-hide flags. Disabling bars 6–10 prevented selection, so v2.7.12 keeps them enabled with Never visibility. Repair only the old disabled combination.
- v2.7.13 addressed rounded borders returning after opt-out or delayed refresh. v2.7.14 added Retail 120107 compatibility. v2.7.15 refreshed Forever roles and used native EUI appearance controls. Resource cast bars read cornerRadius, unit cast bars read castbarCornerRadius and compatible castBorderStyle. A single generic setting misses one renderer. Preserve native meter and tracking styles.
- v2.7.16 fixed the reappearing minimize button. A guessed global name missed Blizzard parentKey children. Resolve frame.buttonFrame.minimizeButton with fallbacks and suppress re-show without duplicate hooks.
- Prior Codex release record (historical, not rechecked online) reports GitHub and Wago success, CurseForge webhook HTTP 200 with public availability unconfirmed and Discord HTTP 504. Verify delivery before retrying any announcement.

## Evidence and gaps from before the redesign

- Retail: v2.7.10 changelog records placement validation across install presets without specifying the test environment. No confirmed current-build in-game pass found for either Loot fix, roles, combat or spec transitions.
- Forever: README explicitly confirms in-game install and Edit Mode import on 1.60.1.70009 / 16001 with EUI 9.2.8. Later scale placement was marked pending. No confirmed current live regression pass found for bars, new role exports, CDM, combat or either Loot fix.
- Client unspecified: owner confirmed cast-bar fix worked and reported intermittent Loot movement. Do not credit both clients for those observations.
- Prior software tests: Lua syntax and focused checks covered native corners, button lookup, re-show, repeated hooks, absent controls, following General and ignoring unrelated chat windows. These do not prove stability during play. No game launched for this handoff.

## Owner questions

- Which client confirmed the cast-bar fix and the Loot fix?
- Should the historical Discord failure be revisited if the announcement is missing?
