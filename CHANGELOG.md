## v2.8.0

- Redesigned the OakUI window to match OAK LFG Sorter, with an icon menu, a shorter installer, searchable Tweaks and a short tour after the first install
- Added a Theme page with six styles, twelve accent colors and a window opacity slider
- Added an Update page that lists each setting OakUI changed, marks the ones you changed yourself and lets you pick. Point at a setting to see what it does
- Added a prompt after an update, with Apply All to take everything at once
- Install now shows what would change in an OakUI profile you already have, and asks before it replaces one
- Your first update from an older OakUI can tell which settings you changed, back to v2.6.9 on Retail and v2.7.3 on Forever
- Added a choice of chat setups: a separate Loot window, a Loot tab, or the WoW default
- Kept the chat input box on the main chat window when Loot has its own window
- OakUI now remembers a Loot window you moved or resized
- Fixed chat opacity and fade settings resetting at every login, and chat fading out when fading was switched off
- Fixed chat windows shifting away from the left edge on specializations that use a Blizzard Edit Mode layout
- Labelled each tweak as an OakUI exclusive, an EllesmereUI setting, a WoW setting, or available in both
- Made the Healer and Tank/DPS profiles match in everything except the party and raid frames, with an option to keep them the same
- Fixed installing both Retail profiles with spec switching giving Tank/DPS the Healer places for party and raid frames
- Added an option on Forever to switch between Tank/DPS and Healer when you change talents
- Fixed the quest tracker sitting too low after an install. It now fits between the minimap and the top damage meter
- OakUI offers to refit its layout when your resolution or UI scale changes, and updating a part no longer resets your UI scale
- Fixed damage meters sitting away from the screen edge on a second profile at 1080p and 2560x1080
- Rounded the icon borders in every OakUI profile, and added an Icons option under Tweaks, Borders
- Fixed rounded corners on EllesmereUI's Kick Tracker, and added them for the threat meter on Forever
- Installing now turns off WoW adding new spells to your action bars, with a choice in the installer and in Tweaks
- Flipping action bar 1 through its pages on Retail now skips pages your other bars already show
- Installing or updating keeps your own Mythic+ times, last used consumables and bag organization
- Added an option to turn off shortened money messages
- Fixed OakUI not recognizing its profiles after the one installed last was deleted or renamed
- Sharpened the OakUI logo and made the minimap button easier to read
- Removed Blizzi Party Tools support, the Garrison Followers option that did nothing, and unused code
- Updated the Patreon supporters list

## v2.7.16

- Fixed the Loot chat minimize button reappearing and allowing the window to enter the minimized layout on Retail and WoW Forever.

## v2.7.15

- Fixed rounded corners on resource and unit-frame cast bars by using EUI native appearance settings.
- Updated Visibility/Tweaks to use EUI native rounded corners for Damage Meters and Tracking Bars while preserving compatible border styles.
- Updated the WoW Forever Tank/DPS and Healer profiles.

## v2.7.14

- Updated TOC compatibility for World of Warcraft Retail 12.1.7 (Interface 120107).

## v2.7.13

- Fixed disabled rounded borders staying rounded on frames, resource bars, and nameplates, including after reloads and profile changes.
- Prevented pending cast-bar and damage-meter refreshes from reapplying disabled rounded borders.
- Updated the WoW Forever Tank/DPS and Healer profiles.

## v2.7.12

- Keep Forever action bars 6-10 enabled and selectable, with Visibility set to Never by default.
- Repair extra action bars disabled by v2.7.11 without changing their saved visibility or other bar customization.

## v2.7.11

- Forever installs now show action bars by default and enable only action bars 1-5.
- Removed the Forever Bar 6 / Hide Cooldown Manager coupling so visibility changes cannot re-enable Bar 6.
- Cleared unintended gamepad-hide flags from Forever action bars and player cast bars, with a one-time repair for existing OakUI profiles.
- Kept Forever action-bar visibility conditions and opacity consistent when toggling Always / Mouseover.
- Updated the Forever Tank/DPS and healer profile imports.

## v2.7.10

- Fixed chat placement and hidden input boxes when installing alternate UI scales.
- Fixed damage meter alignment after the installation reload while preserving the existing meter stack and spacing.
- Validated placement across Retail install presets. WoW Forever uses the shared fix and awaits live testing.

