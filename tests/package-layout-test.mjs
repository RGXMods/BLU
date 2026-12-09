#!/usr/bin/env node
// v9.1.0 ships one archive for every supported client. These are the exact
// TOC suffixes the clients understand (Wowpedia TOC format, multiple flavors):
// _Vanilla, _TBC, _Mists and the Forever client's _Forever suffix.
import assert from "node:assert/strict";
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join, resolve } from "node:path";

const root = resolve(new URL("..", import.meta.url).pathname);
const expected = new Map([
  ["BLU.toc", { interface: "120107", manifest: "BLU.xml", catalog: "core/catalogs/retail.lua" }],
  ["BLU_Forever.toc", { interface: "16001", manifest: "BLU_Forever.xml", catalog: "core/catalogs/forever.lua" }],
  ["BLU_Vanilla.toc", { interface: "11509", manifest: "BLU_Classic.xml", catalog: "core/catalogs/classic.lua" }],
  ["BLU_TBC.toc", { interface: "20506", manifest: "BLU_Classic.xml", catalog: "core/catalogs/classic.lua" }],
  ["BLU_Mists.toc", { interface: "50504", manifest: "BLU_Classic.xml", catalog: "core/catalogs/classic.lua" }],
]);

const tocs = readdirSync(root).filter((name) => name.endsWith(".toc") && name.startsWith("BLU")).sort();
assert.deepEqual(tocs, [...expected.keys()].sort(),
  "the package must contain exactly the five supported client TOCs");

function field(text, name) {
  return text.match(new RegExp(`^## ${name}:\\s*(.*)$`, "m"))?.[1]?.trim();
}

const versions = new Set();
const curseIds = new Set();
const wagoIds = new Set();
for (const [name, spec] of expected) {
  const text = readFileSync(join(root, name), "utf8");
  assert.equal(field(text, "Interface"), spec.interface, `${name} interface`);
  const fileLines = text.split(/\r?\n/).map((line) => line.trim())
    .filter((line) => line && !line.startsWith("#"));
  assert.deepEqual(fileLines, [spec.manifest], `${name} loads only its flavor manifest`);
  assert.ok(existsSync(join(root, spec.manifest)), `${name} manifest exists`);
  const manifest = readFileSync(join(root, spec.manifest), "utf8");
  assert.ok(manifest.includes(`<Script file="${spec.catalog}"/>`),
    `${name} manifest loads ${spec.catalog}`);
  assert.ok(existsSync(join(root, spec.catalog)), `${name} catalog exists`);
  versions.add(field(text, "Version"));
  curseIds.add(field(text, "X-Curse-Project-ID"));
  wagoIds.add(field(text, "X-Wago-ID"));
}

assert.equal(versions.size, 1, "every TOC shares one version");
assert.equal(curseIds.size, 1, "every TOC points at the one CurseForge project");
assert.equal(wagoIds.size, 1, "every TOC tracks the one Wago listing");
assert.ok(!existsSync(join(root, "BLU_Classic.toc")),
  "_Classic is a legacy suffix and would not cover TBC or Mists");

const ever = readFileSync(join(root, "BLU_Forever.toc"), "utf8");
assert.equal(field(ever, "SavedVariables"), "BLUDB, BLUForeverDB",
  "Forever must load the legacy global so unattended import can see it");
for (const name of ["BLU_Vanilla.toc", "BLU_TBC.toc", "BLU_Mists.toc"]) {
  const text = readFileSync(join(root, name), "utf8");
  assert.equal(field(text, "SavedVariables"), "BLUDB, BLUClassicDB",
    `${name} must load the legacy global so unattended import can see it`);
}
assert.equal(field(readFileSync(join(root, "BLU.toc"), "utf8"), "SavedVariables"), "BLUDB",
  "Retail has no legacy global to load");

console.log("PACKAGE LAYOUT OK (5 TOCs, 3 manifests, 3 catalogs, 1 project, 1 Wago listing)");
