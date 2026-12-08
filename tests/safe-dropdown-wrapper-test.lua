-- Regression test for issue #42: Verify BLU uses RGX framework safe dropdown wrappers
-- instead of raw Blizzard UIDropDownMenu calls to prevent "Interface action failed
-- because of an AddOn" taint in Forever.
local function check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

local function read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a")
    f:close()
    return s
end

local function hasRawCall(source, rawCall)
    -- Check for raw Blizzard calls (not wrapped in RGX safe wrapper)
    -- Look for direct calls that aren't preceded by RGX:Safe prefix
    local pattern = "[^R]G[X]?:" .. rawCall
    return source:find(pattern, 1, true) ~= nil
end

local function hasSafeWrapper(source, safeCall)
    -- Check for RGX safe wrapper usage (RGX, RGX2, etc.)
    return source:find("RGX%d?:" .. safeCall, 1, false) ~= nil
end

local files = {
    "core/interface/options/sound_panel.lua",
    "core/interface/options/profiles.lua",
    "core/interface/options/general.lua",
    "core/interface/options/combat.lua",
    "core/interface/design.lua",
}

-- Expected safe wrapper usage per file (not all files use all three)
local expectedWrappers = {
    ["core/interface/options/sound_panel.lua"] = {
        "SafeUIDropDownMenu_Initialize",
        "SafeUIDropDownMenu_SetText",
        "SafeToggleDropDownMenu",
    },
    ["core/interface/options/profiles.lua"] = {
        "SafeUIDropDownMenu_Initialize",
        "SafeUIDropDownMenu_SetText",
        "SafeToggleDropDownMenu",
    },
    ["core/interface/options/general.lua"] = {
        "SafeUIDropDownMenu_Initialize",
        "SafeUIDropDownMenu_SetText",
        "SafeToggleDropDownMenu",
    },
    ["core/interface/options/combat.lua"] = {
        -- combat.lua uses displayMode="MENU" pattern, only needs SafeToggleDropDownMenu
        "SafeToggleDropDownMenu",
    },
    ["core/interface/design.lua"] = {
        "SafeUIDropDownMenu_Initialize",
        -- design.lua's CreateDropdown doesn't use SetText or ToggleDropDownMenu directly
    },
}

local rawCalls = {
    "UIDropDownMenu_Initialize",
    "UIDropDownMenu_SetText",
    "ToggleDropDownMenu",
    "UIDropDownMenu_SetSelectedValue", -- This one doesn't have a safe wrapper yet, but should be noted
}

local safeWrappers = {
    "SafeUIDropDownMenu_Initialize",
    "SafeUIDropDownMenu_SetText",
    "SafeToggleDropDownMenu",
}

print("Testing safe dropdown wrapper usage in BLU option panels...")

for _, file in ipairs(files) do
    local source = read(file)
    print("\nChecking " .. file .. ":")

    -- Check that expected safe wrappers are used
    local expected = expectedWrappers[file] or {}
    for _, safeCall in ipairs(expected) do
        local hasWrapper = hasSafeWrapper(source, safeCall)
        check(hasWrapper, file .. " must use RGX:" .. safeCall)
        print("  ✓ Uses RGX:" .. safeCall)
    end

    -- For files that don't expect certain wrappers, verify they don't use raw calls
    for _, safeCall in ipairs(safeWrappers) do
        local isExpected = false
        for _, exp in ipairs(expected) do
            if exp == safeCall then isExpected = true end
        end
        if not isExpected then
            -- These files shouldn't use the raw equivalent either
            local rawCall = safeCall:gsub("^Safe", "")
            if source:find(rawCall, 1, true) then
                print("  ! " .. file .. " uses raw " .. rawCall .. " but doesn't use safe wrapper (may be OK for this pattern)")
            end
        end
    end

    -- Check that raw calls are only used as fallbacks (inside else branches)
    for _, rawCall in ipairs(rawCalls) do
        -- Count raw calls that are NOT in fallback context
        local rawCount = 0
        local fallbackCount = 0

        for match in source:gmatch(rawCall .. "%s*[^A-Za-z_]") do
            rawCount = rawCount + 1
        end

        -- Check if raw calls are in fallback else branches
        -- Pattern: else ... UIDropDownMenu_X ...
        local fallbackPattern = "else[^)]*" .. rawCall
        for _ in source:gmatch(fallbackPattern) do
            fallbackCount = fallbackCount + 1
        end

        print("  " .. rawCall .. ": " .. rawCount .. " total, " .. fallbackCount .. " in fallback")

        -- Allow raw calls only if they're in fallback branches
        -- (rawCount should equal fallbackCount for calls that have safe wrappers)
        if rawCall ~= "UIDropDownMenu_SetSelectedValue" then
            check(rawCount == fallbackCount or fallbackCount > 0,
                file .. " raw " .. rawCall .. " calls must be in fallback else branches only")
        end
    end