## v2.7.9

- Adjusted EUI Interrupt Tracker bars in the Tank/DPS and Healer profiles.

## v2.7.8

- Added EUI Interrupt Tracker rounded borders using EUI's native renderer and OakUI's shared Corner Radius.
- Removed Blizzi profile imports from new installs and recommend disabling it when detected.
- Spaced out rounded-border toggles and kept EUI Interrupt Tracker rounding included in Quick Install.
- Updated OakUI profile exports for the new EUI Interrupt Tracker setup.

## v2.7.7

- Updated the Retail and WoW Forever profile strings.
- Import complete native Forever EUI profiles without automatic exclusions; custom installs still honor selected sections.
- Prompt Forever users to repopulate CDM bars after installation and show /oakcdm to reopen the confirmation.

## v2.7.6

- Updated TOC compatibility for World of Warcraft 12.1.5.

## v2.7.5

- Include the chat-filter fix so party quest prerequisite warnings are no longer rewritten as quest completions.
- Includes the rounded-border improvements, live radius preview, rounded icons, and updated WoW Forever profiles from v2.7.4.

## v2.7.4

- Use EUI native Corner Radius for supported frames and bars while preserving Solid, Glow, and Shadow border styles.
- Add a shared 0-16 corner radius setting with a live preview and rounded cast-bar and damage-meter icons; fresh installs default to radius 8.
- Update the WoW Forever DPS and healer profile imports.

## v2.7.3

- Updated the Forever Tank/DPS and Healer EllesmereUI profiles and added the dedicated Forever Edit Mode layout.
- Restored smart damage-meter sizing with 5 Damage Done rows, 5 Overall Damage Done rows, and 3 Healing Done rows after the latest EUI changes.
- Preserved Need, Greed, Disenchant, pass, roll, and winner messages when Chat Cleaner formats group loot.
- Made Forever Action Bar 6 follow the Hide Cooldown Manager target-visibility choice instead of the general action-bar mouseover rule.

## v2.7.2

- Added rounded-border support for EllesmereUI party-pet frames while preserving live health colors and updates.
- Restored EllesmereUI damage-meter bars after the latest EUI update when OakUI Rounded Borders are enabled.
- Added separate Forever Tank/DPS and Healer profile imports plus a Smart Player toggle backed by EUI native settings.
- Removed the Forever icon compatibility override that could taint protected Blizzard UI.

## v2.7.1

- Replaced OakUI's Smart Player override with EllesmereUI's native Show When Health Missing behavior on Retail and WoW Forever.
- Migrated existing Smart Player users automatically and removed redundant health polling and frame visibility hooks.

## v2.7.0

- WoW Forever Beta Support! OakUI now supports Retail and Forever Beta in one addon with automatic client detection.
- Bring the OakUI look to Forever with compatible EllesmereUI profile imports and an OakUI Edit Mode layout that imports and selects correctly.
- Forever keeps local EUI spell setup and skips DBM, BigWigs, Blizzi, wMarker, Mythic+ and Dragon Riding integrations. Retail integrations remain available.
- Added a standalone Import Layout button and /oaklayout command with clear import diagnostics.
- Fixed protected reload prompts and the Forever cooldown-preview icon error; added recovery for malformed layouts from early testing.

## v2.6.45

- Added an optional Apply OakUI Chat Layout toggle to Set Up Alt for restoring General, Trade, and Loot chat windows on alts
- Fixed fresh installs losing explicit visibility choices for Unit Frames, Action Bars, Chat, and Cooldown Manager during the first reload
- Only show the installer Player In Group option when Hide Unit Frames is enabled, and enlarged the installer so all layout presets remain inside the window
- Restored the reload prompt when changing Unit Frames, Action Bars, Chat, or Apply All from Visibility/Tweaks

## v2.6.44

- Added a safe Set Up Alt option that detects and selects existing OakUI addon profiles and Edit Mode layouts without rerunning imports or replacing existing profiles
- Set Up Alt now opens the Ellesmere CDM repopulate confirmation after its required UI reload

## v2.6.43

- Fixed Smart Player overriding EllesmereUI's native party and raid Player-frame visibility after group changes.

## v2.6.42

