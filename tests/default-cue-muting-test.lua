-- Default-cue muting: the Blizzard cue for an event is muted only while BLU
-- actively replaces it, and only with FileDataIDs (MuteSoundFile never accepts
-- a SoundKit ID). Covers selection changes, None, module and master switches,
-- profession overrides, section flavors, catalog differences and cleanup.
local function check(condition, message)
    if not condition then error("CHECK FAILED: " .. message, 2) end
end

local muted, unmuted = {}, {}
local Sound = {
    MuteList = function(_, ids) for _, id in ipairs(ids) do muted[id] = true end end,
    UnmuteList = function(_, ids) for _, id in ipairs(ids) do muted[id] = nil; unmuted[id] = true end end,
}
_G.RGXFramework = { GetSound = function() return Sound end }

local logoutHandler
local BLU = {
    Modules = {},
    RegisterEvent = function(_, _, handler, _) logoutHandler = handler end,
    PrintDebug = function() end, Print = function() end, Trace = function() end,
    ModuleSettingKeys = {}, ModuleLegacyToggles = {},
}
_G.BLU = BLU

local function reset()
    for key in pairs(muted) do muted[key] = nil end
    for key in pairs(unmuted) do unmuted[key] = nil end
end

local function loadMuter(catalog, db)
    BLU.Catalog = catalog
    BLU.db = db
    reset()
    BLU.Modules = {}
    assert(loadfile("core/sounds/sounds.lua"))("BLU")
    return BLU.Modules.sound_muter
end

-- Retail-style catalog: no sections, module gating through db.modules.
local retailCatalog = {
    defaultCueFiles = {
        levelup = { 569593 },
        achievement = { 569143 },
        questaccept = { 567400 },
        questturnin = { 567439 },
        honorrank = { 1489546 },
        recipe_learned = { 1133997 },
    },
    categoryModules = {
        levelup = "levelup", achievement = "achievement", questaccept = "quest",
        questturnin = "quest", honorrank = "honor", recipe_learned = "profession",
    },
}

-- 1. Replacement selected and module on: only that category's cue is muted.
local muter = loadMuter(retailCatalog, {
    enabled = true,
    modules = { levelup = true, achievement = true, quest = true, honor = true, profession = true },
    selectedSounds = { levelup = "kingdom_hearts_3", questaccept = "None", achievement = "None", questturnin = "None", honorrank = "None", recipe_learned = "None" },
})
muter:SyncDefaultCues()
check(muted[569593] and muted[569143] == nil and muted[567400] == nil
    and muted[567439] == nil and muted[1489546] == nil and muted[1133997] == nil,
    "only the replaced level-up cue is muted")

-- 2. Nil selection falls back to BLU's own default sound: the cue stays muted.
reset()
muter:SyncDefaultCues()
BLU.db.selectedSounds.levelup = nil
muter:SyncDefaultCues()
check(muted[569593], "a nil selection still replaces the default cue")

-- 3. Selecting None restores the Blizzard cue immediately.
BLU.db.selectedSounds.levelup = "None"
muter:SyncDefaultCues()
check(muted[569593] == nil and unmuted[569593],
    "switching to None restores the Blizzard cue")

-- 4. A disabled module restores its cue even with a sound selected.
BLU.db.selectedSounds.levelup = "kingdom_hearts_3"
BLU.db.modules.levelup = false
muter:SyncDefaultCues()
check(muted[569593] == nil, "a disabled module cannot keep its cue muted")
BLU.db.modules.levelup = true

-- 5. The master switch restores every cue.
BLU.db.enabled = false
muter:SyncDefaultCues()
check(next(muted) == nil, "a disabled addon mutes nothing")
BLU.db.enabled = true

-- 6. A per-profession override replaces the cue while the Global row is None.
BLU.db.professionOverrides = { Alchemy = { recipe_learned = { sound = "kirby_1" } } }
muter:SyncDefaultCues()
check(muted[1133997], "a profession override mutes the recipe toast")
BLU.db.professionOverrides = nil

-- 7. Section flavors gate through BLU:IsSectionEnabled.
BLU.IsSectionEnabled = function(_, key) return key ~= "quest" end
local sectionsCatalog = {
    defaultCueFiles = { questaccept = { 567400 }, recipe_learned = { 1133997 } },
    categoryModules = { questaccept = "quest", recipe_learned = "profession" },
    sections = { { key = "quest" }, { key = "profession" } },
}
muter = loadMuter(sectionsCatalog, { enabled = true, selectedSounds = { questaccept = "kirby_2", recipe_learned = "kirby_1" } })
muter:SyncDefaultCues()
check(muted[567400] == nil and muted[1133997],
    "section flavors mute only enabled sections")
