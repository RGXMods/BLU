-- Retail content for the shared registry and module loader.
-- Selected by the package manifest, never inferred from API presence.
local BLU = _G.BLU
BLU.Catalog = {
    target = "retail",
    -- Retail has always written BLUDB, so there is no older global to adopt.
    legacySavedVariables = {},
    defaultSounds = {
        levelup = "level_default",
        achievement = "achievement_default",
        achievementprogress = "achievement_progress_default",
        quest = "quest_default",
        questcomplete = "quest_complete_default",
        questaccept = "quest_accept_default",
        questturnin = "quest_turnin_default",
        reputation = "rep_default",
        battlepet = "battle_pet_level_default",
        petcapture = "pet_capture_default",
        honorrank = "honor_default",
        renownrank = "renown_default",
        tradingpost = "post_default",
        delvecompanion = "delve_default",
        delvelifelost = "delve_life_lost_default",
        delvelifegained = "delve_life_gained_default",
        housingxpgained = "housing_xp_default",
        housingleveledup = "housing_level_default",
        housingrewardsreceived = "housing_rewards_default",
        housingdecorcollected = "housing_decor_default",
        mount = "mount_default",
        pet = "pet_default",
        toy = "toy_default",
        transmog = "transmog_default",
    },
    -- Blizzard cues BLU replaces, as FileDataIDs. MuteSoundFile takes a
    -- FileID (API:MuteSoundFile), never a SoundKit ID. SoundKitEntry,
    -- wago.tools build 12.1.7.71423: levelup 888/124/1440 -> 569593,
    -- achievement 12891 -> 569143, quest accept 618/890 -> 567400, quest
    -- turn-in/complete 619/878 -> 567439, reputation 8473/23287 -> 568016,
    -- honor 72548/77003 -> 1489546, renown 213204/315306 -> 4745441,
    -- trading post toast 219929 -> 2066671-2066674, battle pet
    -- 31583/46893/167127 -> 642841, delve companion 182235 -> 1594749-1594753.
    defaultCueFiles = {
        levelup = { 569593 },
        achievement = { 569143 },
        quest = { 567439 },
        questaccept = { 567400 },
        questcomplete = { 567439 },
        questturnin = { 567439 },
        reputation = { 568016 },
        honorrank = { 1489546 },
        renownrank = { 4745441 },
        tradingpost = { 2066671, 2066672, 2066673, 2066674 },
        battlepet = { 642841 },
        delvecompanion = { 1594749, 1594750, 1594751, 1594752, 1594753 },
    },
    categoryModules = {
        questaccept = "quest", questcomplete = "quest",
        questturnin = "quest", questprogress = "quest",
        achievementprogress = "achievement", petcapture = "battlepet",
        delvelifelost = "delvecompanion", delvelifegained = "delvecompanion",
        housingxpgained = "housing", housingleveledup = "housing",
        housingrewardsreceived = "housing", housingdecorcollected = "housing",
        mount = "collectibles", pet = "collectibles",
        toy = "collectibles", transmog = "collectibles",
    },
    moduleAliases = {
        levelup = "levelup", achievement = "achievement",
        reputation = "reputation", quest = "quest", battlepet = "battlepet",
        honor = "honor", renown = "renown", tradingpost = "tradingpost",
        delve = "delve", housing = "housing", collectibles = "collectibles",
        honorrank = "honor", renownrank = "renown", delvecompanion = "delve",
        questaccept = "quest", questcomplete = "quest",
        questturnin = "quest", questprogress = "quest",
        achievementprogress = "achievement", petcapture = "battlepet",
        delvelifelost = "delve", delvelifegained = "delve",
        housingxpgained = "housing", housingleveledup = "housing",
        housingrewardsreceived = "housing", housingdecorcollected = "housing",
    },
    -- One inventory for login initialization and settings reload. The old
    -- settings list omitted combat and collectibles, so disabling either from
    -- the Modules panel could not unload it until the next full reload.
    modules = {
        "quest", "combat", "levelup", "achievement", "reputation",
        "battlepet", "honor", "renown", "tradingpost", "delve",
        "housing", "collectibles",
    },
}
