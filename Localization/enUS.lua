
--=====================================================================================
-- BLU | Localization - English (US)
-- Author: donniedice
-- Description: English localization strings
--=====================================================================================

local addonName = ...
local BLU = _G["BLU"]
local registry = _G.RGXLocale
local L = registry and registry:NewLocale(addonName, "enUS", true) or BLU.L or {}
BLU.L = L

-- Load the base first. Only the active locale becomes the addon's visible
-- table; unprovided keys continue to resolve through the registry's enUS base.
function BLU:NewLocale(locale)
    if not registry then return end
    local translations = registry:NewLocale(addonName, locale)
    if translations then
        self.L = translations
        return translations
    end
end

-- Localization function with fallback
function BLU:Loc(key, ...)
    local str = self.L[key] or key
    if select("#", ...) > 0 then
        return string.format(str, ...)
    end
    return str
end

-- General strings
L["ADDON_LOADED"] = "BLU loaded successfully. Type /blu for options."
L["ADDON_NAME"] = "Better Level-Up!"
L["VERSION"] = "Version"
L["UNKNOWN"] = "Unknown"
L["WELCOME_MESSAGE"] = "Welcome. Use |cff05dffa/blu|r to open the options panel or |cff05dffa/blu help|r for more commands."
L["WELCOME_VERSION"] = "|cffffff00Version:|r |cff8080ff%s|r"

-- Minimap tooltip
L["MINIMAP_STATUS"] = "Status"
L["MINIMAP_ENABLED"] = "Enabled"
L["MINIMAP_DISABLED"] = "Disabled"
L["MINIMAP_LEFT_CLICK"] = "Left-Click"
L["MINIMAP_OPEN_OPTIONS"] = "Open options"
L["MINIMAP_LEFT_DRAG"] = "Left-Drag"
L["MINIMAP_MOVE"] = "Move around minimap"
L["MINIMAP_CTRL_RIGHT_CLICK"] = "Ctrl+Right-Click"
L["MINIMAP_HIDE"] = "Hide minimap icon"

