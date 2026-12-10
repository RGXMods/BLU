#!/usr/bin/env node
// Verifies that DISCORD_WEBHOOK points at BLU's own release webhook before a
// release announcement is sent.
//
// The framework and every addon release workflow use a secret called
// DISCORD_WEBHOOK, so a copy/paste slip silently routes BLU changelogs into the
// framework channel. GET /webhooks/{id}/{token} returns the webhook name,
// guild and channel without sending a message, which lets the workflow fail
// loudly instead of posting to the wrong place.
//
// The webhook URL is a credential: never print it, log it, or include it in an
// error message.
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

export const BLU_DISCORD_TARGET = Object.freeze({
  // Rotating the webhook means creating a new one in Discord and deliberately
  // updating this id: Discord cannot regenerate a token in place, so a changed
  // id is the only proof the credential was actually replaced.
  id: "1448453651617288235",
  name: "BLU_Release",
  guildId: "545378855414661153",
  channelId: "1399491015261552701",
});

export async function fetchWebhookIdentity({ webhook, fetchImpl = fetch }) {
  if (!webhook) throw new Error("DISCORD_WEBHOOK is not set");
  const response = await fetchImpl(webhook, {
    method: "GET",
    headers: { Accept: "application/json" },
  });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`webhook lookup failed (HTTP ${response.status}); the secret is invalid or revoked`);
  }
  let data;
  try {
    data = JSON.parse(body);
  } catch {
    throw new Error("webhook lookup returned non-JSON");
  }
  return {
    id: data.id != null ? String(data.id) : null,
    name: typeof data.name === "string" ? data.name : null,
    channelId: data.channel_id != null ? String(data.channel_id) : null,
    guildId: data.guild_id != null ? String(data.guild_id) : null,
  };
}

export function assertBluWebhookTarget(identity, target = BLU_DISCORD_TARGET) {
  if (!identity || typeof identity !== "object") throw new Error("webhook identity is missing");
  if (identity.id !== target.id) {
    throw new Error(
      `webhook id is ${identity.id ?? "unknown"}, expected ${target.id};`
      + " update BLU_DISCORD_TARGET.id only after rotating the webhook",
    );
  }
  if (identity.name !== target.name) {
    throw new Error(`webhook name is "${identity.name ?? "unknown"}", expected "${target.name}"`);
  }
  if (identity.channelId !== target.channelId) {
    throw new Error(`webhook channel is ${identity.channelId ?? "unknown"}, expected ${target.channelId}`);
  }
  if (identity.guildId !== target.guildId) {
    throw new Error(`webhook guild is ${identity.guildId ?? "unknown"}, expected ${target.guildId}`);
  }
  return identity;
}

export async function verifyBluWebhook({ webhook, fetchImpl = fetch, target = BLU_DISCORD_TARGET }) {
  return assertBluWebhookTarget(await fetchWebhookIdentity({ webhook, fetchImpl }), target);
}

async function main() {
  try {
    const identity = await verifyBluWebhook({ webhook: process.env.DISCORD_WEBHOOK });
    // The id is a snowflake, not a credential: it lets an operator match this
    // result against the webhook shown in the Discord channel settings.
    console.log(
      `DISCORD TARGET OK  ${identity.name} (id ${identity.id}, guild ${identity.guildId}, channel ${identity.channelId})`,
    );
  } catch (error) {
    console.error(`DISCORD TARGET ERROR  ${error.message}`);
    console.error("Set the BLU repository secret DISCORD_WEBHOOK to the BLU_Release webhook.");
    process.exitCode = 1;
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) await main();
