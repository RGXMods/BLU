// The BLU release workflow must announce through BLU's own webhook, never the
// framework one. These tests pin the destination check and make sure the
// credential itself can never leak into a log or an error message.
import assert from "node:assert/strict";
import {
  BLU_DISCORD_TARGET,
  assertBluWebhookTarget,
  fetchWebhookIdentity,
  verifyBluWebhook,
} from "../tools/release/discord-webhook-check.mjs";

const SECRET_URL = "https://discord.com/api/webhooks/123456789012345678/TOKEN-that-must-not-leak";

const bluIdentity = {
  id: "123456789012345678",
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

// BLU's own webhook passes and is read with GET (no message is posted).
{
  const { fetchImpl, calls } = fakeFetch(bluIdentity);
  const identity = await verifyBluWebhook({ webhook: SECRET_URL, fetchImpl });
  assert.equal(identity.name, "BLU_Release");
  assert.equal(identity.id, "123456789012345678");
  assert.equal(identity.channelId, BLU_DISCORD_TARGET.channelId);
  assert.equal(identity.guildId, BLU_DISCORD_TARGET.guildId);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].options.method, "GET");
  assert.equal(calls[0].options.body, undefined);
}

// A webhook that resolves to another addon must fail, naming both sides.
{
  const { fetchImpl } = fakeFetch(frameworkIdentity);
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl }),
    /webhook name is "RGX-Framework", expected "BLU_Release"/,
  );
}

// Same name, wrong channel still fails: the notification would land elsewhere.
{
  const wrongChannel = { ...bluIdentity, channel_id: "222222222222222222" };
  assert.throws(
    () => assertBluWebhookTarget({
      id: wrongChannel.id,
      name: wrongChannel.name,
      channelId: wrongChannel.channel_id,
      guildId: wrongChannel.guild_id,
    }),
    /webhook channel is 222222222222222222/,
  );
}

// Same name, wrong guild also fails.
{
  assert.throws(
    () => assertBluWebhookTarget({
      id: bluIdentity.id,
      name: bluIdentity.name,
      channelId: bluIdentity.channel_id,
      guildId: "333333333333333333",
    }),
    /webhook guild is 333333333333333333/,
  );
}

// A missing or revoked credential fails instead of silently skipping.
{
  assert.throws(() => assertBluWebhookTarget(null), /webhook identity is missing/);
  await assert.rejects(
    () => verifyBluWebhook({ webhook: "" }),
    /DISCORD_WEBHOOK is not set/,
  );
  const { fetchImpl } = fakeFetch(null, { status: 404, body: '{"message": "Unknown Webhook", "code": 10015}' });
  await assert.rejects(
    () => verifyBluWebhook({ webhook: SECRET_URL, fetchImpl }),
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

console.log("DISCORD WEBHOOK CHECK OK (destination, credential safety, failure modes)");
