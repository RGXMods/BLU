--=====================================================================================
-- BLU - interface/options/reputation.lua
-- Reputation options: global triggers plus one sound trigger per known faction.
-- Top-level faction headers own pages. Up to eight factions fit on one page in
-- two columns; a ninth starts a real page instead of a scrolling canvas.
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]

local SPACING = BLU.Modules.design.OptionsLayout
local FACTION_ROW_STRIDE = SPACING.soundRowHeight + SPACING.gap
local FACTION_ROW_GAP = SPACING.gap
local TWO_COLUMN_MINIMUM = 5
local REPUTATION_PAGE_SIZE = 8

local function PageCount(count)
    return math.max(1, math.ceil(count / REPUTATION_PAGE_SIZE))
end

local function ColumnsFor(count)
    return count >= TWO_COLUMN_MINIMUM and 2 or 1
end

-- Exposed so the layout contract is testable without a game client.
BLU.ReputationLayout = {
    pageSize = REPUTATION_PAGE_SIZE,
    pageCount = PageCount,
    columnsFor = ColumnsFor,
}

local function FactionCount()
    local RGX = _G.RGXFramework
    if RGX and RGX.API and type(RGX.API.GetFactionCount) == "function" then
        return tonumber(RGX.API.GetFactionCount()) or 0
    end
    return 0
end

local function FactionData(index)
    local RGX = _G.RGXFramework
    if RGX and RGX.API and type(RGX.API.GetFactionDataByIndex) == "function" then
        return RGX.API.GetFactionDataByIndex(index)
    end
    return nil
end

local function ScanReputationCategories()
    local categories = {}
    local current = nil

    for index = 1, FactionCount() do
        local data = FactionData(index)
        if data and data.name then
            if data.isHeader and not data.isChild then
                current = { name = data.name, factions = {} }
                categories[#categories + 1] = current
                if data.isHeaderWithRep and data.factionID then current.factions[#current.factions + 1] = data end
            else
                if not current then
                    current = { name = "Other", factions = {} }
                    categories[#categories + 1] = current
                end
                if data.factionID and (not data.isHeader or data.isHeaderWithRep) then
                    current.factions[#current.factions + 1] = data
                end
            end
        end
    end

    local populated = {}
    for _, category in ipairs(categories) do
        if #category.factions > 0 then populated[#populated + 1] = category end
    end
    return populated
end

local function BuildSoundRows(pageFrame, entries)
    local pageCount = PageCount(#entries)
    local pages = { pageFrame }
    local pager
    if pageCount > 1 then
        pager = _G.RGXFramework:GetUI():CreatePager(pageFrame, { pages = pageCount })
        pages = pager.frames
    end

    local layout = {}
    for pageIndex = 1, pageCount do
        local frame = pages[pageIndex]
        local first = (pageIndex - 1) * REPUTATION_PAGE_SIZE + 1
        local last = math.min(#entries, first + REPUTATION_PAGE_SIZE - 1)
        local rows = {}
        for index = first, last do
            local entry = entries[index]
            local host = CreateFrame("Frame", nil, frame)
            host:SetHeight(SPACING.soundRowHeight)
            BLU.CreateSoundDropdown(host, "reputation", entry.name, 0, entry.triggerId, "reputation")
            rows[#rows + 1] = host
        end
        layout[pageIndex] = { frame = frame, rows = rows, count = last - first + 1 }
    end

    local function LayoutRows()
        for _, page in ipairs(layout) do
            local availableWidth = page.frame:GetWidth()
            if not availableWidth or availableWidth <= 0 then availableWidth = pageFrame:GetWidth() or 600 end
            if availableWidth <= 0 then availableWidth = 600 end
            local columns = ColumnsFor(page.count)
            local rowWidth = columns == 2
                and math.max(120, (availableWidth - FACTION_ROW_GAP) / 2)
                or availableWidth
            for index, host in ipairs(page.rows) do
                local column = (index - 1) % columns
                local visualRow = math.floor((index - 1) / columns)
                host:ClearAllPoints()
                host:SetPoint("TOPLEFT", page.frame, "TOPLEFT",
                    column * (rowWidth + FACTION_ROW_GAP), -(visualRow * FACTION_ROW_STRIDE))
                host:SetWidth(rowWidth)
            end
        end
    end

    for _, page in ipairs(layout) do
        page.frame:HookScript("OnSizeChanged", LayoutRows)
        page.frame:HookScript("OnShow", LayoutRows)
    end
    pageFrame:HookScript("OnShow", LayoutRows)
    LayoutRows()
    return pager
end

function BLU.CreateReputationSoundContent(content, header)
    local categories = ScanReputationCategories()

    if header and header.description then
        header.description:SetText("Rank-up and individual faction sounds")
    end

    local labels = { "Global" }
    for _, category in ipairs(categories) do labels[#labels + 1] = category.name end

    -- Keep the category bar on one row. Wrapping it to a second row consumes
    -- the height the eight-faction grid needs under the fixed tab strip.
    local pager = BLU.CreateSoundSubpages(content, labels, math.max(4, #labels))
    content.reputationPager = pager

    local global = { { name = "Reputation Rank-Up Sound" } }
    if BLU.Catalog and BLU.Catalog.target == "forever" then
        global[#global + 1] = { name = "New Faction Discovered Sound", triggerId = "factiondiscovery" }
    end
    BuildSoundRows(pager.frames[1], global)

    for index, category in ipairs(categories) do
        local entries = {}
        for _, data in ipairs(category.factions) do
            entries[#entries + 1] = {
                name = data.name,
                triggerId = "reputation_faction_" .. tostring(data.factionID),
            }
        end
        BuildSoundRows(pager.frames[index + 1], entries)
    end
end