- Show Player In Group now toggles EllesmereUI's native In Raid Group and In Party Player visibility conditions.
- Unchecking Hide Unit Frames now resets EllesmereUI's Player and Pet visibility to Always.
- Fresh installs now apply the complete recommended Visibility/Tweaks defaults, including a 10-second chat fade and 10% wMarker faded opacity.
- Fixed the wMarker opacity slider labels to display fractional alpha values as percentages.

## v2.6.41

- Updated profiles with new Data Bar sources for Crests and Item Level
- Enabled tooltips when hovering over the Guild and Friends micro menu buttons
- Added Movement Cooldown on-screen data

## v2.6.40

- Fixed rounded target castbars losing their textured fill or showing square corners.

## v2.6.39

- Fixed rounded chat borders making EUI unit-frame health and power textures transparent after reloads or chat opacity changes.

## v2.6.38

- Fixed OakUI rounded borders clipping EUI unit-frame health and power colors after EUI updates.
- Fixed rounded cast-bar fills without interfering with Ellesmere's textured cast-state layer.
- Fixed Show Player In Group restoring the player frame after a UI reload while already grouped.
- Hid empty damage-meter placeholder rows after a UI reload while preserving rows with real or protected combat data.

## v2.6.37

- Restored Loot chat window placement and suppressed its minimize control after chat-window interactions.
- Restored the `/oakcdm` command's Ellesmere CDM repopulate confirmation.
- Made Show Player In Group reassert after EllesmereUI's deferred group visibility update.

## v2.6.36

- Removed unnecessary reload prompts from live Visibility/Tweaks options.

## v2.6.35

- Restored faded chat history while scrolling back through EUI chat windows.

## v2.6.34

- Fixed OakUI Chat Line Fade for EllesmereUI 12.1's custom chat message frames.

## v2.6.33

- Fixed Show Player In Group so Hide Unit Frames remains enabled and is restored after leaving a group.
- Increased the Name Width percentage and tightened stacked nameplate spacing in both OakUI profiles.
- Updated bag currency selections for Season 2 currency.
- Disabled Ellesmere AuraBuff Reminders; Readycheck Consumables is recommended instead.
- Refreshed the Patreon supporter list with current active paid members.

## v2.6.32

- Respect an explicit EUI Hide without Target opt-out and preserve it when Show Player In Group is enabled.

## v2.6.31

- Fixed the Loot chat window shifting right after interacting with it under WoW 12.1.
- Updated the EllesmereUI profiles for the latest 12.1 layout.

## v2.6.30

- Added OakUI rounded borders for Dragon Riding bars in default installs, plus optional chat-window borders applied after reload.
- Fixed Hide Unit Frames preference resetting when joining or leaving a group.
- Updated bundled profiles to restore the OakUI damage font now that EllesmereUI's font issue is resolved.
- Refreshed supporter credits from paid active Patreon members; future releases update the list automatically.

## v2.6.29

- Temporarily switched Damage Numbers to an EUI-provided font while EUI resolves its SharedMedia font issue.
- Updated OakUI bar textures to EUI-shipped textures to prevent missing backgrounds on installs.
- Added additional UI scale options for 4K resolutions.
- Fixed OakUI Edit Mode profile selection during installation.

## v2.6.28

- Restored 1920×1080 at 0.711 with a dedicated Edit Mode profile and on-screen General window placement.
- Fixed “Show Player in Group” visibility for EUI player and pet unit frames.

## v2.6.27-EllesmereEdition

- Streamlined installer integrations and removed obsolete ElvUI and unused addon code.
- Removed the redundant ActionBarFader because EllesmereUI handles action-bar fading.
- Moved global font application into EllesmereUI while preserving OakUI font registration and expanded language and glyph support.
- Optimized chat cleanup, visibility updates, rounded-border rendering, and event handling to reduce background work.
- Added dwayne baldock and MadCow to the Patreon supporters list.

## v2.6.26-EllesmereEdition

- Updated the Tank/DPS and Healer profiles with a 1px-thicker important-cast highlight.

## v2.6.25-EllesmereEdition

- Added OakUI-only Mythic+ enemy forces percentages to Ellesmere nameplates, enabled by default for new installs.
- Added Oak font size, X/Y placement controls, and a live test display for the nameplate forces text.

## v2.6.24-EllesmereEdition

