-- Core.lua - 核心功能：数据管理、任务检测、宝库状态
local addonName = "WeeklyGoldTracker"
local L = _G["WeeklyGoldTracker_Locale"] or {}
local debug = false

-- ★ 命名空间：所有公开函数挂在此表，不再向 _G 泄漏裸全局
local WGT = _G["WeeklyGoldTracker"] or {}
_G["WeeklyGoldTracker"] = WGT

function WGT.ToggleDebug()
    debug = not debug
    if debug then
        print("|cFF00FF00[WGT] 调试模式已开启|r")
    else
        print("|cFFFF0000[WGT] 调试模式已关闭|r")
    end
end

-- 全局数据库
WeeklyGoldTrackerDB = WeeklyGoldTrackerDB or {
    version = 1,
    characters = {},
    config = {
        tasks = nil,
        worldQuestIds = { 96548, 96433 },  -- 默认值，将被 InitTaskConfig 自动升级
        task5 = nil,
    },
    weekResetDate = nil,
    lastResetTime = nil,
    lastResetTimeStr = nil,
}

-- ★ 4选1周常任务池（任一完成即完成，升序）
local FOUR_CHOICE_POOL = {93766, 93767, 93769, 93889, 93890, 93892, 93909, 93910, 93911, 93912, 93913, 94457, 95842, 95843, 96727, 98232}

local function DefaultTasks()
    return {
        { id = 98232, ids = FOUR_CHOICE_POOL, name = L.COL_TASK1 or "4选1周常" },
        { id = 98172, name = L.COL_TASK2 or "碎片周常" },
        { id = 90574, name = L.COL_TASK3 or "符文石" },
        { id = 92713, name = L.COL_TASK4 or "哈籁" },
        { id = 89507, name = L.COL_TASK5 or "丰饶" },
        { id = 96718, ids = {96718, 96714}, name = L.COL_TASK6 or "虚空决战" },
    }
end

-- ★ 旧版任务配置迁移：7项旧布局（首项为碎片周常98172）→ 6项新布局
local function MigrateLegacyTasks(config)
    local tasks = config.tasks
    if not tasks or #tasks ~= 7 or not tasks[1] or tasks[1].id ~= 98172 then
        return false
    end
    local newTasks = { { id = 98232, ids = FOUR_CHOICE_POOL, name = L.COL_TASK1 or "4选1周常" } }
    for i = 1, 5 do
        newTasks[i + 1] = tasks[i]
    end
    config.tasks = newTasks
    return true
end

-- ★ 初始化任务配置
local function InitTaskConfig()
    local config = WeeklyGoldTrackerDB.config
    if not config.tasks then
        config.tasks = DefaultTasks()
    else
        MigrateLegacyTasks(config)
        for i, task in ipairs(config.tasks) do
            if not task.name then
                task.name = L["COL_TASK"..i] or ("任务"..i)
            end
        end
        while #config.tasks < 6 do
            local idx = #config.tasks + 1
            table.insert(config.tasks, { id = nil, name = L["COL_TASK"..idx] or ("任务"..idx) })
        end
    end
    if config.task5 and config.task5 > 0 then
        if not config.tasks[6].id or config.tasks[6].id == 0 then
            config.tasks[6].id = config.task5
        end
        config.task5 = nil
    end

    -- ★ 处理世界任务ID：若数据库为空则设为默认，若含旧ID 96433 则自动升级
    if not config.worldQuestIds or #config.worldQuestIds == 0 then
        config.worldQuestIds = { 96548, 96400 }
    else
        local upgraded = false
        for i, id in ipairs(config.worldQuestIds) do
            if id == 96433 then
                config.worldQuestIds[i] = 96400
                upgraded = true
                break
            end
        end
        if upgraded then
            print("|cFF00FF00[WGT] 世界任务ID已自动升级: 96433 -> 96400|r")
        end
    end
end

function WGT.GetConfiguredQuests()
    InitTaskConfig()
    return WeeklyGoldTrackerDB.config.tasks
end

function WGT.GetWorldQuestIds()
    InitTaskConfig()
    return WeeklyGoldTrackerDB.config.worldQuestIds
end

function WGT.SetTaskConfig(tasks)
    WeeklyGoldTrackerDB.config.tasks = tasks
end

function WGT.SetWorldQuestIds(ids)
    WeeklyGoldTrackerDB.config.worldQuestIds = ids
end

-- ================= 12.0.7 轮换虚空世界（瓦尔 / 奈格塔尔）检测 =================
local VOID_PARENT_MAP = 2405   -- 显示传送门 AreaPOI 的父图（Voidstorm 大陆）
local VOID_ZONE_IDS = {        -- 两张轮换世界的地图ID
    [2600] = true,             -- Naigtal（奈格塔尔）
    [2599] = true,             -- Val（瓦尔）
}

