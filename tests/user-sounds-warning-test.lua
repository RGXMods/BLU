-- Missing custom sounds must produce one short, actionable chat line: file
-- names only, correct singular/plural, and no full-path wall.
_G.BLU = { Modules = {} }
assert(loadfile("core/sounds/usersounds.lua"))("BLU")
local UserSounds = assert(BLU.Modules.usersounds)
assert(type(UserSounds.FormatMissingWarning) == "function", "the warning formatter is exposed")

assert(UserSounds.FormatMissingWarning({}) == nil, "nothing missing is silent")

local one = UserSounds.FormatMissingWarning({
    "Interface\\AddOns\\BLU\\sounds\\user\\level-up.ogg",
})
assert(one == "1 custom sound is missing (level-up.ogg). "
    .. "Put it in Interface\\AddOns\\BLU_Sounds\\ and restart WoW.", one or "nil")

local many = UserSounds.FormatMissingWarning({
    "Interface\\AddOns\\BLU\\sounds\\user\\one.ogg",
    "Interface\\AddOns\\BLU\\sounds\\user\\two.wav",
    "Interface\\AddOns\\BLU\\sounds\\user\\three.mp3",
    "Interface\\AddOns\\BLU\\sounds\\user\\four.ogg",
})
assert(many == "4 custom sounds are missing (one.ogg, two.wav, three.mp3, ...). "
    .. "Put them in Interface\\AddOns\\BLU_Sounds\\ and restart WoW.", many or "nil")
assert(not many:find("Interface\\AddOns\\BLU\\sounds", 1, true),
    "the warning never dumps source paths")

print("USER SOUND WARNING OK (file names, singular/plural, one actionable line)")
