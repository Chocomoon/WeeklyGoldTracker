-- Config.lua - 配置面板（任务配置 + 世界任务 + 角色清单，排序已修复，多语言支持）
local addonName = "WeeklyGoldTracker"
local L = _G["WeeklyGoldTracker_Locale"] or {}
local WGT = _G["WeeklyGoldTracker"]

-- ==========================================
-- 二次确认弹窗：重置所有角色任务数据
-- ==========================================
StaticPopupDialogs["WGT_CONFIRM_RESET"] = {
    text = L.CONFIG_RESET_CONFIRM,
    button1 = ACCEPT,
    button2 = CANCEL,
    OnAccept = function()
        if WGT and WGT.ResetAllCharacterData then
            WGT.ResetAllCharacterData()
            print("|cFF00FF00[WGT] " .. L.CONFIG_RESET_SUCCESS .. "|r")
            WGT.RefreshRoleList()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local panel = CreateFrame("Frame")
panel.name = addonName
panel.icon = "Interface\\Icons\\INV_Misc_Coin_01"

-- 注册并存储数字 ID
local categoryID = nil
if Settings and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(panel, addonName)
    if category and category.GetID then
        categoryID = category:GetID()
        WGT.ConfigCategoryID = categoryID
    end
    Settings.RegisterAddOnCategory(category)
else
    print("|cFFFF0000[WeeklyGoldTracker] 无法注册设置面板|r")
end

-- ==========================================
-- 数据库操作（本地函数，无外部依赖）
-- ==========================================
local function EnsureDB()
    if not WeeklyGoldTrackerDB then
        WeeklyGoldTrackerDB = { version = 1, characters = {}, config = {} }
    end
    if not WeeklyGoldTrackerDB.config then
        WeeklyGoldTrackerDB.config = {}
    end
    if not WeeklyGoldTrackerDB.characters then
        WeeklyGoldTrackerDB.characters = {}
    end
end

local function GetTasks()
    EnsureDB()
    if not WeeklyGoldTrackerDB.config.tasks then
        WeeklyGoldTrackerDB.config.tasks = {
            { id = 98232, ids = {93766, 93767, 93769, 93889, 93890, 93892, 93909, 93910, 93911, 93912, 93913, 94457, 95842, 95843, 96727, 98232}, name = (L.COL_TASK1 or "4选1周常") },
            { id = 98172, name = (L.COL_TASK2 or "碎片周常") },
            { id = 90574, name = (L.COL_TASK3 or "符文石") },
            { id = 92713, name = (L.COL_TASK4 or "哈籁") },
            { id = 89507, name = (L.COL_TASK5 or "丰饶") },
            { id = 96718, ids = {96718, 96714}, name = (L.COL_TASK6 or "虚空决战") },
        }
    end
    return WeeklyGoldTrackerDB.config.tasks
end

local function SaveTasks(tasks)
    EnsureDB()
    WeeklyGoldTrackerDB.config.tasks = tasks
end

local function GetWorldQuestIds()
    EnsureDB()
    if not WeeklyGoldTrackerDB.config.worldQuestIds or #WeeklyGoldTrackerDB.config.worldQuestIds == 0 then
        WeeklyGoldTrackerDB.config.worldQuestIds = { 96548, 96400 }
    end
    return WeeklyGoldTrackerDB.config.worldQuestIds
end

local function SaveWorldQuestIds(ids)
    EnsureDB()
    WeeklyGoldTrackerDB.config.worldQuestIds = ids
end

local function GetAllCharacters()
    EnsureDB()
    local list = {}
    for key, data in pairs(WeeklyGoldTrackerDB.characters) do
        table.insert(list, { key = key, data = data })
    end
    return list
end

local function DeleteCharacter(key)
    EnsureDB()
    if key and WeeklyGoldTrackerDB.characters[key] then
        WeeklyGoldTrackerDB.characters[key] = nil
        return true
    end
    return false
end

-- ==========================================
-- 排序变量（模块级别）
-- ==========================================
local sortField = "name"
local sortAscending = true

local function GetSortedCharacters()
    local all = GetAllCharacters()
    table.sort(all, function(a, b)
        local va, vb
        if sortField == "name" then
            va = a.data.name or ""
            vb = b.data.name or ""
        elseif sortField == "class" then
            va = a.data.class or ""
            vb = b.data.class or ""
        elseif sortField == "level" then
            va = a.data.level or 0
            vb = b.data.level or 0
        elseif sortField == "gold" then
            va = a.data.gold or 0
            vb = b.data.gold or 0
        else
            return false
        end
        if sortAscending then
            return va < vb
        else
            return va > vb
        end
    end)
    return all
end

-- ==========================================
-- 构建面板内容
-- ==========================================
local function BuildPanel()
    -- 清除所有子控件，避免残留
    for _, child in ipairs({panel:GetChildren()}) do
        child:Hide()
        child:SetParent(nil)
    end

    -- ===== 外层滚动容器（整个设置页可滚动）=====
    local masterScroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    masterScroll:SetPoint("TOPLEFT", 8, -8)
    masterScroll:SetPoint("BOTTOMRIGHT", -8, 8)
    panel.masterScroll = masterScroll

    local masterScrollChild = CreateFrame("Frame")
    masterScroll:SetScrollChild(masterScrollChild)
    masterScrollChild:SetWidth(masterScroll:GetWidth() - 10)
    panel.masterScrollChild = masterScrollChild

    local y = -20
    local function addY(offset) y = y + offset end

    -- 标题
    local title = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, y)
    title:SetText(L.CONFIG_TITLE)
    addY(-35)

    -- ===== 任务配置 =====
    local taskLabel = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    taskLabel:SetPoint("TOPLEFT", 20, y)
    taskLabel:SetText(L.CONFIG_TASK_SECTION)
    addY(-25)

    local hintLabel = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hintLabel:SetPoint("TOPLEFT", 30, y)
    hintLabel:SetText(L.CONFIG_EXTRA_IDS_HINT or "额外ID: 用逗号分隔多个ID，任一完成即显示完成")
    hintLabel:SetTextColor(0.6, 0.6, 0.8)
    addY(-25)

    local hideHint = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hideHint:SetPoint("TOPLEFT", 30, y)
    hideHint:SetText(L.CONFIG_HIDE_HINT or "隐藏: 点击右侧「隐藏」可收起主窗口对应的列，配置不会删除，任务数据仍继续记录")
    hideHint:SetTextColor(0.6, 0.6, 0.8)
    addY(-25)

    local tasks = GetTasks()
    for i = 1, #tasks do
        local label = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("TOPLEFT", 30, y)
        label:SetText(string.format(L.CONFIG_TASK_LABEL, i))

        local nameEdit = CreateFrame("EditBox", nil, masterScrollChild, "InputBoxTemplate")
        nameEdit:SetSize(120, 25)
        nameEdit:SetPoint("LEFT", label, "RIGHT", 5, 0)
        nameEdit:SetAutoFocus(false)
        nameEdit:SetText(tasks[i] and tasks[i].name or "")

        local idEdit = CreateFrame("EditBox", nil, masterScrollChild, "InputBoxTemplate")
        idEdit:SetSize(80, 25)
        idEdit:SetPoint("LEFT", nameEdit, "RIGHT", 10, 0)
        idEdit:SetAutoFocus(false)
        idEdit:SetNumeric(true)
        idEdit:SetText(tasks[i] and tostring(tasks[i].id or "") or "")

        local extraIdLabel = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        extraIdLabel:SetPoint("LEFT", idEdit, "RIGHT", 10, 0)
        extraIdLabel:SetText("+")

        local extraIdsEdit = CreateFrame("EditBox", nil, masterScrollChild, "InputBoxTemplate")
        extraIdsEdit:SetSize(120, 25)
        extraIdsEdit:SetPoint("LEFT", extraIdLabel, "RIGHT", 3, 0)
        extraIdsEdit:SetAutoFocus(false)
        extraIdsEdit:SetMaxLetters(30)
        if tasks[i] and tasks[i].ids and #tasks[i].ids > 0 then
            local idsStr = table.concat(tasks[i].ids, ",")
            extraIdsEdit:SetText(idsStr)
        else
            extraIdsEdit:SetText("")
        end

        local confirmBtn = CreateFrame("Button", nil, masterScrollChild, "UIPanelButtonTemplate")
        confirmBtn:SetSize(60, 25)
        confirmBtn:SetPoint("LEFT", extraIdsEdit, "RIGHT", 10, 0)
        confirmBtn:SetText(L.CONFIRM)
        confirmBtn:SetScript("OnClick", function()
            local name = nameEdit:GetText()
            if name == "" then name = L["COL_TASK"..i] or ("任务"..i) end
            local id = tonumber(idEdit:GetText()) or nil
            local currentTasks = GetTasks()
            if currentTasks[i] then
                currentTasks[i].name = name
                currentTasks[i].id = id
                local extraStr = extraIdsEdit:GetText():gsub("%s+", "")
                if extraStr and extraStr ~= "" then
                    local extraIds = {}
                    for eid in string.gmatch(extraStr, "%d+") do
                        local numId = tonumber(eid)
                        if numId and numId ~= id then
                            table.insert(extraIds, numId)
                        end
                    end
                    if #extraIds > 0 then
                        currentTasks[i].ids = extraIds
                    else
                        currentTasks[i].ids = nil
                    end
                else
                    currentTasks[i].ids = nil
                end
            end
            SaveTasks(currentTasks)
            local idsInfo = tostring(id)
            if currentTasks[i] and currentTasks[i].ids and #currentTasks[i].ids > 0 then
                idsInfo = idsInfo .. "+" .. table.concat(currentTasks[i].ids, ",")
            end
            print(string.format(L.CONFIG_TASK_SAVED, i, name, idsInfo))

            local WGT = _G["WeeklyGoldTracker"]
            if WGT and WGT.UpdateCurrentCharacterData then
                WGT.UpdateCurrentCharacterData(false)
            end

            if WGT.RefreshTable then
                WGT.RefreshTable()
            end

            if WGT.RefreshRoleList then
                WGT.RefreshRoleList()
            end
        end)

        -- ★ 隐藏开关：只收主窗口的列，不删配置、不影响数据采集
        local isHidden = (tasks[i] and tasks[i].hidden == true) or false
        local hideBtn = CreateFrame("Button", nil, masterScrollChild, "UIPanelButtonTemplate")
        hideBtn:SetSize(64, 25)
        hideBtn:SetPoint("LEFT", confirmBtn, "RIGHT", 8, 0)

        local function UpdateHideBtn()
            local fs = hideBtn:GetFontString()
            if isHidden then
                hideBtn:SetText(L.CONFIG_HIDDEN or "已隐藏")
                if fs then fs:SetTextColor(1, 0.55, 0.2) end
            else
                hideBtn:SetText(L.CONFIG_HIDE or "隐藏")
                if fs then fs:SetTextColor(0.75, 0.75, 0.8) end
            end
        end
        UpdateHideBtn()

        hideBtn:SetScript("OnClick", function()
            isHidden = not isHidden
            if WGT.SetTaskHidden then
                WGT.SetTaskHidden(i, isHidden)
            end
            UpdateHideBtn()
            if WGT.RefreshTable then
                WGT.RefreshTable()
            end
            if isHidden then
                print(string.format(L.CONFIG_HIDE_ON or "任务%d 已隐藏（数据仍在记录）", i))
            else
                print(string.format(L.CONFIG_HIDE_OFF or "任务%d 已恢复显示", i))
            end
        end)

        hideBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L.CONFIG_HIDE_TIP or "隐藏主窗口中的该任务列。配置不会被删除，任务数据仍会继续记录，随时点一下即可恢复。", 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        hideBtn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        addY(-35)
    end

    -- ===== 世界任务配置 =====
    local wqLabel = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    wqLabel:SetPoint("TOPLEFT", 20, y)
    wqLabel:SetText(L.CONFIG_WORLD_QUEST_LABEL)
    addY(-25)

    local wqIds = GetWorldQuestIds()
    for i = 1, 2 do
        local label = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("TOPLEFT", 30, y)
        label:SetText(string.format(L.CONFIG_WORLD_QUEST_ITEM, i))

        local idEdit = CreateFrame("EditBox", nil, masterScrollChild, "InputBoxTemplate")
        idEdit:SetSize(100, 25)
        idEdit:SetPoint("LEFT", label, "RIGHT", 5, 0)
        idEdit:SetAutoFocus(false)
        idEdit:SetNumeric(true)
        idEdit:SetText(wqIds[i] and tostring(wqIds[i]) or "")

        local confirmBtn = CreateFrame("Button", nil, masterScrollChild, "UIPanelButtonTemplate")
        confirmBtn:SetSize(60, 25)
        confirmBtn:SetPoint("LEFT", idEdit, "RIGHT", 10, 0)
        confirmBtn:SetText(L.CONFIRM)
        confirmBtn:SetScript("OnClick", function()
            local id = tonumber(idEdit:GetText()) or nil
            local ids = GetWorldQuestIds()
            if i <= #ids then
                ids[i] = id
            else
                table.insert(ids, id)
            end
            local filtered = {}
            for _, v in ipairs(ids) do
                if v and v > 0 then
                    table.insert(filtered, v)
                end
            end
            SaveWorldQuestIds(filtered)
            print(string.format(L.CONFIG_WORLD_QUEST_SAVED, i, tostring(id)))

            if WGT.RefreshTable then
                WGT.RefreshTable()
            end
        end)

        addY(-30)
    end

    -- ===== 底部提示 =====
    local note = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    note:SetPoint("TOPLEFT", 20, y)
    note:SetText(L.CONFIG_NOTE)
    note:SetTextColor(0.5, 0.5, 0.5)
    addY(-30)

    -- ===== 分隔线 =====
    local line = masterScrollChild:CreateTexture(nil, "ARTWORK")
    line:SetTexture(1, 1, 1, 0.3)
    line:SetPoint("TOPLEFT", 20, y)
    line:SetPoint("TOPRIGHT", -20, y)
    line:SetHeight(1)
    addY(-20)

    -- ===== 角色清单标题 =====
    local roleTitle = masterScrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    roleTitle:SetPoint("TOPLEFT", 20, y)
    roleTitle:SetText(L.CONFIG_ROLE_LIST_TITLE)

    -- ===== 重置按钮（与标题同一行，靠右）=====
    local resetBtn = CreateFrame("Button", nil, masterScrollChild, "BackdropTemplate")
    resetBtn:SetSize(240, 20)
    resetBtn:SetPoint("TOPRIGHT", -20, y)
    resetBtn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = true,
        tileSize = 8,
        edgeSize = 1,
    })
    resetBtn:SetBackdropColor(0.08, 0.08, 0.08, 0.65)
    resetBtn:SetBackdropBorderColor(1, 0.8, 0.2, 0.9)
    local resetBtnText = resetBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    resetBtnText:SetPoint("CENTER")
    resetBtnText:SetText(L.CONFIG_RESET_ALL)
    resetBtnText:SetTextColor(1, 0.8, 0.2)
    resetBtn:SetScript("OnEnter", function()
        resetBtnText:SetTextColor(1, 1, 0.5)
        resetBtn:SetBackdropBorderColor(1, 1, 0.5, 1)
    end)
    resetBtn:SetScript("OnLeave", function()
        resetBtnText:SetTextColor(1, 0.8, 0.2)
        resetBtn:SetBackdropBorderColor(1, 0.8, 0.2, 0.9)
    end)
    resetBtn:SetScript("OnClick", function()
        StaticPopup_Show("WGT_CONFIRM_RESET")
    end)
    panel.resetBtn = resetBtn

    addY(-25)

    -- ===== 角色列表滚动区域（先创建，列头锚定到它保证水平对齐）=====
    addY(-25)

    local scrollFrame = CreateFrame("ScrollFrame", nil, masterScrollChild, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 20, y)
    scrollFrame:SetPoint("TOPRIGHT", -20, y)
    panel.scrollFrame = scrollFrame
    panel.maxScrollHeight = 10 * 32

    local scrollChild = CreateFrame("Frame")
    scrollFrame:SetScrollChild(scrollChild)
    panel.scrollChild = scrollChild

    -- ===== 列头（锚定滚动区顶部上方 25px，位置/宽度在 WGT.RefreshRoleList 与行同步）=====
    local function CreateHeader(text, field)
        local btn = CreateFrame("Button", nil, masterScrollChild)
        btn:SetSize(1, 20)
        btn:SetText(text)
        btn:SetNormalFontObject("GameFontNormal")
        btn:SetHighlightFontObject("GameFontHighlight")
        local fs = btn:GetFontString()
        if fs then
            fs:SetJustifyH("LEFT")
        end
        btn.field = field
        btn.arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.arrow:SetPoint("LEFT", fs or btn, "RIGHT", 3, 0)
        btn:SetScript("OnClick", function()
            if sortField == field then
                sortAscending = not sortAscending
            else
                sortField = field
                sortAscending = true
            end
            WGT.RefreshRoleList()
        end)
        return btn
    end

    local nameHeader = CreateHeader(L.COL_NAME, "name")
    local classHeader = CreateHeader(L.COL_CLASS, "class")
    local levelHeader = CreateHeader(L.COL_LEVEL, "level")
    local goldHeader = CreateHeader(L.COL_GOLD, "gold")

    -- 将列头存储到 panel 上，供 WGT.RefreshRoleList 更新箭头/位置/宽度
    panel.nameHeader = nameHeader
    panel.classHeader = classHeader
    panel.levelHeader = levelHeader
    panel.goldHeader = goldHeader

    -- 设置外层滚动内容高度（初始，实际高度由 WGT.RefreshRoleList 更新）
    panel.baseScrollHeight = math.abs(y)
    masterScrollChild:SetHeight(panel.baseScrollHeight)
