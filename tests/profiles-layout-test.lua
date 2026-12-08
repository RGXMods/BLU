-- The Profiles page must reserve a bottom inset below the Presets card so its
-- border is not clipped by the options scroll page on any flavor.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a")
    file:close()
    return source
end

local function check(condition, message)
    if not condition then error("CHECK FAILED: " .. message, 2) end
end

local profiles = read("core/interface/options/profiles.lua")
local pageHeight = tonumber((assert(profiles:match("CreateOptionsScrollPage%(cardsHost,%s*(%d+)%)"),
    "Profiles scroll-page height not found")))
local savedHeight = tonumber((assert(profiles:match("mainSection:SetHeight%((%d+)%)"),
    "Saved Profiles section height not found")))
local presetHeight = tonumber((assert(profiles:match("presetsSection:SetHeight%((%d+)%)"),
    "Presets section height not found")))
local gap = tonumber((assert(profiles:match('presetsSection:SetPoint%("TOPLEFT", mainSection, "BOTTOMLEFT", 0, %-(%d+)%)'),
    "Profiles section gap not found")))

check(pageHeight >= savedHeight + gap + presetHeight + 8,
    string.format("Profiles page %d must leave at least 8px below the %dpx Presets card",
        pageHeight, presetHeight))

print(string.format("PROFILES LAYOUT OK (%dpx page, %dpx cards, 8px bottom inset)",
    pageHeight, savedHeight + gap + presetHeight))
