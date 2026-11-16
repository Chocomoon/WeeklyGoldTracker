local L = {
    PLUGIN_NAME = "Weekly Gold Quest Tracker",
    MINIMAP_TOOLTIP = "Click to open main window",
    MINIMAP_LEFT_CLICK = "Left Click: Open Main Window",
    MINIMAP_RIGHT_CLICK = "Right Click: Open Settings",
    
    -- Table headers
    COL_SEQ = "#",
    COL_NAME = "Name",
    COL_CLASS = "Class",
    COL_LEVEL = "Level",
    COL_ILVL = "iLvl",
    COL_VAULT = "Vault",
    COL_GOLD = "Gold",
    COL_TASK1 = "4-Choice Weekly",
    COL_TASK2 = "Weekly",
    COL_TASK3 = "Rune Stone",
    COL_TASK4 = "7 Relics",
    COL_TASK5 = "Dundun",
    COL_TASK6 = "Task 5",
    
    -- Status text
    VAULT_YES = "Yes",
    VAULT_NO = "No",
    TASK_DONE = "Yes",
    TASK_UNDONE = "No",
    UNKNOWN = "Unknown",
    UNSET = "(not set)",
    
    -- Buttons
    UPDATE_CURRENT = "Update Current",
    REFRESH = "Refresh",
    HIDE_LOW_LEVEL = "Hide <80 Level",
    SHOW_ALL = "Show All",
    ADD_BUTTON = "Add",
    DELETE_BUTTON = "Delete",
    CONFIRM = "Confirm",

    -- Realm filter
    REALM_FILTER_ALL = "All Realms",
    REALM_FILTER_PARTIAL = "Some Realms",
    REALM_FILTER_NONE = "None",
    REALM_SELECT_ALL = "Select All",

    -- Config panel
    CONFIG_TITLE = "Weekly Gold Tracker Settings",
    CONFIG_TASK_SECTION = "Quest Configuration (customizable name and ID):",
    CONFIG_TASK_LABEL = "Task %d:",
    CONFIG_EXTRA_IDS_HINT = "Extra IDs (comma separated, any one completes it)",
    CONFIG_HIDE = "Hide",
    CONFIG_HIDDEN = "Hidden",
    CONFIG_HIDE_HINT = "Hide: click \"Hide\" to collapse that column in the main window. Config is kept and data is still tracked.",
    CONFIG_HIDE_TIP = "Hide this task column in the main window. Nothing is deleted, the quest is still tracked, click again to restore.",
    CONFIG_HIDE_ON = "Task %d hidden (still tracked)",
    CONFIG_HIDE_OFF = "Task %d is shown again",
    CONFIG_WORLD_QUEST_LABEL = "Skip World Quest IDs (max 2, for main window):",
    CONFIG_WORLD_QUEST_ITEM = "World Quest %d ID:",
    CONFIG_WORLD_QUEST_SAVED = "World Quest %d ID saved: %s",
    CONFIG_TASK_SAVED = "Task %d saved: Name=%s, ID=%s",
    CONFIG_TASK5 = "Task 5 ID",
    CONFIG_SAVED = "Settings saved",
    CONFIG_NOTE = "Click 'Confirm' to save changes, no reload needed. Window size auto-adjusts based on task count.",
    CONFIG_ROLE_LIST_TITLE = "Tracked Characters (click header to sort, click X to delete):",
    CONFIG_DELETE_SUCCESS = "Deleted character %s",
    CONFIG_RESET_ALL = "Reset All Characters Task and Vault data",
    CONFIG_RESET_CONFIRM = "Reset task and vault data for all characters?",
    CONFIG_RESET_SUCCESS = "All character task and vault data has been reset",
    TOTAL_LABEL = "Total",
    
    -- Messages
    MSG_UPDATED = "Current character data updated",
    MSG_NO_RECORD = "No character data yet, please log in each character",
    
    -- World quest
    WORLD_QUEST_LABEL = "Skip World Quest",
    WORLD_QUEST_ACTIVE_REMAIN = "Active, remaining %d min %d sec",
    WORLD_QUEST_EXPIRING = "Active, expiring soon",
    WORLD_QUEST_INACTIVE = "Inactive",
    WORLD_QUEST_API_UNAVAILABLE = "API unavailable",
    WORLD_QUEST_NAMES = {
        [96400] = "Entangling Corruption",
        [96548] = "Spore",
    },
}

if GetLocale() == "enUS" or GetLocale() == "enGB" then
    _G["WeeklyGoldTracker_Locale"] = L
end