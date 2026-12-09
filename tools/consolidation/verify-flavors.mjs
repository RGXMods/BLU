#!/usr/bin/env node
// Validates the one-package / three-manifest flavor contract.
// node tools/consolidation/verify-flavors.mjs [--strict]
//
// v9.1.0 ships one archive. The client picks BLU.toc, BLU_Forever.toc,
// BLU_Vanilla.toc, BLU_TBC.toc or BLU_Mists.toc, and each TOC loads exactly
// one manifest and catalog. This script proves that graph before packaging.
import assert from "node:assert/strict";
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join, relative, resolve } from "node:path";
import { execFileSync } from "node:child_process";

const root = resolve(new URL("../..", import.meta.url).pathname);
const strict = process.argv.includes("--strict");
const contract = JSON.parse(readFileSync(join(root, "tools/consolidation/flavors.json"), "utf8"));
const coreText = readFileSync(join(root, "core/core.lua"), "utf8");

const failures = [];
const notes = [];
function fail(message) { failures.push(message); }
function note(message) { notes.push(message); }
function exists(path) { return existsSync(join(root, path)); }
function read(path) { return readFileSync(join(root, path), "utf8"); }

function tocField(text, name) {
  return text.match(new RegExp(`^## ${name}:\\s*(.*)$`, "m"))?.[1]?.trim();
}

function tocFiles(text) {
  return text.split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line && !line.startsWith("#") && !line.startsWith("##"));
}

function splitList(value) {
  return (value ?? "").split(",").map((entry) => entry.trim()).filter(Boolean);
}

function walk(dir) {
  const out = [];
  for (const entry of readdirSync(join(root, dir))) {
    const path = join(dir, entry);
    if (statSync(join(root, path)).isDirectory()) out.push(...walk(path));
    else if (entry.endsWith(".lua")) out.push(path);
  }
  return out;
}

