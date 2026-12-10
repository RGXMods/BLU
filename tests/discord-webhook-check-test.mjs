// The BLU release workflow must announce through BLU's own webhook, never the
// framework one and never a webhook that was replaced. These tests pin the
// destination — including the webhook id, which is the only proof that a
// credential was actually rotated — and make sure the URL itself can never leak
// into a log or an error message.
import assert from "node:assert/strict";
import {
  BLU_DISCORD_TARGET,
  assertBluWebhookTarget,
  fetchWebhookIdentity,
  verifyBluWebhook,
} from "../tools/release/discord-webhook-check.mjs";

const SECRET_URL = "https://discord.com/api/webhooks/123456789012345678/TOKEN-that-must-not-leak";

const bluIdentity = {
  id: BLU_DISCORD_TARGET.id,
  name: BLU_DISCORD_TARGET.name,
  channel_id: BLU_DISCORD_TARGET.channelId,
  guild_id: BLU_DISCORD_TARGET.guildId,
};

// The pre-rotation webhook: same name, same channel, different id. This is the
// exact shape of the bug that let an old credential keep posting.
const oldWebhookIdentity = {
  id: "1299999999999999999",
  name: BLU_DISCORD_TARGET.name,
  channel_id: BLU_DISCORD_TARGET.channelId,
  guild_id: BLU_DISCORD_TARGET.guildId,
};

const frameworkIdentity = {
  id: "987654321098765432",
  name: "RGX-Framework",
  channel_id: "111111111111111111",
  guild_id: BLU_DISCORD_TARGET.guildId,
};

function fakeFetch(identity, { status = 200, body } = {}) {
  const calls = [];
  const fetchImpl = async (url, options) => {
    calls.push({ url, options });
    return {
      ok: status >= 200 && status < 300,
      status,
      text: async () => body ?? JSON.stringify(identity),
    };
  };
  return { fetchImpl, calls };
}

function asIdentity(payload) {
  return {
    id: payload.id,
    name: payload.name,
    channelId: payload.channel_id,
    guildId: payload.guild_id,
  };
}

// BLU's own webhook passes and is read with GET (no message is posted).
{
  const { fetchImpl, calls } = fakeFetch(bluIdentity);
  const identity = await verifyBluWebhook({ webhook: SECRET_URL, fetchImpl });
  assert.equal(identity.id, BLU_DISCORD_TARGET.id);
  assert.equal(identity.name, "BLU_Release");
  assert.equal(identity.channelId, BLU_DISCORD_TARGET.channelId);
  assert.equal(identity.guildId, BLU_DISCORD_TARGET.guildId);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].options.method, "GET");
  assert.equal(calls[0].options.body, undefined);
}

// A replaced webhook with the right name and channel still fails: this is the
// regression that made the old credential keep announcing releases.
{
  const { fetchImpl } = fakeFetch(oldWebhookIdentity);
  assert.throws(
    () => assertBluWebhookTarget(asIdentity(oldWebhookIdentity)),
    /webhook id is 1299999999999999999, expected 1448453651617288235; update BLU_DISCORD_TARGET\.id only after rotating the webhook/,
  );
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl }),
    /update BLU_DISCORD_TARGET\.id only after rotating the webhook/,
  );
}

// A webhook that resolves to another addon must fail.
{
  const { fetchImpl } = fakeFetch(frameworkIdentity);
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl }),
    /webhook id is 987654321098765432/,
  );
}

// Right id and name but the wrong channel or guild still fails.
{
  assert.throws(
    () => assertBluWebhookTarget({
      ...asIdentity(bluIdentity),
      channelId: "222222222222222222",
    }),
    /webhook channel is 222222222222222222/,
  );
  assert.throws(
    () => assertBluWebhookTarget({
      ...asIdentity(bluIdentity),
      guildId: "333333333333333333",
    }),
    /webhook guild is 333333333333333333/,
  );
  assert.throws(
    () => assertBluWebhookTarget({
      ...asIdentity(bluIdentity),
      name: "RGX-Framework",
    }),
    /webhook name is "RGX-Framework", expected "BLU_Release"/,
  );
}

// A missing, revoked or unparseable credential fails instead of skipping.
{
  assert.throws(() => assertBluWebhookTarget(null), /webhook identity is missing/);
  await assert.rejects(
    () => verifyBluWebhook({ webhook: "" }),
    /DISCORD_WEBHOOK is not set/,
  );
  const revoked = fakeFetch(null, { status: 404, body: '{"message": "Unknown Webhook", "code": 10015}' });
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl: revoked.fetchImpl }),
    /webhook lookup failed \(HTTP 404\); the secret is invalid or revoked/,
  );
  const nonJson = fakeFetch(null, { body: "<html>not json</html>" });
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl: nonJson.fetchImpl }),
    /webhook lookup returned non-JSON/,
  );
}

// The credential must never appear in an identity or an error message.
{
  const { fetchImpl } = fakeFetch(frameworkIdentity);
  const identity = await fetchWebhookIdentity({ webhook: SECRET_URL, fetchImpl });
  assert.ok(!JSON.stringify(identity).includes("TOKEN-that-must-not-leak"));
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl }),
    (error) => !String(error.message).includes("TOKEN-that-must-not-leak"),
  );
}

console.log("DISCORD WEBHOOK CHECK OK (pinned id, destination, credential safety, failure modes)");