BLU.IsSectionEnabled = nil

-- 8. Logout restores every catalog cue file.
reset()
muter:SyncDefaultCues()
check(logoutHandler ~= nil, "the muter registers a logout cleanup")
logoutHandler()
check(muted[567400] == nil and muted[1133997] == nil and unmuted[567400] and unmuted[1133997],
    "logout restores every catalog cue file")

-- 9. The real Retail catalog mutes no SoundKit IDs and covers its categories.
reset()
assert(loadfile("core/catalogs/retail.lua"))("BLU")
BLU.ModuleSettingKeys, BLU.ModuleLegacyToggles = {}, {}
BLU.db = {
    enabled = true,
    selectedSounds = {
        levelup = "s", achievement = "s", quest = "s", questaccept = "s",
        questcomplete = "s", questturnin = "s", reputation = "s", honorrank = "s",
        renownrank = "s", tradingpost = "s", battlepet = "s", delvecompanion = "s",
    },
}
loadMuter(BLU.Catalog, BLU.db):SyncDefaultCues()
local forbiddenKits = {
    888, 124, 1440, 12891, 618, 619, 890, 878, 12197, 8473, 23287, 12173,
    167404, 179114, 65978, 182235, 73919, 23404, 72548, 77003, 219929, 31583,
    46893, 167127, 213204, 315306,
}
for _, kit in ipairs(forbiddenKits) do
    check(muted[kit] == nil, "SoundKit ID " .. kit .. " must never be muted")
end
for _, file in ipairs({ 569593, 569143, 567400, 567439, 568016, 1489546, 4745441, 2066671, 2066672, 2066673, 2066674, 642841, 1594749, 1594753 }) do
    check(muted[file], "Retail mutes verified cue file " .. file)
end

-- 10. The real Classic catalog keeps its smaller verified subset: the Era
-- build has no achievement, battle-pet, honor or renown cue files.
reset()
_G.GetBuildInfo = function() return "", "", "", 11509 end
assert(loadfile("core/catalogs/classic.lua"))("BLU")
BLU.db = {
    enabled = true,
    selectedSounds = {
        levelup = "s", quest = "s", questaccept = "s", questcomplete = "s",
        questturnin = "s", reputation = "s", achievement = "s", battlepet = "s",
        honorrank = "s",
    },
}
loadMuter(BLU.Catalog, BLU.db):SyncDefaultCues()
for _, file in ipairs({ 569593, 567400, 567439, 568016 }) do
    check(muted[file], "Classic mutes verified cue file " .. file)
end
check(muted[569143] == nil and muted[642841] == nil and muted[1489546] == nil,
    "Classic Era has no achievement, pet or honor cue files")

-- 11. Mists appends its achievement and battle-pet cue files.
reset()
_G.GetBuildInfo = function() return "", "", "", 50504 end
assert(loadfile("core/catalogs/classic.lua"))("BLU")
BLU.db = {
    enabled = true,
    selectedSounds = { achievement = "s", battlepet = "s" },
}
loadMuter(BLU.Catalog, BLU.db):SyncDefaultCues()
check(muted[569143] and muted[642841], "Mists mutes its achievement and pet cues")

-- 12. The Forever catalog carries the recipe toast instead of Retail extras.
reset()
assert(loadfile("core/catalogs/forever.lua"))("BLU")
BLU.db = { enabled = true, selectedSounds = { recipe_learned = "s", tradingpost = "s", renownrank = "s" } }
loadMuter(BLU.Catalog, BLU.db):SyncDefaultCues()
check(muted[1133997], "Forever mutes the recipe toast file")
check(muted[2066671] == nil and muted[4745441] == nil,
    "Forever has no trading post or renown cue mapping")

-- 13. Sync is idempotent.
loadMuter(retailCatalog, {
    enabled = true,
    selectedSounds = {
        levelup = "s", achievement = "None", questaccept = "None",
        questturnin = "None", honorrank = "None", recipe_learned = "None",
    },
}):SyncDefaultCues()
BLU.Modules.sound_muter:SyncDefaultCues()
BLU.Modules.sound_muter:SyncDefaultCues()
check(muted[569593] and muted[569143] == nil, "repeated syncs are idempotent")

print("DEFAULT CUE MUTING OK (gating, transitions, sections, catalogs, cleanup, FileIDs only)")
