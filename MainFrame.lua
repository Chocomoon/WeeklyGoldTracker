-- MainFrame.lua - 主窗口表格显示（两行世界任务，可拖拽保存位置）
local addonName = "WeeklyGoldTracker"
local L = _G["WeeklyGoldTracker_Locale"] or {}
local WGT = _G["WeeklyGoldTracker"]
local mainFrame = nil
local sortField = "ilvl"
local sortAscending = false
local hideLowLevel = true

-- 格式化金币
local function FormatMoney(amount)
    if not amount or amount == 0 then return "0" end
    local gold = math.floor(amount / 10000)
    local silver = math.floor((amount % 10000) / 100)
    local copper = amount % 100
    if gold > 0 then
        return string.format("%dg %ds %dc", gold, silver, copper)
    elseif silver > 0 then
        return string.format("%ds %dc", silver, copper)
    else
        return string.format("%dc", copper)
    end
end

function WGT.ToggleMainFrame()
    if not mainFrame then
        WGT.CreateMainFrame()
    end
    if mainFrame:IsShown() then
        mainFrame:Hide()
    else
        mainFrame:Show()
        if WGT.RefreshTable then
            WGT.RefreshTable()
        else
            print("|cFFFF0000[WGT] 刷新表格函数未初始化，请重载UI|r")
        end
    end
end

-- ★ 重置窗口位置到屏幕中央
function WGT.ResetFramePosition()
    if mainFrame then
        mainFrame:ClearAllPoints()
        mainFrame:SetPoint("CENTER")
        if WeeklyGoldTrackerDB then
            WeeklyGoldTrackerDB.framePos = nil
        end
        print("|cFF00FF00[WGT] 窗口位置已重置到屏幕中央|r")
    end
end

