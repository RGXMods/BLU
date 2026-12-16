--=====================================================================================
-- BLU | Sound Muter
-- Mutes the Blizzard cue for each event BLU is actively replacing, and restores
-- it when that replacement stops (None selection, disabled section, disabled
-- addon, logout). IDs are FileDataIDs: MuteSoundFile takes a FileID, so
-- SoundKit IDs must never be passed here. The flavor catalogs own the
-- per-client cue lists (core/catalogs/*.lua).
--=====================================================================================

local addonName, _ = ...
local BLU = _G["BLU"]

local Sounds = {}
BLU.Modules["sound_muter"] = Sounds

local function GetSound()
    local RGX = _G.RGXFramework
    return RGX and RGX:GetSound()
end

local function CatalogCueFiles()
    local catalog = BLU.Catalog
    return catalog and catalog.defaultCueFiles or {}
end

local function AllCueFiles()
    local all, seen = {}, {}
    for _, files in pairs(CatalogCueFiles()) do
        for _, id in ipairs(files) do
            if not seen[id] then
                seen[id] = true
                all[#all + 1] = id
            end
        end
    end
    return all
end

-- A per-profession override sound also counts as an active replacement even
-- when the Global row is None (BLU.GetProfessionSoundOverride resolves the
-- same table at playback time).
local function HasProfessionOverride(category)
    local db = BLU.db
    local overrides = db and type(db.professionOverrides) == "table" and db.professionOverrides or nil
    if not overrides then return false end
    for _, byEvent in pairs(overrides) do
        local entry = type(byEvent) == "table" and byEvent[category] or nil
        if type(entry) == "table" and entry.sound ~= nil and entry.sound ~= "None" then
            return true
        end
    end
    return false
end

local function IsCategoryModuleEnabled(db, category)
    local catalog = BLU.Catalog
    local moduleKey = (catalog and catalog.categoryModules or {})[category] or category
    if catalog and catalog.sections then
        if BLU.IsSectionEnabled then return BLU:IsSectionEnabled(moduleKey) end
        return true
    end
    local settingKey = (BLU.ModuleSettingKeys or {})[moduleKey] or moduleKey
    if db.modules and db.modules[settingKey] == false then return false end
    local legacyKey = (BLU.ModuleLegacyToggles or {})[moduleKey]
    if legacyKey and db[legacyKey] == false then return false end
    return true
end

-- The Blizzard cue files that should be muted right now: one category's cue is
-- muted only while BLU actually plays something for that category.
function Sounds:GetMutedCueFiles()
    local muted, seen = {}, {}
    local db = BLU.db
    if not db or db.enabled == false then return muted end
    local selected = db.selectedSounds or {}
    for category, files in pairs(CatalogCueFiles()) do
        local replacement = selected[category] ~= "None" or HasProfessionOverride(category)
        if replacement and IsCategoryModuleEnabled(db, category) then
            for _, id in ipairs(files) do
                if not seen[id] then
                    seen[id] = true
                    muted[#muted + 1] = id
                end
            end
        end
    end
    return muted
end

-- The single settings -> running-mute transition. Unmute every catalog cue
-- first, then apply the currently active set, so removed selections and
-- disabled sections restore their Blizzard cues immediately.
function Sounds:SyncDefaultCues()
    local db = BLU.db
    if not db then return end
    local Sound = GetSound()
    if not Sound then return end
    Sound:UnmuteList(AllCueFiles())
    local muted = self:GetMutedCueFiles()
    if #muted > 0 then
        Sound:MuteList(muted)
    end
end

function Sounds:UnmuteDefaultSounds()
    local Sound = GetSound()
    if Sound then
        Sound:UnmuteList(AllCueFiles())
    end
end

function Sounds:Init()
    self:SyncDefaultCues()
end

function Sounds:OnDisable()
    self:UnmuteDefaultSounds()
end

BLU.SyncDefaultCues = function() return Sounds:SyncDefaultCues() end

BLU:RegisterEvent("PLAYER_LOGOUT", function()
    Sounds:UnmuteDefaultSounds()
end, "sound_muter_logout")