-- Command strings
L["CMD_HELP"] = "Shows this help message"
L["CMD_OPTIONS"] = "Opens the options panel"
L["CMD_TEST"] = "Plays a test sound"
L["CMD_RELOAD"] = "Reloads the addon"
L["CMD_DEBUG"] = "Toggles debug mode"
L["CMD_VERSION"] = "Shows addon version"
L["CMD_LOADING"] = "|cffff9900BLU is still loading...|r"
L["CMD_WAIT"] = "Please wait a moment and try again."
L["CMD_OPTIONS_UNAVAILABLE"] = "Options panel not available yet. Please wait a moment and try again."
L["CMD_DEBUG_ENABLED"] = "Debug mode enabled"
L["CMD_DEBUG_DISABLED"] = "Debug mode disabled"
L["CMD_DB_UNAVAILABLE"] = "Database not loaded yet"
L["CMD_ADDON_ENABLED"] = "|cff00ff00BLU Enabled|r"
L["CMD_ADDON_DISABLED"] = "|cffff0000BLU Disabled|r"
L["CMD_ICON_SHOWN"] = "Minimap icon |cff00ff00shown|r"
L["CMD_ICON_HIDDEN"] = "Minimap icon |cffff0000hidden|r. Use |cffffffff/blu icon on|r to show it again."
L["CMD_ICON_USAGE"] = "Usage: |cffffff00/blu icon on|r or |cffffff00/blu icon off|r"
L["CMD_STATUS"] = "|cff00ccffBLU Status:|r"
L["CMD_STATUS_DB"] = "  Database: %s"
L["CMD_STATUS_DB_LOADED"] = "|cff00ff00Loaded|r"
L["CMD_STATUS_DB_NOT_LOADED"] = "|cffff0000Not Loaded|r"
L["CMD_STATUS_PANEL"] = "  Options Panel: %s"
L["CMD_STATUS_PANEL_CREATED"] = "|cff00ff00Created|r"
L["CMD_STATUS_PANEL_NOT_CREATED"] = "|cffff9900Not Created|r"
L["CMD_STATUS_ENABLED"] = "  Enabled: %s"
L["CMD_STATUS_YES"] = "|cff00ff00Yes|r"
L["CMD_STATUS_NO"] = "|cffff0000No|r"
L["CMD_STATUS_DEBUG"] = "  Debug Mode: %s"
L["CMD_STATUS_ON"] = "|cff00ff00On|r"
L["CMD_STATUS_OFF"] = "|cff808080Off|r"
L["CMD_SOUND_FOLDER"] = "|cff00ccffBLU custom sounds:|r put .ogg, .mp3 or .wav files in |cffffffff%s|r (create the BLU_Sounds folder next to BLU, so updates never touch it)."
L["CMD_SOUND_SHIPPED_FOLDER"] = "BLU also reads |cffffffff%s|r (ships with BLU; a BLU update replaces it, so keep a copy)."
L["CMD_SOUND_NAMING"] = "  Name them custom01 to custom99 and they appear in the sound lists, or add any name with |cffffff00/blu addcustom myfile|r."
L["CMD_SOUND_RESTART"] = "  WoW only sees files that existed when the game started: fully restart after adding files, then use |cffffff00/blu rescan|r."
L["CMD_SOUND_COUNT"] = "  Custom sounds found now: %d"
L["CMD_SOUND_RESCANNING"] = "Rescanning user custom sounds..."
L["CMD_SOUND_ADD_USAGE"] = "Usage: /blu addcustom myfile[.ogg] | Optional Name"
L["CMD_SOUND_ADDED_WITH_PATH"] = "Added custom sound: %s (%s)"
L["CMD_SOUND_ADDED"] = "Added custom sound: %s"
L["CMD_SOUND_ADD_FAILED"] = "Failed to add custom sound: %s"
L["CMD_SOUND_REMOVE_USAGE"] = "Usage: /blu removecustom Interface\\AddOns\\file.ogg"
L["CMD_SOUND_REMOVED"] = "Removed custom sound: %s"
L["CMD_SOUND_REMOVE_FAILED"] = "Failed to remove custom sound: %s"
L["CMD_HELP_HEADER"] = "|cff00ccffBLU Commands:|r"
L["CMD_HELP_OPEN"] = "  |cffffff00/blu|r - Open options"
L["CMD_HELP_DEBUG"] = "  |cffffff00/blu debug|r - Toggle debug mode"
L["CMD_HELP_STATUS"] = "  |cffffff00/blu status|r - Show addon status"
L["CMD_HELP_REFRESH"] = "  |cffffff00/blu refresh|r - Rescan external sound packs"
L["CMD_HELP_SOUND_ADD"] = "  |cffffff00/blu addcustom <file or path> | <name>|r - Add a custom sound file"
L["CMD_HELP_SOUND_REMOVE"] = "  |cffffff00/blu removecustom <path>|r - Remove a custom sound file"
L["CMD_HELP_ENABLE"] = "  |cffffff00/blu enable|r - Enable addon"
L["CMD_HELP_DISABLE"] = "  |cffffff00/blu disable|r - Disable addon"
L["CMD_HELP_HELP"] = "  |cffffff00/blu help|r - Show this help"
L["CMD_UNKNOWN"] = "Unknown command. Type |cffffff00/blu help|r for help."
L["CMD_TEST_SIMULATING"] = "Simulating %s..."
L["CMD_TEST_USAGE"] = "Usage: /blutest [event]"
L["CMD_TEST_EVENTS"] = "Available events: %s"
L["CMD_TEST_UNKNOWN_EVENT"] = "Unknown event: %s"

