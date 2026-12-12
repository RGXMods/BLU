BLU:PrintDebug("core/commands.lua loaded.")
--=====================================================================================
-- BLU - core/commands.lua
-- Slash command handling
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]

local function ParseCommandInput(msg)
    if type(msg) ~= "string" then
        return "", ""
    end

    msg = msg:gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then
        return "", ""
    end

    local command, rest = msg:match("^(%S+)%s*(.-)$")
    return (command or ""):lower(), rest or ""
end

local function EnsureReadyForOptions()
    if not BLU then
        return false
    end

    if not BLU.db and BLU.Modules and BLU.Modules.database and BLU.Modules.database.Init then
        local ok, err = pcall(function()
            BLU.Modules.database:Init()
        end)
        if not ok then
            BLU:PrintError("[Commands] Database recovery failed: " .. tostring(err))
        end
    end

    if (not BLU.OpenOptions or not BLU.CreateOptionsPanel) and BLU.Initialize then
        local ok, err = pcall(function()
            BLU:Initialize()
        end)
        if not ok then
            BLU:PrintError("[Commands] Initialization recovery failed: " .. tostring(err))
        end
    end

    if (not BLU.OpenOptions or not BLU.CreateOptionsPanel)
        and BLU.Modules and BLU.Modules.options and BLU.Modules.options.Init then
        local ok, err = pcall(function()
            BLU.Modules.options:Init()
        end)
        if not ok then
            BLU:PrintError("[Commands] Options recovery failed: " .. tostring(err))
        end
    end

    if BLU.CreateOptionsPanel and not BLU.OptionsPanel then
        local ok, err = pcall(function()
            BLU:CreateOptionsPanel()
        end)
        if not ok then
            BLU:PrintError("[Commands] Options panel recovery failed: " .. tostring(err))
        end
    end

    return BLU.db ~= nil and BLU.OpenOptions ~= nil
end

