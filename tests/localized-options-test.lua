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
local function deepCopy(_, value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = deepCopy(nil, child) end
    return copy
end
local function widget()
    return setmetatable({
        CreateTexture = widget, CreateFontString = widget,
        SetText = function(self, text) self.text = text end,
        GetText = function(self) return self.text end,
        SetScript = function(self, event, fn) self[event] = fn end,
        GetChildren = noop,
        GetWidth = function() return 0 end,
        GetHeight = function() return 0 end,
        GetFont = function() return "font", 11, "" end,
        Disable = function(self) self.disabled = true end,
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
        CreateSection = function()
            local section = widget()
            section.header, section.content = widget(), widget()
            return section
        end,
        CreateCheckbox = function() local w = widget(); w.check = widget(); return w end,
        CreateOptionsScrollPage = widget,
        actions = {},
    }
    function design:CreateActionButton(_, text)
        local button = widget()
        button:SetText(text)
        self.actions[#self.actions + 1] = button
        return button
    end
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
    function ui:CreatePager(_, opts)
        local pager = { frames = {}, nav = widget(), prevBtn = widget(), nextBtn = widget() }
        for i = 1, opts.pages do pager.frames[i] = widget() end
        pager.prevBtn.label, pager.nextBtn.label = widget(), widget()
        return pager
    end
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
            After = function(_, _, callback) callback() end,
            DeepCopy = deepCopy,
        },
        CreateFrame = widget, hooksecurefunc = noop, GetCVar = function() return "0.7" end,
        StaticPopupDialogs = {}, UIDropDownMenu_SetWidth = noop, UIDropDownMenu_Initialize = noop,
        UIDropDownMenu_SetText = noop, UIDropDownMenu_SetSelectedValue = noop,
    }, { __index = _G })
    env._G = env
    env.StaticPopup_Show = function(id, textArg, _, data)
        env.shownPopup = { id = id, textArg = textArg, data = data }
    end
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
    return addon, ui, env
end

