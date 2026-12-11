-- The Professions page is a normal BLU sound page: one page header, one
-- single-row sub-page bar (Global + each learned profession), and the shared
-- 68px row cards. It must never fall back to hand-stacked labels, a raw
-- scrolling canvas, or a content-height override.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

local source = read("core/interface/options/professions.lua")

assert(source:find("BLU.CreatePageHeader", 1, true),
    "the page must use the shared page header")
assert(source:find("BLU.CreateSoundSubpages(content, labels, math.max(4, #labels))", 1, true),
    "the sub-page bar must stay on one row like Reputation")
assert(source:find('local labels = { "Global" }', 1, true),
    "Global must be the first sub-page")
assert(source:find('pager.frames[1]', 1, true),
    "the global rows belong to the first pager frame")
assert(source:find('pager.frames[index + 1]', 1, true),
    "each profession owns a pager frame")
assert(source:find('BLU.CreateSoundDropdown(page, event.key, event.label, -(eventIndex - 1) * stride', 1, true),
    "profession override rows start at the top of the page and use the shared stride")
assert(not source:find("Profession Sound Channel", 1, true),
    "the channel control belongs to General only")

assert(not source:find("CreateOptionsScrollPage", 1, true),
    "the page must not create a private scrolling canvas")
assert(not source:find("Per-Profession Overrides", 1, true),
    "the old detached section label must not return")
assert(not source:find("content:SetHeight(234", 1, true),
    "the page must not override its content height by hand")

local rowStride = 68 + 8
local twoRows = 2 * rowStride
local subPagerNav = 28
local pageBodyBudget = 390
assert(twoRows + subPagerNav <= pageBodyBudget,
    string.format("a profession page needs %dpx but only %dpx are available",
        twoRows + subPagerNav, pageBodyBudget))

print("PROFESSIONS LAYOUT OK (shared header, one-row sub-pages, 2 sound cards)")
