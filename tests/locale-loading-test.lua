local framework = os.getenv("RGXFW_PATH") or "../RGX-Framework"
local locales = { "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ptPT", "ruRU", "zhCN", "zhTW" }
local localizedKeys = {
    "UNKNOWN", "WELCOME_MESSAGE", "WELCOME_VERSION", "MINIMAP_STATUS",
    "MINIMAP_ENABLED", "MINIMAP_DISABLED", "MINIMAP_LEFT_CLICK",
    "MINIMAP_OPEN_OPTIONS", "MINIMAP_LEFT_DRAG", "MINIMAP_MOVE",
    "MINIMAP_CTRL_RIGHT_CLICK", "MINIMAP_HIDE", "CMD_ICON_SHOWN",
    "CMD_ICON_HIDDEN", "CMD_ICON_USAGE",
    "GENERAL_TAB", "GENERAL_DESCRIPTION", "GENERAL_DATABASE_UNAVAILABLE", "GENERAL_CORE",
    "GENERAL_WELCOME", "GENERAL_WELCOME_TOOLTIP", "GENERAL_MINIMAP", "GENERAL_MINIMAP_TOOLTIP",
    "GENERAL_BEHAVIOR", "GENERAL_MUTE_INSTANCES", "GENERAL_MUTE_INSTANCES_TOOLTIP",
    "GENERAL_MUTE_COMBAT", "GENERAL_MUTE_COMBAT_TOOLTIP", "GENERAL_SOUND_OUTPUT",
    "GENERAL_SOUND_OUTPUT_DESCRIPTION", "GENERAL_SOUND_CHANNEL", "GENERAL_SOUND_CHANNEL_TOOLTIP",
    "CHANNEL_VOLUME", "GENERAL_CHANNEL_VOLUME_TOOLTIP", "SOUND_CHANNEL_MASTER",
    "SOUND_CHANNEL_SFX", "SOUND_CHANNEL_MUSIC", "SOUND_CHANNEL_AMBIENCE", "SOUND_CHANNEL_DIALOG",
}

local function loadLocale(clientLocale)
    _G.GetLocale = function() return clientLocale end
    assert(loadfile(framework .. "/libraries/locale/locale.lua"))("RGX-Framework", { RegisterModule = function() end })
    _G.BLU = { Modules = {} }
    for _, manifest in ipairs({ "BLU.xml", "BLU_Classic.xml", "BLU_Forever.xml" }) do
        local file = assert(io.open(manifest))
        local xml = file:read("*a")
        file:close()
        local expected = { "enUS" }
        for _, locale in ipairs(locales) do expected[#expected + 1] = locale end
        local count = 0
        for locale in xml:gmatch('<Script file="Localization/(%a+).lua"') do
            count = count + 1
            assert(locale == expected[count], manifest .. " locale load order differs at " .. locale)
            assert(loadfile("Localization/" .. locale .. ".lua"))("BLU")
        end
        assert(count == #expected, manifest .. " is missing a locale script")
    end
    _G.RGXLocale:NewLocale("BLU", "enUS", true).LOCALE_TEST_FALLBACK = "English fallback"
    return _G.BLU
end

local english = loadLocale("enGB")
assert(english:Loc("LOCALE_TEST_FALLBACK") == "English fallback")
assert(english:Loc("UNKNOWN") == "Unknown")
assert(english:Loc("UNDEFINED_KEY") == "UNDEFINED_KEY")

-- Full-coverage contract: every key the English base defines must exist in each
-- locale with native text and identical format specifiers.
local englishKeys = {}
for key in pairs(english.L) do
    if type(key) == "string" and key ~= "LOCALE_TEST_FALLBACK" and type(english.L[key]) == "string" then
        englishKeys[#englishKeys + 1] = key
    end
end
table.sort(englishKeys)
assert(#englishKeys >= 200, "English base unexpectedly small: " .. #englishKeys)

local function placeholders(text)
    local out = {}
    for token in text:gmatch("%%[0-9%%$%%-%%+%%. ]*[a-zA-Z]") do out[#out + 1] = token end
    return table.concat(out, "|")
end

for _, locale in ipairs(locales) do
    local addon = loadLocale(locale)
    for _, key in ipairs(localizedKeys) do
        local text = rawget(addon.L, key)
        assert(type(text) == "string" and text ~= "", locale .. " is missing " .. key)
    end
    for _, key in ipairs(englishKeys) do
        local text = rawget(addon.L, key)
        assert(type(text) == "string" and text ~= "", locale .. " is missing key " .. key)
        assert(not text:find("\239\191\189", 1, true), locale .. " has a replacement character in " .. key)
        assert(not text:find("??", 1, true), locale .. " has question-mark damage in " .. key)
        assert(placeholders(text) == placeholders(english.L[key]),
            locale .. " changed the format placeholders in " .. key)
    end
    local version = addon:Loc("WELCOME_VERSION", "v9.1.8")
    assert(version:find("v9.1.8", 1, true), locale .. " omitted the version argument")
    assert(addon:Loc("LOCALE_TEST_FALLBACK") == "English fallback", locale .. " lost fallback")
    assert(addon:Loc("CMD_ICON_HIDDEN"):find("/blu icon on", 1, true), locale .. " translated the command")
end

print("BLU locale load order, translated welcome/minimap and General strings, and enUS fallback OK")