-- 返回当前激活世界的 mapID、客户端本地化名、剩余轮换秒数
local function ResolveActiveWorld()
    if not C_Map or not C_Map.GetMapInfo or not C_AreaPoiInfo or not C_AreaPoiInfo.GetAreaPOIForMap then
        return nil
    end

    local pois = C_AreaPoiInfo.GetAreaPOIForMap(VOID_PARENT_MAP) or {}
    for _, poiID in ipairs(pois) do
        local info = C_AreaPoiInfo.GetAreaPOIInfo(VOID_PARENT_MAP, poiID)
        if info and info.name then
            for mapID in pairs(VOID_ZONE_IDS) do
                local mapInfo = C_Map.GetMapInfo(mapID)
                local mapName = mapInfo and mapInfo.name or nil
                if mapName and info.name:find(mapName, 1, true) then
                    return mapID, mapName, C_AreaPoiInfo.GetAreaPOISecondsLeft and C_AreaPoiInfo.GetAreaPOISecondsLeft(poiID)
                end
            end
        end
    end
    return nil
end

function WGT.ActiveWorldMapID()
    local mapID, mapName = ResolveActiveWorld()
    return mapID, mapName
end

-- ★ 获取本周四 07:00 的 Unix 时间戳
local function GetThursdayStart()
    local now = time()
    local t = date("*t", now)
    local daysToThursday = (t.wday - 5 + 7) % 7
    local dt = now - daysToThursday * 86400
    local target = date("*t", dt)
    target.hour = 7
    target.min = 0
    target.sec = 0
    return time(target)
end

local function GetNextThursdayEnd()
    local start = GetThursdayStart()
    return start + 7 * 86400 - 1
end

-- ★ 全局重置逻辑
local function ResetAllCharacterData()
    InitTaskConfig()
    local tasks = WGT.GetConfiguredQuests()
    for _, data in pairs(WeeklyGoldTrackerDB.characters) do
        if not data.tasks then data.tasks = {} end
        for _, task in ipairs(tasks) do
            if task.id and task.id > 0 then
                data.tasks[task.id] = false
                if task.id == 90574 then
                    for _, subId in ipairs({90573, 90575, 90576}) do
                        data.tasks[subId] = false
                    end
                end
            end
        end
        data.vaultClaimable = nil
        data.vaultSlots = 0
    end
end

function WGT.PerformWeeklyReset()
    local now = time()
    local cycleStart = GetThursdayStart()
    local cycleEnd = GetNextThursdayEnd()

    if now < cycleStart or now > cycleEnd then
        if debug then print("[WGT] 当前时间不在重置周期内，跳过重置") end
        return
    end

    local lastReset = WeeklyGoldTrackerDB.lastResetTime
    if lastReset and lastReset >= cycleStart and lastReset <= cycleEnd then
        if debug then
            local str = WeeklyGoldTrackerDB.lastResetTimeStr or date("%Y-%m-%d %H:%M:%S", lastReset)
            print("[WGT] 本周周期内已重置过 (", str, ")，跳过")
        end
        return
    end

    ResetAllCharacterData()

    WeeklyGoldTrackerDB.lastResetTime = now
    WeeklyGoldTrackerDB.lastResetTimeStr = date("%Y-%m-%d %H:%M:%S", now)
    WeeklyGoldTrackerDB.weekResetDate = date("%Y-%m-%d", now)

    if debug then
        print("[WGT] 执行全局重置，时间:", WeeklyGoldTrackerDB.lastResetTimeStr)
    end
end

-- 获取当前角色唯一标识
local function GetCharacterKey()
    return UnitName("player") .. "-" .. GetRealmName()
end