-- Settings panel strings
L["SETTINGS_TITLE"] = "BLU Settings"
L["GENERAL_TAB"] = "General"
L["SOUNDS_TAB"] = "Sounds"
L["CHANNEL_VOLUME"] = "Channel Volume"
L["MODULES_TAB"] = "Modules"
L["PROFILES_TAB"] = "Profiles"
L["ADVANCED_TAB"] = "Advanced"
L["ABOUT_TAB"] = "About"

-- General panel
L["GENERAL_DESCRIPTION"] = "Core behavior and sound output"
L["GENERAL_DATABASE_UNAVAILABLE"] = "|cffff6666Database not ready. Reopen this tab in a moment.|r"
L["GENERAL_CORE"] = "Core"
L["GENERAL_WELCOME"] = "Show welcome message"
L["GENERAL_WELCOME_TOOLTIP"] = "Shows BLU's startup message after login or reload."
L["GENERAL_MINIMAP"] = "Show minimap icon"
L["GENERAL_MINIMAP_TOOLTIP"] = "Shows a BLU button on the minimap. Left-click opens the options panel; drag to reposition; Ctrl+Right-click hides it (/blu icon on restores it)."
L["GENERAL_BEHAVIOR"] = "Behavior"
L["GENERAL_MUTE_INSTANCES"] = "Mute in instances"
L["GENERAL_MUTE_INSTANCES_TOOLTIP"] = "Suppresses BLU playback while you are inside instanced content."
L["GENERAL_MUTE_COMBAT"] = "Mute in combat"
L["GENERAL_MUTE_COMBAT_TOOLTIP"] = "Suppresses BLU playback while your character is in combat."
L["GENERAL_SOUND_OUTPUT"] = "Sound Output"
L["GENERAL_SOUND_OUTPUT_DESCRIPTION"] = "All BLU sounds play through the selected channel. Adjusting the volume here changes your in-game channel level."
L["GENERAL_SOUND_CHANNEL"] = "Sound Channel"
L["GENERAL_SOUND_CHANNEL_TOOLTIP"] = "Pick which WoW audio channel BLU uses for playback. The volume slider below controls that same channel."
L["GENERAL_CHANNEL_VOLUME_TOOLTIP"] = "Adjusts the selected WoW sound channel volume. This affects BLU because BLU plays through that channel."
L["SOUND_CHANNEL_MASTER"] = "Master"
L["SOUND_CHANNEL_SFX"] = "SFX"
L["SOUND_CHANNEL_MUSIC"] = "Music"
L["SOUND_CHANNEL_AMBIENCE"] = "Ambience"
L["SOUND_CHANNEL_DIALOG"] = "Dialog"

-- Short navigation labels are distinct from the events they configure.
L["TEXTURES_TAB"] = "Textures"
L["LEVELUP_TAB"] = "Level Up"
L["QUEST_TAB"] = "Quest"
L["COMBAT_TAB"] = "Combat"
L["BOSSES_TAB"] = "Bosses"
L["HONOR_TAB"] = "Honor"
L["DELVE_TAB"] = "Delve"
L["BATTLEPETS_TAB"] = "Battle Pets"
L["COLLECTIONS_TAB"] = "Collections"
L["HOUSING_TAB"] = "Housing"
L["LOOT_TAB"] = "Loot"
L["PREY_TAB"] = "Prey"
L["TRADINGPOST_TAB"] = "Trading Post"
L["HARDCORE_TAB"] = "Hardcore"
L["PROFESSIONS_TAB"] = "Professions"
L["LEGACY_TAB"] = "Legacy"
L["NAV_OPEN"] = "Open %s"
L["NAV_MANAGE_SOUNDS"] = "Manage Sounds…"
L["NAV_SOUNDS_TOOLTIP"] = "Manage sound packs and custom sounds."
L["EVENT_SOUNDS_TITLE"] = "%s Sounds"
L["EVENT_SOUND_DESCRIPTION"] = "A sound for %s"
L["EVENT_SOUND_LABEL"] = "%s Sound"
L["BATTLEPET_LEVEL_SOUND"] = "Battle Pets Level-Up Sound"

