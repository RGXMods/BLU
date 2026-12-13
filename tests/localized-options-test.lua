-- Exercise what the options code actually hands to the UI. Key parity alone
-- cannot catch a hardcoded label or routing by a translated caption.
local framework = os.getenv("RGXFW_PATH") or "../RGX-Framework"
local function read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end
local version = assert(read("BLU.toc"):match("## Version: ([^%s]+)"))
local function noop() end
local function withStyle(_, _, build) return build() end
local function widget()
    return setmetatable({
        CreateTexture = widget, CreateFontString = widget,
        SetText = function(self, text) self.text = text end,
        GetFont = function() return "font", 11, "" end,
        IsShown = function() return true end,
    }, { __index = function(_, key)
        if key:match("^Set") or key == "ClearAllPoints" or key == "HookScript" or key == "EnableMouse"
            or key == "Show" or key == "RegisterForClicks" then return noop end
    end })
end

local function loadClient(locale, interface, manifest)
    local design = {
        WithStyle = withStyle, WithTheme = withStyle, IsOverride = function() return false end,
        Colors = { Primary = {} }, Backdrops = {},
        CreateSection = function() local w = widget(); w.content = widget(); return w end,
        CreateCheckbox = function() local w = widget(); w.check = widget(); return w end,
    }
    local ui = {}
    function ui:CreateButton(_, opts)
        local w = widget()
        w.label, w.border, w.bg, w.opts = widget(), widget(), widget(), opts
        return w
    end
    function ui:CreateContextMenu(opts) self.menu = opts end
    function ui:CreateSlider(_, opts) self.slider = opts; return widget() end
    function ui:CreateConfigDialog() local w = widget(); w.titleText = widget(); return w end
    function ui:CreateLabel(_, opts) local w = widget(); w.text = opts.text; return w end
    local addon = {
        Modules = { design = design }, db = {}, PrintDebug = noop,
        Hex = function() return "" end, Color = noop, TextColor = noop,
    }
    local env = setmetatable({
        BLU = addon, GetLocale = function() return locale end,
        GetBuildInfo = function() return nil, nil, nil, interface end,
        RGXFramework = {
            GetUI = function() return ui end, GetDropdowns = function() return ui end,
            GetDesign = function() return design end,
        },
        CreateFrame = widget, hooksecurefunc = noop, GetCVar = function() return "0.7" end,
        StaticPopupDialogs = {}, UIDropDownMenu_SetWidth = noop, UIDropDownMenu_Initialize = noop,
        UIDropDownMenu_SetText = noop, UIDropDownMenu_SetSelectedValue = noop,
    }, { __index = _G })
    env._G = env
    setfenv(assert(loadfile(framework .. "/libraries/locale/locale.lua")), env)("RGX-Framework", { RegisterModule = noop })
    for path in manifest:gmatch('<Script file="([^"]+)"') do
        local page = path:match("^core/interface/options/(.+)%.lua$")
        if path:match("^Localization/") or path:match("^core/catalogs/")
            or (page and page:match("^tabs")) or page == "main" or page == "general"
            or page == "profiles" or page == "sounds" then
            setfenv(assert(loadfile(path)), env)("BLU")
        end
    end
    addon.Modules.tabs:Init()
    return addon, ui
end

