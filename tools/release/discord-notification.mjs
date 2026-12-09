#!/usr/bin/env node
// Sends the complete release changelog to Discord, splitting it across
// continuation messages instead of truncating it to one embed field.
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import process from "node:process";
import { pathToFileURL } from "node:url";

export const DISCORD_LIMITS = Object.freeze({
  content: 2000,
  embedTitle: 256,
  embedDescription: 4096,
  embedTotal: 6000,
  fieldName: 256,
  fieldValue: 1024,
  footerText: 2048,
});

const USERNAME = "BLU_Release";
// BLU's own branding. The webhook target is BLU_Release; using the
// Framework's logo/kiwi here made the message look like a Framework release.
const AVATAR_URL = "https://raw.githubusercontent.com/RGXMods/BLU/main/media/Textures/logo.png";
const FOOTER_ICON_URL = "https://raw.githubusercontent.com/RGXMods/BLU/main/media/Textures/logo.png";
const CURSEFORGE_URL = "https://www.curseforge.com/wow/addons/betterlevelup";
const WAGO_URL = "https://addons.wago.io/addons/blu";

function arg(name) {
  const index = process.argv.indexOf(`--${name}`);
  const value = index === -1 ? null : process.argv[index + 1];
  if (!value || value.startsWith("--")) throw new Error(`--${name} requires a value`);
  return value;
}

function presentation(releaseType, version) {
  const releaseUrl = `https://github.com/RGXMods/BLU/releases/tag/${version}`;
  switch (releaseType) {
    case "release":
      return {
        title: `RGX | Better Level-Up! ${version}`,
        color: 385018,
        footer: "RGX Mods • Stable Release",
        description: "A new stable release is live.",
        releaseUrl,
        downloads: `[CurseForge](${CURSEFORGE_URL}) • [Wago](${WAGO_URL}) • [GitHub](${releaseUrl})`,
        channel: "Release",
      };
    case "beta":
      return {
        title: `RGX | Better Level-Up! ${version} (Beta)`,
        color: 16744448,
        footer: "RGX Mods • Beta Build",
        description: "Beta build available for testing.",
        releaseUrl,
        downloads: `[CurseForge](${CURSEFORGE_URL}) • [GitHub](${releaseUrl})`,
        channel: "Beta",
      };
    case "alpha":
    case "alpha-branch":
      return {
        title: `RGX | Better Level-Up! ${version} (Alpha)`,
        color: 9109504,
        footer: "RGX Mods • Alpha Build",
        description: "Alpha build available for testing.",
        releaseUrl: "https://github.com/RGXMods/BLU/tree/alpha",
        downloads: "[GitHub Alpha Branch](https://github.com/RGXMods/BLU/tree/alpha)",
        channel: "Alpha",
      };
    case "dev":
      return {
        title: `RGX | Better Level-Up! ${version} (Dev)`,
        color: 3447003,
        footer: "RGX Mods • Dev Build",
        description: "Development build from the dev branch.",
        releaseUrl: "https://github.com/RGXMods/BLU/tree/dev",
        downloads: "[GitHub Dev Branch](https://github.com/RGXMods/BLU/tree/dev)",
        channel: "Dev",
      };
    default:
      return {
        title: `RGX | Better Level-Up! ${version}`,
        color: 10000000,
        footer: "RGX Mods",
        description: "Build completed.",
        releaseUrl: "https://github.com/RGXMods/BLU/releases",
        downloads: "[GitHub](https://github.com/RGXMods/BLU/releases)",
        channel: "Unknown",
      };
  }
}

// Split only at line/whitespace boundaries when possible. Delimiters stay in
// the chunks, so joining the result reproduces the source exactly.
export function splitChangelog(text, maxLength = DISCORD_LIMITS.embedDescription) {
  if (!Number.isInteger(maxLength) || maxLength < 1) throw new Error("maxLength must be positive");
  if (!text) return [];

  const chunks = [];
  let remaining = text;
  while (remaining.length > maxLength) {
    const window = remaining.slice(0, maxLength);
    let splitAt = window.lastIndexOf("\n");
    if (splitAt >= 0) splitAt += 1;
    if (splitAt <= 0) {
      splitAt = window.lastIndexOf(" ");
      if (splitAt >= 0) splitAt += 1;
    }
    if (splitAt <= 0 || !remaining.slice(0, splitAt).trim()) splitAt = maxLength;
    chunks.push(remaining.slice(0, splitAt));
    remaining = remaining.slice(splitAt);
  }
  if (remaining) chunks.push(remaining);
  return chunks;
}

