-- Issue #35: /blu debug must update the open Debug panel immediately.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a")
    file:close()
    return source
end

local function check(condition, message)
    if not condition then
        error("CHECK FAILED: " .. message, 2)
    end
end

local core = read("core/core.lua")
check(core:find("function BLU:ApplyDebugMode(enabled)", 1, true),
    "core defines one Debug Mode write path")
check(core:find("self.db.debugMode = enabled", 1, true),
    "the write path updates the saved setting")
check(core:find("self.debugMode = enabled", 1, true),
    "the write path updates the live flag")
check(core:find("if self.RefreshOptions then", 1, true),
    "the write path refreshes an open options panel")

local commands = read("core/commands.lua")
check(commands:find("local enabled = not BLU.db.debugMode", 1, true)
    and commands:find("BLU:ApplyDebugMode(enabled)", 1, true),
    "/blu debug uses the shared Debug Mode write path")
check(not commands:find("BLU.db.debugMode = not BLU.db.debugMode", 1, true),
    "/blu debug no longer writes the setting directly")
check(not commands:find("SLASH_", 1, true),
    "commands.lua does not define raw SLASH globals")
check(commands:find('RGX:RegisterSlashCommand("blutest"', 1, true),
    "/blutest uses framework slash registration")
check(core:find('"blu", "bluesound"', 1, true),
    "/blu and /bluesound are registered through the addon slash declaration")

local debugPanel = read("modules/Debug/Debug.lua")
check(debugPanel:find("BLU:ApplyDebugMode(enabled)", 1, true),
    "the panel switch uses the shared Debug Mode write path")
check(debugPanel:find("panel.Refresh = RefreshMasterToggle", 1, true),
    "the Debug tab content exposes its switch state to RefreshOptions")
check(not debugPanel:find("profile.debugMode = not", 1, true),
    "the panel no longer writes the setting directly")

local optionsMain = read("core/interface/options/main.lua")
check(optionsMain:find("function Options:OpenDebugPage()", 1, true)
    and optionsMain:find("onDebug = function() Options:OpenDebugPage() end", 1, true),
    "the header bug selects the in-panel Debug page")
check(not optionsMain:find("OpenDebugDialog", 1, true)
    and not optionsMain:find("BLUDebugDialog", 1, true),
    "the floating Debug dialog has no remaining owner or registration")

print("DEBUG MODE REFRESH OK (/blu debug and the in-panel page share one live write path)")