-- 更新当前角色的数据
function WGT.UpdateCurrentCharacterData(silent)
    silent = silent or false
    local key = GetCharacterKey()
    if not key then return end

    local charData = WeeklyGoldTrackerDB.characters[key] or {}
    charData.name = UnitName("player")
    charData.realm = GetRealmName()
    charData.class = select(2, UnitClass("player"))
    charData.level = UnitLevel("player")
    charData.gold = GetMoney() or 0
    charData.lastLogin = time()

    charData.tasks = charData.tasks or {}
    local tasks = WGT.GetConfiguredQuests()
    for _, task in ipairs(tasks) do
        local mainID = task.id
        if mainID and mainID > 0 then
            if mainID == 90574 then
                local multiIds = {90573,90574,90575,90576}
                for _, qid in ipairs(multiIds) do
                    charData.tasks[qid] = C_QuestLog.IsQuestFlaggedCompleted(qid)
                end
                charData.tasks[mainID] = charData.tasks[mainID] or false
            elseif task.ids and #task.ids > 0 then
                local allIDs = {mainID}
                for _, extraId in ipairs(task.ids) do
                    if extraId ~= mainID then
                        table.insert(allIDs, extraId)
                    end
                end
                local anyDone = false
                for _, qid in ipairs(allIDs) do
                    if C_QuestLog.IsQuestFlaggedCompleted(qid) then
                        anyDone = true
                        break
                    end
                end
                charData.tasks[mainID] = anyDone
            else
                -- 客户端查不到对应任务时该 API 返回 nil，统一按未完成落盘。
                -- 旧版此处曾回退到 GetSpellCooldown：该全局在 12.x 已移除（迁入
                -- C_Spell），且传入的是任务 ID 而非法术 ID，分支从未被触发，已删。
                local done = C_QuestLog.IsQuestFlaggedCompleted(mainID)
                if done == nil then
                    done = false
                end
                charData.tasks[mainID] = done
            end
        end
    end

    charData.vaultClaimable = WGT.CheckVaultClaimable()
    charData.vaultSlots = WGT.GetVaultActiveSlots()
    if debug then print("[WGT] vaultClaimable=", tostring(charData.vaultClaimable), "vaultSlots=", tostring(charData.vaultSlots)) end
    local _, equippedILvl = GetAverageItemLevel()
    charData.ilvl = equippedILvl

    WeeklyGoldTrackerDB.characters[key] = charData
    if not silent then
        print(L.MSG_UPDATED or "已更新当前角色数据")
    end
end

function WGT.CheckVaultClaimable()
    if C_WeeklyRewards and C_WeeklyRewards.HasAvailableRewards then
        return C_WeeklyRewards.HasAvailableRewards() == true
    end
    return false
end

function WGT.GetVaultActiveSlots()
    if not C_WeeklyRewards or not C_WeeklyRewards.GetActivities then
        return nil
    end

    local totalCount = 0
    for actType = 0, 10 do
        local ok, result = pcall(function()
            return C_WeeklyRewards.GetActivities(actType)
        end)
        if ok and result and #result > 0 then
            for _, act in ipairs(result) do
                if act then
                    local isUnlocked = (act.level or 0) > 0 or (act.progress or 0) >= (act.threshold or 999)
                    if isUnlocked then
                        totalCount = totalCount + 1
                    end
                end
            end
        end
    end

    if debug then print("[WGT] 宝库激活格数:", totalCount) end
    return totalCount
end

function WGT.GetAllCharacters()
    local list = {}
    for key, data in pairs(WeeklyGoldTrackerDB.characters) do
        table.insert(list, { key = key, data = data })
    end
    return list
end

function WGT.RemoveCharacter(key)
    if not key then return false end
    if WeeklyGoldTrackerDB.characters[key] then
        WeeklyGoldTrackerDB.characters[key] = nil
        return true
    end
    return false
end

-- ================= 服务器筛选 =================
-- 聚合角色列表中的服务器（去重排序）
function WGT.GetRealmList()
    local seen, list = {}, {}
    for _, data in pairs(WeeklyGoldTrackerDB.characters) do
        local realm = data.realm
        if realm and realm ~= "" and not seen[realm] then
            seen[realm] = true
            table.insert(list, realm)
        end
    end
    local function realmLess(a, b)
        if strcmputf8i then
            return strcmputf8i(a, b) < 0
        end
        return a < b
    end
    table.sort(list, realmLess)
    return list
end

-- 只持久化“未勾选”集合：nil/缺省 = 全选，新服务器默认勾选
local function GetUncheckedRealms()
    if not WeeklyGoldTrackerDB.config.realmUnchecked then
        WeeklyGoldTrackerDB.config.realmUnchecked = {}
    end
    return WeeklyGoldTrackerDB.config.realmUnchecked
end

function WGT.IsRealmShown(realm)
    if not realm then return true end
    local unchecked = WeeklyGoldTrackerDB.config.realmUnchecked
    return not (unchecked and unchecked[realm])
end

function WGT.SetRealmShown(realm, shown)
    if not realm then return end
    local unchecked = GetUncheckedRealms()
    if shown then
        unchecked[realm] = nil
    else
        unchecked[realm] = true
    end
end

function WGT.ShowAllRealms()
    WeeklyGoldTrackerDB.config.realmUnchecked = {}
end

function WGT.HideAllRealms()
    local unchecked = GetUncheckedRealms()
    for _, realm in ipairs(WGT.GetRealmList()) do
        unchecked[realm] = true
    end
