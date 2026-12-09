--=====================================================================================
-- BLU Profession Module
-- Plays profile-selected sounds for profession skill and recipe gains.
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]
local RGX = _G.RGXFramework
local Profession = RGX and type(RGX.GetProfession) == "function" and RGX:GetProfession() or nil
local ProfessionModule = { subscriptions = {} }

local function Subscribe(unsubscribe)
    if type(unsubscribe) == "function" then
        ProfessionModule.subscriptions[#ProfessionModule.subscriptions + 1] = unsubscribe
    end
end

-- Per-profession override lookup. Each return value is nil when unset, which
-- falls back to the Global profession rows: the registry resolves the sound
-- from db.selectedSounds, the volume from db.soundVolumes and the channel from
-- the per-category/profile chain. Only set values are stored, so an override
-- entry never duplicates the Global values it inherits.
function BLU.GetProfessionSoundOverride(eventType, profession)
    if type(eventType) ~= "string" or type(profession) ~= "string" then return nil end
    local db = BLU.db
    if type(db) ~= "table" then return nil end
    local overrides = db.professionOverrides
    if type(overrides) ~= "table" then return nil end
    local byEvent = overrides[profession]
    if type(byEvent) ~= "table" then return nil end
    local entry = byEvent[eventType]
    local sound = type(entry) == "table" and entry.sound or nil
    local volume = type(entry) == "table" and entry.volume or nil
    local channel = type(byEvent.channel) == "string" and byEvent.channel or nil
    return sound, volume, channel
end

local function PlayTrigger(eventType, profession)
    if not BLU.db or BLU.db.enabled == false then return end
    if BLU.db.modules and BLU.db.modules.profession == false then return end
    if not BLU.PlayCategorySound then return end

    local sound, volume, channel
    if type(profession) == "string" and type(BLU.GetProfessionSoundOverride) == "function" then
        sound, volume, channel = BLU.GetProfessionSoundOverride(eventType, profession)
    end

    local playOptions = nil
    if volume or channel then
        playOptions = { volumeSettingOverride = volume, channelOverride = channel }
    end
    BLU:PlayCategorySound(eventType, sound, playOptions)
end

function ProfessionModule:Init()
    if not Profession then return false end
    if #self.subscriptions > 0 then return end

    -- The framework reports the profession name with both callbacks; it is the
    -- per-profession override key (client-localized profession names).
    Subscribe(Profession:OnSkillUp(function(professionName)
        PlayTrigger("profession_skillup", professionName)
    end))
    Subscribe(Profession:OnRecipeLearned(function(_, _, professionName)
        PlayTrigger("recipe_learned", professionName)
    end))

    BLU:PrintDebug("[Profession] Profession module initialized")
    if BLU.Emit then BLU:Emit("blu:moduleReady", "profession") end
end

function ProfessionModule:Cleanup()
    for index = #self.subscriptions, 1, -1 do
        pcall(self.subscriptions[index])
    end
    self.subscriptions = {}
    BLU:PrintDebug("[Profession] Profession module cleaned up")
end

BLU.Modules = BLU.Modules or {}
BLU.Modules["profession"] = ProfessionModule

return ProfessionModule
