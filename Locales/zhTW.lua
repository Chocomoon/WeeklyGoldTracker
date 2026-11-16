local L = {
    PLUGIN_NAME = "每週金幣任務追蹤器",
    MINIMAP_TOOLTIP = "點擊打開主視窗",
    MINIMAP_LEFT_CLICK = "左鍵：打開主視窗",
    MINIMAP_RIGHT_CLICK = "右鍵：打開設定",
    
    -- 表格列頭
    COL_SEQ = "序號",
    COL_NAME = "姓名",
    COL_CLASS = "職業",
    COL_LEVEL = "等級",
    COL_ILVL = "裝等",
    COL_VAULT = "寶庫",
    COL_GOLD = "金幣",
    COL_TASK1 = "4選1週常",
    COL_TASK2 = "碎片週常",
    COL_TASK3 = "符文石",
    COL_TASK4 = "哈籟",
    COL_TASK5 = "丰饶",
    COL_TASK6 = "虛空決戰",
    
    -- 狀態文字
    VAULT_YES = "是",
    VAULT_NO = "否",
    TASK_DONE = "是",
    TASK_UNDONE = "否",
    UNKNOWN = "未知",
    UNSET = "(未設定)",
    
    -- 按鈕文字
    UPDATE_CURRENT = "更新目前角色",
    REFRESH = "刷新",
    HIDE_LOW_LEVEL = "隱藏80級以下角色",
    SHOW_ALL = "顯示所有角色",
    ADD_BUTTON = "新增",
    DELETE_BUTTON = "刪除",
    CONFIRM = "確定",

    -- 伺服器篩選
    REALM_FILTER_ALL = "全部伺服器",
    REALM_FILTER_PARTIAL = "部分伺服器",
    REALM_FILTER_NONE = "無",
    REALM_SELECT_ALL = "全選",

    -- 設定界面
    CONFIG_TITLE = "每週金幣任務追蹤器設定",
    CONFIG_TASK_SECTION = "任務配置 (可自訂名稱和ID):",
    CONFIG_TASK_LABEL = "任務%d:",
    CONFIG_EXTRA_IDS_HINT = "額外ID(逗號分隔,任一完成即完成)",
    CONFIG_HIDE = "隱藏",
    CONFIG_HIDDEN = "已隱藏",
    CONFIG_HIDE_HINT = "隱藏: 點擊右側「隱藏」可收起主視窗對應的欄，設定不會刪除，任務數據仍繼續記錄",
    CONFIG_HIDE_TIP = "隱藏主視窗中的該任務欄。設定不會被刪除，任務數據仍會繼續記錄，隨時點一下即可恢復。",
    CONFIG_HIDE_ON = "任務%d 已隱藏（數據仍在記錄）",
    CONFIG_HIDE_OFF = "任務%d 已恢復顯示",
    CONFIG_WORLD_QUEST_LABEL = "逃課世界任務ID (最多2個，用於主界面顯示):",
    CONFIG_WORLD_QUEST_ITEM = "世界任務%d ID:",
    CONFIG_WORLD_QUEST_SAVED = "世界任務%d ID 已儲存: %s",
    CONFIG_TASK_SAVED = "任務%d 已儲存: 名稱=%s, ID=%s",
    CONFIG_TASK5 = "任務5 ID",
    CONFIG_SAVED = "設定已儲存",
    CONFIG_NOTE = "修改後點擊「確定」儲存，無需重啟界面。視窗大小會根據任務數量自動調整。",
    CONFIG_ROLE_LIST_TITLE = "已追蹤角色 (點擊欄位排序，點擊右側刪除):",
    CONFIG_DELETE_SUCCESS = "已刪除角色 %s",
    CONFIG_RESET_ALL = "重置所有角色任務狀態和寶庫數據",
    CONFIG_RESET_CONFIRM = "是否重置所有角色的任務狀態和寶庫數據？",
    CONFIG_RESET_SUCCESS = "已重置所有角色任務狀態和寶庫數據",
    TOTAL_LABEL = "總  計",
    
    -- 訊息
    MSG_UPDATED = "已更新目前角色數據",
    MSG_NO_RECORD = "尚無角色數據，請先登入各角色",
    
    -- 世界任務
    WORLD_QUEST_LABEL = "逃課世界任務",
    WORLD_QUEST_ACTIVE_REMAIN = "啟動 剩餘 %d分%d秒",
    WORLD_QUEST_EXPIRING = "啟動 即將過期",
    WORLD_QUEST_INACTIVE = "未啟動",
    WORLD_QUEST_API_UNAVAILABLE = "API不可用",
    WORLD_QUEST_NAMES = {
        [96400] = "糾纏腐蝕",
        [96548] = "孢子",
    },
}

if GetLocale() == "zhTW" then
    _G["WeeklyGoldTracker_Locale"] = L
end