end

function WGT.GetRealmStats()
    local list = WGT.GetRealmList()
    local shown = 0
    for _, realm in ipairs(list) do
        if WGT.IsRealmShown(realm) then
            shown = shown + 1
        end
    end
    return shown, #list
end

function WGT.GetTaskLabels()
    local labels = {}
    local tasks = WGT.GetConfiguredQuests()
    for _, task in ipairs(tasks) do
        local noId = (not task.id or task.id <= 0)
        local hidden = (task.hidden == true)
        table.insert(labels, {
            id = task.id,
            label = task.name or ("任务".._),
            multi = (task.id == 90574),
            anyOf = task.ids and #task.ids > 0,
            hidden = hidden,
            -- 无 ID 或用户手动隐藏 → 主窗口不建列（隐藏只影响显示，采集逻辑照旧跑）
            disabled = noId or hidden,
        })
    end
    return labels
end

-- ★ 隐藏/恢复某个任务列（只影响显示，不删除配置、不影响数据采集）
function WGT.SetTaskHidden(index, hidden)
    InitTaskConfig()
    local tasks = WeeklyGoldTrackerDB.config.tasks
    local task = tasks and tasks[index]
    if not task then return false end
    if hidden then
        task.hidden = true
    else
        task.hidden = nil
    end
    return true
end

function WGT.IsTaskHidden(index)
    InitTaskConfig()
    local tasks = WeeklyGoldTrackerDB.config.tasks
    local task = tasks and tasks[index]
    return (task ~= nil) and (task.hidden == true)
end

function WGT.SortCharacters(list, field, ascending)
    table.sort(list, function(a, b)
        local va, vb
        if field == "name" then
            va = a.data.name
            vb = b.data.name
        elseif field == "class" then
            va = a.data.class or ""
            vb = b.data.class or ""
        elseif field == "level" then
            va = a.data.level or 0
            vb = b.data.level or 0
        elseif field == "ilvl" then
            va = a.data.ilvl or 0
            vb = b.data.ilvl or 0
        elseif field == "vault" then
            va = a.data.vaultSlots or 0
            vb = b.data.vaultSlots or 0
        elseif field == "gold" then
            va = a.data.gold or 0
            vb = b.data.gold or 0
        elseif type(field) == "number" then
            va = a.data.tasks[field] and 1 or 0
            vb = b.data.tasks[field] and 1 or 0
        else
            return false
        end
        if ascending then
            if va < vb then return true end
            if va > vb then return false end
        else
            if va > vb then return true end
            if va < vb then return false end
        end
        if type(field) == "number" then
            local va2 = a.data.vaultSlots or 0
            local vb2 = b.data.vaultSlots or 0
            if va2 ~= vb2 then
                return (va2 < vb2) == ascending
            end
            local va3 = a.data.ilvl or 0
            local vb3 = b.data.ilvl or 0
            if va3 ~= vb3 then
                return (va3 < vb3) == ascending
            end
        end
        return false
    end)
end

function WGT.GetFixedQuestIds()
    local ids = {}
    local tasks = WGT.GetConfiguredQuests()
    for _, task in ipairs(tasks) do
        if task.id and task.id > 0 then
            table.insert(ids, task.id)
        end
    end
    return ids
end

local function EnsureLastResetTimeStr()
    local db = WeeklyGoldTrackerDB
    if db.lastResetTime and not db.lastResetTimeStr then
        db.lastResetTimeStr = date("%Y-%m-%d %H:%M:%S", db.lastResetTime)
    end
end

-- ================= 小地图按钮 =================
local minimapButton = nil
function WGT.CreateMinimapButton()
    if minimapButton then return end
    minimapButton = CreateFrame("Button", "WeeklyGoldTrackerMinimapButton", Minimap)
    minimapButton:SetSize(32, 32)
    minimapButton:SetPoint("TOPRIGHT", Minimap, "TOPLEFT", -5, -5)
    minimapButton:SetMovable(true)
    minimapButton:SetClampedToScreen(true)

    local bg = minimapButton:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Button-Background")
    bg:SetAllPoints()

    local icon = minimapButton:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)

    minimapButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L.PLUGIN_NAME or "每周金币任务追踪器")
        GameTooltip:AddLine((L.MINIMAP_LEFT_CLICK or "左键：打开主窗口"), 0.2, 1, 0.8, true)
        GameTooltip:AddLine((L.MINIMAP_RIGHT_CLICK or "右键：打开设置"), 1, 0.8, 0.2, true)
        GameTooltip:Show()
    end)
    minimapButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapButton:SetScript("OnClick", function(self, button)
        if button == "LeftButton" then
            if WGT.ToggleMainFrame then
                WGT.ToggleMainFrame()
            end
        elseif button == "RightButton" then
            WGT.OpenConfigPanel()
        end
    end)
    minimapButton:RegisterForDrag("LeftButton")
    minimapButton:SetScript("OnDragStart", function(self) self:StartMoving() end)
    minimapButton:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