-- /blu and /bluesound are registered by the RGXAddon declaration in core/core.lua.
function BLU:HandleSlashCommand(msg)
    BLU:PrintDebug("/blu command executed with message: " .. tostring(msg))
    local command, rest = ParseCommandInput(msg)
    BLU:PrintDebug("[Commands] Parsed /blu command to command='" .. tostring(command) .. "', rest='" .. tostring(rest) .. "'")
    
    -- Recover if the normal login/world initialization path did not complete.
    if not EnsureReadyForOptions() then
        BLU:Print(BLU:Loc("CMD_LOADING"))
        BLU:Print(BLU:Loc("CMD_WAIT"))
        BLU:PrintDebug("Database not ready. BLU.db is " .. tostring(BLU.db))
        BLU:PrintDebug("BLUDB global is " .. tostring(_G["BLUDB"]))
        return
    end
    
    if command == "" or command == "options" or command == "config" then
        BLU:PrintDebug("[Commands] Opening options")
        -- Try to open options
        if BLU.OpenOptions then
            BLU:OpenOptions()
        else
            BLU:Print(BLU:Loc("CMD_OPTIONS_UNAVAILABLE"))
        end
    elseif command == "debug" then
        BLU:PrintDebug("[Commands] Toggling debug mode")
        if BLU.db then
            local enabled = not BLU.db.debugMode
            if BLU:ApplyDebugMode(enabled) then
                BLU:Print(BLU:Loc(enabled and "CMD_DEBUG_ENABLED" or "CMD_DEBUG_DISABLED"))
            end
        else
            BLU:Print(BLU:Loc("CMD_DB_UNAVAILABLE"))
        end
    elseif command == "enable" then
        BLU:PrintDebug("[Commands] Enabling addon")
        if BLU.db then
            BLU.db.enabled = true
            if BLU.Enable then
                BLU:Enable()
            end
            BLU:Print(BLU:Loc("CMD_ADDON_ENABLED"))
        end
    elseif command == "disable" then
        BLU:PrintDebug("[Commands] Disabling addon")
        if BLU.db then
            BLU.db.enabled = false
            if BLU.Disable then
                BLU:Disable()
            end
            BLU:Print(BLU:Loc("CMD_ADDON_DISABLED"))
        end
    elseif command == "icon" then
        BLU:PrintDebug("[Commands] Handling minimap icon command: " .. tostring(rest))
        local sub = (rest or ""):lower()
        if sub == "on" then
            if BLU.Modules.minimap then BLU.Modules.minimap:SetIconVisible(true) elseif BLU.db then BLU.db.minimapIconEnabled = true end
            BLU:Print(BLU:Loc("CMD_ICON_SHOWN"))
        elseif sub == "off" then
            if BLU.Modules.minimap then BLU.Modules.minimap:SetIconVisible(false) elseif BLU.db then BLU.db.minimapIconEnabled = false end
            BLU:Print(BLU:Loc("CMD_ICON_HIDDEN"))
        else
            BLU:Print(BLU:Loc("CMD_ICON_USAGE"))
        end
    elseif command == "status" then
        BLU:PrintDebug("[Commands] Showing addon status")
        BLU:Print(BLU:Loc("CMD_STATUS"))
        BLU:Print(BLU:Loc("CMD_STATUS_DB", BLU:Loc(BLU.db and "CMD_STATUS_DB_LOADED" or "CMD_STATUS_DB_NOT_LOADED")))
        BLU:Print(BLU:Loc("CMD_STATUS_PANEL", BLU:Loc(BLU.OptionsPanel and "CMD_STATUS_PANEL_CREATED" or "CMD_STATUS_PANEL_NOT_CREATED")))
        BLU:Print(BLU:Loc("CMD_STATUS_ENABLED", BLU:Loc(BLU.db and BLU.db.enabled and "CMD_STATUS_YES" or "CMD_STATUS_NO")))
        BLU:Print(BLU:Loc("CMD_STATUS_DEBUG", BLU:Loc(BLU.debugMode and "CMD_STATUS_ON" or "CMD_STATUS_OFF")))
    elseif command == "folder" or command == "soundfolder" then
        local users = BLU.Modules and BLU.Modules["usersounds"]
        local folder = users and users.FOLDER or "Interface\\AddOns\\BLU_Sounds\\"
        local shipped = users and users.ADDON_USER_FOLDER
        BLU:Print(BLU:Loc("CMD_SOUND_FOLDER", folder))
        if shipped then
            BLU:Print(BLU:Loc("CMD_SOUND_SHIPPED_FOLDER", shipped))
        end
        BLU:Print(BLU:Loc("CMD_SOUND_NAMING"))
        BLU:Print(BLU:Loc("CMD_SOUND_RESTART"))
        if users and users.GetCustomSoundEntries then
            local ok, entries = pcall(users.GetCustomSoundEntries, users)
            if ok and type(entries) == "table" then
                BLU:Print(BLU:Loc("CMD_SOUND_COUNT", #entries))
            end
        end
    elseif command == "refresh" or command == "rescan" then
        BLU:PrintDebug("[Commands] Refreshing external sounds")
        if BLU.RefreshUserSounds then
            BLU:RefreshUserSounds()
            BLU:Print(BLU:Loc("CMD_SOUND_RESCANNING"))
        end
    elseif command == "addcustom" then
        BLU:PrintDebug("[Commands] Adding profile custom sound")
        local soundPath, displayName = rest:match("^(.-)%s*|%s*(.+)$")
        soundPath = soundPath or rest
        soundPath = soundPath and soundPath:gsub("^%s+", ""):gsub("%s+$", "") or ""

        if soundPath == "" then
            BLU:Print(BLU:Loc("CMD_SOUND_ADD_USAGE"))
            return
        end

        if BLU.Modules and BLU.Modules["usersounds"] and BLU.Modules["usersounds"].AddCustomSound then
            local ok, result, resolvedPath = BLU.Modules["usersounds"]:AddCustomSound(soundPath, displayName)
            if ok then
                if resolvedPath and displayName then
                    BLU:Print(BLU:Loc("CMD_SOUND_ADDED_WITH_PATH", tostring(result), tostring(resolvedPath)))
                else
                    BLU:Print(BLU:Loc("CMD_SOUND_ADDED", tostring(result)))
                end
            else
                BLU:Print(BLU:Loc("CMD_SOUND_ADD_FAILED", tostring(result)))
            end
        end
    elseif command == "removecustom" then
        BLU:PrintDebug("[Commands] Removing profile custom sound")
        local matchValue = rest and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
        if matchValue == "" then
            BLU:Print(BLU:Loc("CMD_SOUND_REMOVE_USAGE"))
            return
        end

        if BLU.Modules and BLU.Modules["usersounds"] and BLU.Modules["usersounds"].RemoveCustomSound then
            local ok, err = BLU.Modules["usersounds"]:RemoveCustomSound(matchValue)
            if ok then
                BLU:Print(BLU:Loc("CMD_SOUND_REMOVED", matchValue))
            else
                BLU:Print(BLU:Loc("CMD_SOUND_REMOVE_FAILED", tostring(err)))
            end
        end
    elseif command == "help" then
        BLU:PrintDebug("[Commands] Showing help")
        BLU:Print(BLU:Loc("CMD_HELP_HEADER"))
        BLU:Print(BLU:Loc("CMD_HELP_OPEN"))
        BLU:Print(BLU:Loc("CMD_HELP_DEBUG"))
        BLU:Print(BLU:Loc("CMD_HELP_STATUS"))
        BLU:Print(BLU:Loc("CMD_HELP_REFRESH"))
        BLU:Print(BLU:Loc("CMD_HELP_SOUND_ADD"))
        BLU:Print(BLU:Loc("CMD_HELP_SOUND_REMOVE"))
        BLU:Print(BLU:Loc("CMD_HELP_ENABLE"))
        BLU:Print(BLU:Loc("CMD_HELP_DISABLE"))
        BLU:Print(BLU:Loc("CMD_HELP_HELP"))
    else
        -- Unknown command, show help
        BLU:PrintDebug("[Commands] Unknown /blu command: '" .. tostring(command) .. "'")
        BLU:Print(BLU:Loc("CMD_UNKNOWN"))
    end
end

-- Test command for simulating events
local function HandleBlutest(event)
    BLU:PrintDebug("[Commands] /blutest invoked with '" .. tostring(event) .. "'")
    if not BLU.db then
        BLU:Print(BLU:Loc("CMD_DB_UNAVAILABLE"))
        return
    end

    local events = {}
    for moduleName, module in pairs(BLU.Modules) do
        for functionName, _ in pairs(module) do
            if functionName:find("^On") then
                local eventName = functionName:gsub("On", ""):lower()
                events[eventName] = function()
                    BLU:Print(BLU:Loc("CMD_TEST_SIMULATING", functionName))
                    if module[functionName] then
                        module[functionName](module)
                    end
                end
            end
        end
    end

    if event == "" then
        BLU:PrintDebug("[Commands] /blutest requested usage output")
        BLU:Print(BLU:Loc("CMD_TEST_USAGE"))
        local available_events = ""
        for eventName, _ in pairs(events) do
            available_events = available_events .. eventName .. ", "
        end
        BLU:Print(BLU:Loc("CMD_TEST_EVENTS", available_events:sub(1, -3)))
        return
    end

    local handler = events[event:lower()]
    if handler then
        BLU:PrintDebug("[Commands] Simulating event '" .. tostring(event:lower()) .. "'")
        handler()
    else
        BLU:PrintDebug("[Commands] Unknown /blutest event '" .. tostring(event) .. "'")
        BLU:Print(BLU:Loc("CMD_TEST_UNKNOWN_EVENT", event))
        local available_events = ""
        for eventName, _ in pairs(events) do
            available_events = available_events .. eventName .. ", "
        end
        BLU:Print(BLU:Loc("CMD_TEST_EVENTS", available_events:sub(1, -3)))
    end
end

local RGX = _G.RGXFramework
if RGX and type(RGX.RegisterSlashCommand) == "function" then
    RGX:RegisterSlashCommand("blutest", HandleBlutest, "BLUTEST")
end
