import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  DISCORD_LIMITS,
  buildDiscordPayloads,
  embedCharacterCount,
  sendDiscordPayloads,
  splitChangelog,
} from "../tools/release/discord-notification.mjs";

const timestamp = "2026-12-07T02:34:52.000Z";

function assertPayloadLimits(payload) {
  assert.ok((payload.content?.length ?? 0) <= DISCORD_LIMITS.content);
  assert.ok(payload.embeds.length <= 10);
  let total = 0;
  for (const embed of payload.embeds) {
    assert.ok(embed.title.length <= DISCORD_LIMITS.embedTitle);
    assert.ok(embed.description.length > 0);
    assert.ok(embed.description.length <= DISCORD_LIMITS.embedDescription);
    assert.ok(embed.footer.text.length <= DISCORD_LIMITS.footerText);
    for (const field of embed.fields ?? []) {
      assert.ok(field.name.length <= DISCORD_LIMITS.fieldName);
      assert.ok(field.value.length <= DISCORD_LIMITS.fieldValue);
    }
    total += embedCharacterCount(embed);
  }
  assert.ok(total <= DISCORD_LIMITS.embedTotal, `embed total ${total} exceeds ${DISCORD_LIMITS.embedTotal}`);
}

// The reported v9.0.3 regression: no 980-character summary and no dropped prose.
const currentChangelog = readFileSync(new URL("../docs/changelogs/9.0.3.md", import.meta.url), "utf8");
assert.ok(currentChangelog.length > 980);
const currentPayloads = buildDiscordPayloads({
  changelog: currentChangelog,
  releaseType: "release",
  version: "v9.0.3",
  timestamp,
});
assert.equal(currentPayloads.length, 1);
assert.equal(currentPayloads[0].embeds[0].description, currentChangelog);
assert.ok(currentChangelog.includes("The old `BLU_Forever.lua`"));
assert.ok(currentPayloads[0].embeds[0].description.includes("its input and Add button stay usable"));
assert.ok(!currentPayloads[0].embeds[0].description.includes("on ..."));
assertPayloadLimits(currentPayloads[0]);

const firstFields = currentPayloads[0].embeds[0].fields;
assert.equal(firstFields[0].name, "Downloads");
assert.ok(firstFields[0].value.includes("[CurseForge](https://www.curseforge.com/wow/addons/betterlevelup)"));
assert.ok(firstFields[0].value.includes("[Wago](https://addons.wago.io/addons/blu)"));
assert.ok(firstFields[0].value.includes("[GitHub](https://github.com/RGXMods/BLU/releases/tag/v9.0.3)"));
assert.equal(currentPayloads[0].username, "BLU_Release");
assert.equal(currentPayloads[0].avatar_url, "https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/media/logo.png");
assert.equal(currentPayloads[0].embeds[0].footer.icon_url, "https://raw.githubusercontent.com/RGXMods/RGX-Framework/main/media/kiwi.gif");

// Long notes use continuation messages without losing bullets, headings,
// ordinary paragraphs, links, whitespace, or any other source content.
const links = [];
const longParts = ["# BLU v9.1.0\n\n", "Ordinary non-bullet release prose stays in the notification.\n\n"];
for (let index = 0; index < 24; index += 1) {
  const link = `[change ${index}](https://github.com/RGXMods/BLU/releases/tag/v9.1.0#change-${index})`;
  links.push(link);
  longParts.push(`- Change ${index}: ${"x".repeat(480)} ${link}\n\n`);
}
longParts.push("Final non-bullet compatibility paragraph.\n");
const longChangelog = longParts.join("");
const longPayloads = buildDiscordPayloads({
  changelog: longChangelog,
  releaseType: "release",
  version: "v9.1.0",
  timestamp,
});
assert.ok(longPayloads.length > 1);
assert.equal(longPayloads.map((payload) => payload.embeds[0].description).join(""), longChangelog);
for (const payload of longPayloads) assertPayloadLimits(payload);
for (const link of links) {
  assert.ok(longPayloads.some((payload) => payload.embeds[0].description.includes(link)), `split link: ${link}`);
}
assert.ok(longPayloads[1].embeds[0].title.includes("Changelog 2/"));
assert.equal(longPayloads[1].content, undefined);
assert.equal(longPayloads[1].embeds[0].fields, undefined);

// Boundary behavior is lossless even when no convenient whitespace exists.
for (const length of [4095, 4096, 4097, 8192, 9000]) {
  const source = "x".repeat(length);
  const chunks = splitChangelog(source);
  assert.equal(chunks.join(""), source);
  for (const chunk of chunks) assert.ok(chunk.length <= DISCORD_LIMITS.embedDescription);
}
const inlineLink = "[release](https://github.com/RGXMods/BLU/releases/tag/v9.0.3)";
const longLine = `${"a".repeat(4000)} ${inlineLink}${"b".repeat(100)}`;
const longLineChunks = splitChangelog(longLine);
assert.equal(longLineChunks.join(""), longLine);
assert.ok(longLineChunks.some((chunk) => chunk.includes(inlineLink)));

const emptyPayloads = buildDiscordPayloads({ changelog: "\n", releaseType: "release", version: "v9.1.0", timestamp });
assert.equal(emptyPayloads[0].embeds[0].description, "No changelog available.");

// Sending is sequential, and Discord API/HTTP errors fail the release step.
const successCalls = [];
await sendDiscordPayloads({
  webhook: "https://discord.invalid/webhook",
  payloads: longPayloads,
  fetchImpl: async (url, options) => {
    successCalls.push({ url, options });
    return { ok: true, status: 204, text: async () => "" };
  },
});
assert.equal(successCalls.length, longPayloads.length);
for (let index = 0; index < successCalls.length; index += 1) {
  assert.deepEqual(JSON.parse(successCalls[index].options.body), longPayloads[index]);
}

let failureCalls = 0;
await assert.rejects(
  sendDiscordPayloads({
    webhook: "https://discord.invalid/webhook",
    payloads: longPayloads,
    fetchImpl: async () => {
      failureCalls += 1;
      return { ok: false, status: 400, text: async () => "invalid embed" };
    },
  }),
  /Discord message 1\/\d+ failed \(HTTP 400\): invalid embed/,
);
assert.equal(failureCalls, 1);
await assert.rejects(
  sendDiscordPayloads({ webhook: "", payloads: currentPayloads, fetchImpl: async () => { throw new Error("must not fetch"); } }),
  /DISCORD_WEBHOOK is not set/,
);

console.log(`Discord notification tests passed (${longPayloads.length}-message long-changelog case).`);
