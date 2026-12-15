-- Returning-user login must build the options panel with released Frameworks,
-- including versions that do not expose UI:CreateAddonHeader.
local function check(value, message)
    if not value then error("CHECK FAILED: " .. message, 2) end
end

local function widget(frames, kind, name, parent)
    local frame = {
        kind = kind, name = name, parent = parent,
        children = {}, regions = {}, points = {}, scripts = {},
        width = 0, height = 0, shown = true,
    }
    frames[#frames + 1] = frame
    if parent then
        parent.children[#parent.children + 1] = frame
        if kind ~= "Frame" and kind ~= "Button" and kind ~= "ScrollFrame" then
            parent.regions[#parent.regions + 1] = frame
        end
    end
    function frame:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function frame:ClearAllPoints() self.points = {} end
    function frame:SetAllPoints(other) self.allPoints = other or self.parent end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetWidth(width) self.width = width end
    function frame:SetHeight(height) self.height = height end
    function frame:GetWidth() return self.width end
    function frame:GetHeight() return self.height end
    function frame:SetBackdrop(backdrop) self.backdrop = backdrop end
    function frame:GetBackdrop() return self.backdrop end
    function frame:SetBackdropColor(...) self.backdropColor = { ... } end
    function frame:SetBackdropBorderColor(...) self.borderColor = { ... } end
    function frame:SetColorTexture(...) self.color = { ... } end
    function frame:SetTexture(texture) self.texture = texture end
    function frame:SetVertexColor(...) self.vertexColor = { ... } end
    function frame:SetText(text) self.text = text end
    function frame:GetText() return self.text end
    function frame:SetTextColor(...) self.textColor = { ... } end
    function frame:SetJustifyH(justify) self.justifyH = justify end
    function frame:SetJustifyV(justify) self.justifyV = justify end
    function frame:SetWordWrap(wrap) self.wordWrap = wrap end
    function frame:SetMaxLines(lines) self.maxLines = lines end
    function frame:SetScript(event, fn) self.scripts[event] = fn end
    function frame:HookScript(event, fn) self.scripts[event] = fn end
    function frame:RegisterForClicks(...) self.clicks = { ... } end
    function frame:Hide() self.shown = false end
    function frame:Show() self.shown = true end
    function frame:SetShown(shown) self.shown = shown end
    function frame:IsShown() return self.shown end
    function frame:IsVisible() return self.shown end
    function frame:Disable() self.disabled = true end
    function frame:SetParent(parent) self.parent = parent end
    function frame:GetChildren() return unpack(self.children) end
    function frame:GetRegions() return unpack(self.regions) end
    function frame:CreateTexture(_, layer)
        return widget(frames, "Texture", nil, self), layer
    end
    function frame:CreateFontString(_, layer, font)
        return widget(frames, "FontString", nil, self), layer, font
    end
    return frame
end

local function boot(withFrameworkHeader)
    local frames, events = {}, {}
    CreateFrame = function(kind, name, parent)
        return widget(frames, kind, name, parent)
    end
    _G.UIParent = widget(frames, "Frame", "UIParent", nil)
    _G.C_AddOns = nil
    GetAddOnMetadata = function(_, key)
        if key == "Version" then return "v9.0.0" end
    end
    _G.Settings = nil
    IsLoggedIn = function() return false end
    InterfaceOptions_AddCategory = function(panel) panel.registered = true end

    local returningProfile = {
        enabled = true,
        debugMode = true,
        selectedSounds = { levelup = "kingdom_hearts_3" },
        soundVolumes = { levelup = "high" },
        modules = { combat = true },
        legacyMarker = "preserve-me",
    }
    _G.BLUDB = { activeProfile = "Default", profiles = { Default = returningProfile } }

    local tabs = {}
    function tabs:SetContainer(container) self.container = container end
    function tabs:GetContainerHeight() return 62 end
    function tabs:RefreshLayout() return 1 end

    local design = {
        Backdrops = { Dark = { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 } },
        Colors = { Primary = { 0.02, 0.87, 0.98 } },
    }
    function design:Build(fn) return fn() end

    _G.BLU = {
        db = returningProfile,
        version = "v9.0.0",
        Modules = { design = design, tabs = tabs },
        LoadedModules = {},
        Catalog = { modules = {} },
        ModuleSettingKeys = {},
        ModuleLegacyToggles = {},
        OptionsTabs = {
            { text = "General", row = 1, col = 1, create = function(content) content.created = true end },
            { id = "debug", text = "Debug", row = 1, col = 1, hidden = true, create = function(content)
                content.debugCreated = true
                content.Refresh = function() content.debugRefreshes = (content.debugRefreshes or 0) + 1 end
            end },
        },
    }
    local BLU = _G.BLU
    function BLU.Hex() return "|cff05dffa" end
    function BLU.Color(_, ...) return ... end
    function BLU.TextColor(_, ...) return ... end
    function BLU:PrintDebug() end
    function BLU:Print() end
    function BLU:PrintError(message) error(message) end
    function BLU:ShowWelcomeMessage() end
    function BLU:RegisterEvent(event, fn) events[event] = fn end
    function BLU:UnregisterEvent(event) events[event] = nil end
    function BLU:RegisterModule() end
    function BLU.CreateTabButton(parent, text)
        local tab = widget(frames, "Button", "Tab" .. text, parent)
        function tab:SetActive(active) self.active = active end
        return tab
    end

    local modernCalls = 0
    local configDialogs = 0
    local ui = {}
    function ui:CreateConfigDialog()
        configDialogs = configDialogs + 1
        return widget(frames, "Frame", "UnexpectedDebugDialog", UIParent)
    end
    if withFrameworkHeader then
        function ui:CreateAddonHeader(parent, opts)
            modernCalls = modernCalls + 1
            local header = widget(frames, "Frame", nil, parent)
            header:SetHeight(64)
            header.modernOpts = opts
            return header
        end
    end
    _G.RGXFramework = { GetUI = function() return ui end }

    assert(loadfile("core/interface/options/main.lua"))("BLU")
    assert(loadfile("core/initialization.lua"))("BLU")
    check(type(events.PLAYER_LOGIN) == "function", "the real login bootstrap registers")
    events.PLAYER_LOGIN("PLAYER_LOGIN")

    local panel = BLU.OptionsPanel
    check(panel and panel.registered, "returning settings reach a registered options panel")
    check(panel._activeTab == 1 and panel.contents[1].created, "the initial options page is built")
    check(BLU.debugMode == true, "the saved debug setting is restored")
    check(returningProfile.legacyMarker == "preserve-me", "returning settings are not rewritten")
    check(events.PLAYER_LOGIN == nil and events.PLAYER_ENTERING_WORLD == nil,
        "the one-shot login handlers unregister after success")

    local header
    for _, child in ipairs(panel._body.children) do
        if child.height == 64 then header = child break end
    end
    check(header ~= nil, "the options header is created")
    if withFrameworkHeader then
        check(modernCalls == 1 and header.modernOpts.version == "v9.0.0",
            "newer Frameworks keep using their shared addon header")
    else
        check(modernCalls == 0, "the released-Framework path does not call the missing method")
        local texts = {}
        for _, region in ipairs(header.regions) do texts[region.text or ""] = true end
        check(texts["v9.0.0"], "the compatibility header shows the addon version")
        check(texts["by DonnieDice"], "the compatibility header shows the addon author")
    end

    if withFrameworkHeader then
        header.modernOpts.onDebug()
    else
        BLU.Modules.options:OpenDebugPage()
    end
    check(panel._activeTab == 2 and panel.contents[2].debugCreated,
        "the header callback selects the hidden in-panel Debug page")
    check(panel.contents[2].shown and not panel.contents[1].shown,
        "Debug replaces the visible page instead of opening another window")
    check(panel.contents[2].debugRefreshes == 1, "selecting Debug refreshes its master state")
    check(configDialogs == 0, "the Debug path never creates a floating config dialog")
    panel:SelectTab(1)
    check(not panel.contents[2].shown and panel.contents[1].shown, "switching away hides the Debug page")
    BLU.Modules.options:OpenDebugPage()
    check(panel._activeTab == 2 and panel.contents[2].debugRefreshes == 2,
        "reopening Debug refreshes the existing page again")
    BLU:RebuildOptionsBody()
    check(panel._activeTab == 2 and panel.contents[2].debugCreated,
        "rebuilding the options body preserves the active Debug page")
    check(configDialogs == 0, "rebuild still creates no Debug popout")
end

boot(false)
boot(true)
print("OPTIONS LOGIN COMPATIBILITY OK (returning BLUDB, released and current Framework headers)")
