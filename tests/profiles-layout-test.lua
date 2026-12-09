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

-- The fixed five-row tab strip leaves a shorter viewport than the old
-- per-client grid. The page must fit the minimum card heights, and the Presets
-- card must shrink before the scroll page hides its bottom border.
local PAGE_BUDGET = 280
local MIN_SAVED_PROFILES_HEIGHT = 132

local adaptive = assert(profiles:match("math%.max%((%d+),%s*math%.min%((%d+),%s*hostHeight"),
    "adaptive Presets height not found")
local minPresetHeight = tonumber(adaptive)
local maxPresetHeight = tonumber((assert(profiles:match("math%.max%(%d+,%s*math%.min%((%d+),%s*hostHeight"),
    "maximum Presets height not found")))
local childInset = 42 + 12
local twoPresetRows = 8 + 30 + 22

check(maxPresetHeight == presetHeight,
    "the initial Presets height is the maximum the adaptive layout may use")
check(minPresetHeight - childInset >= twoPresetRows,
    string.format("%dpx minimum Presets card must fit two rows (%dpx content)",
        minPresetHeight, twoPresetRows))
check(pageHeight == minPresetHeight + gap + bottomInset + MIN_SAVED_PROFILES_HEIGHT,
    string.format("Profiles page %d must be the minimum card stack (%d presets + %d gap + %d inset + %d Saved Profiles)",
        pageHeight, minPresetHeight, gap, bottomInset, MIN_SAVED_PROFILES_HEIGHT))
check(pageHeight <= PAGE_BUDGET,
    string.format("Profiles page %d exceeds the %dpx content budget under the fixed tab strip",
        pageHeight, PAGE_BUDGET))
check(profiles:find("cardsHost:GetHeight()", 1, true) ~= nil
    and profiles:find('cardsHost:HookScript("OnSizeChanged"', 1, true) ~= nil,
    "the adaptive layout must read and observe the real content viewport")
check(mainSectionStretches(profiles),
    "Saved Profiles must stretch to the Presets card instead of a fixed height")
check(gap > 0, "Saved Profiles and Presets must keep a positive gap")

print(string.format("PROFILES LAYOUT OK (%dpx page, %d-%dpx Presets, %dpx bottom inset, %dpx gap)",
    pageHeight, minPresetHeight, maxPresetHeight, bottomInset, gap))