-- In-game release notes
L["CHANGELOG_TITLE"] = "BLU %s — Changelog"
L["CHANGELOG_DEBUG"] = "Use the bug icon in the header to open the Debug panel."
L["CHANGELOG_TEXTURES"] = "The new Textures tab is disabled until texture controls are available."
L["CHANGELOG_VOLUME"] = "The Channel Volume label now follows your client language."

-- Sound selection and custom sound dialog
L["SOUND_PLAY"] = "Play"
L["SOUND_STOP"] = "Stop"
L["SOUND_PLAY_TOOLTIP"] = "Click to preview this sound."
L["SOUND_STOP_TOOLTIP"] = "Click to stop this preview."
L["SOUND_NONE"] = "None"
L["SOUND_RANDOM"] = "Random"
L["SOUND_USE_GLOBAL"] = "Use Global"
L["SOUND_SELECT"] = "Select Sound"
L["SOUND_PAGE_TOTAL"] = "Page %d/%d"
L["SOUND_PAGE_RANGE"] = "Page %d (%d–%d)"
L["SOUND_COMBAT_UNSELECTED"] = "No sound selected for this combat trigger."
L["SOUND_PREVIEW_EMPTY"] = "No sounds available to preview."
L["CUSTOM_SOUND_ADD"] = "Add Custom Sound"
L["CUSTOM_SOUND_ADD_INFO"] = "Put an .ogg, .mp3, or .wav in BLU_Sounds next to your addons. Enter its filename or full Interface\\AddOns path."
L["CUSTOM_SOUND_ENTER_PATH"] = "Enter a filename or full path."
L["CUSTOM_SOUND_NOT_READY"] = "Custom sounds are not ready yet."
L["CUSTOM_SOUND_NOT_FOUND"] = "File not found. Put it in BLU_Sounds and restart WoW, or enter its full Interface\\AddOns path."
L["CUSTOM_SOUND_RESTART"] = "If you just copied the file, you may need to restart WoW."

-- Profiles page and confirmation dialogs
L["PROFILES_DESCRIPTION"] = "Create, switch, and manage saved sound profiles"
L["PROFILE_SAVED_TITLE"] = "Saved Profiles"
L["PROFILE_LABEL"] = "Profile"
L["PROFILE_CREATE_TITLE"] = "Create a new BLU profile"
L["PROFILE_CREATE_INFO"] = "Enter a unique profile name."
L["PROFILE_CREATE_ACTION"] = "Create"
L["PROFILE_RENAME_TITLE"] = "Rename the selected BLU profile"
L["PROFILE_RENAME_INFO"] = "Enter a new profile name."
L["PROFILE_RENAME_REQUIRED"] = "Select a profile and enter a new name."
L["PROFILE_DELETE_TITLE"] = "Delete the selected BLU profile?"
L["PROFILE_DELETE_INFO"] = "This removes the saved profile data."
L["PROFILE_APPLY_TITLE"] = "Apply preset to \"%s\"?"
L["PROFILE_APPLY_INFO"] = "This will overwrite all settings in the profile."
L["PROFILE_APPLY_ACTION"] = "Apply"
L["PROFILE_RESET_TITLE"] = "Reset the active BLU profile?"
L["PROFILE_RESET_INFO"] = "This restores the current profile to defaults."
L["PROFILE_RESET_ACTION"] = "Reset"
L["PROFILE_COPY_ACTION"] = "Copy"
L["PROFILE_COPY_INFO"] = "Copies the active profile under a new name."
L["ACTION_CANCEL"] = "Cancel"
L["PROFILE_SELECT_FIRST"] = "Select a profile first."
L["PROFILE_NAME_RESERVED"] = "\"%s\" is reserved. Choose a different profile name."
L["PROFILE_NAME_EXISTS"] = "Profile already exists: %s"
L["PROFILE_CREATE_FAILED"] = "Could not create profile: %s"
L["PROFILE_RENAME_FAILED"] = "Could not rename profile: %s"
L["PROFILE_DELETE_FAILED"] = "Could not delete profile: %s"
L["PROFILE_COPY_FAILED"] = "Could not copy profile: %s"
L["PROFILE_APPLY_FAILED"] = "Could not apply preset: %s"
L["PROFILE_APPLYING"] = "Applying preset \"%s\" to \"%s\" (active profile: %s)."
L["PROFILE_APPLIED"] = "Preset applied to %s."
L["PROFILE_PRESET_DONNIEDICE"] = "donniedice's Preset"
L["PROFILE_PRESET_DONNIEDICE_INFO"] = "donniedice's favorite sound selections and options for BLU."
L["PROFILE_PRESET_FUTURE"] = "Future Preset %d"
L["PROFILE_PRESET_FUTURE_INFO"] = "Placeholder for a future custom profile configuration."
L["PROFILE_CHARACTER"] = "Character: |cff95a5a6%s|r"
L["PROFILE_COUNT"] = "Saved: |cffffd700%d|r"

