-- Combat enter/exit must not overlap: the enter-battle sound stops when combat
-- ends (before the exit sound starts), the exit sound stops when combat starts
-- again, and a retrigged trigger replaces its own previous playback.
local function check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

local function newHarness(independent)
    local callbacks = {}
    local function capture(name)
        return function(_, cb)
            callbacks[name] = callbacks[name] or {}
            callbacks[name][#callbacks[name] + 1] = cb
            return function()
                for i, fn in ipairs(callbacks[name]) do
                    if fn == cb then table.remove(callbacks[name], i) break end
                end
            end
        end
    end
    local Combat = {
        OnEnter = capture("enter"), OnLeave = capture("leave"),
        OnEncounterStart = capture("bossStart"), OnEncounterEnd = capture("bossEnd"),
    }
    for _, name in ipairs({ "OnLowHealth", "OnExecuteWindow", "OnTargetLost",
        "OnResourceCapped", "OnResourceLow", "OnCrit", "OnCritHeal",
        "OnCritHealReceived", "OnPowerInfusion", "OnInterrupt", "OnProc",
        "OnBloodlust", "OnPvPVictory" }) do
        Combat[name] = capture(name)
    end
    local played, stopped, nextHandle = {}, {}, 100
    _G.GetTime = function() return 10 end
    _G.StopSound = function(handle, fade)
        stopped[#stopped + 1] = { handle = handle, fade = fade }
    end
    _G.StopMusic = function() end
    _G.RGXFramework = {
        GetCombat = function() return Combat end,
        GetAuras = function() return { HasPlayerAura = function() return false end } end,
    }
    local registry = {}
    function registry:GetSound(id) return { file = "Interface\\AddOns\\BLU_Sounds\\" .. id .. ".ogg", duration = 180 } end
    function registry:PlaySound(id, _, options)
        nextHandle = nextHandle + 1
        played[#played + 1] = { id = id, trigger = options and options.triggerIdOverride, handle = nextHandle }
        return true, nextHandle, "Music"
    end
    _G.BLU = {
        db = {
            enabled = true,
            modules = { combat = true, encounter = true, music = true },
            combat = {
                selectedSounds = {
                    combat_start_sound = "user_enter",
                    combat_end_sound = "user_exit",
                },
                soundVolumes = {},
            },
        },
        Modules = { registry = registry },
        PrintDebug = function() end,
        Emit = function() end,
    }
    if independent then
        BLU.Catalog = { sections = { combat = {}, encounter = {}, music = {} } }
    else
        BLU.Catalog = nil
    end
    local module = assert(loadfile("modules/Combat/Combat.lua"))("BLU")
    module:Init()
    local musicModule = BLU.Modules["music"]
    if musicModule then musicModule:Init() end

    local function handlesFor(trigger)
        local out = {}
        for _, call in ipairs(played) do
            if call.trigger == trigger then out[#out + 1] = call.handle end
        end
        return out
    end
    local function stoppedHandle(handle, fade)
        for _, call in ipairs(stopped) do
            if call.handle == handle and (fade == nil or call.fade == fade) then return true end
        end
        return false
    end
    return {
        module = module, music = musicModule, callbacks = callbacks,
        enter = function() for _, fn in ipairs(callbacks.enter or {}) do fn() end end,
        leave = function() for _, fn in ipairs(callbacks.leave or {}) do fn() end end,
        played = played, stopped = stopped,
        handlesFor = handlesFor, stoppedHandle = stoppedHandle,
    }
end

-- Retail path (single combat module owns triggers and music).
local h = newHarness(false)
h.enter()
local enterHandle = h.handlesFor("combat_start_sound")[1]
check(enterHandle, "entering combat plays the enter sound")
h.leave()
local exitHandle = h.handlesFor("combat_end_sound")[1]
check(exitHandle, "leaving combat plays the exit sound")
check(h.stoppedHandle(enterHandle, 0),
    "leaving combat stops the enter sound immediately (no fade overlap with the exit sound)")

-- The next fight must not stack on a still-playing exit track.
h.enter()
local enterHandle2 = h.handlesFor("combat_start_sound")[2]
check(enterHandle2, "the next fight plays its enter sound")
check(h.stoppedHandle(exitHandle, 0), "entering combat stops a lingering exit sound")

-- A retrigged trigger replaces its own previous playback.
h.module:PlayTrigger("combat_end_sound")
local first = h.handlesFor("combat_end_sound")[2]
check(first, "the first manual end fire plays")
h.module:PlayTrigger("combat_end_sound")
local second = h.handlesFor("combat_end_sound")[3]
check(second and second ~= first, "the second manual end fire plays a new handle")
check(h.stoppedHandle(first, 0), "retrigging a trigger stops its previous playback")

-- Forever path (independent sections: combat owns triggers, music owns tracks).
local f = newHarness(true)
f.enter()
local fEnter = f.handlesFor("combat_start_sound")[1]
check(fEnter, "Forever enter plays the enter sound")
f.leave()
local fExit = f.handlesFor("combat_end_sound")[1]
check(fExit, "Forever leave plays the exit sound")
check(f.stoppedHandle(fEnter, 0),
    "Forever leave stops the enter sound immediately before the exit sound")

print("COMBAT TRIGGER OVERLAP OK (enter/exit replacement, retrigger replacement, both section layouts)")
