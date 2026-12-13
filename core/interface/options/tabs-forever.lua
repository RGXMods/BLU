-- BLU - Forever tab inventory. Styling and layout are shared across clients.
local BLU = _G.BLU
local Tabs = BLU.Modules.tabs
local baseInit = Tabs.Init

function Tabs:Init()
    baseInit(self, {
        {text = "Level Up",     eventType = "levelup",             row = 1, col = 1, feature = "levelup", icon = BLU.GetOptionIcon("levelup")},
        {text = "Quest",        eventType = "quest",               row = 1, col = 2, feature = "quest", icon = BLU.GetOptionIcon("quest")},
        {text = "Reputation",   eventType = "reputation",          row = 1, col = 3, feature = "reputation", icon = BLU.GetOptionIcon("reputation")},
        {text = "Legacy",       eventType = "achievement",         row = 1, col = 4, feature = "achievement", labelKey = "LEGACY_TAB", icon = BLU.GetOptionIcon("achievement")},
        {text = "Combat",       create = BLU.CreateCombatPanel,    row = 2, col = 1, feature = "combat", icon = BLU.GetOptionIcon("combat")},
        {text = "Bosses", create = BLU.CreateCombatPagePanel, row = 2, col = 2, feature = "encounter", pageKind = "encounters", icon = BLU.GetOptionIcon("encounter")},
        {text = "Honor", eventType = "honorrank", row = 2, col = 3, feature = "honorrank", icon = BLU.GetOptionIcon("honorrank")},
        {text = "Hardcore", create = BLU.CreateHardcorePanel, row = 2, col = 4, feature = "hardcore", icon = BLU.GetOptionIcon("hardcore")},
        {text = "Loot", eventType = "loot", row = 3, col = 1, feature = "loot", icon = BLU.GetOptionIcon("loot")},
        {text = "Professions", create = BLU.CreateProfessionPanel, row = 3, col = 2, feature = "profession", icon = BLU.GetOptionIcon("profession")},
        {text = "Collections", eventType = "collectibles", row = 3, col = 3, feature = "collectibles", icon = BLU.GetOptionIcon("collectibles")},
        {text = "Music", create = BLU.CreateCombatPagePanel, row = 3, col = 4, feature = "music", pageKind = "music", icon = BLU.GetOptionIcon("music")},
    })
end
