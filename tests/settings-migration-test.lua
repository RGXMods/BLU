-- Legacy settings adoption preserves every old profile under a client-suffixed
-- name, never replaces or selects a profile, and never writes the legacy table.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

local migrationChunk = assert(loadstring(read("core/systems/migration.lua"), "migration.lua"))
_G.time = function() return 1234 end

local function newBlu(catalog, raw)
    local BLU = {
        Modules = {
            config = { defaults = { profile = { enabled = true } } },
        },
        Catalog = catalog,
        db = {
            _raw = raw,
            RegisterDefaults = function(self, defaults) self.defaults = defaults end,
        },
        printed = {},
        debugged = {},
    }
    function BLU:PrintDebug(message) self.debugged[#self.debugged + 1] = message end
    function BLU:Print(message) self.printed[#self.printed + 1] = message end
    return BLU
end

local function run(BLU)
    _G.BLU = BLU
    migrationChunk("BLU")
    assert(BLU.Modules.migration, "migration module registers itself")
    BLU.Modules.migration:Init()
    return BLU
end

local function freshRaw()
    return {
        profiles = { Default = { currentProfile = "Default" } },
        activeProfile = "Default",
        global = {},
        char = {},
    }
end

local function foreverCatalog()
    return {
        target = "forever",
        legacySavedVariables = { "BLUForeverDB" },
        legacyProfileSuffix = "Forever",
    }
end

local function classicCatalog(extra)
    local catalog = {
        target = "classic",
        legacySavedVariables = { "BLUClassicDB" },
        legacyProfileSuffix = "Classic",
    }
    for key, value in pairs(extra or {}) do catalog[key] = value end
    return catalog
end

-- 1. Every legacy profile is preserved under "<name> - Forever". The generated
-- Default profile and the active profile are left alone.
do
    local raw = freshRaw()
    local legacy = {
        profiles = {
            Default = { enabled = false, levelUpSound = "custom_level" },
            ["Hardcore run"] = { enabled = true, lastSaved = 99, modules = { hardcore = true } },
        },
        activeProfile = "Hardcore run",
        global = { installedVersion = "v1.3.0" },
        char = { ["Bob - Realm"] = { reputationCache = { 1, 2 } } },
    }
    _G.BLUForeverDB = legacy
    local BLU = run(newBlu(foreverCatalog(), raw))

    assert(raw.activeProfile == "Default", "the active profile is never switched")
    assert(raw.profiles.Default.levelUpSound == nil, "the generated Default profile is untouched")

    local importedDefault = raw.profiles["Default - Forever"]
    assert(type(importedDefault) == "table", "the legacy Default is preserved under the client suffix")
    assert(importedDefault.levelUpSound == "custom_level")
    assert(importedDefault.enabled == false)
    assert(importedDefault.migratedFrom == "BLUForeverDB")
    assert(importedDefault.migratedName == "Default")
    assert(importedDefault.migrationVersion == 2)

    local importedRun = raw.profiles["Hardcore run - Forever"]
    assert(type(importedRun) == "table")
    assert(importedRun.enabled == true and importedRun.modules.hardcore == true)
    assert(importedRun.migratedFrom == "BLUForeverDB")

    assert(raw.migration.version == 2)
    assert(raw.migration.sources.BLUForeverDB.profiles.Default == "Default - Forever")
    assert(raw.migration.sources.BLUForeverDB.profiles["Hardcore run"] == "Hardcore run - Forever")
    assert(raw.migration.sources.BLUForeverDB.imported[1] == "Default - Forever")
    assert(raw.migration.at == 1234)

    assert(raw.global.installedVersion == "v1.3.0", "missing global settings are filled")
    assert(raw.char["Bob - Realm"].reputationCache[2] == 2, "character settings are filled")
    assert(BLU.db.defaults and BLU.db.defaults.enabled == true, "shared defaults fill preserved profiles")
    assert(#BLU.debugged == 1 and BLU.debugged[1]:find("Default - Forever", 1, true),
        "the preservation is traced once with the imported name")

    assert(legacy.activeProfile == "Hardcore run" and legacy.profiles["Hardcore run"].migratedFrom == nil,
        "the legacy store is left untouched")

    raw.profiles["Hardcore run - Forever"].enabled = "changed"
    assert(legacy.profiles["Hardcore run"].enabled == true, "preserved tables are deep copies")
end

-- 1b. A legacy install with only the Default profile still appears in the picker.
do
    local raw = freshRaw()
    _G.BLUForeverDB = {
        profiles = { Default = { enabled = false, profession_skillup = "legacy_recipe" } },
        activeProfile = "Default",
    }
    local BLU = run(newBlu(foreverCatalog(), raw))
    assert(raw.migration.sources.BLUForeverDB.imported[1] == "Default - Forever")
    assert(raw.profiles["Default - Forever"].profession_skillup == "legacy_recipe")
    assert(raw.profiles["Default - Forever"].enabled == false)
    assert(raw.profiles.Default.profession_skillup == nil)
    assert(#BLU.debugged == 1)
end

-- 2. Regression: a customised canonical profile is never overwritten even
-- though nothing ever writes lastSaved. This is the 9.0.8 data-loss bug.
do
    local raw = freshRaw()
    raw.profiles.Default.levelUpSound = "user_choice"
    _G.BLUForeverDB = {
        profiles = { Default = { levelUpSound = "legacy_choice" } },
        activeProfile = "Default",
    }
    run(newBlu(foreverCatalog(), raw))

    assert(raw.profiles.Default.lastSaved == nil, "the test never manufactures a save marker")
    assert(raw.profiles.Default.levelUpSound == "user_choice", "the player's choice survives")
    assert(raw.profiles["Default - Forever"].levelUpSound == "legacy_choice",
        "the old choice is preserved under the client suffix")
    assert(raw.activeProfile == "Default")
end

-- 2b. A name that already exists is never replaced; the preserved copy gets a
-- numeric suffix instead.
do
    local raw = freshRaw()
    raw.profiles["Default - Forever"] = { currentProfile = "Default - Forever", kept = true }
    _G.BLUForeverDB = {
        profiles = { Default = { levelUpSound = "legacy_choice" } },
        activeProfile = "Default",
    }
    run(newBlu(foreverCatalog(), raw))
    assert(raw.profiles["Default - Forever"].kept == true, "an existing profile is never replaced")
    assert(raw.profiles["Default - Forever 2"].levelUpSound == "legacy_choice")
    assert(raw.migration.sources.BLUForeverDB.profiles.Default == "Default - Forever 2")
end

-- 3. Additional canonical profiles do not block preservation.
do
    local raw = freshRaw()
    raw.profiles["Retail main"] = { currentProfile = "Retail main" }
    _G.BLUForeverDB = { profiles = { Default = { enabled = false } }, activeProfile = "Default" }
    run(newBlu(foreverCatalog(), raw))
    assert(raw.profiles.Default.enabled == nil, "the generated Default profile is not replaced")
    assert(raw.profiles["Default - Forever"].enabled == false, "the old profile is still preserved")
    assert(raw.profiles["Retail main"].currentProfile == "Retail main")
end

-- 4. No legacy global is a clean no-op and does not close the door.
do
    local raw = freshRaw()
    _G.BLUForeverDB = nil
    local BLU = run(newBlu(foreverCatalog(), raw))
    assert(raw.migration == nil, "an absent legacy file is not recorded as an adoption")
    assert(raw.profiles.Default.enabled == nil)
    assert(#BLU.printed == 0)
end

-- 4b. A target with no legacy global never writes migration state.
do
    local raw = freshRaw()
    local BLU = run(newBlu({ target = "retail", legacySavedVariables = {} }, raw))
    assert(raw.migration == nil)
    assert(#BLU.printed == 0)
end

-- 5. Re-running is idempotent even when the legacy global changes.
do
    local raw = freshRaw()
    _G.BLUForeverDB = { profiles = { ["First"] = { enabled = true } }, activeProfile = "First" }
    local BLU = newBlu(foreverCatalog(), raw)
    run(BLU)
    local debuggedAfterFirst = #BLU.debugged
    assert(raw.profiles["First - Forever"].enabled == true)
    _G.BLUForeverDB = { profiles = { ["Second"] = { enabled = true } }, activeProfile = "Second" }
    run(BLU)
    assert(raw.profiles["Second - Forever"] == nil, "a second run does not import again")
    for index = debuggedAfterFirst + 1, #BLU.debugged do
        assert(not BLU.debugged[index]:find("Imported", 1, true), "a second run imports nothing")
    end
end

-- 5b. A 9.0.x adoption under the original names is not duplicated.
do
    local raw = freshRaw()
    raw.migration = { version = 1, source = "BLUForeverDB" }
    raw.profiles.Default.levelUpSound = "kept_from_9_0"
    _G.BLUForeverDB = { profiles = { Default = { levelUpSound = "legacy" } }, activeProfile = "Default" }
    local BLU = run(newBlu(foreverCatalog(), raw))
    assert(raw.profiles["Default - Forever"] == nil, "profiles already adopted by 9.0.x are not copied again")
    assert(raw.profiles.Default.levelUpSound == "kept_from_9_0")
    assert(raw.migration.version == 2)
    assert(raw.migration.profileImport == "already adopted under original names")
    assert(#BLU.printed == 0)
end

-- 5c. A 9.0.x skip is retried under the new names.
do
    local raw = freshRaw()
    raw.migration = { version = 1, skipped = "canonical database already has user data" }
    raw.profiles.Default.levelUpSound = "kept_from_9_0"
    _G.BLUForeverDB = { profiles = { Default = { levelUpSound = "legacy" } }, activeProfile = "Default" }
    local BLU = run(newBlu(foreverCatalog(), raw))
    assert(raw.profiles["Default - Forever"].levelUpSound == "legacy", "the skipped import is retried")
    assert(raw.profiles.Default.levelUpSound == "kept_from_9_0")
    assert(raw.migration.version == 2 and raw.migration.skipped == nil)
    assert(#BLU.debugged == 1)
end

-- 6. A catalog key map renames legacy keys without losing the value.
do
    local raw = freshRaw()
    _G.BLUClassicDB = {
        profiles = { ["Classic main"] = { classicMinimapIconEnabled = false, levelUpSound = "classic_level" } },
        activeProfile = "Classic main",
    }
    run(newBlu(classicCatalog({
        legacyKeyMap = { classicMinimapIconEnabled = "minimapIconEnabled" },
    }), raw))
    local profile = raw.profiles["Classic main - Classic"]
    assert(profile.minimapIconEnabled == false)
    assert(profile.classicMinimapIconEnabled == nil)
    assert(profile.levelUpSound == "classic_level")
end

-- 7. Malformed legacy globals are ignored rather than raising.
do
    for _, value in ipairs({ "nope", 42, {}, { profiles = "bad" }, { profiles = {} } }) do
        local raw = freshRaw()
        _G.BLUForeverDB = value
        local BLU = run(newBlu(foreverCatalog(), raw))
        assert(raw.migration == nil, "malformed legacy data is not adopted")
        assert(#BLU.printed == 0)
    end
end

-- 8. A missing canonical database leaves the legacy store alone.
do
    _G.BLUForeverDB = { profiles = { ["Old"] = { enabled = true } }, activeProfile = "Old" }
    local BLU = newBlu(foreverCatalog(), nil)
    run(BLU)
    assert(_G.BLUForeverDB.profiles.Old.migratedFrom == nil)
end

-- 9. The actual Classic adapter preserves sound identity, volumes and None.
do
    _G.BLU = { Modules = {} }
    assert(loadfile("core/catalogs/classic.lua"))("BLU")
    local catalog = BLU.Catalog
    local path = "Interface\\AddOns\\BLU_Sounds\\chosen.ogg"
    local raw = freshRaw()
    local original = {
        LevelSoundSelect = 24, LevelVolume = 3,
        QuestSoundSelect = "custom:" .. path, QuestVolume = 1,
        CombatStartSoundSelect = 0, CombatStartVolume = 0,
        LootEpicSoundSelect = 37, LootEpicVolume = 2,
        modules = { honor = false },
        userCustomSounds = { { file = path } },
    }
    _G.BLUClassicDB = { profiles = { Default = original }, activeProfile = "Default" }
    run(newBlu(catalog, raw))
    local profile = raw.profiles["Default - Classic"]
    assert(profile.selectedSounds.levelup == "kingdom_hearts_3")
    assert(profile.soundVolumes.levelup == "high")
    assert(profile.selectedSounds.questturnin == catalog.customSoundID(path))
    assert(profile.soundVolumes.questturnin == "low")
    assert(profile.combat.selectedSounds.combat_start_sound == "None")
    assert(profile.combat.soundVolumes.combat_start_sound == "none")
    assert(profile.selectedSounds.lootopepic == "pokemon")
    assert(profile.soundVolumes.lootopepic == "medium")
    assert(catalog.defaultSounds.lootopepic and catalog.categoryModules.lootopepic == "loot")
    assert(catalog.moduleAliases.lootopepic == "loot")
    assert(catalog.profileDefaults.selectedSounds.lootopepic == "None")
    assert(profile.modules.honorrank == false)
    assert(original.QuestSoundSelect == "custom:" .. path and original.LootEpicSoundSelect == 37)
    assert(catalog.customSoundID(path) == catalog.customSoundID(path:gsub("\\", "/"):upper()),
        "path identity ignores separator/case differences")
    local missing = catalog.legacyProfileTransform({ QuestSoundSelect = "custom:missing.ogg" })
    assert(missing.selectedSounds.questturnin == catalog.customSoundID("missing.ogg"),
        "missing custom files remain explicitly unresolved, not silently replaced")
end

-- 10. Custom sounds added to a legacy table after preservation stay with the
-- preserved profile, and a sound the player removed is not resurrected.
do
    local raw = freshRaw()
    raw.profiles.Default.levelUpSound = "user_choice"
    _G.BLUClassicDB = nil
    _G.BLUForeverDB = {
        profiles = { Default = { userCustomSounds = {
            { file = "Interface\\AddOns\\BLU_Forever\\sounds\\user\\one.ogg" },
        } } },
        activeProfile = "Default",
    }
    local BLU = newBlu(foreverCatalog(), raw)
    run(BLU)
    local preserved = raw.profiles["Default - Forever"]
    assert(preserved.userCustomSounds and #preserved.userCustomSounds == 1,
        "the preserved profile owns the old sounds")
    assert(preserved.userCustomSounds[1].file:find("one.ogg", 1, true))
    assert(raw.profiles.Default.userCustomSounds == nil,
        "the active profile is not given another profile's sounds")
    assert(#BLU.debugged == 1,
        "the sound arrives with the profile copy, so only profile preservation is traced")

    raw.profiles["Default - Forever"].userCustomSounds = {}
    run(BLU)
    assert(#raw.profiles["Default - Forever"].userCustomSounds == 0, "a removed sound is not re-imported")

    _G.BLUForeverDB.profiles.Default.userCustomSounds[2] = {
        file = "Interface\\AddOns\\BLU_Forever\\sounds\\user\\two.ogg",
    }
    run(BLU)
    preserved = raw.profiles["Default - Forever"]
    assert(#preserved.userCustomSounds == 1)
    assert(preserved.userCustomSounds[1].file:find("two.ogg", 1, true),
        "a sound added later is imported into the preserved profile")
end

-- 11. A legacy active profile is preserved under its suffix; its sounds do not
-- leak into the current active profile.
do
    local raw = freshRaw()
    raw.profiles.Default.levelUpSound = "user_choice"
    _G.BLUClassicDB = nil
    _G.BLUForeverDB = {
        profiles = { ["Old main"] = { userCustomSounds = {
            { file = "Interface\\AddOns\\BLU_Forever\\sounds\\user\\old.ogg" },
        } } },
        activeProfile = "Old main",
    }
    run(newBlu(foreverCatalog(), raw))
    local preserved = raw.profiles["Old main - Forever"]
    assert(type(preserved) == "table", "the legacy active profile is preserved under its suffix")
    assert(preserved.userCustomSounds and #preserved.userCustomSounds == 1)
    assert(preserved.userCustomSounds[1].file:find("old.ogg", 1, true))
    assert(raw.profiles.Default.userCustomSounds == nil)
    assert(raw.activeProfile == "Default")
end

-- 12. A fresh preservation copies the legacy sounds once and never aliases the table.
do
    local raw = freshRaw()
    _G.BLUClassicDB = nil
    _G.BLUForeverDB = {
        profiles = { Default = { userCustomSounds = {
            { file = "Interface\\AddOns\\BLU_Forever\\sounds\\user\\fresh.ogg" },
        } } },
        activeProfile = "Default",
    }
    run(newBlu(foreverCatalog(), raw))
    local preserved = raw.profiles["Default - Forever"]
    assert(#preserved.userCustomSounds == 1, "the preserved profile keeps its sound")
    preserved.userCustomSounds[1].file = "changed.ogg"
    assert(_G.BLUForeverDB.profiles.Default.userCustomSounds[1].file:find("fresh.ogg", 1, true),
        "preserved sound tables are deep copies")
end

print("SETTINGS MIGRATION OK (suffixed preservation, active profile untouched, idempotent, Classic schema)")
