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
            RefreshRoleList()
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
        _G["WGT_ConfigCategoryID"] = categoryID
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
            { id = 93913, name = (L.COL_TASK1 or "周常") },
            { id = 90574, name = (L.COL_TASK2 or "符文石") },
            { id = 92713, name = (L.COL_TASK3 or "7神器") },
            { id = 89507, name = (L.COL_TASK4 or "丰饶") },
            { id = 96718, ids = {96718, 96714}, name = (L.COL_TASK5 or "虚空决战") },
            { id = nil,   name = (L.COL_TASK6 or "任务6") },
            { id = nil,   name = (L.COL_TASK7 or "任务7") },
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

    local tasks = GetTasks()
    for i = 1, 7 do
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
        extraIdsEdit:SetSize(150, 25)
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

            if _G["RefreshTable"] then
                _G["RefreshTable"]()
            end

            if RefreshRoleList then
                RefreshRoleList()
            end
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

            if _G["RefreshTable"] then
                _G["RefreshTable"]()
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
    resetBtn:SetSize(180, 20)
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

    -- ===== 列头 =====
    local headerY = y
    local headerWidth = masterScrollChild:GetWidth() - 40
    if headerWidth < 100 then headerWidth = 400 end

    local function CreateHeader(text, field, xOffset, width)
        local btn = CreateFrame("Button", nil, masterScrollChild)
        btn:SetSize(width, 20)
        btn:SetPoint("TOPLEFT", 20 + xOffset, headerY)
        btn:SetText(text)
        btn:SetNormalFontObject("GameFontNormal")
        btn:SetHighlightFontObject("GameFontHighlight")
        btn.field = field
        btn.arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.arrow:SetPoint("LEFT", btn, "RIGHT", 2, 0)
        btn:SetScript("OnClick", function()
            if sortField == field then
                sortAscending = not sortAscending
            else
                sortField = field
                sortAscending = true
            end
            RefreshRoleList()
        end)
        return btn
    end

    local nameHeader = CreateHeader(L.COL_NAME, "name", 0, headerWidth * 0.35)
    local classHeader = CreateHeader(L.COL_CLASS, "class", headerWidth * 0.35, headerWidth * 0.2)
    local levelHeader = CreateHeader(L.COL_LEVEL, "level", headerWidth * 0.55, headerWidth * 0.15)
    local goldHeader = CreateHeader(L.COL_GOLD, "gold", headerWidth * 0.70, headerWidth * 0.25)

    -- 将列头存储到 panel 上，供 RefreshRoleList 更新箭头
    panel.nameHeader = nameHeader
    panel.classHeader = classHeader
    panel.levelHeader = levelHeader
    panel.goldHeader = goldHeader

    addY(-25)

    -- ===== 角色列表滚动区域（高度由 RefreshRoleList 动态设置，最多显示 10 行）=====
    local scrollFrame = CreateFrame("ScrollFrame", nil, masterScrollChild, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 20, y)
    scrollFrame:SetPoint("TOPRIGHT", -20, y)
    panel.scrollFrame = scrollFrame
    panel.maxScrollHeight = 10 * 32

    local scrollChild = CreateFrame("Frame")
    scrollFrame:SetScrollChild(scrollChild)
    scrollChild:SetWidth(scrollFrame:GetWidth() - 20)
    panel.scrollChild = scrollChild

    -- 设置外层滚动内容高度（初始，实际高度由 RefreshRoleList 更新）
    panel.baseScrollHeight = math.abs(y)
    masterScrollChild:SetHeight(panel.baseScrollHeight)
end

-- ==========================================
-- 刷新角色列表（模块级别）
-- ==========================================
function RefreshRoleList()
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
    if #sorted == 0 then
        local empty = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        empty:SetPoint("CENTER")
        empty:SetText(L.MSG_NO_RECORD)
        scrollChild:SetHeight(30)
    else
        local scrollWidth = scrollChild:GetWidth()
        if scrollWidth < 100 then scrollWidth = 400 end
        scrollChild:SetWidth(scrollWidth)

        local yOffset = 0
        for i, entry in ipairs(sorted) do
        local data = entry.data

        local row = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
        row:SetSize(scrollWidth - 10, 28)
        row:SetPoint("TOPLEFT", 5, -yOffset)
        row:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", tile = false})
        row:SetBackdropColor(0, 1, 0, 0.1)
        if i % 2 == 0 then
            row:SetBackdropColor(0, 0.5, 0, 0.1)
        end

        -- 姓名
        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("LEFT", 5, 0)
        nameText:SetWidth(scrollWidth * 0.35 - 15)
        nameText:SetJustifyH("LEFT")
        nameText:SetText(data.name or "?")
        nameText:SetTextColor(1, 1, 1)

        -- 职业
        local classText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        classText:SetPoint("LEFT", nameText, "RIGHT", 0, 0)
        classText:SetWidth(scrollWidth * 0.2 - 15)
        local class = data.class or ""
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class:upper()]
        if color then
            classText:SetTextColor(color.r, color.g, color.b)
        else
            classText:SetTextColor(1, 1, 1)
        end
        classText:SetText(class)

        -- 等级
        local levelText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        levelText:SetPoint("LEFT", classText, "RIGHT", 0, 0)
        levelText:SetWidth(scrollWidth * 0.15 - 15)
        levelText:SetText(tostring(data.level or 0))
        levelText:SetTextColor(1, 1, 1)

        -- 金币
        local goldAmount = data.gold or 0
        local goldStr = string.format("%dg", math.floor(goldAmount / 10000))
        local goldText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        goldText:SetPoint("LEFT", levelText, "RIGHT", 0, 0)
        goldText:SetWidth(scrollWidth * 0.25 - 15)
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
                RefreshRoleList()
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

-- 每次显示时重建（但 RefreshRoleList 是模块级别，需在 BuildPanel 后调用）
panel:SetScript("OnShow", function()
    BuildPanel()
    RefreshRoleList()
end)

-- 如果面板已经显示，立即构建
if panel:IsShown() then
    BuildPanel()
    RefreshRoleList()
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