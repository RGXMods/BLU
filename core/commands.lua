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
        BLU:Print("|cffff9900BLU is still loading...|r")
        BLU:Print("Please wait a moment and try again.")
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
            BLU:Print("|cff00ccffBLU:|r Options panel not available yet. Please wait a moment and try again.")
        end
    elseif command == "debug" then
        BLU:PrintDebug("[Commands] Toggling debug mode")
        if BLU.db then
            local enabled = not BLU.db.debugMode
            if BLU:ApplyDebugMode(enabled) then
                BLU:Print("|cff00ccffBLU:|r Debug mode " .. (enabled and "enabled" or "disabled"))
            end
        else
            BLU:Print("|cff00ccffBLU:|r Database not loaded yet")
        end
    elseif command == "enable" then
        BLU:PrintDebug("[Commands] Enabling addon")
        if BLU.db then
            BLU.db.enabled = true
            if BLU.Enable then
                BLU:Enable()
            end
            BLU:Print("|cff00ff00BLU Enabled|r")
        end
    elseif command == "disable" then
        BLU:PrintDebug("[Commands] Disabling addon")
        if BLU.db then
            BLU.db.enabled = false
            if BLU.Disable then
                BLU:Disable()
            end
            BLU:Print("|cffff0000BLU Disabled|r")
        end
    elseif command == "icon" then
        BLU:PrintDebug("[Commands] Handling minimap icon command: " .. tostring(rest))
        local sub = (rest or ""):lower()
        if sub == "on" then
            if BLU.Modules.minimap then BLU.Modules.minimap:SetIconVisible(true) elseif BLU.db then BLU.db.minimapIconEnabled = true end
            BLU:Print("Minimap icon |cff00ff00shown|r")
        elseif sub == "off" then
            if BLU.Modules.minimap then BLU.Modules.minimap:SetIconVisible(false) elseif BLU.db then BLU.db.minimapIconEnabled = false end
            BLU:Print("Minimap icon |cffff0000hidden|r. Use |cffffffff/blu icon on|r to show it again.")
        else
            BLU:Print("Usage: |cffffff00/blu icon on|r or |cffffff00/blu icon off|r")
        end
    elseif command == "status" then
        BLU:PrintDebug("[Commands] Showing addon status")
        BLU:Print("|cff00ccffBLU Status:|r")
        BLU:Print("  Database: " .. (BLU.db and "|cff00ff00Loaded|r" or "|cffff0000Not Loaded|r"))
        BLU:Print("  Options Panel: " .. (BLU.OptionsPanel and "|cff00ff00Created|r" or "|cffff9900Not Created|r"))
        BLU:Print("  Enabled: " .. ((BLU.db and BLU.db.enabled) and "|cff00ff00Yes|r" or "|cffff0000No|r"))
        BLU:Print("  Debug Mode: " .. (BLU.debugMode and "|cff00ff00On|r" or "|cff808080Off|r"))
    elseif command == "folder" or command == "soundfolder" then
        local users = BLU.Modules and BLU.Modules["usersounds"]
        local folder = users and users.FOLDER or "Interface\\AddOns\\BLU_Sounds\\"
        local shipped = users and users.ADDON_USER_FOLDER
        BLU:Print("|cff00ccffBLU custom sounds:|r put .ogg, .mp3 or .wav files in |cffffffff" .. folder .. "|r (create the BLU_Sounds folder next to BLU, so updates never touch it).")
        if shipped then
            BLU:Print("|cff00ccffBLU:|r BLU also reads |cffffffff" .. shipped .. "|r (ships with BLU; a BLU update replaces it, so keep a copy).")
        end
        BLU:Print("  Name them custom01 to custom99 and they appear in the sound lists, or add any name with |cffffff00/blu addcustom myfile|r.")
        BLU:Print("  WoW only sees files that existed when the game started: fully restart after adding files, then use |cffffff00/blu rescan|r.")
        if users and users.GetCustomSoundEntries then
            local ok, entries = pcall(users.GetCustomSoundEntries, users)
            if ok and type(entries) == "table" then BLU:Print("  Custom sounds found now: " .. tostring(#entries)) end
        end
    elseif command == "refresh" or command == "rescan" then
        BLU:PrintDebug("[Commands] Refreshing external sounds")
        if BLU.RefreshUserSounds then
            BLU:RefreshUserSounds()
            BLU:Print("|cff00ccffBLU:|r Rescanning user custom sounds...")
        end
    elseif command == "addcustom" then
        BLU:PrintDebug("[Commands] Adding profile custom sound")
        local soundPath, displayName = rest:match("^(.-)%s*|%s*(.+)$")
        soundPath = soundPath or rest
        soundPath = soundPath and soundPath:gsub("^%s+", ""):gsub("%s+$", "") or ""

        if soundPath == "" then
            BLU:Print("|cff00ccffBLU:|r Usage: /blu addcustom myfile[.ogg] | Optional Name")
            return
        end

        if BLU.Modules and BLU.Modules["usersounds"] and BLU.Modules["usersounds"].AddCustomSound then
            local ok, result, resolvedPath = BLU.Modules["usersounds"]:AddCustomSound(soundPath, displayName)
            if ok then
                if resolvedPath and displayName then
                    BLU:Print("|cff00ccffBLU:|r Added custom sound: " .. tostring(result) .. " (" .. tostring(resolvedPath) .. ")")
                else
                    BLU:Print("|cff00ccffBLU:|r Added custom sound: " .. tostring(result))
                end
            else
                BLU:Print("|cff00ccffBLU:|r Failed to add custom sound: " .. tostring(result))
            end
        end
    elseif command == "removecustom" then
        BLU:PrintDebug("[Commands] Removing profile custom sound")
        local matchValue = rest and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
        if matchValue == "" then
            BLU:Print("|cff00ccffBLU:|r Usage: /blu removecustom Interface\\AddOns\\file.ogg")
            return
        end

        if BLU.Modules and BLU.Modules["usersounds"] and BLU.Modules["usersounds"].RemoveCustomSound then
            local ok, err = BLU.Modules["usersounds"]:RemoveCustomSound(matchValue)
            if ok then
                BLU:Print("|cff00ccffBLU:|r Removed custom sound: " .. matchValue)
            else
                BLU:Print("|cff00ccffBLU:|r Failed to remove custom sound: " .. tostring(err))
            end
        end
    elseif command == "help" then
        BLU:PrintDebug("[Commands] Showing help")
        BLU:Print("|cff00ccffBLU Commands:|r")
        BLU:Print("  |cffffff00/blu|r - Open options")
        BLU:Print("  |cffffff00/blu debug|r - Toggle debug mode")
        BLU:Print("  |cffffff00/blu status|r - Show addon status")
        BLU:Print("  |cffffff00/blu refresh|r - Rescan external sound packs")
        BLU:Print("  |cffffff00/blu addcustom <file or path> | <name>|r - Add a custom sound file")
        BLU:Print("  |cffffff00/blu removecustom <path>|r - Remove a custom sound file")
        BLU:Print("  |cffffff00/blu enable|r - Enable addon")
        BLU:Print("  |cffffff00/blu disable|r - Disable addon")
        BLU:Print("  |cffffff00/blu help|r - Show this help")
    else
        -- Unknown command, show help
        BLU:PrintDebug("[Commands] Unknown /blu command: '" .. tostring(command) .. "'")
        BLU:Print("|cff00ccffBLU:|r Unknown command. Type |cffffff00/blu help|r for help.")
    end
end

-- Test command for simulating events
local function HandleBlutest(event)
    BLU:PrintDebug("[Commands] /blutest invoked with '" .. tostring(event) .. "'")
    if not BLU.db then
        BLU:Print("Database not loaded yet")
        return
    end

    local events = {}
    for moduleName, module in pairs(BLU.Modules) do
        for functionName, _ in pairs(module) do
            if functionName:find("^On") then
                local eventName = functionName:gsub("On", ""):lower()
                events[eventName] = function()
                    BLU:Print("Simulating " .. functionName .. "...")
                    if module[functionName] then
                        module[functionName](module)
                    end
                end
            end
        end
    end

    if event == "" then
        BLU:PrintDebug("[Commands] /blutest requested usage output")
        BLU:Print("Usage: /blutest [event]")
        local available_events = ""
        for eventName, _ in pairs(events) do
            available_events = available_events .. eventName .. ", "
        end
        BLU:Print("Available events: " .. available_events:sub(1, -3))
        return
    end

    local handler = events[event:lower()]
    if handler then
        BLU:PrintDebug("[Commands] Simulating event '" .. tostring(event:lower()) .. "'")
        handler()
    else
        BLU:PrintDebug("[Commands] Unknown /blutest event '" .. tostring(event) .. "'")
        BLU:Print("Unknown event: " .. event)
        local available_events = ""
        for eventName, _ in pairs(events) do
            available_events = available_events .. eventName .. ", "
        end
        BLU:Print("Available events: " .. available_events:sub(1, -3))
    end
end

local RGX = _G.RGXFramework
if RGX and type(RGX.RegisterSlashCommand) == "function" then
    RGX:RegisterSlashCommand("blutest", HandleBlutest, "BLUTEST")
end