- Updated OakUI Tank/DPS and Healer EllesmereUI profile strings.
- Hardened Chat Line Fade so EllesmereUI's full-window idle fade cannot override OakUI's per-line fading, with profile-specific EUI setting preservation and the fix limited to the Chat Line Fade option.
- Fixed rounded-border opt-out fallback for EllesmereUI nameplates and imported or switched profiles.

## v2.6.23-EllesmereEdition

- Added optional wMarker profile support, including reliable profile switching for alts.
- Added configurable wMarker mouseover fading with gradual transitions, shared bar hover behavior, and Control Button detection.
- Added an OakUI slider to adjust EUI's Chat Line Fade delay.
- Fixed Chat Line Fade reapplication for the Loot chat window.
- Restored Dragon Riding anchoring to the EUI Class Resource bar.
- Added Dragon Riding and DBM anchoring opt-out toggles for user customization.
- Removed obsolete Platynator and XIV Databar integrations now handled by EUI.
- Cleaned unused optional-profile code and improved profile activation handling and profile syncing between Blizzi and EUI.

## v2.6.22-EllesmereEdition

- Added CJK-capable OakFont for Chinese
- Japanese
- and Korean text while preserving existing UI metrics.

## v2.6.21-EllesmereEdition

- Improved chat window persistence, docking, and post-reload placement.
- Fixed rounded borders for newly created and emphasized BigWigs bars.

## v2.6.20-EllesmereEdition

- Added 2560 x 1080 resolution.

## v2.6.19-EllesmereEdition

- Updated OakUI Tank/DPS and Healer EUI profile strings.
- Updated Blizzi profile data and supporter list.
- Updated 1080p .64, 1080p .533, 1440p .64, 1440p .533, 3440x1440 .64, and 3440x1440 .533 layout support.
- Dynamically sizes EUI damage meters for 3 Healing rows and 5 Damage / Overall rows across supported layouts.
- Added DBM Huge Bar placement above the target frame, matching target-frame width including spell icons.
- Added installer choices to include or skip Blizzi, DBM, and BigWigs profiles when those addons are installed.
- Fixed custom EUI profile names so Blizzi matching profiles use the user's chosen profile names.
- Improved OakUI font registration with EllesmereUI so OakUI font applies more consistently.
- Fixed chat layout scaling across tested resolutions/UI scales.

## v2.6.18-EllesmereEdition

- Updated OakUI Tank/DPS and Healer profile data, including Tank/DPS party frame placement and cast-bar color adjustments.
- Improved installer resolution/UI scale handling with automatic resolution detection and grouped matching resolution choices.
- Added 1080p compact and additional ultrawide layout choices.
- Improved one-time install placement for minimap, objective tracker, damage meters, and DBM large bars across supported resolutions/UI scales.
- Added installer options to include or skip DBM, BigWigs, and Blizzi profiles when those addons are installed.

## v2.6.17-EllesmereEdition

- Updated the OakUI Tank/DPS and Healer profile strings for EllesmereUI and Blizzi Party Tools.
- Improved Quick Install and Guided Install handling for custom profile names and Tank/DPS plus Healer profile installs.
- Synced Blizzi Party Tools profile matching with the user’s chosen EllesmereUI profile names.
- Added Show Player In Group to install visibility options and clarified Hide/Shown wording in installer review screens.
- Improved install overwrite and reload prompts.
- Added support for upcoming patch 12.1 "Curse of Ula'Tek".
- Updated the supporter list.

## v2.6.16-EllesmereEdition

- Updated Selective Update to match EllesmereUI's current per-addon import handling for layout overrides.
- Fresh installs now warn before replacing existing EllesmereUI profiles and clear the selected profile before importing.

## v2.6.15-EllesmereEdition

- Updated OakUI Tank/DPS and Healer EllesmereUI profile strings with Tank Extra Frames positioning refinements and new DataBar setup for Volume Slider and Great Vault.
- Updated EUI spec-swap profile support for the new mouseover loadout-change behavior.
- Changed Quick Install and Guided Install to import one EUI profile at a time again, with EUI spec swapping still available but disabled by default, to avoid cross-profile layout placement issues.
- Fixed the Guided Install Selective Update page so the selectable import list uses the available window height.

## v2.6.14-EllesmereEdition

- Updated the OakUI Tank/DPS EllesmereUI profile string with the latest layout adjustments.

## v2.6.13-EllesmereEdition

