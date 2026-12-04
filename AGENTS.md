# BLU

## Repository Workflow

- The GitLab project under `rgxmods/warcraft` is authoritative. Normal work belongs on task branches and must merge through GitLab merge requests, never directly to the default branch.
- Shared CI is included from `rgxmods/warcraft/RGX-Framework` at `/.gitlab/ci/addon.yml`; validation must pass before publishing to the GitHub mirror.
- The GitHub `RGXMods` repository is downstream distribution, not development authority.
- Keep GitLab and GitHub release tags identical, and use protected GitLab release tags.
- Operator directive 2026-10-27: the Hermes workforce is excluded from this repository entirely. No workforce role implements, reviews, gates, merges, or releases here; all work and merges are operator-owned.
- Preserve any existing working Wago connection and ID exactly. Never create a new Wago connection without explicit user direction.
- Publishing integrations prohibited by the shared validation policy are retired and must not be restored.
- The root `README.md` must remain detailed and project-specific. Narrow distribution edits must not replace or truncate installation, features, compatibility, usage, media, or support content.
- Verify relative README assets. Do not overwrite newer compatibility facts with stale monorepo or history text.

## Canonical Repository Authority

- `rgxmods/warcraft/BLU` is the only active development repository for Retail, WoW Forever, Classic Era, Anniversary, and Mists Classic. Track every client-specific bug, feature, research item, MR, validation result, and release here.
- Development in `rgxmods/warcraft/BLU_Forever` and `rgxmods/warcraft/BLU_Classic` is halted by operator directive. Do not create new issues, task branches, implementation MRs, version bumps, tags, or releases in those repositories. Move each outstanding outcome to a canonical BLU work item before closing its legacy issue.
- Preserve legacy repositories, commits, tags, releases, and SavedVariables as read-only historical and migration evidence. Do not archive or delete them without a separate explicit operator decision.
- Build every client package from this repository. `tools/consolidation/flavors.json` maps each flavor to its catalog, manifest, interface target, distribution identity, and legacy settings source. Never resume development by copying a legacy fork over the shared runtime.

## Building With RGX-Framework

- Contract first: build addon behavior from the declarative `RGXAddon(name, opts)` table using only keys the framework ships today. Read `docs/DECLARATIVE-API.md` in `rgxmods/warcraft/RGX-Framework` before writing code; tier 4 keys are future targets, not runtime features. Use `onInit` and addon-scoped methods only where the shipped declarative surface genuinely cannot express the behavior.
- MCP tool loop: before writing UI, timer, event, aura, or slash code, run the rgx-framework MCP tools in order: `rgx_get_contract` -> `rgx_generate_addon` -> `rgx_validate_addon` -> `rgx_audit_lua`. Compare generated Lua with existing integration, validate the actual opts table, and audit every changed Lua file. Never hand-roll what the framework ships.
- Prefer framework subsystems over raw WoW API: timers and repeating schedules, event registration, slash commands, minimap button, saved-settings database, aura watching, UI controls and dropdowns, colors, fonts, theming, tooltips, and sound.
- Forbidden patterns that fail `rgx_audit_lua`: raw `C_Timer`, manual event frames, `SLASH_` globals, unguarded `SetAttribute`, raw aura plumbing, and raw hook reassignment. Replace them with framework-managed equivalents; migrate existing compatibility paths deliberately instead of silently breaking them.
- Validation: Lua 5.1 (`luac5.1 -p`) and XML (`xmllint`) must pass through the shared CI include before every MR, and the root README stays nonempty and substantive.
- Dependencies: keep `## RequiredDeps: RGX-Framework` and any `## X-RGX-Framework-MinVersion` accurate against the framework version line, and match the TOC SavedVariables name (`BLUDB`) with the declarative `dbName`.
- Repo facts: every supported client uses the `BLU` folder, `BLUDB`, `/blu` for its options panel, and `/blu icon on|off` for the minimap button. `BLU.toc` owns the shared `vX.Y.Z` version and Retail metadata; the flavor contract owns target-specific metadata. `BLU.xml` is the Retail load manifest, while `tools/consolidation/flavors/*/BLU.xml` owns Forever and Classic load order. `core/core.lua` carries a version fallback that bumps with the TOC. Recheck facts in the TOC, flavor contract, and README when they change.

## Module Ownership

- RGX-Framework owns reusable game-event detection, state snapshots, callback dispatch, subscriptions, compatibility adapters, and resource lifecycle. BLU owns sound-category definitions, profile settings, playback policy, cooldowns, and options presentation.
- A BLU module and a Framework module with the same domain name are not automatically duplicates. A thin BLU consumer adapter such as `modules/Profession/Profession.lua` must remain when it maps Framework callbacks to BLU behavior; do not move BLU sound policy into the Framework.
- Do not add or retain consumer-owned event parsing, caches, or watcher lifecycle where a shipped Framework callback provides the same mechanic. Migrate duplicated mechanics to the Framework owner through a reviewed task with regression coverage; do not delete the consumer's sound/UI adapter with them.
- A Framework capability gap needs a Framework work item with concrete consumers and acceptance coverage. Do not route around it with a second BLU implementation.
- Flavor availability is declarative. The presence of a module file does not prove that every package loads or supports it. Profession currently ships only in the Forever manifest/catalog; expanding it requires source-pinned client evidence, catalog/manifest/options changes, and client-specific validation tracked in canonical BLU.