L["ENABLE_ADDON"] = "Enable BLU Sound System"
L["MASTER_VOLUME"] = "Master Volume"
L["VOLUME_SETTINGS"] = "Volume Settings"
L["QUICK_SETTINGS"] = "Quick Settings"
L["PLAY_IN_BACKGROUND"] = "Play sounds when game is in background"
L["RANDOM_VARIATIONS"] = "Enable random sound variations"
L["DEBUG_MODE"] = "Enable debug messages"
L["PERFORMANCE"] = "Performance"
L["PRELOAD_SOUNDS"] = "Preload sounds on startup (uses more memory)"
L["SOUND_CACHE_SIZE"] = "Sound cache size:"
L["TEST_BUTTON"] = "Test"

-- Sounds panel
L["SOUND_CONFIGURATION"] = "Sound Configuration"
L["EVENT_SOUNDS"] = "Event Sounds"
L["SOUND_BROWSER"] = "Sound Browser"
L["SEARCH"] = "Search:"
L["ALL_CATEGORIES"] = "All Categories"
L["DEFAULT_SOUND"] = "Default Sound"
L["ENABLE"] = "Enable"

-- Event types
L["EVENT_LEVELUP"] = "Level Up"
L["EVENT_ACHIEVEMENT"] = "Achievement"
L["EVENT_QUEST"] = "Quest Complete"
L["EVENT_REPUTATION"] = "Reputation"
L["EVENT_HONOR"] = "Honor Gain"
L["EVENT_BATTLEPET"] = "Pet Level"
L["EVENT_RENOWN"] = "Renown"
L["EVENT_TRADINGPOST"] = "Trading Post"
L["EVENT_DELVE"] = "Delve Complete"

-- Modules panel
L["MODULE_MANAGEMENT"] = "Module Management"
L["TOTAL_MEMORY"] = "Total Memory Usage: %s"
L["ENABLE_ALL"] = "Enable All"
L["DISABLE_ALL"] = "Disable All"
L["RELOAD_MODULES"] = "Reload Modules"
L["MODULE_ENABLED"] = "Enabled"
L["MODULE_NAME"] = "Module"
L["MODULE_MEMORY"] = "Memory"
L["MODULE_STATUS"] = "Status"
L["MODULE_LOAD_ORDER"] = "Load Order"
L["MODULE_CONFIG"] = "Config"
L["MODULE_ACTIVE"] = "|cff00ff00Active|r"
L["MODULE_DISABLED"] = "|cffff0000Disabled|r"

