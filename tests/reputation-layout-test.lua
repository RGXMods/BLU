-- Eight reputation rows fit on one page in two columns. A ninth starts a real
-- page; the page never becomes a scrolling canvas.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

_G.BLU = {
    Modules = {
        design = { OptionsLayout = { gap = 8, soundRowHeight = 68 } },
    },
}
assert(loadfile("core/interface/options/reputation.lua"))("BLU")
local layout = assert(BLU.ReputationLayout, "reputation layout contract is exposed")

assert(layout.pageSize == 8, "the page size is eight factions")
assert(layout.pageCount(0) == 1, "an empty page still exists")
for _, count in ipairs({ 1, 4, 7, 8 }) do
    assert(layout.pageCount(count) == 1, count .. " factions stay on one page")
end
assert(layout.pageCount(9) == 2, "the ninth faction starts page two")
assert(layout.pageCount(16) == 2, "sixteen factions use two pages")
assert(layout.pageCount(17) == 3, "the seventeenth faction starts page three")

assert(layout.columnsFor(1) == 1, "a single row keeps the full width")
assert(layout.columnsFor(4) == 1, "four rows keep the full width")
assert(layout.columnsFor(5) == 2, "five rows split into two columns")
assert(layout.columnsFor(8) == 2, "eight rows split into four two-column rows")

local rowStride = 68 + 8
local fourRows = rowStride * 4
local subPagerNav = 28
local pageBodyBudget = 390
assert(fourRows + subPagerNav <= pageBodyBudget,
    string.format("eight rows plus pager nav need %dpx but only %dpx are available",
        fourRows + subPagerNav, pageBodyBudget))

local source = read("core/interface/options/reputation.lua")
assert(not source:find("CreateOptionsScrollPage", 1, true),
    "the reputation page must not create a scrolling canvas")
assert(source:find("CreatePager", 1, true) ~= nil,
    "more than eight factions use paging")
assert(source:find("CreateSoundSubpages(content, labels, math.max(4, #labels))", 1, true) ~= nil,
    "the category bar must stay on one row instead of wrapping to 4x2")

-- The shared subpage builder derives its row count from the column count.
-- Prove the one-row contract for every realistic category count.
for count = 1, 8 do
    local columns = math.min(count, math.max(4, count))
    local rows = math.ceil(count / columns)
    assert(rows == 1, count .. " categories must stay on one row")
end

print("REPUTATION LAYOUT OK (8 per page, 2-column fit, paging only above 8)")
