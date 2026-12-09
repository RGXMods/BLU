-- The General page has two left cards (Core, Behavior) and one right card
-- (Sound Output). The right card must end on the same bottom edge as the left
-- column, and the volume slider must still fit inside it.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

local source = read("core/interface/options/general.lua")
local function number(pattern, label)
    local value = source:match(pattern)
    assert(value, label .. " not found")
    return tonumber(value)
end

local coreHeight = number("coreSection:SetHeight%((%d+)%)", "Core height")
local behaviorHeight = number("behaviorSection:SetHeight%((%d+)%)", "Behavior height")
local soundHeight = number("soundSection:SetHeight%((%d+)%)", "Sound Output height")
local gap = number('behaviorSection:SetPoint%("TOPLEFT", coreSection, "BOTTOMLEFT", 0, %-(%d+)%)',
    "left-card gap")
local coreTop = number('coreSection:SetPoint%("TOPLEFT", content, "TOPLEFT", 0, %-(%d+)%)',
    "Core top offset")
local soundTop = number('soundSection:SetPoint%("TOPLEFT", content, "TOP", 4, %-(%d+)%)',
    "Sound Output top offset")
local sliderTop = number('volumeSlider:SetPoint%("TOPLEFT", soundSection.content, "TOPLEFT", 8, %-(%d+)%)',
    "volume slider top offset")

assert(coreHeight == behaviorHeight,
    "the two left cards must stay the same height")
assert(soundHeight == coreHeight + gap + behaviorHeight,
    string.format("Sound Output %d must equal Core %d + gap %d + Behavior %d",
        soundHeight, coreHeight, gap, behaviorHeight))
assert(coreTop == soundTop,
    "both columns must start at the same top edge")

-- The section body is the card height minus the 42px header and 12px footer.
local bodyHeight = soundHeight - 42 - 12
assert(bodyHeight - sliderTop >= 40,
    string.format("the volume slider needs 40px but only %dpx remain", bodyHeight - sliderTop))

print(string.format("GENERAL LAYOUT OK (%dpx columns, %dpx gap, %dpx slider room)",
    soundHeight, gap, bodyHeight - sliderTop))