// Module ids are the registrations the loaders can actually find at runtime.
const registeredModules = new Set();
for (const file of walk("modules")) {
  const text = read(file);
  for (const match of text.matchAll(/BLU\.Modules\[\s*["']([^"']+)["']\s*\]/g)) registeredModules.add(match[1]);
  for (const match of text.matchAll(/RegisterModule\([^,]+,\s*["']([^"']+)["']/g)) registeredModules.add(match[1]);
}

function quotedList(source, key) {
  const matches = [...source.matchAll(new RegExp(`\\b${key}\\s*=\\s*\\{([^}]*)\\}`, "g"))];
  for (const match of matches) {
    const values = [...match[1].matchAll(/["']([^"']+)["']/g)].map((entry) => entry[1]);
    if (values.length > 0) return values;
  }
  return [];
}

function quotedValues(source, key) {
  const matches = [...source.matchAll(new RegExp(`\\b${key}\\s*=\\s*\\{([^}]*)\\}`, "g"))];
  for (const match of matches) {
    const values = [...match[1].matchAll(/["'][^"']+["']\s*=\s*["']([^"']+)["']/g)].map((entry) => entry[1]);
    if (values.length > 0) return values;
  }
  return [];
}

// Forever derives its compatibility maps from its section declarations. Inspect
// the executed catalog, not a quoted-list regex that cannot see projections.
function sectionProjection(path) {
  const output = execFileSync("lua5.1", ["-"], {
    cwd: root, encoding: "utf8",
    input: `
      BLU = {}
      assert(loadfile(${JSON.stringify(path)}))("BLU")
      local c = BLU.Catalog
      for _, key in ipairs({"defaultSounds", "categoryModules", "moduleAliases", "modules", "legacySavedVariables", "legacyProfileSuffix"}) do
        assert(c[key] ~= nil, "missing catalog field: " .. key)
      end
      local seen = {}
      for _, s in ipairs(c.sections) do
        assert(not seen[s.key], "duplicate section: " .. s.key)
        seen[s.key] = true
        assert(c.sectionByKey[s.key] == s and c.panelModules[s.key] == (s.controller or s.module))
      end
      for _, name in ipairs(c.modules) do print("module\\t" .. name) end
      for category, owner in pairs(c.categoryModules) do
        assert(c.sectionByAlias[category] == c.sectionByKey[owner], "category ownership diverged: " .. category)
        print("category\\t" .. (c.moduleAliases[owner] or owner))
      end
    `,
  });
  const result = { module: [], category: [] };
  for (const line of output.trim().split("\n")) {
    const [kind, value] = line.split("\t");
    if (!result[kind] || !value) throw new Error(`Invalid catalog projection: ${line}`);
    result[kind].push(value);
  }
  return result;
}

const canonical = contract.canonical;
const canonicalTocPath = "BLU.toc";
assert(exists(canonicalTocPath), "BLU.toc is missing");
const canonicalToc = read(canonicalTocPath);
const canonicalVersion = tocField(canonicalToc, "Version");
const canonicalTitle = tocField(canonicalToc, "Title");
const canonicalNotes = tocField(canonicalToc, "Notes");
const canonicalCurse = tocField(canonicalToc, "X-Curse-Project-ID");
const canonicalWago = tocField(canonicalToc, "X-Wago-ID");
assert(canonicalVersion, "BLU.toc is missing a Version");
assert(canonicalTitle && canonicalNotes, "BLU.toc must define the canonical player-facing identity");
assert(/^[1-9]\d*$/.test(canonicalCurse || ""), "BLU.toc is missing X-Curse-Project-ID");
assert(canonicalWago, "BLU.toc is missing X-Wago-ID");
if (!coreText.includes(`dbName  = "${canonical.database}"`)) {
  fail(`core/core.lua does not bind dbName to ${canonical.database}`);
}

// Every TOC in the archive must be one package: same version, same CurseForge
// project, same Wago listing. That is what makes one download track one listing.
const tocNames = readdirSync(root).filter((name) => /^BLU(?:_[A-Za-z0-9]+)?\.toc$/.test(name)).sort();
for (const name of tocNames) {
  const text = read(name);
  if (tocField(text, "Version") !== canonicalVersion) {
    fail(`${name}: Version ${tocField(text, "Version")} does not match ${canonicalVersion}`);
  }
  if (tocField(text, "X-Curse-Project-ID") !== canonicalCurse) {
    fail(`${name}: X-Curse-Project-ID does not match BLU.toc`);
  }
  if (tocField(text, "X-Wago-ID") !== canonicalWago) {
    fail(`${name}: X-Wago-ID ${tocField(text, "X-Wago-ID")} does not match ${canonicalWago}`);
  }
  if (tocField(text, "Title") !== canonicalTitle) {
    fail(`${name}: Title must match the canonical BLU title without a client suffix`);
  }
  if (tocField(text, "Notes") !== canonicalNotes) {
    fail(`${name}: Notes must match the canonical BLU description`);
  }
}

// A "_Classic" suffix is a legacy alias and does not cover TBC or Mists.
// Shipping it again would silently drop those clients onto the Retail manifest.
if (tocNames.includes("BLU_Classic.toc")) {
  fail("BLU_Classic.toc is not a modern suffix; use BLU_Vanilla.toc, BLU_TBC.toc and BLU_Mists.toc");
}

const legacyOwners = new Map();
const catalogOwners = new Map();
const manifestOwners = new Map();
let pending = 0;

for (const [flavor, spec] of Object.entries(contract.flavors)) {
  const missing = [];
  const problems = [];
  let catalogModules = [];

  if (!["ready", "pending-port"].includes(spec.status)) {
    problems.push(`unknown status "${spec.status}"`);
  }
  if (spec.dbName !== canonical.database) {
    problems.push(`dbName ${spec.dbName} must match the canonical ${canonical.database}`);
  }
  if (spec.wagoId !== canonicalWago) {
    problems.push(`wagoId ${spec.wagoId} must match the one package listing ${canonicalWago}`);
  }
  if (!/^\d+(,\d+)*$/.test(spec.interface)) {
    problems.push(`interface "${spec.interface}" is not a comma-separated build list`);
  }

  for (const name of spec.legacySavedVariables || []) {
    if (legacyOwners.has(name)) {
      problems.push(`legacy global ${name} is also claimed by ${legacyOwners.get(name)}`);
    } else {
      legacyOwners.set(name, flavor);
    }
    if (name === canonical.database) {
      problems.push(`legacy global ${name} collides with the canonical database`);
    }
  }

  const expectedSavedVariables = [spec.dbName, ...(spec.legacySavedVariables || [])];
  const tocSpecs = spec.tocs ? spec.tocs : [{ path: spec.toc, interface: spec.interface }];
  const declaredInterfaces = [];
  for (const tocSpec of tocSpecs) {
    if (!tocSpec.path) {
      problems.push("flavor has no TOC path");
      continue;
    }
    if (!exists(tocSpec.path)) {
      missing.push(tocSpec.path);
      continue;
    }
    const text = read(tocSpec.path);
    const fileLines = tocFiles(text);
    if (fileLines.length !== 1) {
      problems.push(`${tocSpec.path} must load exactly one manifest, found ${fileLines.length}`);
    } else if (fileLines[0] !== spec.manifest) {
      problems.push(`${tocSpec.path} loads ${fileLines[0]}, expected ${spec.manifest}`);
    }
    const interfaces = splitList(tocField(text, "Interface"));
    declaredInterfaces.push(...interfaces);
    if (tocSpec.interface && interfaces.join(",") !== tocSpec.interface) {
      problems.push(`${tocSpec.path} Interface ${interfaces.join(",")} does not match ${tocSpec.interface}`);
    }
    const saved = splitList(tocField(text, "SavedVariables"));
    if (saved.join(",") !== expectedSavedVariables.join(",")) {
      problems.push(`${tocSpec.path} SavedVariables ${saved.join(",")} does not match ${expectedSavedVariables.join(",")}`);
    }
  }
  if (declaredInterfaces.join(",") !== spec.interface) {
    problems.push(`TOC interfaces ${declaredInterfaces.join(",")} do not match contract ${spec.interface}`);
  }

  if (spec.catalog) {
    if (!exists(spec.catalog)) {
      missing.push(spec.catalog);
    } else {
      const catalog = read(spec.catalog);
      const target = catalog.match(/\btarget\s*=\s*["']([^"']+)["']/)?.[1];
      if (target !== flavor) {
        problems.push(`${spec.catalog} declares target ${target || "(none)"}, expected ${flavor}`);
      }
      for (const key of ["defaultSounds", "categoryModules", "moduleAliases", "modules", "legacySavedVariables"]) {
        if (!new RegExp(`\\b${key}\\s*=\\s*\\{`).test(catalog)) {
          problems.push(`${spec.catalog} is missing the ${key} table`);
        }
      }
      if (spec.legacyProfileSuffix) {
        const suffix = catalog.match(/\blegacyProfileSuffix\s*=\s*["']([^"']+)["']/)?.[1];
        if (suffix !== spec.legacyProfileSuffix) {
          problems.push(`${spec.catalog} legacyProfileSuffix ${suffix || "(none)"} does not match ${spec.legacyProfileSuffix}`);
        }
      }
      let projected;
      if (/\bsections\s*=\s*\{/.test(catalog)) {
        try { projected = sectionProjection(spec.catalog); }
        catch (error) { problems.push(`${spec.catalog} section projection failed: ${error.message}`); }
      }
      const modules = projected?.module || quotedList(catalog, "modules");
      catalogModules = modules;
      if (modules.length === 0) problems.push(`${spec.catalog} declares no modules`);
      for (const module of modules) {
        if (!registeredModules.has(module)) missing.push(`module registration: ${module}`);
      }
      const categories = projected?.category || quotedValues(catalog, "categoryModules");
      for (const module of categories) {
        if (!registeredModules.has(module) && !modules.includes(module)) {
          missing.push(`category module: ${module}`);
        }
      }
      const declaredLegacy = quotedList(catalog, "legacySavedVariables");
      for (const name of declaredLegacy) {
        if (!(spec.legacySavedVariables || []).includes(name)) {
          problems.push(`${spec.catalog} adopts ${name}, which the manifest does not declare`);
        }
      }
    }
  } else if (spec.status === "ready") {
    missing.push("catalog");
  }

  for (const path of spec.requiredFiles || []) {
    if (!exists(path)) missing.push(path);
  }

  if (spec.manifest) {
    if (!exists(spec.manifest)) {
      missing.push(spec.manifest);
    } else {
      if (manifestOwners.has(spec.manifest)) {
        problems.push(`${spec.manifest} is also loaded by ${manifestOwners.get(spec.manifest)}`);
      } else {
        manifestOwners.set(spec.manifest, flavor);
      }
      if (spec.catalog) {
        if (catalogOwners.has(spec.catalog)) {
          problems.push(`${spec.catalog} is also loaded by ${catalogOwners.get(spec.catalog)}`);
        } else {
          catalogOwners.set(spec.catalog, flavor);
        }
        const xml = read(spec.manifest);
        if (!xml.includes(`<Script file="${spec.catalog}"/>`)) {
          problems.push(`${spec.manifest} does not load ${spec.catalog}`);
        }
        const manifestModules = new Set();
        for (const match of xml.matchAll(/<Script file="modules\/([^/]+)\//g)) {
          manifestModules.add(match[1].toLowerCase());
        }
        for (const module of catalogModules) {
          if (!manifestModules.has(module.toLowerCase())) {
            problems.push(`${spec.manifest} does not load catalog module ${module}`);
          }
        }
      }
    }
  }

  if (flavor === canonical.addon) {
    problems.push("a flavor cannot be named after the canonical addon");
  }

  if (flavor === "retail" && spec.status === "ready") {
    if (tocField(canonicalToc, "Interface") !== spec.interface) {
      problems.push(`BLU.toc Interface ${tocField(canonicalToc, "Interface")} does not match ${spec.interface}`);
    }
    if (!read(spec.manifest).includes('<Script file="core/systems/migration.lua"/>')) {
      problems.push("BLU.xml does not load the settings migration module");
    }
  }

  const uniqueMissing = [...new Set(missing)].sort();
  for (const problem of problems) fail(`${flavor}: ${problem}`);

  if (spec.status === "ready" && uniqueMissing.length > 0) {
    for (const path of uniqueMissing) fail(`${flavor}: ready flavor is missing ${path}`);
  } else if (spec.status === "pending-port") {
    pending += 1;
    if (uniqueMissing.length > 0) {
      note(`${flavor}: pending, ${uniqueMissing.length} item(s) left: ${uniqueMissing.join(", ")}`);
    } else {
      note(`${flavor}: pending, all declared inputs are present; flip status to ready after in-game validation`);
    }
  }
}

// One archive must carry every catalog and every manifest it declares.
for (const flavor of Object.keys(contract.flavors)) {
  if (!catalogOwners.has(contract.flavors[flavor].catalog)) {
    fail(`${flavor}: catalog is not reachable from any packaged TOC`);
  }
}
for (const name of tocNames) {
  const manifest = tocFiles(read(name))[0];
  if (manifest && !manifestOwners.has(manifest) && name !== "BLU.toc") {
    fail(`${name}: manifest ${manifest} is not owned by a flavor contract`);
  }
}

// The pinned-fork and per-flavor staging lanes are retired.
for (const path of [
  ".github/workflows/release-forever.yml",
  "tools/consolidation/stage-forever.mjs",
  "tools/consolidation/stage-flavor.mjs",
  "tools/consolidation/flavors",
]) {
  if (exists(path)) fail(`${path} still exists; the per-flavor staging lane is retired`);
}
if (exists(".github/workflows")) {
  for (const file of readdirSync(join(root, ".github/workflows"))) {
    const text = read(join(".github/workflows", file));
    if (/repository:\s*RGXMods\/BLU_Forever/.test(text)) {
      fail(`.github/workflows/${file} still builds from the pinned BLU_Forever fork`);
    }
  }
}

for (const message of notes) console.log(`NOTE ${message}`);
for (const message of failures) console.error(`FAIL ${message}`);

const summary = Object.entries(contract.flavors)
  .map(([flavor, spec]) => `${flavor}=${spec.status}`)
  .join(" ");
console.log(`Flavor contract: ${summary}; ${registeredModules.size} registered modules, ${tocNames.length} TOCs.`);

if (failures.length > 0) process.exit(1);
if (strict && pending > 0) {
  console.error(`FAIL strict mode: ${pending} flavor(s) still pending port`);
  process.exit(1);
}
if (pending > 0) console.log(`OK with ${pending} pending flavor port(s).`);
else console.log("OK: one package, every flavor ready.");