- Updated OakUI Tank/DPS and Healer EllesmereUI and Blizzi profile strings with the latest layout refinements, including Healer raid frames, cast bar, and dragon riding bar adjustments.
- Added the new Quick Install and Guided Install flows with profile naming, both-spec import, EUI healer spec assignment, visibility choices, rounded-border choices, and selective update support.
- Added resolution/UI-scale layout presets for 1080p, 1440p pixel-perfect, 4K, and ultrawide layouts.

## v2.6.12-EllesmereEdition

- Updated the OakUI Healer and Tank/DPS profiles for EllesmereUI and BliZzi to enable anchoring for more elements, making layout adjustments easier across UI Scale and resolution changes.
- Documented that OakUI is authored at 1440p with UI Scale 0.64, and that Blizzard Edit Mode does not auto-scale, so different resolutions or UI scales may still need manual adjustment.
- Switched to relying on EllesmereUI's selective import/profile strings and stopped baking personal WTF settings because EUI's profile strings now cover the needed setup.

## v2.6.11-EllesmereEdition

- Republished the baked Ellesmere privacy fix for CurseForge packaging

## v2.6.10-EllesmereEdition

- Added separate Ellesmere Import options for Nameplates and DataBars
- Stripped character gold, warband gold, and DataBars money caches from baked Ellesmere settings

## v2.6.9-EllesmereEdition

- Added an Ellesmere Tweaks option for OakUI rounded borders on Ellesmere nameplates and nameplate cast bars
- Fixed OakUI rounded nameplates to mask Ellesmere's live background texture instead of replacing it
- Prevented Hyperframe from turning off Blizzard's always-show and enemy nameplate CVars
- Reduced OakUI rounded nameplate refresh work during active nameplate spellcast events
- Made Ellesmere UI the only required addon while keeping optional Platynator and XIV profile imports available
- Limited Install All Profiles to the required Ellesmere setup while leaving optional profile imports manual
- Stopped OakUI from disabling EllesmereUI Nameplates when Platynator is installed
- Enabled EllesmereUI Nameplates during OakUI's Ellesmere first-run module setup

## v2.6.8-EllesmereEdition

- Fixed a Blizzard chat history taint error triggered by protected chat events.
- Improved OakUI rounded border masking for raid-frame absorb shields.

## v2.6.7-EllesmereEdition

- Updated baked Ellesmere settings from the latest OakUI WTF snapshot.
- Improved chat layout import safety for protected chat state.
- Applied OakUI rounded masks to Ellesmere absorb overlays.
- Updated the supporter list.

## v2.6.6-EllesmereEdition

- Synced OakUI Healer and Tank/DPS profile swaps between EllesmereUI and Blizzi Party Tools.
- Refreshed Blizzi Party Tools visuals after Oak-managed profile changes so profile updates apply immediately.

## v2.6.5-EllesmereEdition

- Updated the Ellesmere healer install flow so class resources, power bars, cooldown anchors, and healer-specific profile data settle correctly after import.
- Improved fresh-install popup handling so OakUI setup stays front and center while suppressing retired Ellesmere/QUI onboarding prompts.
- Refreshed bundled profile payloads, raw import support, and the supporter list for the current OakUI setup.

## v2.6.4-EllesmereEdition

- Added a dedicated docked Trade chat tab to the OakUI chat layout
- Refreshed the baked Ellesmere profile snapshot and profile strings

## v2.6.3-EllesmereEdition

- Refreshed the baked Ellesmere and Blizzi profile payloads from the latest OakUI setup.
- Added a Hide Error Messages option that suppresses most red UI error text while keeping important warnings visible.

## v2.6.2-EllesmereEdition

- Updated TOC interface compatibility for World of Warcraft 12.0.7.

## v2.6.0-EllesmereEdition

- Added OakUI Round Thin border styling with rounded masks for Ellesmere frames, cast bars, tracking bars, boss mod bars, Blizzi interrupt bars, and damage meters.
- Refreshed the baked Ellesmere Tank/DPS and Healer profiles, including the updated Tank/DPS settings while preserving the Healer party-frame layout.
- Grouped all rounded-border options into a tighter Rounded Borders section on the Ellesmere Tweaks page.
- Updated the minimap button to use the bundled PNG logo.

## v2.5.2-EllesmereEdition

- Fixed Trinket/Pot bar display.
- Fixed Tracked Bars display.