end

-- ================= 事件监听 =================
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("QUEST_LOG_UPDATE")
f:RegisterEvent("QUEST_TURNED_IN")
f:RegisterEvent("QUEST_FINISHED")
f:RegisterEvent("QUEST_AUTOCOMPLETE")
f:RegisterEvent("WEEKLY_REWARDS_UPDATE")
f:RegisterEvent("WEEKLY_REWARDS_ITEM_CHANGED")

-- 任务状态刷新：等待事件簇沉淀后再采样，避免在完成标志写入前读到旧值
local lastTaskRefresh = 0
local pendingTaskRefresh = nil

local function DoTaskRefresh()
    pendingTaskRefresh = nil
    local elapsed = GetTime() - lastTaskRefresh
    if elapsed < 0.5 then
        pendingTaskRefresh = C_Timer.NewTimer(0.5 - elapsed + 0.05, DoTaskRefresh)
        return
    end
    lastTaskRefresh = GetTime()
    WGT.UpdateCurrentCharacterData(true)
    if mainFrame and mainFrame:IsShown() and WGT.RefreshTable then
        WGT.RefreshTable()
    end
end

function WGT.ScheduleTaskRefresh()
    if pendingTaskRefresh then
        pendingTaskRefresh:Cancel()
        pendingTaskRefresh = nil
    end
    pendingTaskRefresh = C_Timer.NewTimer(0.3, DoTaskRefresh)
end

f:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        InitTaskConfig()
        EnsureLastResetTimeStr()
        WGT.PerformWeeklyReset()
        WGT.UpdateCurrentCharacterData(true)
        WGT.CreateMinimapButton()
    elseif event == "QUEST_LOG_UPDATE"
        or event == "QUEST_TURNED_IN"
        or event == "QUEST_FINISHED"
        or event == "QUEST_AUTOCOMPLETE"
        or event == "WEEKLY_REWARDS_UPDATE"
        or event == "WEEKLY_REWARDS_ITEM_CHANGED" then
        WGT.ScheduleTaskRefresh()
    end
end)

function WGT.OpenConfigPanel()
    if not Settings or not Settings.OpenToCategory then
        print("|cFFFF0000[WGT] 无法打开设置面板，请重载界面|r")
        return
    end

    local success, result = pcall(function()
        if WGT.ConfigCategoryID and type(WGT.ConfigCategoryID) == "number" then
            return Settings.OpenToCategory(WGT.ConfigCategoryID)
        else
            return Settings.OpenToCategory("WeeklyGoldTracker")
        end
    end)

    if not success then
        print("|cFFFF0000[WGT] 打开设置面板失败: " .. tostring(result) .. "|r")
    end
end

--- 斜杠命令
SLASH_WEEKLYGOLD1 = "/wgt"
SLASH_WEEKLYGOLD2 = "/weeklygold"
SlashCmdList["WEEKLYGOLD"] = function()
    if WGT.ToggleMainFrame then
        WGT.ToggleMainFrame()
    end
end

SLASH_WGTDEBUG1 = "/wgtdebug"
SlashCmdList["WGTDEBUG"] = function()
    WGT.ToggleDebug()
end

-- ★ 重置主窗口位置命令
SLASH_WGT_RESETPOS1 = "/wgtresetpos"
SlashCmdList["WGT_RESETPOS"] = function()
    if WGT.ResetFramePosition then
        WGT.ResetFramePosition()
    else
        print("|cFFFF0000[WGT] 重置位置函数未加载，请重载界面|r")
    end
end

-- ★ 打开设置面板命令（备用）
SLASH_WGT_CONFIG1 = "/wgtsettings"
SlashCmdList["WGT_CONFIG"] = function()
    WGT.OpenConfigPanel()
end

SLASH_WGTFORCE1 = "/wgtrst"
SlashCmdList["WGTFORCE"] = function()
    ResetAllCharacterData()
    print("|cFF00FF00[WGT] 已强制重置所有角色任务状态及宝库数据|r")
end

-- 仅暴露 Core 内部的两个 local 函数；其余函数已直接定义在命名空间表上
WGT.ResetAllCharacterData = ResetAllCharacterData
WGT.GetCharacterKey = GetCharacterKey