-- Profiles panel
L["PROFILE_MANAGEMENT"] = "Profile Management"
L["CURRENT_PROFILE"] = "Current Profile"
L["SAVE_PROFILE"] = "Save"
L["NEW_PROFILE"] = "New"
L["DELETE_PROFILE"] = "Delete"
L["RENAME_PROFILE"] = "Rename"
L["PROFILE_PRESETS"] = "Profile Presets"
L["LOAD_PRESET"] = "Load Preset"
L["IMPORT_EXPORT"] = "Import / Export"
L["EXPORT_PROFILE"] = "Export Profile"
L["IMPORT_PROFILE"] = "Import Profile"
L["COPY_FROM_CHARACTER"] = "Copy from Character"
L["SHOW_PROFILE_DIFF"] = "Show profile differences when switching"
L["AUTO_SAVE_PROFILE"] = "Auto-save profile changes"

-- Advanced panel
L["ADVANCED_SETTINGS"] = "Advanced Settings"
L["WARNING_ADVANCED"] = "Warning: These settings are for advanced users"
L["SOUND_ENGINE"] = "Sound Engine"
L["MODULE_SYSTEM"] = "Module System"
L["DEBUGGING"] = "Debugging"
L["EXPERIMENTAL_FEATURES"] = "Experimental Features"
L["INTEGRATION"] = "Integration"
L["MAINTENANCE"] = "Maintenance"
L["CLEAR_CACHE"] = "Clear Sound Cache"
L["RESET_ADVANCED"] = "Reset Advanced Settings"
L["REBUILD_DATABASE"] = "Rebuild Database"

-- About panel
L["FEATURES"] = "Features"
L["CREDITS"] = "Credits"
L["SUPPORT_LINKS"] = "Support & Links"
L["ADDON_STATISTICS"] = "Addon Statistics"
L["MEMORY_USAGE"] = "Memory: %.2f MB"
L["MODULES_COUNT"] = "Modules: %d"
L["SOUNDS_COUNT"] = "Sounds: %d+"
L["LOAD_TIME"] = "Load Time: %s sec"
L["EVENTS_REGISTERED"] = "Events Registered: %d"

-- Messages
L["SETTINGS_SAVED"] = "Settings saved!"
L["MODULE_LOADED"] = "Module loaded: %s"
L["MODULE_CLEANED_UP"] = "Module cleaned up: %s"
L["PROFILE_SAVED"] = "Profile saved: %s"
L["PROFILE_LOADED"] = "Loaded profile: %s"
L["PROFILE_CREATED"] = "Created new profile: %s"
L["PROFILE_DELETED"] = "Deleted profile: %s"
L["PROFILE_RENAMED"] = "Renamed profile: %s to %s"
L["PROFILE_IMPORTED"] = "Profile imported as: %s"
L["CANNOT_DELETE_DEFAULT"] = "Cannot delete Default profile"
L["CANNOT_RENAME_DEFAULT"] = "Cannot rename Default profile"
L["INVALID_PROFILE_DATA"] = "Invalid profile data"
L["ALL_MODULES_ENABLED"] = "All modules enabled"
L["ALL_MODULES_DISABLED"] = "All modules disabled"
L["MODULES_RELOADED"] = "Modules reloaded"
L["CACHE_CLEARED"] = "Sound cache cleared"
L["DATABASE_REBUILT"] = "Database rebuilt"
L["SETTINGS_RESET"] = "Advanced settings reset to defaults"
L["TEST_MODE_ENABLED"] = "Test mode enabled - Click sounds to preview"
L["TEST_MODE_DISABLED"] = "Test mode disabled"
L["OPENING_CONFIG"] = "Opening config for %s"
L["LEVEL_UP"] = "Level up:"
L["ACHIEVEMENT_EARNED"] = "Achievement earned"

-- Errors
L["ERROR_SOUND_NOT_FOUND"] = "Sound not found: %s"
L["ERROR_MODULE_LOAD_FAILED"] = "Failed to load module: %s"
L["ERROR_PROFILE_NOT_FOUND"] = "Profile '%s' not found, switching to Default"
L["ERROR_EVENT_CALLBACK"] = "Error in event %s for %s: %s"
L["ERROR_TIMER_CALLBACK"] = "Error in timer callback: %s"
L["ERROR_HOOK_CALLBACK"] = "Error in hook %s: %s"