function WGT.CreateMainFrame()
    if mainFrame then return end

    mainFrame = CreateFrame("Frame", "WeeklyGoldTrackerFrame", UIParent, "BackdropTemplate")

    local taskLabels = WGT.GetTaskLabels()
    local visibleTaskCount = 0
    for _, info in ipairs(taskLabels) do
        if not info.disabled then
            visibleTaskCount = visibleTaskCount + 1
        end
    end

    local colWidths = {
        seq = 40,
        name = 180,
        class = 90,
        level = 50,
        ilvl = 55,
        vault = 70,
    }
    local fixedWidth = colWidths.seq + colWidths.name + colWidths.level + colWidths.ilvl + colWidths.vault
    local taskColWidth = math.max(60, math.min(85, math.floor((1000 - fixedWidth) / math.max(visibleTaskCount, 1))))
    local dynamicWidth = 45 + fixedWidth + (visibleTaskCount * taskColWidth) + 35
    dynamicWidth = math.max(750, math.min(1300, dynamicWidth))

    mainFrame:SetSize(dynamicWidth, 560)

    mainFrame.taskColWidth = taskColWidth
    mainFrame.dynamicColWidths = {
        seq = 40,
        name = 180,
        class = 90,
        level = 50,
        ilvl = 55,
        vault = 70,
        tasks = taskColWidth,
    }

    -- ★ 恢复保存的位置（若存在）
    if WeeklyGoldTrackerDB and WeeklyGoldTrackerDB.framePos then
        local x = WeeklyGoldTrackerDB.framePos.x or 100
        local y = WeeklyGoldTrackerDB.framePos.y or -100
        mainFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
        -- 恢复位置提示已屏蔽，如需调试可取消注释
        -- print(string.format("|cFF00FF00[WGT] 恢复窗口位置: x=%.1f, y=%.1f|r", x, y))
    else
        mainFrame:SetPoint("CENTER")
    end

    mainFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "",
        tile = false,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    mainFrame:SetBackdropColor(0.08, 0.08, 0.12, 0.92)
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")

    -- ★ 拖拽保存位置（提示已屏蔽）
    mainFrame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    mainFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local left = self:GetLeft()
        local top = self:GetTop()
        if left and top then
            local parentHeight = UIParent:GetHeight()
            local yOffset = top - parentHeight
            local xOffset = left
            if not WeeklyGoldTrackerDB.framePos then
                WeeklyGoldTrackerDB.framePos = {}
            end
            WeeklyGoldTrackerDB.framePos.x = xOffset
            WeeklyGoldTrackerDB.framePos.y = yOffset
            -- 保存位置提示已屏蔽
            -- print(string.format("|cFF00FF00[WGT] 保存窗口位置: x=%.1f, y=%.1f|r", xOffset, yOffset))
        else
            -- 错误提示已屏蔽
            -- print("|cFFFF0000[WGT] 无法获取窗口位置，保存失败|r")
        end
    end)

    mainFrame:SetFrameStrata("DIALOG")
    mainFrame:EnableKeyboard(true)
    mainFrame:SetPropagateKeyboardInput(true)
    mainFrame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            self:Hide()
        end
    end)

    -- 标题
    local title = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -10)
    title:SetText(L.PLUGIN_NAME or "每周金币任务追踪器")

    -- 关闭按钮（扁平化）
    local close = CreateFrame("Button", nil, mainFrame)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -5, -5)

    local closeText = close:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    closeText:SetPoint("CENTER", 0, 0)
    closeText:SetText("×")
    closeText:SetTextColor(0.7, 0.7, 0.7, 1)

    close:SetScript("OnEnter", function(self)
        closeText:SetTextColor(1, 1, 1, 1)
    end)
    close:SetScript("OnLeave", function(self)
        closeText:SetTextColor(0.7, 0.7, 0.7, 1)
    end)
    close:SetScript("OnClick", function()
        mainFrame:Hide()
    end)

    local function StyleButton(btn)
        btn:SetNormalFontObject("GameFontNormal")
        btn:SetHighlightFontObject("GameFontHighlight")
        local nt = btn:CreateTexture(nil, "BACKGROUND")
        nt:SetColorTexture(0.15, 0.2, 0.3, 0.85)
        nt:SetPoint("TOPLEFT", 1, -1)
        nt:SetPoint("BOTTOMRIGHT", -1, 1)
        btn:SetNormalTexture(nt)
        local ht = btn:CreateTexture(nil, "BACKGROUND")
        ht:SetColorTexture(0.25, 0.35, 0.55, 1)
        ht:SetPoint("TOPLEFT", 1, -1)
        ht:SetPoint("BOTTOMRIGHT", -1, 1)
        btn:SetHighlightTexture(ht)
        local pt = btn:CreateTexture(nil, "BACKGROUND")
        pt:SetColorTexture(0.18, 0.28, 0.45, 1)
        pt:SetPoint("TOPLEFT", 1, -1)
        pt:SetPoint("BOTTOMRIGHT", -1, 1)
        btn:SetPushedTexture(pt)
    end

    -- 隐藏/显示低等级角色按钮（默认隐藏80级以下）
    local filterBtn = CreateFrame("Button", nil, mainFrame)
    filterBtn:SetSize(130, 26)
    filterBtn:SetPoint("TOP", title, "BOTTOM", -105, -10)
    StyleButton(filterBtn)
    filterBtn.text = filterBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    filterBtn.text:SetPoint("CENTER")
    filterBtn.text:SetText(L.SHOW_ALL or "显示所有角色")
    filterBtn.text:SetTextColor(0.9, 0.9, 0.95)
    filterBtn:SetScript("OnEnter", function() filterBtn.text:SetTextColor(1, 1, 1) end)
    filterBtn:SetScript("OnLeave", function() filterBtn.text:SetTextColor(0.9, 0.9, 0.95) end)
    filterBtn:SetScript("OnClick", function()
        hideLowLevel = not hideLowLevel
        if hideLowLevel then
            filterBtn.text:SetText(L.SHOW_ALL or "显示所有角色")
        else
            filterBtn.text:SetText(L.HIDE_LOW_LEVEL or "隐藏80级以下角色")
        end
        WGT.RefreshTable()
    end)
    mainFrame.filterBtn = filterBtn

    -- ★ 服务器筛选下拉框（选项聚合自角色列表，多选，默认全选）
    local realmDropdown = CreateFrame("DropdownButton", nil, mainFrame, "WowStyle1DropdownTemplate")
    realmDropdown:SetSize(100, 26)
    realmDropdown:SetPoint("RIGHT", filterBtn, "LEFT", -10, 0)
    mainFrame.realmDropdown = realmDropdown

    -- 扁平化：复用 StyleButton 外观，隐藏模板自带的立体背景与箭头
    StyleButton(realmDropdown)
    realmDropdown.Background:Hide()
    -- 扁平箭头：FontString ↓ 与正文同字体同中心，无阴影、对齐精确
    realmDropdown.Arrow:Hide()
    local realmDropdownArrow = realmDropdown:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    realmDropdownArrow:SetPoint("RIGHT", realmDropdown, "RIGHT", -6, 0)
    realmDropdownArrow:SetText("↓")
    realmDropdownArrow:SetTextColor(0.9, 0.9, 0.95, 1)

    local function GetRealmDropdownLabel()
        local shown, total = WGT.GetRealmStats()
        if total > 0 and shown == total then
            return L.REALM_FILTER_ALL or "全部服务器"
        elseif shown == 0 then
            return L.REALM_FILTER_NONE or "无"
        else
            return L.REALM_FILTER_PARTIAL or "部分服务器"
        end
    end

    -- 接入 DropdownSelectionTextMixin 管线：覆盖其默认的“拼接所有勾选项文本”行为
    realmDropdown:SetSelectionText(GetRealmDropdownLabel)

    local function UpdateRealmDropdownText()
        realmDropdown:SetText(GetRealmDropdownLabel())
    end
    mainFrame.UpdateRealmDropdownText = UpdateRealmDropdownText

    realmDropdown:SetupMenu(function(dropdown, rootDescription)
        rootDescription:SetTag("WGT_REALM_FILTER")
        local realms = WGT.GetRealmList()

        rootDescription:CreateCheckbox(L.REALM_SELECT_ALL or "全选",
            function()
                local shown, total = WGT.GetRealmStats()
                return total > 0 and shown == total
            end,
            function()
                WGT.ShowAllRealms()
                UpdateRealmDropdownText()
                WGT.RefreshTable()
                return MenuResponse.Refresh
            end)

        rootDescription:CreateCheckbox(L.REALM_FILTER_NONE or "无",
            function()
                local shown = WGT.GetRealmStats()
                return shown == 0
            end,
            function()
                WGT.HideAllRealms()
                UpdateRealmDropdownText()
                WGT.RefreshTable()
                return MenuResponse.Refresh
            end)

        rootDescription:CreateDivider()
        if #realms == 0 then
            rootDescription:CreateTitle(L.MSG_NO_RECORD or "尚无角色数据，请先登录各角色")
            return
        end
        for _, realm in ipairs(realms) do
            rootDescription:CreateCheckbox(realm,
                function() return WGT.IsRealmShown(realm) end,
                function()
                    WGT.SetRealmShown(realm, not WGT.IsRealmShown(realm))
                    UpdateRealmDropdownText()
                    WGT.RefreshTable()
                    return MenuResponse.Refresh
                end)
        end
    end)
    UpdateRealmDropdownText()

    -- 更新按钮
    local updateBtn = CreateFrame("Button", nil, mainFrame)
    updateBtn:SetSize(110, 26)
    updateBtn:SetPoint("LEFT", filterBtn, "RIGHT", 10, 0)
    StyleButton(updateBtn)
    updateBtn.text = updateBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    updateBtn.text:SetPoint("CENTER")
    updateBtn.text:SetText(L.UPDATE_CURRENT or "更新当前角色")
    updateBtn.text:SetTextColor(0.9, 0.9, 0.95)
    updateBtn:SetScript("OnEnter", function() updateBtn.text:SetTextColor(1, 1, 1) end)
    updateBtn:SetScript("OnLeave", function() updateBtn.text:SetTextColor(0.9, 0.9, 0.95) end)
    updateBtn:SetScript("OnClick", function()
        WGT.PerformWeeklyReset()
        WGT.UpdateCurrentCharacterData(false)
        WGT.RefreshTable()
    end)

    -- ★ 世界任务单行显示（位于原两行中间）
    local wqText1 = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    wqText1:SetPoint("LEFT", updateBtn, "RIGHT", 20, 16)
    wqText1:SetText("")
    wqText1:SetTextColor(1, 1, 1)
    mainFrame.wqText1 = wqText1

    -- ★ 更新世界任务信息
    local function UpdateWorldQuestInfo()
        local questIds = WGT.GetWorldQuestIds()
        local activeMapID, zoneName = nil, nil
        if WGT.ActiveWorldMapID then
            activeMapID, zoneName = WGT.ActiveWorldMapID()
        end

        -- 行映射：奈格塔尔(2600)→第一行，瓦尔(2599)→第二行
        local lineIndex = nil
        if activeMapID == 2600 then
            lineIndex = 1
        elseif activeMapID == 2599 then
            lineIndex = 2
        end
        local textObj = mainFrame.wqText1
        if not lineIndex then
            textObj:SetText("")
            textObj:SetTextColor(0.5, 0.5, 0.5)
            return
        end

        local zonePrefix = zoneName and ("【" .. zoneName .. "】") or ""

        if not questIds or #questIds == 0 then
            textObj:SetText(zonePrefix .. (L.WORLD_QUEST_LABEL or "逃课") .. ": 未配置")
            textObj:SetTextColor(0.5, 0.5, 0.5)
            return
        end

        local nameMap = L.WORLD_QUEST_NAMES or {}
        local prefix = zonePrefix .. (L.WORLD_QUEST_LABEL or "逃课")

        local qid = questIds[lineIndex]
        if not qid or qid <= 0 then
            textObj:SetText("")
            textObj:SetTextColor(0.5, 0.5, 0.5)
            return
        end

        local questName = nameMap[qid] or tostring(qid)
        local statusText = ""
        local color = {0.5, 0.5, 0.5}

        if C_TaskQuest and C_TaskQuest.IsActive then
            local active = C_TaskQuest.IsActive(qid)
            if active then
                local seconds = C_TaskQuest.GetQuestTimeLeftSeconds(qid)
                if seconds and seconds > 0 then
                    local minutes = math.floor(seconds / 60)
                    local secs = math.floor(seconds % 60)
                    statusText = string.format(L.WORLD_QUEST_ACTIVE_REMAIN, minutes, secs)
                    color = {0, 1, 0}
                else
                    statusText = L.WORLD_QUEST_EXPIRING
                    color = {1, 0.5, 0}
                end
            else
                statusText = L.WORLD_QUEST_INACTIVE
                color = {0.5, 0.5, 0.5}
            end
        else
            statusText = L.WORLD_QUEST_API_UNAVAILABLE
            color = {0.5, 0.5, 0.5}
        end

        textObj:SetText(string.format("%s: %s: %s", prefix, questName, statusText))
        textObj:SetTextColor(color[1], color[2], color[3])
    end

    -- 窗口显示时启动定时器
    mainFrame:SetScript("OnShow", function(self)
        UpdateWorldQuestInfo()
        if self.timer then self.timer:Cancel() end
        self.timer = C_Timer.NewTicker(1, UpdateWorldQuestInfo)
    end)
    mainFrame:SetScript("OnHide", function(self)
        if self.timer then
            self.timer:Cancel()
            self.timer = nil
        end
    end)

    -- 固定总计行
    local totalRowY = -75  -- 总计下移20px
    local totalRow = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
    totalRow:SetSize(mainFrame:GetWidth() - 40, 28)
    totalRow:SetPoint("TOPLEFT", 20, totalRowY)
    totalRow:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", tile = false})
    totalRow:SetBackdropColor(0.2, 0.2, 0.4, 0.8)

    local totalLabel = totalRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    totalLabel:SetPoint("LEFT", 10, 0)
    totalLabel:SetText(L.TOTAL_LABEL or "总  计")
    totalLabel:SetTextColor(1, 1, 1)

    local totalGoldText = totalRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    totalGoldText:SetPoint("RIGHT", -10, 0)
    totalGoldText:SetText("0")
    totalGoldText:SetTextColor(1, 1, 0)

    mainFrame.totalRow = totalRow
    mainFrame.totalGoldText = totalGoldText
    totalRow:Hide()

    -- 表头位置
    local headerY = -75

    local taskLabels = WGT.GetTaskLabels()
    local visibleTaskCount = 0
    for _, info in ipairs(taskLabels) do
        if not info.disabled then
            visibleTaskCount = visibleTaskCount + 1
        end
    end

    local colWidths = {
        seq = 40,
        name = 180,
        class = 90,
        level = 50,
        ilvl = 55,
        vault = 70,
        tasks = 65,
    }
    local totalWidth = mainFrame:GetWidth() - 45
    local fixedWidth = colWidths.seq + colWidths.name + colWidths.level + colWidths.ilvl + colWidths.vault
    local taskColWidth = math.floor((totalWidth - fixedWidth) / math.max(visibleTaskCount, 1))
    taskColWidth = math.min(taskColWidth, 85)
    taskColWidth = math.max(taskColWidth, 60)

    -- 列头按钮
    local headers = {}
    local function CreateHeader(text, field, xOffset, width, isDisabled)
        local btn = CreateFrame("Button", nil, mainFrame)
        btn:SetSize(width, 40)
        btn:SetPoint("TOPLEFT", 10 + xOffset, headerY)
        btn.field = field
        btn:SetScript("OnClick", function(self)
            -- 用 self.field 而非闭包变量：任务列在隐藏/恢复后会被重新指派 field
            local f = self.field
            if f == nil then return end
            if sortField == f then
                sortAscending = not sortAscending
            else
                sortField = f
                sortAscending = true
            end
            WGT.RefreshTable()
        end)

        if isDisabled then
            local line1 = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            line1:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -8, -5)
            line1:SetJustifyH("RIGHT")
            line1:SetText(text)
            local line2 = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            line2:SetPoint("TOP", line1, "BOTTOM", 0, -2)
            line2:SetText(L.UNSET or "(未设置)")
            btn.line1 = line1
            btn.line2 = line2
        else
            local label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            label:SetPoint("CENTER", btn, "CENTER", 0, 0)
            label:SetText(text)
            btn.label = label
        end

        btn.arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if btn.label then
            btn.arrow:SetPoint("LEFT", btn.label, "RIGHT", 3, 0)
        else
            btn.arrow:SetPoint("LEFT", btn.line1, "RIGHT", 3, 0)
        end
        btn.arrow:SetText("")
        table.insert(headers, btn)
        return btn
    end

    local x = 0
    CreateHeader(L.COL_SEQ or "#", "seq", x, colWidths.seq, false)
    x = x + colWidths.seq
    CreateHeader(L.COL_NAME or "姓名", "name", x, colWidths.name, false)
    x = x + colWidths.name
    -- CreateHeader(L.COL_CLASS or "职业", "class", x, colWidths.class, false)  -- 隐藏职业栏
    -- x = x + colWidths.class  -- 隐藏职业栏
    CreateHeader(L.COL_LEVEL or "等级", "level", x, colWidths.level, false)
    x = x + colWidths.level
    CreateHeader(L.COL_ILVL or "装等", "ilvl", x, colWidths.ilvl, false)
    x = x + colWidths.ilvl
    CreateHeader(L.COL_VAULT or "宝库", "vault", x, colWidths.vault, false)
    x = x + colWidths.vault

    for i, info in ipairs(taskLabels) do
        if not info.disabled then
            CreateHeader(info.label, info.id, x, taskColWidth, false)
            x = x + taskColWidth
        end
    end

    -- 滚动区域（ElvUI风格）
    local scrollFrame = CreateFrame("ScrollFrame", "WeeklyGoldTrackerScrollFrame", mainFrame)
    scrollFrame:SetPoint("TOPLEFT", 10, headerY - 50)
    scrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

    local scrollChild = CreateFrame("Frame")
    scrollFrame:SetScrollChild(scrollChild)
    scrollChild:SetWidth(scrollFrame:GetWidth())

    -- ElvUI风格滚动条（纯自定义，无默认模板）
    local elvScrollBar = CreateFrame("Slider", "WeeklyGoldTrackerElvScrollBar", mainFrame)
    elvScrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 3, 0)
    elvScrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 3, 0)
    elvScrollBar:SetWidth(15)
    elvScrollBar:SetOrientation("VERTICAL")
    elvScrollBar:SetMinMaxValues(0, 0)
    elvScrollBar:SetValue(0)
    elvScrollBar:SetValueStep(1)
    elvScrollBar:Show()

    -- 轨道背景（淡色）
    local trackBG = elvScrollBar:CreateTexture(nil, "BACKGROUND")
    trackBG:SetColorTexture(0, 0, 0, 0.15)
    trackBG:SetPoint("TOPLEFT", elvScrollBar, 3, -3)
    trackBG:SetPoint("BOTTOMRIGHT", elvScrollBar, -3, 3)

    -- ElvUI风格滑块
    local thumbTexture = elvScrollBar:CreateTexture(nil, "OVERLAY")
    thumbTexture:SetColorTexture(0.4, 0.4, 0.45, 0.9)
    elvScrollBar:SetThumbTexture(thumbTexture)
    thumbTexture:SetSize(9, 40)

    -- 鼠标悬停效果
    elvScrollBar:EnableMouseWheel(true)
    elvScrollBar:SetScript("OnEnter", function(self)
        thumbTexture:SetColorTexture(0.6, 0.6, 0.65, 1)
    end)
    elvScrollBar:SetScript("OnLeave", function(self)
        thumbTexture:SetColorTexture(0.4, 0.4, 0.45, 0.9)
    end)

    -- 滑块拖动事件 → 同步到scrollFrame
    elvScrollBar:SetScript("OnValueChanged", function(self, value)
        scrollFrame:SetVerticalScroll(value)
    end)

    -- scrollFrame滚轮事件 → 同步到elvScrollBar
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local step = delta * 30
        local currentValue = elvScrollBar:GetValue()
        local minVal, maxVal = elvScrollBar:GetMinMaxValues()
        if maxVal <= 0 then return end
        local newValue = math.max(minVal, math.min(maxVal, currentValue - step))
        elvScrollBar:SetValue(newValue)
    end)

    -- 更新函数：同步滚动范围和滑块大小
    local function UpdateScrollBar()
        C_Timer.After(0.05, function()
            if not scrollFrame or not elvScrollBar then return end

            local maxScroll = scrollFrame:GetVerticalScrollRange() or 0
            local viewHeight = scrollFrame:GetHeight() or 400

            if maxScroll <= 0 then
                elvScrollBar:SetMinMaxValues(0, 0)
                thumbTexture:SetSize(9, viewHeight)
            else
                elvScrollBar:SetMinMaxValues(0, maxScroll)

                -- 计算滑块高度（ElvUI风格：根据内容比例）
                local contentHeight = viewHeight + maxScroll
                local ratio = math.min(1, viewHeight / contentHeight)
                local thumbHeight = math.max(30, viewHeight * ratio)

                thumbTexture:SetSize(9, thumbHeight)
            end
        end)
    end

    -- 存储引用以便后续更新
    mainFrame.elvScrollBar = elvScrollBar
    mainFrame.scrollFrame = scrollFrame
    mainFrame.thumbTexture = thumbTexture
    mainFrame.UpdateScrollBar = UpdateScrollBar

    mainFrame.scrollChild = scrollChild
    mainFrame.headers = headers
    mainFrame.colWidths = colWidths
    mainFrame.taskColWidth = taskColWidth

    -- ====== 刷新表格函数 ======
    function WGT.RefreshTable()
        UpdateRealmDropdownText()
        local taskLabels = WGT.GetTaskLabels()
        local visibleTasks = {}
        for _, info in ipairs(taskLabels) do
            if not info.disabled then
                table.insert(visibleTasks, info)
            end
        end
        local visibleTaskCount = #visibleTasks

        -- 当前排序列对应的任务被隐藏/清空 ID 时，回落到装等降序，避免"排序箭头消失但仍按隐藏列排"
        if type(sortField) == "number" then
            local stillVisible = false
            for _, info in ipairs(visibleTasks) do
                if info.id == sortField then
                    stillVisible = true
                    break
                end
            end
            if not stillVisible then
                sortField = "ilvl"
                sortAscending = false
            end
        end

        local fixedColWidths = {
            seq = 40,
            name = 180,
            level = 50,
            ilvl = 55,
            vault = 70,
        }
        local fixedWidth = fixedColWidths.seq + fixedColWidths.name + fixedColWidths.level + fixedColWidths.ilvl + fixedColWidths.vault
        local newTaskColWidth = math.max(60, math.min(85, math.floor((1000 - fixedWidth) / math.max(visibleTaskCount, 1))))
        local dynamicWidth = math.max(750, math.min(1300, 45 + fixedWidth + (visibleTaskCount * newTaskColWidth) + 35))

        mainFrame:SetSize(dynamicWidth, 560)
        mainFrame.totalRow:SetSize(dynamicWidth - 40, 28)
        -- 列数变化后窗口宽度会变，滚动内容宽度跟着走，避免行背景与表头右端错开
        if scrollChild then
            scrollChild:SetWidth(math.max(100, dynamicWidth - 40))
        end

        mainFrame.taskColWidth = newTaskColWidth
        mainFrame.dynamicColWidths = {
            seq = 40,
            name = 180,
            class = 90,
            level = 50,
            ilvl = 55,
            vault = 70,
            tasks = newTaskColWidth,
        }

        WGT.PerformWeeklyReset()

        local fixedColList = {
            {field="seq", width=40},
            {field="name", width=180},
            {field="level", width=50},
            {field="ilvl", width=55},
            {field="vault", width=70},
        }
        local neededHeaders = #fixedColList + visibleTaskCount
        -- 列头只在建窗口时创建一批；任务被隐藏后恢复、或新增任务列时按需补齐
        while #headers < neededHeaders do
            local extra = CreateHeader("", "", 0, 10, false)
            extra:Hide()
        end

        local currentX = 0
        local headerIndex = 1
        for _, colInfo in ipairs(fixedColList) do
            local btn = headers[headerIndex]
            if btn then
                btn:SetSize(colInfo.width, 40)
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", 10 + currentX, headerY)
                btn.field = colInfo.field
                btn:Show()
                currentX = currentX + colInfo.width
                headerIndex = headerIndex + 1
            end
        end

        for _, info in ipairs(visibleTasks) do
            local btn = headers[headerIndex]
            if btn then
                btn:SetSize(newTaskColWidth, 40)
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", 10 + currentX, headerY)
                if btn.label then
                    btn.label:SetText(info.label)
                end
                btn.field = info.id
                btn:Show()
                currentX = currentX + newTaskColWidth
                headerIndex = headerIndex + 1
            end
        end

        -- 多余的列头（任务被隐藏后空出来的）隐藏掉，避免残留旧列名
        for i = headerIndex, #headers do
            headers[i]:Hide()
        end

        for _, btn in ipairs(headers) do
            if btn.field == sortField then
                btn.arrow:SetText(sortAscending and " ↑" or " ↓")
            else
                btn.arrow:SetText("")
            end
        end

        for _, child in ipairs({scrollChild:GetChildren()}) do
            child:Hide()
            child:SetParent(nil)
        end

        local allChars = WGT.GetAllCharacters()
        if #allChars == 0 then
            local empty = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            empty:SetPoint("CENTER")
            empty:SetText(L.MSG_NO_RECORD or "尚无角色数据，请先登录各角色")
            mainFrame.totalGoldText:SetText("0")
            return
        end

        local currentKey = WGT.GetCharacterKey()
        local currentEntry = nil
        local otherEntries = {}
        for _, entry in ipairs(allChars) do
            if entry.key == currentKey then
                currentEntry = entry
            else
                table.insert(otherEntries, entry)
            end
        end

        if #otherEntries > 0 then
            WGT.SortCharacters(otherEntries, sortField, sortAscending)
        end

        local displayList = {}
        if currentEntry then
            table.insert(displayList, currentEntry)
        end
        for _, entry in ipairs(otherEntries) do
            table.insert(displayList, entry)
        end
        if not currentEntry then
            displayList = allChars
            WGT.SortCharacters(displayList, sortField, sortAscending)
        end

        if hideLowLevel then
            local filtered = {}
            for _, entry in ipairs(displayList) do
                local lvl = entry.data.level or 0
                if lvl >= 80 or entry.key == currentKey then
                    table.insert(filtered, entry)
                end
            end
            displayList = filtered
        end

        -- 服务器筛选（含当前角色在内一律应用，未记录服务器的旧数据视为显示）
        do
            local realmFiltered = {}
            for _, entry in ipairs(displayList) do
                if WGT.IsRealmShown(entry.data.realm) then
                    table.insert(realmFiltered, entry)
                end
            end
            displayList = realmFiltered
        end

        local dynamicColWidths = mainFrame.dynamicColWidths or colWidths
        local seqW = dynamicColWidths.seq
        local nameW = dynamicColWidths.name
        local classW = dynamicColWidths.class
        local levelW = dynamicColWidths.level
        local ilvlW = dynamicColWidths.ilvl
        local vaultW = dynamicColWidths.vault
        local taskW = mainFrame.taskColWidth or taskColWidth

        local y = 0
        local totalGoldAll = 0

        for idx, entry in ipairs(displayList) do
            local row = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
            row:SetSize(scrollChild:GetWidth(), 24)
            row:SetPoint("TOPLEFT", 0, -y)

            if entry.key == currentKey then
                row:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", tile = false})
                row:SetBackdropColor(0.2, 0.4, 0.8, 0.3)
            elseif idx % 2 == 0 then
                row:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", tile = false})
                row:SetBackdropColor(0.2, 0.2, 0.2, 0.4)
            end

            local data = entry.data
            local xOff = 0

            -- 序号
            local seqText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            seqText:SetPoint("LEFT", xOff + 5, 0)
            seqText:SetWidth(seqW - 5)
            seqText:SetJustifyH("CENTER")
            seqText:SetText(tostring(idx))
            xOff = xOff + seqW

            -- 姓名（包含宏伟宝库图标）
            local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            nameText:SetPoint("LEFT", xOff + 5, 0)
            nameText:SetWidth(nameW - 10)
            nameText:SetWordWrap(false)
            nameText:SetMaxLines(1)
            local classForColor = data.class or ""
            local nameColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classForColor:upper()]
            if nameColor then
                nameText:SetTextColor(nameColor.r, nameColor.g, nameColor.b)
            else
                nameText:SetTextColor(1, 1, 1)
            end
            local displayName = data.name or "?"
            if data.realm then
                displayName = displayName .. "-" .. data.realm
            end
            if data.vaultClaimable then
                displayName = "|A:GreatVault-32x32:16:16|a" .. " " .. displayName
                nameText:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
                    GameTooltip:SetText("低保没领", 1, 0.8, 0, 1)
                    GameTooltip:Show()
                end)
                nameText:SetScript("OnLeave", function()
                    GameTooltip:Hide()
                end)
            end
            nameText:SetText(displayName)
            xOff = xOff + nameW

            -- 职业（已隐藏）
            -- local classText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            -- classText:SetPoint("LEFT", xOff + 5, 0)
            -- classText:SetWidth(classW - 10)
            -- local class = data.class or ""
            -- local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class:upper()]
            -- if color then
            --     classText:SetTextColor(color.r, color.g, color.b)
            -- else
            --     classText:SetTextColor(1, 1, 1)
            -- end
            -- classText:SetText(class)
            -- xOff = xOff + classW

            -- 等级
            local levelText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            levelText:SetPoint("LEFT", xOff + 5, 0)
            levelText:SetWidth(levelW - 10)
            levelText:SetText(tostring(data.level or 0))
            xOff = xOff + levelW

            -- 装等
            local ilvlText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            ilvlText:SetPoint("LEFT", xOff + 5, 0)
            ilvlText:SetWidth(ilvlW - 10)
            local ilvl = data.ilvl
            if ilvl == nil then
                ilvlText:SetText(L.UNKNOWN or "未知")
                ilvlText:SetTextColor(0.5, 0.5, 0.5)
            else
                ilvlText:SetText(string.format("%.1f", ilvl))
                ilvlText:SetTextColor(0, 0.8, 1)
            end
            xOff = xOff + ilvlW

            -- 宝库
            local vaultText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            vaultText:SetPoint("LEFT", xOff + 5, 0)
            vaultText:SetWidth(vaultW - 10)
            local charLevel = data.level or 0
            if charLevel < 90 then
                vaultText:SetText("--")
                vaultText:SetTextColor(0.5, 0.5, 0.5)
            else
                local vaultSlots = data.vaultSlots
                if vaultSlots == nil then
                    vaultText:SetText(L.UNKNOWN or "?")
                    vaultText:SetTextColor(1, 0, 0)
                else
                    vaultText:SetText(tostring(vaultSlots))
                    if vaultSlots >= 3 then
                        vaultText:SetTextColor(0, 1, 0)
                    else
                        vaultText:SetTextColor(1, 0, 0)
                    end
                end
            end
            xOff = xOff + vaultW

            -- 任务列
            local taskLabels = WGT.GetTaskLabels()
            for i, info in ipairs(taskLabels) do
                if not info.disabled then
                    local taskText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                    taskText:SetPoint("LEFT", xOff + 5, 0)
                    taskText:SetWidth(taskW - 10)

                    local isWeeklyQuest = (info.id == 98172)
                    if charLevel < 90 and isWeeklyQuest then
                        taskText:SetText("--")
                        taskText:SetTextColor(0.5, 0.5, 0.5)
                        xOff = xOff + taskW
                    elseif info.multi then
                        local multiIds = {90573, 90574, 90575}

                        local anyDone = false
                        for _, subId in ipairs(multiIds) do
                            if data.tasks[subId] then
                                anyDone = true
                                break
                            end
                        end

                        if anyDone then
                            taskText:SetText(L.TASK_DONE or "是")
                            taskText:SetTextColor(0, 1, 0)
                        else
                            taskText:SetText(L.TASK_UNDONE or "否")
                            taskText:SetTextColor(1, 0, 0)
                        end

                        xOff = xOff + taskW
                    elseif info.anyOf then
                        local taskID = info.id
                        local done = data.tasks[taskID]
                        if done == nil then
                            taskText:SetText(L.UNKNOWN or "未知")
                            taskText:SetTextColor(0.5, 0.5, 0.5)
                        else
                            taskText:SetText(done and L.TASK_DONE or L.TASK_UNDONE)
                            if done then
                                taskText:SetTextColor(0, 1, 0)
                            else
                                taskText:SetTextColor(1, 0, 0)
                            end
                        end
                        xOff = xOff + taskW
                    else
                        local taskID = info.id
                        if taskID and taskID ~= nil then
                            local done = data.tasks[taskID]
                            if done == nil then
                                taskText:SetText(L.UNKNOWN or "未知")
                                taskText:SetTextColor(0.5, 0.5, 0.5)
                            else
                                taskText:SetText(done and L.TASK_DONE or L.TASK_UNDONE)
                                if done then
                                    taskText:SetTextColor(0, 1, 0)
                                else
                                    taskText:SetTextColor(1, 0, 0)
                                end
                            end
                        else
                            taskText:SetText("-")
                            taskText:SetTextColor(0.5, 0.5, 0.5)
                        end
                        xOff = xOff + taskW
                    end
                end
            end

            y = y + 30
        end

        mainFrame.totalGoldText:SetText(FormatMoney(totalGoldAll))
        scrollChild:SetHeight(y)

        -- 更新ElvUI风格滚动条
        if mainFrame.UpdateScrollBar then
            mainFrame.UpdateScrollBar()
        end

        UpdateWorldQuestInfo()
    end

    mainFrame:Hide()
end