local function checkOptions(addon, ui, locale, interface)
    local L, index, translated = addon.L, {}, {}
    for _, value in pairs(L) do translated[value] = true end
    for i, tab in ipairs(addon.OptionsTabs) do
        assert(tab.id and not index[tab.id], "missing or duplicate tab ID")
        assert(translated[tab.text], locale .. " unlocalized tab: " .. tab.text)
        index[tab.id] = i
    end
    local function tab(id) return addon.OptionsTabs[assert(index[id], id)] end
    assert(tab("general").text == L.GENERAL_TAB and tab("profiles").text == L.PROFILES_TAB)
    assert(tab("sounds").text == L.SOUNDS_TAB and tab("textures").text == L.TEXTURES_TAB)
    assert(tab("textures").greyed and not index.debug, "Textures stays disabled; Debug belongs in the header")
    if interface == 16001 then
        assert(tab("achievement").text == L.LEGACY_TAB and tab("achievement").eventType == "achievement")
        assert(tab("profession").text == L.PROFESSIONS_TAB)
    elseif interface == 120107 or interface == 50504 then
        assert(tab("achievement").text == L.EVENT_ACHIEVEMENT and tab("battlepet").text == L.BATTLEPETS_TAB)
    else
        assert(not index.achievement and not index.battlepet and not index.music)
    end
    if locale == "deDE" then
        assert(tab("sounds").text == "Sounds" and tab("general").text == "Allgemein")
        if index.housing then assert(tab("housing").text == "Wohnsitz") end
    elseif locale == "frFR" and index.hardcore then
        assert(tab("hardcore").text == "Hardcore")
    end

    addon.CreatePageHeader = noop
    addon.CreateGeneralPanel(widget())
    assert(ui.slider.label == L.CHANNEL_VOLUME and ui.slider.storage.volume == 70)
    local dialog = addon.Modules.options:ShowCurrentChangelog()
    assert(dialog.titleText.text == addon:Loc("CHANGELOG_TITLE", version))
    for _, note in ipairs({ L.CHANGELOG_DEBUG, L.CHANGELOG_TEXTURES, L.CHANGELOG_VOLUME }) do
        assert(dialog.changelogText.text:find(note, 1, true), locale .. " missing release note")
    end

    -- A duplicate caption and replaced panel builders must not change routing.
    tab("profiles").text, tab("sounds").text = "Sounds", "Identical"
    tab("general").text = "Identical"
    local panel = { contents = {}, SelectTab = function(self, i) self.selected = i end }
    addon.OptionsPanel = panel
    for i in ipairs(addon.OptionsTabs) do panel.contents[i] = widget() end
    local function button(id)
        local spec = tab(id)
        return addon.CreateTabButton(widget(), spec.text, index[id], spec.row, spec.col, panel, spec.icon)
    end
    local general, profiles, sounds = button("general"), button("profiles"), button("sounds")
    assert(general.opts.tooltipBody == addon:Loc("NAV_OPEN", "Identical"))
    profiles.opts.onClick(profiles, "RightButton")
    assert(not ui.menu and panel.selected == index.profiles)
    sounds.opts.onClick(sounds, "RightButton")
    assert(ui.menu.items[1].text == L.NAV_MANAGE_SOUNDS and sounds.opts.tooltipBody == L.NAV_SOUNDS_TOOLTIP)
    ui.menu.items[1].func()
    assert(panel.selected == index.sounds)
    local rebuilt
    addon.CreateProfilesPanel = function(content) rebuilt = content end
    addon.CreateSoundsPanel = addon.CreateProfilesPanel
    assert(addon.RefreshProfilesUI() and rebuilt == panel.contents[index.profiles])
    assert(addon.RefreshSoundPackUI() and rebuilt == panel.contents[index.sounds])
end

local locales = assert(read("BLU.toc"):match("## X%-Localizations: ([^\r\n]+)"))
local cases = 0
for _, toc in ipairs({ "BLU", "BLU_Forever", "BLU_Vanilla", "BLU_TBC", "BLU_Mists" }) do
    local metadata = read(toc .. ".toc")
    local interface = tonumber(metadata:match("## Interface: (%d+)"))
    local manifest = read(assert(metadata:match("(BLU[%w_]*%.xml)")))
    for locale in locales:gmatch("%a+") do
        local addon, ui = loadClient(locale, interface, manifest)
        checkOptions(addon, ui, locale, interface)
        cases = cases + 1
    end
end
assert(cases == 60, "expected 12 locales across 5 clients")
print("Localized options OK: 60 cases for tabs, menu and refresh routing, volume and release notes")