## v2.5.1-EllesmereEdition

- Removed the retired Compact Layout section from Ellesmere Tweaks.
- Removed the Compact Utility CDs option and runtime CDM utility anchor mover now that EllesmereUI handles this natively.
- Stopped OakUI from refreshing or applying the old Utility CD compact positioning on cooldown, spec, or shapeshift events.

## v2.5-EllesmereEdition

- Added a dedicated Ellesmere Import tab with QUI-style selective section imports.
- Baked OakUI Tank/DPS and OakUI Healer Ellesmere settings directly from SavedVariables.
- Normalized the Healer baked profile from Tank/DPS with only party-frame healer differences overlaid.
- Added role-aware Ellesmere installs for Quick Install, Install All, and selective imports.
- Removed Danders Frames profile support and Ayije CDM profile support from the OakUI installer.
- Refreshed Ellesmere optional dependencies and bundled module coverage for the Ellesmere Edition installer.

## v2.0.9-EllesmereEdition

- Discovered a stutter-causing issue in BossMods profiles and updated them to avoid encounter stutters

## v2.0.8-EllesmereEdition

- Added optional DBM profile injection and raw import support
- Added optional Blizzi Party Tools profile injection and raw import support
- Included installed optional boss/tool profiles in Quick Install and Install All

## v2.0.6-EllesmereEdition

- Allowed Ellesmere player/pet visibility changes made in Ellesmere's own settings to override OakUI's saved tweak state
- Changed OakUI's Hide Player/Pet Ellesmere tweak to switch Visibility Options directly between None and Hide without Target without requiring a reload prompt
- Synced OakUI's Hide Action Bars, Hide CDM, and Hide Chat Background Ellesmere tweaks through Ellesmere's native settings
- Restored the reload prompt for OakUI's Hide Action Bars and Hide Chat Background Ellesmere tweaks because those Ellesmere settings require reload to fully match in-game state
- Included Ellesmere Resource Bars in OakUI's Hide CDM toggle so resource display follows the same None and Hide without Target visibility options
- Removed the Compact Resource Ellesmere tweak now that EllesmereUI handles compact resource placement natively
- Registered the bundled Electrofied font variants with LibSharedMedia
- Documented that the tooltip can be repositioned in /editmode
- Moved the tooltip location to the top left of the damage meters in the embedded Edit Mode layout

## v2.0.5-EllesmereEdition

- Fixed a FontEngine error when applying OakUI font settings to Blizzard Timeline frames

## v2.0.4-EllesmereEdition

- Optimized OakUI Chat Layout Implementation When Installing
- Disabled EllesmereUI Nameplates on reload when Platynator is enabled
- Added supplemental Ellesmere tracked buff bar and chat settings after profile import
- Imported the Blizzard Edit Mode layout automatically as an OakUI account layout
- Updated the embedded OakUI Edit Mode layout for objective tracker and timeline placement
- Applied OakUI font settings to the Blizzard Encounter Timeline
- Synced the OakUI Loot chat tab alpha with EllesmereUI chat fading without changing tab text styling
- Enabled Blizzard Timeline CVars when importing the BigWigs profile
- Updated the Patreon and Ko-fi supporter list

## v2.0.3-EllesmereEdition

- Disabled the Ellesmere Tooltip Anchor option to avoid tainting Blizzard and third-party tooltip processing while a safer anchor integration is evaluated

## v2.0.2-EllesmereEdition

- Fixed the Ellesmere Tooltip Anchor so Oak sets the default tooltip anchor without re-rendering or repeatedly repositioning EUI/WoW tooltips

## v2.0.1-EllesmereEdition

- Added an Ellesmere Tweaks toggle for a movable Tooltip Anchor in Ellesmere Unlock Mode
- Kept the Extra Action Button visible when active while action bars are mouseover-hidden
- Kept the LFG/LFR queue eye independent from action bar mouseover hiding
- Updated the Ellesmere profile with a Dragonriding bar
- Changed the Ellesmere cast bar color to a gradient class color
- Updated the Ellesmere stance bar to anchor to the top action bar and grow right
- Added Cody Buxton to the supporter list

## v2.0.0-EllesmereEdition

