-- Clicking Add in the custom sound dialog must submit the typed path. The dialog
-- input is transient, but it is built from the framework's storage-backed text
-- input, whose OnEditFocusLost handler restores the stored (empty) value. Clicking
-- Add moves focus out of the box before the button's OnClick runs, so without the
-- dialog's own focus-loss handling the path is wiped and Add reports an empty box.
local function check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

local f = assert(io.open("core/interface/options/sounds.lua", "rb"))
local source = f:read("*a")
f:close()

local first = assert(source:find("local function ShowAddSoundDialog(parent)", 1, true), "ShowAddSoundDialog not found")
local last = assert(source:find("local function GetAddonIconTexture", first, true), "end of ShowAddSoundDialog not found")
local body = source:sub(first, last - 1)

-- A faithful stand-in for the framework's CreateTextInput: the input's text is
-- projected from storage whenever focus is lost, and nothing is written back on
-- focus loss. This is the order that produced the reported bug.
local function makeTextInput()
  local stored = ""
  local input = { text = "", scripts = {} }
  function input:SetText(t) self.text = t end
  function input:GetText() return self.text end
  function input:SetTextColor() end
  function input:SetMaxLetters() end
  function input:ClearAllPoints() end
  function input:SetPoint() end
  function input:SetFocus() self.focused = true end
  function input:ClearFocus() self.focused = false end
  function input:HasFocus() return self.focused == true end
  function input:SetScript(name, fn) self.scripts[name] = fn end
  function input:GetScript(name) return self.scripts[name] end
  input.scripts.OnEditFocusLost = function(box) box.text = stored end
  return input
end

local function frame()
  local widget = { shown = true, scripts = {} }
  function widget:SetPoint() end
  function widget:ClearAllPoints() end
  function widget:SetPanelColor() end
  function widget:Show() self.shown = true end
  function widget:Hide() self.shown = false end
  function widget:IsShown() return self.shown end
  function widget:SetScript(name, fn) self.scripts[name] = fn end
  function widget:HookScript(name, fn) self.hooks = self.hooks or {}; self.hooks[name] = fn end
  function widget:SetText(t) self.text = t end
  function widget:SetTextColor() end
  return widget
end

local added, addError = nil, nil
local scheduled = {}
local buttons = {}
local ui = {
  CreateLabel = function(_, _, opts)
    local widget = frame()
    widget.text = opts.text
    return widget
  end,
  CreateConfigDialog = function(_, _, opts)
    local dialog = frame()
    dialog.closeButton = frame()
    dialog.title = opts.title
    return dialog
  end,
  CreateTextInput = function()
    local control = frame()
    control.input = makeTextInput()
    control.resetButton = frame()
    return control
  end,
  CreateButton = function(_, _, opts)
    local button = frame()
    button.text = opts.text
    button.onClick = opts.onClick
    buttons[#buttons + 1] = button
    return button
  end,
}

local function addButton()
  for _, button in ipairs(buttons) do
    if button.text == "Add" then return button end
  end
  error("Add button not created")
end

local BLU = {
  Modules = {
    design = { Build = function(_, fn) fn() end, IsOverride = function() return false end, ListSkin = { surface = {}, border = {} } },
    usersounds = {
      AddCustomSound = function(_, value)
        added, addError = value, nil
        return true, "MagicalDisappear.mp3"
      end,
    },
  },
  Print = function() end,
  PrintDebug = function() end,
  After = function(_, _, fn) scheduled[#scheduled + 1] = fn end,
}
_G.BLU = BLU
_G.RGXFramework = { GetUI = function() return ui end }
local framework = os.getenv("RGXFW_PATH") or "../RGX-Framework"
local locale = "enUS"
GetLocale = function() return locale end
local function loadLocale()
  assert(loadfile(framework .. "/libraries/locale/locale.lua"))("RGX-Framework", { RegisterModule = function() end })
  assert(loadfile("Localization/enUS.lua"))("BLU")
  assert(loadfile("Localization/deDE.lua"))("BLU")
end
loadLocale()

local chunk = assert(loadstring("local BLU, ADDON_PATH, RGXFramework, ADD, CANCEL = ...\n" .. body .. "\nreturn ShowAddSoundDialog"))
local ShowAddSoundDialog = chunk(BLU, "Interface\\AddOns\\BLU\\", _G.RGXFramework, nil, nil)

-- 1. Clicking Add after typing submits the path even though the click takes focus.
ShowAddSoundDialog(frame())
local dialog = assert(BLU._addSoundDialog, "the dialog is created")
local input = dialog.input
check(input:HasFocus(), "the dialog focuses its input when shown")
check(#scheduled >= 2, "the dialog schedules focus retries")
input.focused = false
for _, callback in ipairs(scheduled) do callback() end
check(input:HasFocus(), "the deferred focus retries reclaim focus")
input:SetText("Interface\\AddOns\\DyresSounds\\Sounds\\MagicalDisappear.mp3")
-- A button click gives the EditBox focus loss before OnClick runs.
input:GetScript("OnEditFocusLost")(input)
check(input:GetText() == "Interface\\AddOns\\DyresSounds\\Sounds\\MagicalDisappear.mp3",
  "focus loss keeps the typed path (got '" .. tostring(input:GetText()) .. "')")
addButton().onClick()
check(added == "Interface\\AddOns\\DyresSounds\\Sounds\\MagicalDisappear.mp3",
  "Add submits the typed path (got " .. tostring(added) .. ")")
check(dialog.shown == false, "a successful add closes the dialog")

-- 2. Enter still submits the same way.
added = nil
ShowAddSoundDialog(frame())
dialog = BLU._addSoundDialog
input = dialog.input
input:SetText("MagicalDisappear.mp3")
input:GetScript("OnEnterPressed")(input)
check(added == "MagicalDisappear.mp3", "Enter submits the typed path")

-- 3. An actually empty box still reports the empty-box message.
added = nil
ShowAddSoundDialog(frame())
dialog = BLU._addSoundDialog
input = dialog.input
input:SetText("   ")
addButton().onClick()
check(added == nil, "an empty box is not submitted")
check(dialog.feedback.text:find("Enter a filename", 1, true), "an empty box explains what to enter")

-- 4. The same dialog renders localized feedback without translating the path.
locale = "deDE"
loadLocale()
BLU._addSoundDialog = nil
buttons = {}
ShowAddSoundDialog(frame())
dialog = BLU._addSoundDialog
check(dialog.title == "Eigenen Sound hinzufügen", "the dialog title follows the active locale")
check(dialog.feedback.text == BLU.L.CUSTOM_SOUND_RESTART, "the restart hint follows the active locale")
addButton().onClick()
check(dialog.feedback.text == BLU.L.CUSTOM_SOUND_ENTER_PATH, "empty-input feedback follows the active locale")
dialog.input:SetText("Interface\\AddOns\\MySounds\\test.ogg")
addButton().onClick()
check(added == "Interface\\AddOns\\MySounds\\test.ogg", "localized Add passes the exact file path")

print("custom-sound-dialog-focus-test OK")
