-- The Profiles page pins the Presets card to the page bottom with a fixed
-- inset and lets the Saved Profiles card absorb the leftover height. That keeps
-- the bottom border inside the page on every flavor, including the taller
-- Classic panels, instead of leaving a dead band under the last card.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a")
    file:close()
    return source
end

local function check(condition, message)
    if not condition then error("CHECK FAILED: " .. message, 2) end
end

local function mainSectionStretches(source)
    return source:match('mainSection:SetPoint%("BOTTOMLEFT"') ~= nil
        and source:match("mainSection:SetHeight") == nil
end

local profiles = read("core/interface/options/profiles.lua")
local pageHeight = tonumber((assert(profiles:match("CreateOptionsScrollPage%(cardsHost,%s*(%d+)%)"),
    "Profiles scroll-page height not found")))
local presetHeight = tonumber((assert(profiles:match("presetsSection:SetHeight%((%d+)%)"),
    "Presets section height not found")))
local bottomInset = tonumber((assert(profiles:match('presetsSection:SetPoint%("BOTTOMLEFT", cardsCanvas, "BOTTOMLEFT", 0, (%d+)%)'),
    "Presets bottom anchor not found")))
local gap = tonumber((assert(profiles:match('mainSection:SetPoint%("BOTTOMLEFT", presetsSection, "TOPLEFT", 0, (%d+)%)'),
    "Profiles section gap not found")))

check(pageHeight >= presetHeight + bottomInset,
    string.format("Profiles page %d must leave at least %dpx below the %dpx Presets card",
        pageHeight, bottomInset, presetHeight))
check(mainSectionStretches(profiles),
    "Saved Profiles must stretch to the Presets card instead of a fixed height")
check(gap > 0, "Saved Profiles and Presets must keep a positive gap")

print(string.format("PROFILES LAYOUT OK (%dpx page, %dpx Presets, %dpx bottom inset, %dpx gap)",
    pageHeight, presetHeight, bottomInset, gap))