## Keeping Interface Versions Current

- Ground truth is the game client's own `.build.info` in the WoW installation root: one pipe-delimited row per installed product; the Product column names the flavor and the Version column gives `major.minor.patch.build`. Read it immediately before changing a TOC or releasing.
- Derive `## Interface:` as `major * 10000 + minor * 100 + patch` (verified: `1.60.1` -> `16001`, `1.15.9` -> `11509`, `2.5.6` -> `20506`, `5.5.4` -> `50504`; Retail `12.1.0` -> `120100`). Update the applicable interface value in `tools/consolidation/flavors.json`; the Classic target uses a comma-separated list. Verify the generated TOC for each package instead of assuming the root Retail TOC serves every client.
- Online cross-checks for builds not installed locally: the wago.tools build pages and versions.wowtools.io. Verify a feed is reachable at runtime before trusting it; if it is unreachable, the installed client's `.build.info` is authoritative and an uninstalled flavor's live version is never guessed.
- A stale `## Interface:` value is a bug: fix it in a task-branch MR with green shared validation before any release.
- Release through GitLab MR and green shared validation, then patch-bump through the same discipline and create a protected GitLab release tag matching the TOC version. Verify the identical tag on the downstream `RGXMods/BLU` mirror before reporting distribution pickup.

## WoW Skills And API Evidence

- Before addon design, client detection, compatibility changes, or WoW API lookups, use `wow-client-targets` first, then `wow-api-index`, then the domain skill identified by the index. For addon architecture or porting, also use `wow-addon-development`; for TOC and load-order work, use `wow-addon-structure`.
- The canonical packs live in `rgxmods/warcraft/RGX-Framework/skills/`. `skills/README.md` owns the pack inventory and coverage gaps. If the harness exposes skill IDs, load them with its skill mechanism; otherwise read that pack's `SKILL.md` and `references/` directly as plain Markdown from a matching Framework source checkout. Harness installation is optional, and the packs' absence from a BLU checkout or player package is not a reason to skip them.
- Skills provide routing and guidance, never API evidence. Follow the WoW API Reference process in `rgxmods/warcraft/RGX-Framework/docs/MAINTAINER-CONTRACT.md` and use the Framework source checkout's `.reference/wow-api-dump/` for discovery plus `.reference/wow-ui-source/` for shipped-source confirmation.
- Before compatibility changes, run `node tools/reference/check-freshness.mjs` from the Framework source checkout. If references are stale or unavailable, follow that contract's sync/failure process and report the blocker rather than guessing.
- Cite every runtime-driving API, event, or payload claim with flavor, client build, upstream ref/commit, and `file:line`. A missing symbol is unknown until the relevant loaded source and client evidence resolve it. Say so when a statement comes from memory.

## Working Rules

- **Batch the reads.** Before changing anything, list every file needed and read them in one pass. Make all edits after that, then run the tests once.
- **Ask one question instead of guessing.** If the request is ambiguous, ask before editing. Do not rewrite files for an interpretation you invented.
- **Use a defined failure path.** If a command fails, try the one documented fallback. If that also fails, report the exact error and stop. Do not improvise a new recovery.
- **Code wins over docs.** When documentation and code disagree, follow the existing code and list every inconsistency in the final reply.
- **Never weaken tests.** Do not edit, delete, or weaken an existing assertion to make a change pass. Fix the code, or stop and ask.
- **Stay in scope.** Suggest improvements in the reply. Do not implement them unless asked.
- **Report what was not tested.** End each task by stating which checks ran and which did not.
- **Own mistakes without apologizing.** State what went wrong, correct it, and name the cause. Edit instruction files only when the maintainer asks.
- **One fact, one owner file.** Update the existing owner or link to it. Do not create new Markdown files unless asked.
- **Cite WoW API claims.** Use the evidence process above; never treat a skill, mock, or source-name match as live-client proof.

Code search: if `graphify-out/graph.json` exists, run `graphify query "<question>"` before grepping. Otherwise use targeted source lookup; build the graph with `graphify update .` when repeated relationship analysis justifies it. `graphify-out/` is gitignored.

## Agent directive surface

Before changing addon behavior or preparing a release, follow
[docs/AGENT-DIRECTIVES.md](docs/AGENT-DIRECTIVES.md) for the framework contract,
ordered MCP authoring loop, raw-WoW audit rules, and validation-to-mirror flow.