end

-- ==========================================
-- 刷新角色列表（模块级别）
-- ==========================================
function WGT.RefreshRoleList()
    -- 更新排序箭头
    if panel.nameHeader then
        panel.nameHeader.arrow:SetText(sortField == "name" and (sortAscending and " ↑" or " ↓") or "")
        panel.classHeader.arrow:SetText(sortField == "class" and (sortAscending and " ↑" or " ↓") or "")
        panel.levelHeader.arrow:SetText(sortField == "level" and (sortAscending and " ↑" or " ↓") or "")
        panel.goldHeader.arrow:SetText(sortField == "gold" and (sortAscending and " ↑" or " ↓") or "")
    end

    local scrollChild = panel.scrollChild
    if not scrollChild then return end

    -- 安全清除所有子控件
    local children = {}
    for _, child in ipairs({scrollChild:GetChildren()}) do
        table.insert(children, child)
    end
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end

    local sorted = GetSortedCharacters()

    -- 列表宽度：行与列头共用同一基准，保证列边界对齐
    -- 宽度取自显式定宽的 masterScrollChild（SetWidth 立即生效），避免 scrollFrame 锚点宽度首帧为 0 导致的窄列/跳变
    local scrollWidth = (panel.masterScrollChild and panel.masterScrollChild:GetWidth() or 0) - 60
    if scrollWidth < 100 then scrollWidth = 400 end
    scrollChild:SetWidth(scrollWidth)
    -- 列头位置/宽度与行同步
    if panel.nameHeader and panel.scrollFrame then
        panel.nameHeader:SetPoint("TOPLEFT", panel.scrollFrame, "TOPLEFT", 0, 25)
        panel.nameHeader:SetWidth(scrollWidth * 0.35)
        panel.classHeader:SetPoint("TOPLEFT", panel.scrollFrame, "TOPLEFT", scrollWidth * 0.35, 25)
        panel.classHeader:SetWidth(scrollWidth * 0.20)
        panel.levelHeader:SetPoint("TOPLEFT", panel.scrollFrame, "TOPLEFT", scrollWidth * 0.55, 25)
        panel.levelHeader:SetWidth(scrollWidth * 0.15)
        panel.goldHeader:SetPoint("TOPLEFT", panel.scrollFrame, "TOPLEFT", scrollWidth * 0.70, 25)
        panel.goldHeader:SetWidth(scrollWidth * 0.22)
    end

    if #sorted == 0 then
        local empty = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        empty:SetPoint("CENTER")
        empty:SetText(L.MSG_NO_RECORD)
        scrollChild:SetHeight(30)
    else

        local yOffset = 0
        for i, entry in ipairs(sorted) do
        local data = entry.data

        local row = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
        row:SetSize(scrollWidth, 28)
        row:SetPoint("TOPLEFT", 0, -yOffset)
        row:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", tile = false})
        row:SetBackdropColor(0, 1, 0, 0.1)
        if i % 2 == 0 then
            row:SetBackdropColor(0, 0.5, 0, 0.1)
        end

        -- 姓名（按职业染色，内容居中对齐与其他列一致）
        local class = data.class or ""
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class:upper()]
        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("LEFT", 0, 0)
        nameText:SetWidth(scrollWidth * 0.35)
        nameText:SetJustifyH("CENTER")
        nameText:SetText(data.name or "?")
        if color then
            nameText:SetTextColor(color.r, color.g, color.b)
        else
            nameText:SetTextColor(1, 1, 1)
        end

        -- 职业（中文显示）
        local classText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        classText:SetPoint("LEFT", nameText, "RIGHT", 0, 0)
        classText:SetWidth(scrollWidth * 0.20)
        local displayClass = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
        if color then
            classText:SetTextColor(color.r, color.g, color.b)
        else
            classText:SetTextColor(1, 1, 1)
        end
        classText:SetText(displayClass)

        -- 等级
        local levelText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        levelText:SetPoint("LEFT", classText, "RIGHT", 0, 0)
        levelText:SetWidth(scrollWidth * 0.15)
        levelText:SetText(tostring(data.level or 0))
        levelText:SetTextColor(1, 1, 1)

        -- 金币
        local goldAmount = data.gold or 0
        local goldStr = string.format("%dg", math.floor(goldAmount / 10000))
        local goldText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        goldText:SetPoint("LEFT", levelText, "RIGHT", 0, 0)
        goldText:SetWidth(scrollWidth * 0.22)
        goldText:SetText(goldStr)
        goldText:SetTextColor(1, 1, 0)

        -- 删除按钮
        local delBtn = CreateFrame("Button", nil, row)
        delBtn:SetSize(18, 18)
        delBtn:SetPoint("RIGHT", -5, 0)
        delBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
        delBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
        delBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        delBtn:SetScript("OnClick", function()
            if DeleteCharacter(entry.key) then
                print(string.format(L.CONFIG_DELETE_SUCCESS, data.name or "?"))
                WGT.RefreshRoleList()
            end
        end)

        yOffset = yOffset + 32
    end
        scrollChild:SetHeight(yOffset + 10)
    end

    -- 更新外层滚动容器高度（最多显示 10 行，超出滚动查看）
    if panel.scrollFrame and panel.masterScrollChild and panel.baseScrollHeight then
        local contentH = scrollChild:GetHeight()
        local displayH = math.min(contentH, panel.maxScrollHeight or contentH)
        panel.scrollFrame:SetHeight(displayH)
        panel.masterScrollChild:SetHeight(panel.baseScrollHeight + displayH + 20)
    end
end

-- 每次显示时重建（但 WGT.RefreshRoleList 是模块级别，需在 BuildPanel 后调用）
panel:SetScript("OnShow", function()
    BuildPanel()
    WGT.RefreshRoleList()
end)

-- 如果面板已经显示，立即构建
if panel:IsShown() then
    BuildPanel()
    WGT.RefreshRoleList()
end

-- ==========================================
-- 斜杠命令：使用数字 ID
-- ==========================================
SLASH_WEEKLYGOLD_CONFIG1 = "/wgtconfig"
SLASH_WEEKLYGOLD_CONFIG2 = "/wgtcfg"
SlashCmdList["WEEKLYGOLD_CONFIG"] = function()
    if categoryID and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(categoryID)
    elseif Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(addonName)
    else
        print("|cFFFF0000[WeeklyGoldTracker] 无法打开设置面板|r")
    end
end

print("|cFF00FF00[WeeklyGoldTracker] 配置面板已加载（多语言支持）|r")