export function embedCharacterCount(embed) {
  return (embed.title?.length ?? 0)
    + (embed.description?.length ?? 0)
    + (embed.footer?.text?.length ?? 0)
    + (embed.author?.name?.length ?? 0)
    + (embed.fields ?? []).reduce((total, field) => total + field.name.length + field.value.length, 0);
}

export function validateDiscordPayload(payload) {
  if ((payload.content?.length ?? 0) > DISCORD_LIMITS.content) throw new Error("Discord content is too long");
  if (!Array.isArray(payload.embeds) || payload.embeds.length < 1 || payload.embeds.length > 10) {
    throw new Error("Discord payload must contain between 1 and 10 embeds");
  }

  let total = 0;
  for (const embed of payload.embeds) {
    if ((embed.title?.length ?? 0) > DISCORD_LIMITS.embedTitle) throw new Error("Discord embed title is too long");
    if (!embed.description || embed.description.length > DISCORD_LIMITS.embedDescription) {
      throw new Error("Discord embed description is empty or too long");
    }
    if ((embed.footer?.text?.length ?? 0) > DISCORD_LIMITS.footerText) throw new Error("Discord footer is too long");
    for (const field of embed.fields ?? []) {
      if (field.name.length > DISCORD_LIMITS.fieldName) throw new Error("Discord field name is too long");
      if (field.value.length > DISCORD_LIMITS.fieldValue) throw new Error(`Discord field "${field.name}" is too long`);
    }
    total += embedCharacterCount(embed);
  }
  if (total > DISCORD_LIMITS.embedTotal) throw new Error("Discord embed total is too long");
}

export function buildDiscordPayloads({ changelog, releaseType, version, timestamp }) {
  const source = changelog.trim() ? changelog : "No changelog available.";
  const chunks = splitChangelog(source);
  const config = presentation(releaseType, version);

  return chunks.map((chunk, index) => {
    const continued = index > 0;
    const embed = {
      title: continued ? `${config.title} • Changelog ${index + 1}/${chunks.length}` : config.title,
      url: config.releaseUrl,
      description: chunk,
      color: config.color,
      footer: {
        text: continued ? `${config.footer} • ${index + 1}/${chunks.length}` : config.footer,
        icon_url: FOOTER_ICON_URL,
      },
      timestamp,
    };
    if (!continued) {
      embed.fields = [
        { name: "Downloads", value: config.downloads, inline: false },
        { name: "Channel", value: config.channel, inline: true },
      ];
    }

    const payload = {
      username: USERNAME,
      avatar_url: AVATAR_URL,
      embeds: [embed],
    };
    if (!continued) payload.content = config.description;
    validateDiscordPayload(payload);
    return payload;
  });
}

export async function sendDiscordPayloads({ webhook, payloads, fetchImpl = fetch }) {
  if (!webhook) throw new Error("DISCORD_WEBHOOK is not set");
  for (let index = 0; index < payloads.length; index += 1) {
    const response = await fetchImpl(webhook, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payloads[index]),
    });
    const body = await response.text();
    if (!response.ok) {
      const detail = body.trim() ? `: ${body.trim().slice(0, 500)}` : "";
      throw new Error(`Discord message ${index + 1}/${payloads.length} failed (HTTP ${response.status})${detail}`);
    }
  }
}

async function main() {
  try {
    const changelogFile = arg("changelog-file");
    const releaseType = arg("release-type");
    const version = arg("version");
    const timestamp = arg("timestamp");
    const changelog = readFileSync(changelogFile, "utf8");
    const payloads = buildDiscordPayloads({ changelog, releaseType, version, timestamp });
    await sendDiscordPayloads({ webhook: process.env.DISCORD_WEBHOOK, payloads });
    console.log(`DISCORD OK  ${version}: complete changelog sent in ${payloads.length} message(s)`);
  } catch (error) {
    console.error(`DISCORD ERROR  ${error.message}`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) await main();
