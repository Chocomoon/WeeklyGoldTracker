local L = {
    PLUGIN_NAME = "每周金币任务追踪器",
    MINIMAP_TOOLTIP = "点击打开主窗口",
    MINIMAP_LEFT_CLICK = "左键：打开主窗口",
    MINIMAP_RIGHT_CLICK = "右键：打开设置",
    
    -- 表格列头
    COL_SEQ = "序号",
    COL_NAME = "姓名",
    COL_CLASS = "职业",
    COL_LEVEL = "等级",
    COL_ILVL = "装等",
    COL_VAULT = "低保",
    COL_GOLD = "金币",
    COL_TASK1 = "4选1周常",
    COL_TASK2 = "碎片周常",
    COL_TASK3 = "符文石",
    COL_TASK4 = "哈籁",
    COL_TASK5 = "丰饶",
    COL_TASK6 = "虚空决战",
    
    -- 状态文字
    VAULT_YES = "是",
    VAULT_NO = "否",
    TASK_DONE = "是",
    TASK_UNDONE = "否",
    UNKNOWN = "未知",
    UNSET = "(未设置)",
    
    -- 按钮文字
    UPDATE_CURRENT = "更新当前角色",
    REFRESH = "刷新",
    HIDE_LOW_LEVEL = "隐藏80级以下角色",
    SHOW_ALL = "显示所有角色",
    ADD_BUTTON = "添加",
    DELETE_BUTTON = "删除",
    CONFIRM = "确定",

    -- 服务器筛选
    REALM_FILTER_ALL = "全部服务器",
    REALM_FILTER_PARTIAL = "部分服务器",
    REALM_FILTER_NONE = "无",
    REALM_SELECT_ALL = "全选",

    -- 配置界面
    CONFIG_TITLE = "每周金币任务追踪器设置",
    CONFIG_TASK_SECTION = "任务配置 (可自定义名称和ID):",
    CONFIG_TASK_LABEL = "任务%d:",
    CONFIG_EXTRA_IDS_HINT = "额外ID(逗号分隔,任一完成即完成)",
    CONFIG_HIDE = "隐藏",
    CONFIG_HIDDEN = "已隐藏",
    CONFIG_HIDE_HINT = "隐藏: 点击右侧「隐藏」可收起主窗口对应的列，配置不会删除，任务数据仍继续记录",
    CONFIG_HIDE_TIP = "隐藏主窗口中的该任务列。配置不会被删除，任务数据仍会继续记录，随时点一下即可恢复。",
    CONFIG_HIDE_ON = "任务%d 已隐藏（数据仍在记录）",
    CONFIG_HIDE_OFF = "任务%d 已恢复显示",
    CONFIG_WORLD_QUEST_LABEL = "逃课ID (最多2个，用于主界面显示):",
    CONFIG_WORLD_QUEST_ITEM = "世界任务%d ID:",
    CONFIG_WORLD_QUEST_SAVED = "世界任务%d ID 已保存: %s",
    CONFIG_TASK_SAVED = "任务%d 已保存: 名称=%s, ID=%s",
    CONFIG_TASK5 = "任务5 ID",
    CONFIG_SAVED = "设置已保存",
    CONFIG_NOTE = "修改后点击「确定」保存，无需重启界面。窗口大小会根据任务数量自动调整。",
    CONFIG_ROLE_LIST_TITLE = "已追踪角色 (点击列头排序，点击右侧删除):",
    CONFIG_DELETE_SUCCESS = "已删除角色 %s",
    CONFIG_RESET_ALL = "重置所有角色任务状态和宝库数据",
    CONFIG_RESET_CONFIRM = "是否重置所有角色的任务状态和宝库数据？",
    CONFIG_RESET_SUCCESS = "已重置所有角色任务状态和宝库数据",
    TOTAL_LABEL = "总  计",
    
    -- 消息
    MSG_UPDATED = "已更新当前角色数据",
    MSG_NO_RECORD = "尚无角色数据，请先登录各角色",
    
    -- 世界任务
    WORLD_QUEST_LABEL = "逃课",
    WORLD_QUEST_ACTIVE_REMAIN = "激活 剩余 %d分%d秒",
    WORLD_QUEST_EXPIRING = "激活 即将过期",
    WORLD_QUEST_INACTIVE = "未激活",
    WORLD_QUEST_API_UNAVAILABLE = "API不可用",
    WORLD_QUEST_NAMES = {
        [96400] = "纠缠腐蚀",
        [96548] = "孢分榜首",
    },
}

if GetLocale() == "zhCN" then
    _G["WeeklyGoldTracker_Locale"] = L
end