local function checkProfiles(addon, env)
    local L = addon.L
    local raw = { activeProfile = "Default", profiles = { Default = {} } }
    addon.db._raw = raw
    local messages = {}
    function addon:Print(message) messages[#messages + 1] = message end
    function addon:CreateProfile(name)
        raw.profiles[name] = {}
        return true
    end
    function addon:RenameProfile(from, to)
        raw.profiles[to], raw.profiles[from] = assert(raw.profiles[from]), nil
        return true
    end
    function addon:DeleteProfile(name)
        raw.profiles[name] = nil
        return true
    end
    local copiedFrom, copiedTo
    function addon:CopyProfile(from, to)
        copiedFrom, copiedTo = from, to
        return true
    end

    addon.CreatePageHeader = function(_, opts)
        assert(opts.title == L.PROFILES_TAB and opts.description == L.PROFILES_DESCRIPTION)
        return { bar = widget() }
    end
    addon.CreateProfilesPanel(widget())
    local actions = addon.Modules.design.actions
    assert(actions[1].text == L.PROFILE_CREATE_ACTION and actions[2].text == L.RENAME_PROFILE)
    assert(actions[3].text == L.PROFILE_RESET_ACTION and actions[4].text == L.PROFILE_COPY_ACTION)
    assert(actions[5].text == L.PROFILE_PRESET_DONNIEDICE and not actions[5].disabled)
    assert(actions[6].text == addon:Loc("PROFILE_PRESET_FUTURE", 1) and actions[6].disabled)
    assert(#actions == 16 and actions[16].text == addon:Loc("PROFILE_PRESET_FUTURE", 11))

    local dialogs = env.StaticPopupDialogs
    for action, keys in pairs({
        CREATE = { "PROFILE_CREATE_TITLE", "PROFILE_CREATE_INFO", "PROFILE_CREATE_ACTION" },
        RENAME = { "PROFILE_RENAME_TITLE", "PROFILE_RENAME_INFO", "RENAME_PROFILE" },
        DELETE = { "PROFILE_DELETE_TITLE", "PROFILE_DELETE_INFO", "DELETE_PROFILE" },
        APPLY_PRESET = { "PROFILE_APPLY_TITLE", "PROFILE_APPLY_INFO", "PROFILE_APPLY_ACTION" },
        RESET = { "PROFILE_RESET_TITLE", "PROFILE_RESET_INFO", "PROFILE_RESET_ACTION" },
    }) do
        local dialog = dialogs["BLU_PROFILE_" .. action]
        assert(dialog.text == L[keys[1]] and dialog.subText == L[keys[2]], "unlocalized profile dialog: " .. action)
        assert(dialog.button1 == L[keys[3]] and dialog.button2 == L.ACTION_CANCEL)
    end

    -- User-entered names (even UTF-8 and percent signs) are data, not format strings or keys.
    local created, renamed = "Écho 100%", "月 50%"
    local popup = { editBox = widget() }
    popup.editBox:SetText(" Default ")
    dialogs.BLU_PROFILE_CREATE.OnAccept(popup)
    assert(messages[#messages] == addon:Loc("PROFILE_NAME_RESERVED", "Default"))
    popup.editBox:SetText(" " .. created .. " ")
    dialogs.BLU_PROFILE_CREATE.OnAccept(popup)
    assert(raw.profiles[created])
    dialogs.BLU_PROFILE_CREATE.OnAccept(popup)
    assert(messages[#messages] == addon:Loc("PROFILE_NAME_EXISTS", created))
    actions[2].OnClick()
    assert(env.shownPopup.id == "BLU_PROFILE_RENAME" and env.shownPopup.data == created)
    popup.editBox:SetText(renamed)
    dialogs.BLU_PROFILE_RENAME.OnAccept(popup, env.shownPopup.data)
    assert(raw.profiles[renamed] and not raw.profiles[created])
    dialogs.BLU_PROFILE_DELETE.OnAccept(nil, "Default")
    assert(raw.profiles.Default and messages[#messages] == L.CANNOT_DELETE_DEFAULT)
    dialogs.BLU_PROFILE_DELETE.OnAccept(nil, renamed)
    assert(not raw.profiles[renamed])
    actions[4].OnClick()
    assert(copiedFrom == "Default" and copiedTo == "Default Copy")

    raw.activeProfile = created
    actions[5].OnClick()
    assert(env.shownPopup.id == "BLU_PROFILE_APPLY_PRESET" and env.shownPopup.textArg == created)
    assert(env.shownPopup.data.profileName == created and env.shownPopup.data.preset.settings.enabled == true)
    local presetPrompt = string.format(dialogs.BLU_PROFILE_APPLY_PRESET.text, env.shownPopup.textArg)
    assert(presetPrompt:find(created, 1, true))
    dialogs.BLU_PROFILE_APPLY_PRESET.OnAccept(nil, env.shownPopup.data)
    assert(raw.profiles[created].selectedSounds.levelup == "kingdom_hearts_3")
    assert(messages[#messages - 1] == addon:Loc("PROFILE_APPLYING", L.PROFILE_PRESET_DONNIEDICE, created, created))
    assert(messages[#messages] == addon:Loc("PROFILE_APPLIED", created))
    dialogs.BLU_PROFILE_RESET.OnAccept()
    assert(raw.profiles[created].selectedSounds == nil and raw.profiles[created].currentProfile == created)
end

local function checkOptions(addon, ui, env, locale, interface)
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
    assert(tab("textures").greyed, "Textures stays disabled")
    assert(tab("debug").hidden and tab("debug").text == L.DEBUGGING and tab("debug").create == addon.CreateDebugPanel,
        "Debug is a localized hidden page owned by the header action")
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
    for _, note in ipairs({ L.CHANGELOG_LABELS }) do
        assert(dialog.changelogText.text:find(note, 1, true), locale .. " missing release note")
    end
    checkProfiles(addon, env)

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
        local addon, ui, env = loadClient(locale, interface, manifest)
        checkOptions(addon, ui, env, locale, interface)
        cases = cases + 1
    end
end
assert(cases == 60, "expected 12 locales across 5 clients")
print("Localized options OK: 60 cases for tabs, menu and refresh routing, volume, release notes and profiles")