- Consolidated Ellesmere smart player visibility and compacted the Ellesmere Tweaks page layout
- Restored the OakUI two-window chat layout installer entry and Chat Cleaning apply button
- Included chat layout in Quick Install and Install All while restoring role/profile prompts for Quick Install
- Updated the installer home screen branding to show OakUI for EllesmereUI with both logos
- Tightened the Ellesmere Tweaks layout to fit the default installer window without horizontal spillover
- Grouped Ellesmere Tweaks options into Visibility, Player Frame, and Compact Layout sections
- Stopped filtering protected player chat events to avoid Blizzard chat history secret-token taint errors
- Refreshed Compact Utility CDs and Compact Resource automatically after spec and form changes
- Simplified the Ellesmere UI profile install, kept Danders role profiles, and removed ElvUI profile imports
- Added detailed mouseover descriptions for every Ellesmere Tweaks option
- Cleaned up Custom Fonts and Supporters tab layouts to stay inside the installer frame
- Updated the supporter list with Mandos retained as the top supporter

## v2.0.0-ellesmere-alpha3.1

- Fixed Ellesmere player frame staying hidden when OakUI show-in-group visibility is enabled

## v2.0.0-ellesmere-alpha3

- Added Ellesmere player frame show toggles for player health below 100% and group membership

## v2.0.0-ellesmere-alpha2

- Fixed Compact Resource overlap after reload for characters that have both a class resource and power bar

## v2.0.0-ellesmere-alpha1

- Moved OakUI installer defaults to EllesmereUI as the active base UI provider.
- Added Ellesmere profile injection and removed ElvUI-only companion profile installs that Ellesmere does not use.
- Added DandersFrames profile injection for DPS/Tank and Healer setups.
- Added Ellesmere Tweaks for player/pet visibility, action bar mouseover behavior, CDM visibility, chat fading, compact Utility CDM, and compact resource positioning.
- Optimized installer runtime work so Ellesmere tweak refreshes are event-driven instead of permanently polling.

## v2.0.0-beta2

- Added LibSharedMedia-aware custom font replacement with broad Blizzard font override support.
- Applied OakUI font replacement automatically during Quick Install and Install All.
- Removed the standalone OakUI chat layout installer step from the ElvUI-backed install flow.
- Added the initial EllesmereUI profile payload for the upcoming backbone migration.

## v2.0.0-beta1

- Migrated OakUI to ElvUI as the base UI with profile and private string injection.
- Added one-click Quick Install with ElvUI installer bypass and per-character first-run tracking.
- Added OakUI action bar fading, visibility controls, chat cleaning updates, and minimap button support.
- Added Ayije CDM, Chonky Character Sheet, MPlusTimer, Platynator, Details, XIV Databar, and BigWigs profile handling.

## v1.5.4

- Refreshed embedded OakUI import strings
- Fixed OakUI chat layout so whisper handling preserves Blizzard's temporary whisper behavior
- Synced the OakUI action bar fading toggle with QUI 3.0 HUD visibility settings
- Added a Top Supporters section and highlighted Mandos

## v1.5.3

- Added WoW 12.0.5 interface compatibility so the installer loads when servers come up

## v1.5.2

- Updated OakUI for the latest QUI overhaul and refreshed installer compatibility
- Fixed QUI visibility prompts so they no longer send users to Edit Mode unnecessarily
- Fixed the Disable Action Bar Fading toggle to refresh QUI's current action bar fade behavior correctly
- Updated FAQ actions so most QUI help buttons open Layout Mode, while party-frame troubleshooting still opens QUI settings
- Improved chat loot filtering so crafted item messages identify the player who received the item
- Refreshed the OakUI logo assets and chat layout polish

## v1.5.1

- Fixed chat tabs so they fully disappear unless hovered
- Refreshed the QUI export profile in `Profiles.lua`

## v1.5.0

- Updated for the newly released QUI 3.0 update (April 3, 2026)

## v1.41.3-alpha2

- Refreshed the OakUI alpha while QUI stabilizes
- Fixed UTF-8 supporter name handling in release files
- Added Discord release announcements

## v1.41.3-alpha1

- Pre-release build for the upcoming QUI stable release
- Holding the full release until QUI moves from beta to release

## v1.41.2

- Tweaked Group Frames and Custom Tracker to remove overlaps in the Tank/DPS profile
- Updated the Platynator profile to make minions more visible
- Updated the Supporters tab