-- Module initialization
local Localization = {}
function Localization:Init()
    BLU:PrintDebug("Localization module initialized")
end

-- Register the module
BLU.Modules = BLU.Modules or {}
BLU.Modules["localization"] = Localization
L["ERROR_OPTIONS_PANEL"] = "Cannot register options panel - unsupported WoW version"

-- Debug messages
L["DEBUG_MODULE_LOADED"] = "Module loaded: %s"
L["DEBUG_MODULE_UNLOADED"] = "Module unloaded: %s"
L["DEBUG_EVENT_REGISTERED"] = "Event registered: %s"
L["DEBUG_EVENT_UNREGISTERED"] = "Event unregistered: %s"
L["DEBUG_SOUND_PLAYING"] = "Playing sound: %s (volume: %.2f)"
L["DEBUG_PROFILE_CHANGED"] = "Profile changed to: %s"
L["DEBUG_COMBAT_ENTERED"] = "Entered combat - UI operations queued"
L["DEBUG_COMBAT_LEFT"] = "Left combat - processing queued operations"
L["DEBUG_OPERATION_QUEUED"] = "Operation queued for after combat"
L["DEBUG_TIMER_EXPIRED"] = "Removed expired combat queue operation"
L["DEBUG_QUEST_ACCEPTED"] = "Quest accepted: %s"
L["DEBUG_QUEST_COMPLETED"] = "Quest completed: %s"
L["DEBUG_QUEST_PROGRESS"] = "Quest progress: %s"
L["DEBUG_ACHIEVEMENT_PROGRESS"] = "Achievement progress: %s - %s"
L["DEBUG_REPUTATION_INCREASED"] = "Reputation increased with %s: %s -> %s"
L["DEBUG_BATTLE_PET_LEVEL_SLOT"] = "Battle pet leveled up! Slot %d: %d -> %d"
L["DEBUG_BATTLE_PET_CAPTURED"] = "Battle pet captured! Index %s"
L["DEBUG_BATTLE_PET_LEVEL_NAME"] = "Battle pet '%s' leveled up to %d!"
L["DEBUG_HONOR_LEVEL_INCREASED"] = "Honor level increased: %d -> %d (%s)"
L["DEBUG_HONOR_LEVEL_RESYNC"] = "Honor level resynced downward: %d -> %d (%s)"
L["DEBUG_RENOWN_INCREASED"] = "Renown increased with %s: %d -> %d"
L["DEBUG_COVENANT_RENOWN_INCREASED"] = "Covenant Renown increased: %d -> %d"
L["DEBUG_TRADING_POST_PURCHASE"] = "Trading Post purchase successful!"
L["DEBUG_TRADING_POST_CURRENCY_GAINED"] = "Gained %d Trading Post currency!"
L["DEBUG_DELVE_SKIPPED_NON_RETAIL"] = "Delve Companion skipped (non-retail client)"
L["DEBUG_DELVE_COMPANION_LEVEL"] = "Delve Companion reached level %d!"
L["DEBUG_DELVE_COMPANION_LEVEL_GENERIC"] = "Delve Companion leveled up!"
L["DEBUG_DELVE_LIFE_LOST"] = "Delve life lost! %d -> %d remaining"
L["DEBUG_DELVE_LIFE_GAINED"] = "Delve life gained! %d -> %d remaining"
L["DEBUG_HOUSING_FAVOR_GAINED"] = "Housing favor increased: %d -> %d"
L["DEBUG_HOUSING_LEVEL_UP"] = "Housing level increased: %d -> %d"
L["DEBUG_HOUSING_REWARDS_RECEIVED"] = "Housing rewards received for level %d"
L["DEBUG_HOUSING_DECOR_COLLECTED"] = "Housing decor collected: %s"
L["DEBUG_COLLECTIBLE_ACQUIRED"] = "Collectible acquired: %s"

L["CHANGELOG_LABELS"] = "Every options tab, sound control and profile message now follows your client language."
