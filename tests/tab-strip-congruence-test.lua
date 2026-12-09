-- The tab strip owns a fixed footprint. A client with fewer pages must not
-- float the content card upward, and a client with more pages must grow rather
-- than clip.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

local tabsChunk = assert(loadstring(read("core/interface/options/tabs.lua"), "tabs.lua"))

local function measure(tabs)
    _G.BLU = {
        Modules = {},
        OptionsTabs = tabs,
        PrintDebug = function() end,
    }
    tabsChunk("BLU")
    local Tabs = assert(BLU.Modules.tabs, "tabs module registers itself")
    return Tabs:GetContainerHeight(), Tabs:GetRowCount(), Tabs:GetLayoutRows()
end

local function management(count)
    local tabs = {}
    for column = 1, count do
        tabs[#tabs + 1] = { text = "M" .. column, row = 1, col = column, section = "management" }
    end
    return tabs
end

local function features(tabs, rows, lastRowColumns)
    for row = 1, rows do
        local columns = (row == rows) and lastRowColumns or 4
        for column = 1, columns do
            tabs[#tabs + 1] = { text = "F" .. row .. column, row = row, col = column }
        end
    end
    return tabs
end

-- Retail: 4 management + 16 feature pages over four rows.
local retail = features(management(4), 4, 4)
-- Forever: 4 management + 11 feature pages over three rows.
local forever = features(management(4), 3, 3)
-- Classic Era/TBC: 4 management + 7 feature pages over two rows.
local classic = features(management(4), 2, 3)
-- A future client that needs a sixth layout row grows instead of clipping.
local future = features(management(4), 5, 4)

local retailHeight, retailRows, retailLayout = measure(retail)
local foreverHeight, foreverRows, foreverLayout = measure(forever)
local classicHeight, classicRows, classicLayout = measure(classic)
local futureHeight, _, futureLayout = measure(future)

assert(retailRows == 5, "Retail keeps its five layout rows")
assert(foreverRows == 4, "Forever naturally needs four layout rows")
assert(classicRows == 3, "Classic naturally needs three layout rows")
assert(retailLayout == 5 and foreverLayout == 5 and classicLayout == 5,
    "every supported client reserves the same five-row footprint")
assert(futureLayout == 6 and futureHeight > retailHeight,
    "a client with more rows grows the strip instead of clipping")

assert(retailHeight == foreverHeight and retailHeight == classicHeight,
    "the content card starts at the same Y on every supported client")
assert(retailHeight == 148,
    "the fixed footprint matches the approved Retail geometry (148px)")

print("TAB STRIP CONGRUENCE OK (fixed 5-row footprint, identical content top, future growth)")
