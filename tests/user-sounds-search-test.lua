-- BLU must find sounds where the docs say it does: its own user folders, and other addons' sound
-- folders. The game cannot list folders, so a fake file system stands in for the client.
local function check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

local files, probes = {}, 0
local probeCounts, refusedProbes = {}, {}
local addons = { "Blizzard_Foo", "BLU", "OtherAuraAddon", "MyVoicePack", "OtherMeterAddon", "SoundsOfWar" }
_G.PlaySoundFile = function(path)
  probes = probes + 1
  local key = path:lower()
  probeCounts[key] = (probeCounts[key] or 0) + 1
  if files[key] and not refusedProbes[key] then return true, 1 end
  return false
end
_G.StopSound = function() end
_G.C_AddOns = {
  GetNumAddOns = function() return #addons end,
  GetAddOnInfo = function(i) return addons[i] end,
}
local registered = {}
_G.BLU = {
  db = {}, Modules = {}, PrintDebug = function() end,
  SoundRegistry = {
    RegisterSound = function(_, id, data) registered[#registered + 1] = data end,
    UnregisterSound = function() end, GetAllSounds = function() return {} end,
  },
}
assert(loadfile("core/sounds/usersounds.lua"))("BLU")
local US = BLU.Modules["usersounds"]
local resolve = US.ResolveCustomSoundPath
local ADDON = "BLU"

local function has(path) files[path:lower()] = true end

-- 1. The documented personal folder: a slot-named file is picked up automatically.
has("Interface\\AddOns\\" .. ADDON .. "\\user\\sounds\\custom01.ogg")
US:Register()
local found = false
for _, r in ipairs(registered) do if r.file:lower():find("user\\sounds\\custom01.ogg", 1, true) then found = true end end
check(found, "a file in BLU\\user\\sounds is auto-detected")

-- 2. Other addons' folders are NOT searched by name: a bare name that is only there is not found.
has("Interface\\AddOns\\MyVoicePack\\media\\sounds\\roar.ogg")
check(resolve("roar") == nil, "a bare name is not guessed from another addon's folder")
probes = 0
resolve("definitely-not-there")
check(probes > 0 and probes <= 60, "a miss only probes BLU's documented folders (" .. probes .. " probes)")
check(type(US.lastSearchedPaths) == "table" and #US.lastSearchedPaths > 0, "a miss records where it looked")

-- 3. BLU's documented folders resolve a bare name, with extension guessing.
has("Interface\\AddOns\\" .. ADDON .. "\\user\\sounds\\boom.ogg")
check(resolve("boom") == "Interface\\AddOns\\" .. ADDON .. "\\user\\sounds\\boom.ogg", "BLU's user folder resolves a bare name")

-- 4. A full path to any addon works, with or without the extension.
has("Interface\\AddOns\\SoundsOfWar\\horn.mp3")
check(resolve("Interface\\AddOns\\SoundsOfWar\\horn.mp3") == "Interface\\AddOns\\SoundsOfWar\\horn.mp3", "explicit path kept")
check(resolve("Interface\\AddOns\\SoundsOfWar\\horn") == "Interface\\AddOns\\SoundsOfWar\\horn.mp3", "explicit path without extension finds the file")
probes = 0
resolve("Interface\\AddOns\\Elsewhere\\x.ogg")
check(probes <= 2, "no addon-wide search for an explicit path (" .. probes .. " probes)")

-- 5. An exact registered sound name resolves to that sound's file; near matches do not.
BLU.SoundRegistry.GetAllSounds = function()
  return { pack1 = { name = "Alliance March", file = "Interface\\AddOns\\Pack\\am_med.ogg", packId = "pack" } }
end
check(resolve("alliance march") == "Interface\\AddOns\\Pack\\am_med.ogg", "exact registered name resolves")
check(resolve("alliance") == nil, "a partial name does not fuzzy-match")

-- 6. A failed add explains where to put the file.
local ok, err = US:AddCustomSound("nothere")
check(ok == false and err:find("user\\sounds", 1, true) and err:lower():find("restart", 1, true), "failure message names the folder and the restart")

-- 7. The designated BLU_Sounds folder: a plain folder next to BLU, so a BLU update never touches the files.
local FOLDER = "Interface\\AddOns\\BLU_Sounds\\"
check(US.FOLDER == FOLDER, "the designated folder is exposed")
has(FOLDER .. "custom05.ogg")
for k in pairs(registered) do registered[k] = nil end
US:Register()
local foundDesignated = false
for _, r in ipairs(registered) do if r.file:lower():find("blu_sounds\\custom05.ogg", 1, true) then foundDesignated = true end end
check(foundDesignated, "a slot-named file in BLU_Sounds is auto-detected")
has(FOLDER .. "thunder.ogg")
has("Interface\\AddOns\\" .. ADDON .. "\\user\\sounds\\thunder.ogg")
check(resolve("thunder") == FOLDER .. "thunder.ogg", "a bare name resolves in BLU_Sounds before BLU's own folders")
local missOk, missErr = US:AddCustomSound("nothere-either")
check(missOk == false and missErr:find("BLU_Sounds", 1, true) and missErr:find("survives", 1, true) and missErr:lower():find("restart", 1, true),
  "the failure message names the designated folder, that it survives updates, and the restart")

-- 8. Retired per-flavor paths are routed to the file where it lives now.
has("Interface\\AddOns\\" .. ADDON .. "\\sounds\\user\\legacy.ogg")
check(resolve("Interface\\AddOns\\BLU_Forever\\sounds\\user\\legacy.ogg")
  == "Interface\\AddOns\\" .. ADDON .. "\\sounds\\user\\legacy.ogg",
  "a dead BLU_Forever path routes to the consolidated addon layout")
has(FOLDER .. "moved.ogg")
check(resolve("Interface\\AddOns\\BLU_Classic\\sounds\\user\\moved.ogg") == FOLDER .. "moved.ogg",
  "a moved file is found by name in BLU_Sounds")
has("Interface\\AddOns\\BLU_Forever\\sounds\\user\\still.ogg")
check(resolve("Interface\\AddOns\\BLU_Forever\\sounds\\user\\still.ogg")
  == "Interface\\AddOns\\BLU_Forever\\sounds\\user\\still.ogg",
  "a live legacy path is kept as-is")

-- 9. An explicit path outside the retired folders is never redirected by name.
has("Interface\\AddOns\\OtherAddon\\duplicate.ogg")
check(resolve("Interface\\AddOns\\MissingAddon\\duplicate.ogg")
  == "Interface\\AddOns\\MissingAddon\\duplicate.ogg",
  "a deliberate path to another addon is preserved, even when dead")

-- 10. Registration rewrites a stored dead legacy entry before it is listed.
for k in pairs(registered) do registered[k] = nil end
BLU.db.userCustomSounds = {
  { file = "Interface\\AddOns\\BLU_Forever\\sounds\\user\\reroute.ogg" },
}
has(FOLDER .. "reroute.ogg")
US:Register()
local rerouted
for _, r in ipairs(registered) do
  if (r.file or ""):lower():find("reroute.ogg", 1, true) then rerouted = r end
end
check(rerouted and rerouted.file == FOLDER .. "reroute.ogg",
  "registration routes the stored entry to the surviving file")
check(BLU.db.userCustomSounds[1].file == FOLDER .. "reroute.ogg",
  "the rewritten path is persisted on the profile entry")

-- 11. A known-good file is not rejected when a duplicate probe is refused.
local cachedPath = FOLDER .. "probe-cache.ogg"
local cachedKey = cachedPath:lower()
has(cachedPath)
probes = 0
check(resolve(cachedPath) == cachedPath, "the first playable probe resolves the file")
check(probeCounts[cachedKey] == 1, "the first explicit resolution probes once")
refusedProbes[cachedKey] = true
check(resolve(cachedPath) == cachedPath, "a session-cached playable file survives a refused duplicate probe")
check(probeCounts[cachedKey] == 1, "a cached explicit resolution does not play the file again")

-- 12. Surviving-copy verification uses the same successful-probe cache.
local legacyProbePath = "Interface\\AddOns\\BLU_Forever\\probe-cache-legacy.ogg"
local survivingProbePath = FOLDER .. "probe-cache-legacy.ogg"
local survivingKey = survivingProbePath:lower()
has(survivingProbePath)
check(resolve(legacyProbePath) == survivingProbePath, "the first legacy resolution finds the surviving copy")
check(probeCounts[survivingKey] == 1, "the surviving copy is actively verified once")
refusedProbes[survivingKey] = true
check(resolve(legacyProbePath) == survivingProbePath, "a cached surviving copy still resolves after a refused duplicate probe")
check(probeCounts[survivingKey] == 1, "active verification reuses the known-good surviving copy")

print("user-sounds-search-test OK")
