-- Per-profession sound overrides: resolution, playback wiring, storage
-- fallbacks, and profile copy through the real framework database.
local function check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

local callbacks = {}
local function capture(name)
    return function(_, callback)
        callbacks[name] = callback
        return function() callbacks[name] = nil end
    end
end
local Profession = { OnSkillUp = capture("skill"), OnRecipeLearned = capture("recipe") }
_G.RGXFramework = { GetProfession = function() return Profession end }
local played = {}
_G.BLU = {
    db = { enabled = true, modules = { profession = true } },
    PrintDebug = function() end,
    Emit = function() end,
    PlayCategorySound = function(_, category, forceSound, playOptions)
        played[#played + 1] = { category = category, sound = forceSound, options = playOptions }
    end,
}

local module = assert(loadfile("modules/Profession/Profession.lua"))("BLU")
module:Init()
check(type(callbacks.skill) == "function" and type(callbacks.recipe) == "function",
    "the module subscribes to both framework callbacks")
check(type(BLU.GetProfessionSoundOverride) == "function",
    "the module exposes the per-profession override resolver")

-- Unset overrides: pure Global fallback, no forced sound or play options.
callbacks.skill("Alchemy", 28, 25, 150, 3)
check(played[1].category == "profession_skillup" and played[1].sound == nil and played[1].options == nil,
    "unset overrides fall back to the Global rows")

BLU.db.professionOverrides = {
    Alchemy = {
        channel = "SFX",
        profession_skillup = { sound = "blu_levelup_01", volume = "high" },
    },
}
callbacks.skill("Alchemy", 29, 28, 150, 1)
check(played[2].sound == "blu_levelup_01", "a set override drives the sound selection")
check(played[2].options and played[2].options.volumeSettingOverride == "high",
    "a set override drives the volume")
check(played[2].options and played[2].options.channelOverride == nil,
    "legacy profession channel data must not override the General sound channel")

callbacks.skill("Tailoring", 50, 49, 150, 1)
check(played[3].sound == nil and played[3].options == nil,
    "other professions still fall back to the Global rows")

callbacks.recipe(12345, 171, "Alchemy")
check(played[4].category == "recipe_learned" and played[4].sound == nil,
    "the recipe callback resolves its own event through the profession name")
check(played[4].options == nil,
    "a legacy channel alone has no effect on recipe playback; unset volume inherits")

BLU.db.professionOverrides.Alchemy.recipe_learned = { sound = "None" }
callbacks.recipe(67890, 171, "Alchemy")
check(played[5].sound == "None", "an explicit None override silences that profession's recipe sound")

BLU.db.modules.profession = false
callbacks.skill("Alchemy", 30, 29, 150, 1)
check(#played == 5, "a disabled profession module plays nothing")

-- Resolver edge cases.
BLU.db.professionOverrides = { Alchemy = { profession_skillup = { volume = "low" } } }
local sound, volume, channel = BLU.GetProfessionSoundOverride("profession_skillup", "Alchemy")
check(sound == nil and volume == "low" and channel == nil,
    "partial overrides return only the fields that are set")
sound, volume, channel = BLU.GetProfessionSoundOverride("profession_skillup", "Blacksmithing")
check(sound == nil and volume == nil and channel == nil, "unknown professions resolve nothing")
sound, volume, channel = BLU.GetProfessionSoundOverride("profession_skillup", nil)
check(sound == nil and volume == nil and channel == nil, "invalid arguments resolve nothing")

-- Source wiring.
local function read(path)
    local file = assert(io.open(path, "r"))
    local text = file:read("*a")
    file:close()
    return text
end
local config = read("core/systems/config.lua")
local registry = read("core/systems/registry.lua")
local panel = read("core/interface/options/professions.lua")
local soundPanel = read("core/interface/options/sound_panel.lua")

check(config:find("professionOverrides = {}", 1, true),
    "the shared defaults declare the professionOverrides table")
check(registry:find("channelOverride = playOptions and playOptions.channelOverride or nil", 1, true),
    "the registry passes caller channel overrides into playback")
check(registry:find("local function IsProfessionSound(category)", 1, true)
    and registry:find("if IsProfessionSound(options.categoryOverride) then", 1, true)
    and registry:find('return (BLU.db and BLU.db.soundChannel) or "Master"', 1, true),
    "profession playback resolves the General sound channel, not a profession channel")
check(panel:find("BLU.CreateSoundSubpages(content, labels, math.max(4, #labels))", 1, true),
    "the professions page uses the shared one-row sub-page bar")
check(panel:find('local labels = { "Global" }', 1, true),
    "every learned profession is a real sub-page after Global")
check(not panel:find("CreateChannelOverrideControl", 1, true),
    "profession pages have no independent channel selector")
check(panel:find("OverrideAccessors(profession, event.key)", 1, true),
    "override rows store through the override accessors")
check(soundPanel:find('"Use Global"', 1, true),
    "override sound rows can hand selection back to the Global row")
check(soundPanel:find("local function readSound()", 1, true)
    and soundPanel:find("local function writeSound(value)", 1, true),
    "the shared sound row routes selection through accessors")

-- Profile copy with the real framework database (skipped without a checkout).
local function frameworkSource()
    local function usable(path)
        local file = io.open(path .. "/core/systems/database.lua", "rb")
        if file then file:close() return true end
        return false
    end
    local candidates = { os.getenv("RGXFW_PATH") or "", "../RGX-Framework", "../fw-approved-test" }
    for _, path in ipairs(candidates) do
        if path ~= "" and usable(path) then return path end
    end
    return nil
end
local framework = frameworkSource()
if not framework then
    print("PROFESSION OVERRIDES OK (profile-copy leg skipped: no RGX-Framework checkout)")
    return
end

_G.UnitName = function() return "Tester" end
_G.GetRealmName = function() return "TestRealm" end
local RGX = { _databases = {}, API = {} }
function RGX:Print() end
function RGX:Debug() end
function RGX:Error(message) error(message) end
function RGX:DeepCopy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = self:DeepCopy(child) end
    return copy
end
function RGX:MergeTable(target, defaults)
    for key, value in pairs(defaults) do if target[key] == nil then target[key] = value end end
end
_G.RGXFramework = RGX
assert(loadfile(framework .. "/core/systems/database.lua"))("RGX-Framework", RGX)

_G.BLUDB = { activeProfile = "Default", profiles = { Default = { enabled = true } } }
local db = RGX:NewDatabase("BLUDB", { professionOverrides = {} })
db.professionOverrides = {
    Alchemy = { channel = "SFX", profession_skillup = { sound = "blu_levelup_01", volume = "high" } },
}
check(db:CopyProfile("Default", "Copy"), "the framework copies the profile")
local copied = db.professionOverrides and db.professionOverrides.Alchemy
check(copied and copied.channel == "SFX"
    and copied.profession_skillup
    and copied.profession_skillup.sound == "blu_levelup_01"
    and copied.profession_skillup.volume == "high",
    "profile copy carries the per-profession overrides verbatim")

print("PROFESSION OVERRIDES OK (resolution, playback, storage, profile copy)")