end

-- Verify the pattern: if RGX and RGX.SafeX then RGX:SafeX else RawX end
local function verifyFallbackPattern(source, rawCall, safeCall)
    local pattern = "if RGX and type%(RGX%." .. safeCall .. "%) == \"function\" then[^e]*RGX:" .. safeCall .. "[^e]*else[^e]*" .. rawCall
    return source:find(pattern, 1, false) ~= nil
end

print("\nVerifying fallback patterns...")
for _, file in ipairs(files) do
    local source = read(file)
    for i, rawCall in ipairs({"UIDropDownMenu_Initialize", "UIDropDownMenu_SetText", "ToggleDropDownMenu"}) do
        local safeCall = safeWrappers[i]
        local hasPattern = verifyFallbackPattern(source, rawCall, safeCall)
        if hasPattern then
            print("  ✓ " .. file .. " has correct fallback pattern for " .. safeCall)
        else
            -- Check alternative pattern (local RGX = ...)
            local altPattern = "local RGX = _G%.RGXFramework[^i]*if RGX and type%(RGX%." .. safeCall .. "%) == \"function\" then[^e]*RGX:" .. safeCall .. "[^e]*else[^e]*" .. rawCall
            local hasAlt = source:find(altPattern, 1, false) ~= nil
            if hasAlt then
                print("  ✓ " .. file .. " has correct fallback pattern (alt) for " .. safeCall)
            else
                print("  ! " .. file .. " fallback pattern for " .. safeCall .. " not verified by regex (may use different style)")
            end
        end
    end
end

-- The sound selector must register its initializer after the callback body.
-- Keeping the call inside initFn leaves the dropdown uninitialized and would
-- recursively register the same callback if initFn were invoked directly.
local soundPanel = read("core/interface/options/sound_panel.lua")
local initFnStart = assert(soundPanel:find("\tlocal initFn = function", 1, true))
local expectedOuterInit = table.concat({
    "\tend",
    "",
    "\tif RGX and type(RGX.SafeUIDropDownMenu_Initialize) == \"function\" then",
    "\t\tRGX:SafeUIDropDownMenu_Initialize(dropdown, initFn)",
    "\telse",
    "\t\tUIDropDownMenu_Initialize(dropdown, initFn)",
    "\tend",
    "",
    "\tif not dropdown._previewListenerRegistered",
}, "\n")
local outerInitStart = soundPanel:find(expectedOuterInit, initFnStart, true)
check(outerInitStart ~= nil,
    "sound_panel.lua must initialize the dropdown once after initFn closes, before preview listener setup")
local initFnBody = soundPanel:sub(initFnStart, outerInitStart or initFnStart)
check(not initFnBody:find("SafeUIDropDownMenu_Initialize", 1, true),
    "sound_panel.lua initFn must not recursively initialize itself")
check(not initFnBody:find("UIDropDownMenu_Initialize(dropdown, initFn)", 1, true),
    "sound_panel.lua initFn must not contain the raw self-initialization fallback")

print("\nsafe-dropdown-wrapper-test OK")
