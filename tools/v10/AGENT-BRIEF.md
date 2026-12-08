# BLU v10: agent brief

## Summary
v10 is the next BLU release after v9.0.7. It has four pieces of work, each its own MR, and one release step.

- **Part A, Music gets its own button on every client (GitLab #34).** Retail, Forever and Mists already have it. Turn it on for Era and Anniversary as a 5x2 grid with Music bottom right. Small. Its own MR.
- **Part A2, sub-page bars.** Buttons scale to the bar width, always one row, every label in full, and the page area never changes size. A More menu holds any labels that do not fit. Small. Its own MR.
- **Part D, right-click a category button to turn its section ON or OFF (all clients, identical).** The ON/OFF switch leaves the page header and moves into the button. An OFF button is grey and cannot be opened until it is right-clicked back on. Bosses and Music get their own switch on every client. Medium to large. Its own MR, starting with an audit step.
- **Part B, WoW Forever sound and visual cards.** Every event card gets a Sound side and a Visual side. Adds a Textures library, a visual editor, My Spells, and moves Debug into the header. Large. Staged in phases B0 to B5, stopping after each.
- **Part C, release metadata.** Prepare v10.0.0. Do not tag or release.

Images are in `tools/v10/images/`. The mockups show structure. Do not copy their pixel values.
- `blu-forever-layout-f-reference.png`: screens 1 to 5 for Part B.
- `blu-era-music-options.png`: Era and Anniversary with Music, drawn to scale.
- `blu-subpage-bar-fit.png`: sub-page bar label fit at 4 to 12 segments (approximate).
- `blu-subpage-bar-rows.png`: the rejected multi-row alternative for sub-page bars, kept for reference only.
- `blu-right-click-states.png`: Part D button states and tooltip text (colors are the real `SetActive` placeholder values; layout is approximate).

This brief lives in `tools/v10/` so the release packager ignores it (`.pkgmeta` ignores `tools`).

## Starting state
- GitHub mirror `main` is 261ebce (v9.0.7, 2026-12-08). GitLab (`rgxmods/warcraft/BLU`) is authoritative and, per `AGENTS.md`, the only active development repository for all five clients. I have only seen the mirror, so rebase onto GitLab `main` and keep any uncommitted work.
- v9.0.2 shipped the full fixed-column grids: Retail 4x4 with its own Trading Post page, Forever and Mists 4x3, Era and Anniversary 3x3. `tabs-navigation.lua` sizes every tile from the client's column count, and `tabs-classic.lua` already remaps reduced Classic to 5x2 when `combatPageTabs` contains "Music". Do not redo any of that.
- v9.0.3 to v9.0.7 changed custom sounds, dialogs, the Debug switch, release notifications and dropdowns. None of them touched the nav grid, Era Music or the sub-page bars.
- v9.0.5 routes every options dropdown through the RGX safe wrappers (`RGX:GetDropdowns()`, `RGX:SafeUIDropDownMenu_Initialize`, `RGX:SafeUIDropDownMenu_SetText`) because raw `UIDropDownMenu_*` calls caused "Interface action failed because of an AddOn" on Forever. `tests/safe-dropdown-wrapper-test.lua` scans the options files for raw calls.
- WoW Forever is built from this `BLU` tree. The `BLU_Forever` staging workflow was retired in v9.0.0.
- Line numbers below are approximate, from the mirror at 261ebce or older. Find the matching code in current source.

## Rules for the whole release
- Read `AGENTS.md` (including Working Rules and WoW Skills And API Evidence) and `docs/AGENT-DIRECTIVES.md`. Run the RGX-Framework MCP loop (`rgx_get_contract`, `rgx_generate_addon`, `rgx_validate_addon`, `rgx_audit_lua`) if you have the tools. No raw `C_Timer`, no manual event frames, no raw aura plumbing.
- Run the whole CI test list first (`.gitlab-ci.yml`, job `test:combat-secret-aura`, with `RGXFW_PATH` pointing at RGX-Framework) and record anything already failing.
- Do not commit, merge, tag, release or change RGX-Framework without my approval. Work on a branch per part.
- Shared files serve every client. Anything new must be gated so the other clients look and behave exactly as today, and a test must show it.
- New Lua files go into the manifests that need them (`BLU.xml`, `tools/consolidation/flavors/forever/BLU.xml`, `tools/consolidation/flavors/classic/BLU.xml`) and into `tools/consolidation/flavors.json` where it lists port files. Shared code that calls a Forever-only file must cope with that file being absent.
- Add every new test to the `.gitlab-ci.yml` list, or it never runs.
- Never weaken an existing assertion. If a behavior change I asked for makes a test obsolete, move the same check to the new behavior and list it in your report. Ask me before dropping one.
- Dropdowns use the RGX safe wrappers, never raw `UIDropDownMenu_*` (v9.0.5). Add any new options file that builds a dropdown to `tests/safe-dropdown-wrapper-test.lua`.
- Cite every WoW API, event or payload claim as `AGENTS.md` requires, and say which checks you did not run.
- Keep existing saved keys and sound selections.
- A section that is OFF, or a disabled addon, adds no events, timers or visible frames.
- Square corners and current colors.

---

## Order of work and stop points
1. **Setup.** Read the files above. Run the CI test list and record anything already failing.
2. **Part A2, step 0 only.** Measure the page frame heights on every client and report them.
3. **Part A.** Music button on Era and Anniversary.
4. **Part A2.** Sub-page bars. Do it before Part B, because My Spells adds a fifth Combat segment.
5. **Part D.** Right-click section switch. Start with step D0 (an audit of what OFF stops for Combat, Bosses and Music on Retail and Classic) and report before coding. Do Part D before Part B, because B hides visuals when a section turns OFF and B1 edits the same nav and header areas.
6. **Part B, phase B0.** Give me the in-game test snippets and wait for my results. B3 to B5 depend on them. Then B1, B2, B3, B4, B5, one at a time.
7. **Part C.** Prepare v10.0.0 metadata only after I approve the parts that are merged.

After every part and every Part B phase, report files changed, tests run and results, what you skipped, and an in-game checklist, then wait for my go. Each part must be able to stand alone in its own MR. Whether A, A2 and D ship as a v9.0.x patch or inside v10 is my decision.

---

## Part A: Era and Anniversary Music (#34)

### What is true today
- Era and Anniversary show a 3x3 grid with no Music, by design. `core/catalogs/classic.lua` adds the Music page and its two triggers only inside the Mists block (`if mists then`, around line 230 to 299).
- Adding "Music" to `combatPageTabs` alone is not enough. The page needs its sixth trigger page (`combat_music_track` "Combat Music (General)", `combat_boss_music_track` "Combat Music (Boss)") and their defaults.
- Music plays through `registry:PlaySound` on the Music channel and stops with `StopSound` (`modules/Combat/Combat.lua`). It does not use `PlayMusic` or `StopMusic`. Boss music switches on `Combat:OnEncounterStart` and `OnEncounterEnd`. On Classic, Combat uses its non-independent path (`IndependentSections()` is false because the Classic catalog has no `sections`), so the Combat switch owns Music and Bosses until Part D gives them their own switches.

### Do
1. Make the Music page and both triggers available on Era and Anniversary as well as Mists, without changing what Mists shows. Keep Achievement and Battle Pets Mists-only.
2. Decided: Music gets its own category button on all five clients. It is not a Combat sub-page. Use the existing 5x2 remap. Order: Loot, Quest, Hardcore, Combat, Bosses / Honor, Reputation, Level Up, Collections, Music. Music is bottom right.
3. Check that the Classic package contains every music file the page lists, and that `verify-flavors.mjs --strict` still passes.
4. Update `tests/flavor-catalog-test.lua` (reduced Classic currently asserts five pages) and keep the 5x2 case in `tests/forever-navigation-test.lua` accurate for the real catalog. Tile text must fit at the 5x2 width (about 101 x 49). "Collections" is the tightest label. If a label does not fit beside its icon, put the icon above the label on this grid only. Do not shrink the font or truncate a category label.

### In-game checklist for me (Era and Anniversary, each)
- 5x2 grid, equal tiles, Music bottom right, nothing clipped.
- General combat track starts on entering combat and stops on leaving it.
- Boss track starts on a boss pull and returns to the general track after the encounter.
- Combat switch OFF silences music. `/blu disable` silences it. Ambience returns afterwards.
- Mute in instances and Mute in combat: say what they do to music today. Report, do not fix.

---

## Part A2: sub-page bars keep the page area unchanged

### Goal
Every label is shown in full at the current 11pt font, and the page area under the bar never changes size. The bar is always one row high (22 px). A second row is not allowed, because it would take 22 px from the cards below it.

### What is true today
- `BLU.CreateSoundSubpages` (`core/interface/options/combat.lua` ~1030) builds every sub-page bar. It takes `columns = min(#labels, maxColumns)` and `rows = ceil(#labels / columns)`, and the bar host is `rows * 22` high. More labels than columns makes a second row and shrinks the page frame below it.
- Reputation passes `maxColumns = 4` (`reputation.lua` ~108). Its labels are Global plus one per game faction header, so any client with 5 or more headers wraps. I expect Era and Anniversary to have 5 (unverified). Retail has many more.
- `Tabs:CreateCombatSegments` (`tabs-navigation.lua` ~203) already divides the bar width equally across its columns.
- Combat sizes its cards from the page frame: `rowHeight = min(68, (availableHeight - gap * (rows - 1)) / rows)` (`combat.lua` ~1120). Four stacked cards need 296 px. Reputation and Classic Loot cards are fixed at 68 px inside a scroll canvas.
- Each row of the navigation grid past three takes 24 px from the page area (`GetBlockHeight` in `tabs-navigation.lua`), so Retail's four rows already leave the least room. By my rough estimate Retail has almost no spare height for four stacked cards, and I have not measured it in game.
- My Spells (Part B) adds a fifth Combat segment.

### Step 0: measure, change nothing
On every client, on Combat, Reputation and Classic Loot, print the page frame height (`pager.frames[1]:GetHeight()`) and the height the cards need. Report the numbers. These are the heights the change must not alter.

### Rule
- The bar stays one row. The page frame height and position are identical for every label count on a given client.
- Pick how many labels fit in full: the widest visible label's `GetStringWidth()` plus about 16 px of padding must fit the segment width. If every label fits, show them all as equal segments across the bar.
- If they do not all fit, show the largest number that do, as equal segments, and make the last segment **More**. More opens a dropdown built with the RGX safe wrappers (`RGX:GetDropdowns()`, `RGX:SafeUIDropDownMenu_Initialize`; see the rules above) listing the remaining labels in full. Choosing one switches the page (`pager:SetPage`). More is highlighted while one of its pages is open, and the open page's name is visible in the list.
- Never truncate a label. Never wrap. Do not shrink the font.
- Combat, My Spells and Classic Loot (4 and 5 labels) fit in full on one row today. They must not change.
- Recompute on show and on size change, and rebuild the divider lines for the new layout (`CreateCombatSegments` creates them once for a fixed column count).
- Report how many faction groups each client really builds. My estimates are Era and Anniversary 5 and Retail 8 to 12, and none of them are verified.

### Fit, measured in a mockup at 654 px (Arial scaled up to roughly match the game font, so treat as approximate)
- 4 segments: 163 px each. 5 segments: 130 px each, enough for "Combat State", "Crowd Control" and "Steamwheedle Cartel".
- 6 segments: 108 px each. "Battle for Azeroth" (about 107 px) only just fits and "Warlords of Draenor" (about 123 px) does not, so a Retail Reputation bar would show about five labels (Global and four groups) plus More.

### Tests
- A new test builds bars of 1 to 12 labels through the real `CreateSoundSubpages` and asserts: one row, the same bar height and page frame height for every count, segments add up to the bar width, no visible label is truncated, More lists exactly the labels that are not visible, and the 4 and 5 label bars are unchanged. Add it to `.gitlab-ci.yml`.
- Keep the existing four-segment assertions in `forever-navigation-test.lua`.
- In game: Combat on every client, Reputation on Era, Anniversary, Forever and Retail (including More), Classic Loot.

---

## Part D: right-click a category button to turn its section ON or OFF

### Goal
Right-clicking a main category button (Level Up, Quest, Combat, Bosses, Music, Loot, Prey and so on) turns that section ON or OFF. The ON/OFF switch leaves the page header and becomes part of the button. Every feature button behaves identically on every client, the same way every button already fits the same area. No client gets a special case.

### Decided behavior (the same on all five clients)
- **Left click** opens the page only while the section is ON. While OFF, left click does nothing. To use an OFF button you right click it to enable it, then left click it to open it.
- **Right click** toggles the section on every feature button, including Bosses, Music and the unfinished Retail buttons (Prey, Loot). An unfinished feature stores its flag and has no runtime effect until it ships.
- Management buttons (General, Profiles, Sounds, Debug, Textures) are not sections. They have no switch and look the same in every state. Sounds keeps its existing right-click "Manage Sounds..." menu (`tabs-navigation.lua` ~167). The others ignore right click.
- **OFF look:** the dim style the unfinished buttons had in earlier versions. Same on every button and client. An OFF button has no hover highlight. An ON button keeps today's hover.
- **Icons:** every button keeps its own in-game icon (16 px, from `BLU.GetOptionIcon`: Blizzard `Interface\Icons\...` textures, plus BLU's own `media\Textures\levelup.tga`). The mockup uses stand-in squares only. An OFF button desaturates its icon and lowers its opacity. Going back to ON must restore the icon fully, so repaint it in both directions. Do not swap or recolor icons in any ON state.
- **Tooltip,** the same pattern on every feature button: the button name as the title, then an On or Off line, then "Right click to disable" when ON or "Right click to enable" when OFF. It changes as soon as the state changes. There is no special text for any button (no "Follows Combat").
- If the open page's section turns OFF (right click on its own button, profile change, reset, import or a slash command), the page closes and General opens. `panel:SelectTab` itself refuses an OFF tab and falls back to General, so every caller is covered.
- The page header loses the switch and its ON/OFF text. The description gets the full width. No OFF notice is needed, because an OFF page cannot be open.
- Combat sub-pages have no switches of their own.
- See `tools/v10/images/blu-right-click-states.png`.

### Bosses and Music need their own switch on every client
Forever already has them as their own sections (`encounter` and `music` in `core/catalogs/forever.lua`). Retail, Era, Anniversary and Mists do not: their pages say "uses the Combat switch" (`combat.lua` ~46). Playback already honors separate flags everywhere: `CanPlayEncounter()` reads `db.modules.encounter` and `CanPlayMusic()` reads `db.modules.music` (`modules/Combat/Combat.lua` ~83 to 91). What is missing is the lifecycle. On the legacy path, turning Combat OFF unloads the whole Combat module (`BLU:UnloadModule`), which would also stop Bosses and Music. Required result:
- The Combat module stays loaded while any of Combat, Bosses or Music is ON.
- Each family gates its own triggers by its own flag.
- A family that is OFF creates no events, timers or music handles.
- **Step D0, before any code:** audit what turning each of the three OFF stops today on the legacy path, and report. Then say which design you pick and why: (a) a small legacy reconcile for the three flags that loads and unloads the module and its subscriptions, or (b) give the Retail and Classic catalogs the same `sections` inventory Forever has, so one lifecycle serves every client. (b) is cleaner and larger. Wait for my go.
- Update the page descriptions that say "uses the Combat switch" (`combat.lua` ~46 to 52).
- Part A can ship first. Until Part D lands, Era's Music uses the Combat switch like Mists.

### Where the code is today
- The live nav buttons are `CreateSquareButton` (`core/interface/options/tabs-navigation.lua` ~54) and `BLU.CreateTabButton` (~164). That file loads after `tabs.lua` on every flavor, so it overrides the older `BLU.CreateTabButton` in `tabs.lua` (~362 to 545), which is dead code. Edit the live one. Mention the dead copy in your report and do not delete it unasked.
- The button comes from the framework (`RGXFramework:GetUI():CreateButton`). It already registers both mouse buttons, and its callback receives `(self, mouseButton)`. `btn:SetTooltip(title, body)` only stores the strings (`libraries/ui/controls.lua` ~1233, `libraries/design/design.lua` ~1241), so calling it again changes the tooltip. Confirm that an open tooltip refreshes. If it does not, that is a Framework work item, not a BLU workaround.
- All painting is `PaintNavigation` (`tabs-navigation.lua` ~25): active, hover, normal. It never touches `button.icon` today, so the OFF state must set icon desaturation and alpha there, and every other state must reset them. Add the OFF state there. The dim values come from the earlier unfinished-tab style (`tabs.lua` ~479): fill 0.05, 0.06, 0.08 at alpha 0.55; text 0.42, 0.48, 0.52; border 0.10, 0.14, 0.18; icon desaturated at alpha 0.45. Earlier versions did this with `icon:SetDesaturated(true)`. Confirm on Era and Anniversary that it renders, and if it does not, fall back to a gray vertex color and report it. The icon paths are in `OPTION_ICONS` (`tabs.lua` ~15), with per-client overrides in `catalog.optionIcons`.
- **Do not use `button:Disable()`.** A disabled button receives no clicks, including the right click that turns it back on. (`main.lua` ~289 still calls it for `greyed` tabs, though no current tab list sets `greyed` or `placeholder`.) Ignore the left click inside the click handler instead.
- The switch lives in `BLU.CreatePageHeader` (`tabs.lua` ~59 to 160), configured per page through `module`, `loadName` and `legacyToggle`. Callers: `sound_panel.lua` ~917 (event pages), `combat.lua` ~1009 and ~1101, `professions.lua`, `hardcore.lua` and `tabs-classic.lua` ~21. No caller uses `opts.onToggle`.
- There are two paths. Forever uses catalog sections: `BLU:IsSectionEnabled` and `BLU:SetSectionEnabled`, which end in `BLU:ReconcileSections()` (`core/systems/loader.lua` ~116 to 139). Retail and Classic use the legacy path: `db.modules[...]`, `BLU:LoadModule` and `BLU:UnloadModule`, plus `legacyToggle`.
- `panel:SelectTab` (`main.lua` ~341) is called from the nav click (`tabs-navigation.lua` ~171 and ~175), from the first open (`main.lua` ~365) and after every rebuild (`RebuildOptionsBody`, `main.lua` ~402, which re-selects the last tab).
- A tab spec's `feature` equals the Forever section key. For the legacy path the key comes from `EVENT_MODULE_MAP` (`sound_panel.lua` ~14) and `BLU.ModuleLegacyToggles` (`core.lua` ~91). Prey and the unfinished Loot need new keys.

### Do
1. Move the switch logic out of the page header into one shared pair of functions, enabled-state and set-state, used by both paths and keyed by the tab. The old header handler is the spec: keep its semantics exactly. Page build functions and nav buttons read the same mapping table so they cannot drift. The mapping must not depend on a page having been opened.
2. In the live button callback: right click on a feature button toggles, left click opens only while ON, and right click on Sounds keeps its menu.
3. Guard `panel:SelectTab` as described above.
4. Repaint every button and refresh its tooltip after a toggle and after anything that changes switches elsewhere: profile change, reset, copy, import and the slash commands.
5. Remove the header switch, its status text and `opts.onToggle`.
6. Part B's rule holds through this path: turning a section OFF hides and stops its visuals and listeners.
7. Give Bosses and Music their own switches on every client as described above.

### Tests
- A new test through the real startup path, run over every flavor's tab list (Forever and a legacy catalog at least), asserting that:
  - right click flips the saved flag and starts or stops the running resources (model it on `forever-section-lifecycle-test.lua`)
  - left click opens the page only while ON, and an OFF button's left click changes nothing
  - after a right click enables it, left click opens the page
  - turning OFF the open page's section by right click, profile change or import lands on General, and `SelectTab` refuses an OFF tab
  - an OFF button is still mouse-enabled
  - the OFF paint and the tooltip strings are identical on every client, and the tooltip changes after a toggle
  - the icon is desaturated and dimmed while OFF and fully restored after turning ON
  - management buttons ignore right click, and Sounds keeps its menu
  - Combat OFF with Music ON still plays music, and an OFF family registers no events or timers
  - no page header builds a switch frame
- Two existing tests drive the old switch and must move to the new path with the same checks: `forever-section-lifecycle-test.lua` ~404 to 407 (calls `header.toggle.scripts.OnClick()`) and `channel-volume-layout-test.lua` ~55 (a source-text check for `toggle:SetAllPoints(switchFrame)`). List both in your report.
- Add the new test to `.gitlab-ci.yml`.
- In game, on every client: right click each feature button twice and confirm sounds and music stop and start without a reload, the tooltip text, the grey look, that an OFF button will not open, that an ON button opens, that the state survives `/reload`, and that switching profiles updates the buttons.

### Release note
The switch moving is a visible change. Part C's notes for v10 must say that sections are now turned on and off by right-clicking their button, and that an OFF button must be turned on before its page opens.

---

## Part B: WoW Forever sound and visual cards

### Goal
Every event card gets a **Sound** side and a **Visual** side, switched by tabs on its left edge. Add a Textures library, a visual editor, a My Spells sub-page, and move Debug into the header.

Gate all of it behind a Forever catalog flag (for example `BLU.Catalog.visuals`, set only in `core/catalogs/forever.lua`). With the flag unset, Retail and Classic must look and behave exactly as today.

### Rules for every Part B phase
- Do not resize the options panel (it sits inside the game's Settings window), the navigation button columns and rows, or the card height, width and spacing.
- Keep existing saved keys and sound selections.
- A section that is OFF, or a disabled addon, adds no events, timers or visible frames.
- Square corners and current colors.
- WoW Forever only. The card builders, registry and Combat module are shared with Retail and Classic, so gate every new control, event and listener behind a Forever catalog flag (for example `BLU.Catalog.visuals`, set only in `core/catalogs/forever.lua`). With the flag unset, Retail and Classic must look and behave exactly as today, and a test must prove it.

Stop after each phase and give me an in-game checklist.

---

### B0: check in game, build nothing
Give me small test snippets, then record the results.

1. Is my own spell ID readable on `UNIT_SPELLCAST_SUCCEEDED`, both in and out of combat?
   ```
   /run local f=CreateFrame("Frame") f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player") f:SetScript("OnEvent",function(_,_,_,_,i) print(issecretvalue and issecretvalue(i) and "secret" or i) end)
   ```
2. Can an addon call `C_UnitAuras.AddAuraSound` for a buff on `player`? Does it play in combat? Does `C_UnitAuras.RemoveAuraSound(id)` stop it? The Warcraft wiki lists both for Forever 1.60.1 and marks them restricted.
3. Does a PNG or TGA in `Interface\AddOns\BLU_Textures\` load after `/reload`? What happens when the file is missing?
4. Does the FlipBook animation type work?
5. Do spells have ranks with separate IDs?

### B1: Debug button and left list
- Add a small **Debug** button beside the version number. It opens the existing Debug panel and is highlighted while open.
- In the left list, **Textures** takes Debug's place so the list stays General, Profiles, Sounds, Textures. Keep Textures greyed until B2 (`tabs.lua` already has `placeholder` and `greyed`). Tabs are selected by index (`core/interface/options/main.lua` `SelectTab` ~342 and `_activeTab`; the management list is in `tabs.lua` ~565, with Debug at ~568, and `tabs-forever.lua` builds on it), so check nothing depends on positions. `sounds.lua` ~115 finds the Sounds tab by name.
- On a category page, highlight only that category button. Sounds and Textures light only on their own pages. **This replaces my earlier instruction that category buttons belong to Sounds.**

### B2: Textures library (screen 5)
- Turn on the **Textures** button.
- Mirror the Sounds page (`core/interface/options/sounds.lua`, `core/sounds/usersounds.lua`).
- Packs: **Game icons** (a spell icon chosen by spell ID), **Your textures**, **BLU built-in**. Leave built-in empty until I supply art. Do not download or generate third-party art. No SharedMedia section: it has no category for animation images.
- Custom textures: list, Add Custom Texture, Test, Remove, loaded count.
- Add dialog: filename in `BLU_Textures` or a full `Interface\AddOns\...` path. Accept `.png`, `.tga`, `.blp`, `.jpg` with the extension included. Require power-of-two dimensions in the help text. Optional spritesheet rows and columns, stored with the texture.
- Store in `db.userCustomTextures`, per profile, like `db.userCustomSounds`.

### B3: cards and playback (screens 1 and 2)

#### Layout
- A strip on the card's left edge holds two stacked tabs, each half the card height: speaker = Sound, picture = Visual.
- Two-column cards: icons only, strip about 9% of card width, tooltips "Sound" and "Visual".
- Single-column cards: strip about 12% of card width, icon plus word.
- Selected tab: filled, with a cyan left edge. An unselected tab's icon turns cyan when that side has something set.
- **Sound side:** today's controls (dropdown, volume where available, Test), shifted right.
- **Visual side:** texture dropdown, animation dropdown, Edit, Test. Show Edit only when a texture is set. If the four do not fit on a two-column card, drop the animation dropdown; the editor has it.
- Remove the word "Sound" from card titles. Check the longest title still fits.
- The open tab is not saved. Cards open on Sound.
- The combat music card gets no strip.

There are two card builders: `CreateSoundDropdown` (`sound_panel.lua` ~41; event pages, Hardcore, Professions, Housing) and `CreateCombatRow` (`combat.lua` ~844). Build the strip and visual controls once and use them from both. Subtract the strip from the dropdown width formula in `CreateCombatRow`. v9.0.2 moved card backdrops and borders onto a shared backdrop helper: use it for the strip. Check `sound-card-layout-test`, `slider-layout-test` and `sound-layout-test`.

#### Data
- Category cards: `db.visuals[key]`, using the same key as `db.selectedSounds`.
- Combat cards: `db.combat.visuals[triggerId]`.
- Fields: `texture`, `animation`, `size`, `duration`, `opacity`, `speed`, `color`, `x`, `y`, `onTop`, `shown`. No entry means no visual.
- Profile copy, export, import, reset and presets must handle visuals and custom textures.

#### Playback
**Visuals must not hang off the sound path.** Sound playback returns early when the card is "None", muted in combat or instances, or on cooldown.

- Category events: call the visual from `BLU:PlayCategorySound` (`core/systems/registry.lua` ~683; `SoundRegistry:PlayCategorySound` at ~539 does the mute and module checks) before it hands off to the registry. Give it its own addon-enabled and section-enabled checks (`moduleCategoryMap` is in that file) and its own per-key cooldown.
- Combat events skip that function. Add the call in `CombatModule:PlayTrigger` (`modules/Combat/Combat.lua` ~106), after `CanPlayTrigger` and before the "None" check.
- Search for any other playback path and report it.
- Mute in combat and mute in instances affect sound only.
- Create visual frames on first use and reuse them. They never capture the mouse. No `OnUpdate` or timer while idle. Use `RGX:After` for timers.
- Hide and stop visuals on section OFF, `/blu disable` and profile change.

### B4: visual editor (screen 4)
- Opens from **Edit** in place of the cards. Navigation stays. **Back** returns to the same page and sub-page.
- Controls: Show visual, preview, texture and Add new, animation (Fade, Pop, Pulse, Slide, Spin, Sheet), size, duration, opacity, speed, tint, draw above other windows, X and Y.
- Sheet is available only when the texture has rows and columns. Use FlipBook if B0 shows it works; otherwise step texture coordinates only while the visual is playing.
- **Move on screen:** hide the Settings window, show a draggable box with Save and Cancel, then reopen.
- Preview draws above the Settings window.
- **Apply to all in this tab** asks for confirmation first.
- **Remove visual** deletes that card's entry.

### B5: My Spells (screen 3)
- A fifth sub-page under Combat, controlled by the Combat ON switch.
- Add card: spell ID, resolved name and icon, trigger (When I cast it, Buff gained, Buff faded), All ranks (only if B0 shows ranks), Add.
- Unknown ID: say so. Same ID with the same trigger: block it and say why.
- Spell cards use the same side tabs. My Spells is the fifth Combat segment, so it must fit on the one-row bar from Part A2. Title line: icon, name (truncated if long), ID, trigger label, remove.
- Spell cards scroll under the add card. Only about two rows fit without scrolling.
- Store in `db.combat.spells`: `id`, `trigger`, `allRanks`, `sound`, `volume`, `visual`.

**Cast trigger**
- Listen with `RGX:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", handler, id)`.
- Unregister with `RGX:UnregisterUnitEvent` when Combat is OFF, the addon is disabled, or no cast cards exist.
- Check `RGX.API.CanAccessValue(spellID)` before comparing, indexing or printing it.

**Buff triggers: build only what B0 allows**
- If only the aura sound API works: sound only. Disable the Visual tab with a tooltip saying why. Offer only sounds that have a file path or file ID, not SoundKit entries.
- Register when Combat turns ON. Remove on OFF, card removal and profile change.
- RGX-Framework has no wrapper for this and `AGENTS.md` forbids raw aura plumbing. Propose the framework addition and wait for approval.
- If neither works, hide those two triggers and tell me.

---

### Part B is done when
- Existing tests pass, apart from failures you recorded before starting.
- New tests, going through real startup paths, show:
  - a visual fires when the card's sound is "None"
  - no visual fires with the section OFF or the addon disabled
  - card height and width are unchanged
  - the spell listener exists only when needed
  - duplicate spell cards are blocked
  - profile copy, export and import keep visuals, textures and spells
  - with the Forever flag unset, Retail and Classic cards, navigation and playback are unchanged

### Report separately, do not fix without asking
- Combat triggers appear to ignore **Mute in instances** and **Mute in combat** today: those checks are only in `Registry:PlayCategorySound`, and combat triggers call `registry:PlaySound` directly. Confirm in game.
- Rows that likely cannot fire on Forever: party, raid and other player deaths, Critical Hit and Your Critical Heals (no combat log), and possibly Low Resource and Resource Capped (secret power).
- Two switch bugs I saw before v9.0.0: a section that is OFF at login did nothing when switched ON until reload, and a profile change did not apply that profile's switches. The v9.0.0 notes say login, switches and profile changes now reconcile real resources (`ReconcileSections`). Confirm in game that both are fixed. If either still reproduces, tell me before B3, because the new visuals and listeners depend on it.

---

## Part C: release metadata for v10.0.0
Prepare it, and wait for my approval before any tag or release.
- `BLU.toc` `## Version`, the `version =` fallback in `core/core.lua`, the first section of `docs/CHANGES.md`, a new `docs/changelogs/10.0.0.md` with user-facing notes, and the version assertion in `tests/version-consistency-test.lua`. It currently pins v9.0.7.
- Describe only what actually shipped in v10. If Part A or Part B is not merged, leave it out of the notes.
- Run all Lua tests, `luac5.1 -p` on every Lua file, `xmllint` on every manifest, and `node tools/consolidation/verify-flavors.mjs --strict`. Report the results.

## Report back
After each phase and part: files changed, tests run and results, what you skipped, and an in-game checklist for me. At the end, one list of everything that still needs a live check on Retail, Forever, Era, Anniversary and Mists.
