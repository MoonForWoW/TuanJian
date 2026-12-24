local AddonName, ns = ...

local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)

local LibBG = ns.LibBG
local L = ns.L
local AddTexture = ns.AddTexture
local GetClassRGB = ns.GetClassRGB
local SetClassCFF = ns.SetClassCFF
local RGB = ns.RGB
local Round = ns.Round

local pt = print
local After = C_Timer.After
local BG = TJ
local pendingCombatRoles = {}

local GetAddOnMetadata = GetAddOnMetadata or C_AddOns.GetAddOnMetadata
local IsAddOnLoaded = IsAddOnLoaded or C_AddOns.IsAddOnLoaded
local DisableAddOn = DisableAddOn or C_AddOns.DisableAddOn

TJ.Init(function()
    -- 主界面
    do
        local f = TJ.CreateMainFrame("TJ.MainFrame2", "<" .. AddonName .. "> " .. L["团减助手"])
        f.titleText:ClearAllPoints()
        f.titleText:SetPoint("TOP", -20, -4)
        f:SetSize(500, 500)
        f.IsForbidden = nil
        TJ.MainFrame = f
        f:HookScript("OnMouseDown", function(self)
            if TJ.lastfocus then
                TJ.lastfocus:ClearFocus()
            end
            if TJ.FramePlayerList then
                TJ.FramePlayerList:Hide()
            end
            LibBG:CloseDropDownMenus()
        end)
        TJ.dropDown = LibBG:Create_UIDropDownMenu(nil, TJ.MainFrame)

        local VerText = TJ.MainFrame:CreateFontString()
        VerText:SetPoint("BOTTOMLEFT", f.titleText, "BOTTOMRIGHT", 0, 0)
        VerText:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
        VerText:SetTextColor(RGB("00BFFF"))
        VerText:SetText(TJ.ver)
        TJ.VerText = VerText

        -- 说明书
        local f = CreateFrame("Frame", nil, TJ.MainFrame)
        f:SetPoint("TOPLEFT", TJ.MainFrame, "TOPLEFT", 8, -1)
        f:SetHitRectInsets(0, 0, 0, 0)
        local t = f:CreateFontString()
        t:SetPoint("CENTER")
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetJustifyH("LEFT")
        t:SetText(L["说明书"])
        t:SetTextColor(0, 1, 0)
        f:SetSize(t:GetStringWidth(), 20)
        TJ.ShuoMingShu = f
        TJ.ShuoMingShuText = t
        local function OnEnter(self)
            self.OnEnter = true
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT")
            GameTooltip:ClearLines()
            for _, text in ipairs(ns.instructionsText) do
                GameTooltip:AddLine(text)
            end
            for _, text in ipairs(ns.updateText_now) do
                GameTooltip:AddLine(text)
            end
            for _, text in ipairs(ns.updateText_before) do
                GameTooltip:AddLine(text)
            end
            GameTooltip:Show()
            t:SetTextColor(1, 1, 1)
        end
        f:SetScript("OnEnter", OnEnter)
        f:SetScript("OnLeave", function(self)
            self.OnEnter = false
            GameTooltip:Hide()
            t:SetTextColor(0, 1, 0)
        end)

        TJ.raidMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.raidMainFrame:Hide()
        TJ.raidMainFrame:HookScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            After(0, TJ.UpdateMainFrameSize)
        end)

        TJ.raidTargetMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.raidTargetMainFrame:Hide()
        TJ.raidTargetMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateEditIcon_RaidTarget()
        end)

        TJ.tjMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.tjMainFrame:Hide()
        TJ.tjMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateSpecialEdit()
            TJ.UpdateEditIcon()
            After(0, TJ.UpdateMainFrameSize)
        end)

        TJ.dpsMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.dpsMainFrame:Hide()
        TJ.dpsMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateSpecialEdit()
            TJ.UpdateEditIcon()
            After(0, TJ.UpdateMainFrameSize)
        end)

        TJ.ssMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.ssMainFrame:Hide()
        TJ.ssMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateSpecialEdit()
            TJ.UpdateEditIcon()
        end)

        TJ.buffMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.buffMainFrame:Hide()
        TJ.buffMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateEditIcon_Buff()
        end)

        TJ.gjMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.gjMainFrame:Hide()
        TJ.gjMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            TJ.UpdateSpecialEdit()
            TJ.UpdateEditIcon()
        end)

        TJ.equipMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.equipMainFrame:Hide()
        TJ.equipMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            if not IsInGroup() then TJ.ReadPlayerEquipment() end
            TJ.UpdateEquipFrame()
        end)

        TJ.optionMainFrame = CreateFrame("Frame", nil, TJ.MainFrame)
        TJ.optionMainFrame:Hide()
        TJ.optionMainFrame:SetScript("OnShow", function(self)
            TJ.exportTJButton_UpdateShow()
            self.optionFrame:SetWidth(self.scroll:GetWidth())
        end)

        TJ.InitThanksPage()
        if TJ.IsForever then
            TJ.suppliesMainFrame = TJ.CreateSuppliesPage()
            TJ.dispelPage = TJ.CreateDispelPage()
        end

        -- 更新日记窗口
        TJ.Init2(function()
            -- TuanJian.options.SearchHistory[ns.updateText_now[1]] = nil
            if next(ns.updateText_now) and not TuanJian.options.SearchHistory[ns.updateText_now[1]] then
                TuanJian.options.SearchHistory[ns.updateText_now[1]] = true
                if TuanJian.options.lastVer then
                    local f = TJ.CreateMainFrame()
                    f:SetSize(450, 1)
                    f:SetFrameStrata("HIGH")
                    f.titleText:SetText("<" .. AddonName .. "> " .. L["团减助手"])
                    f.texts = {}
                    TJ.updateFrame = f
                    local bgFrame = _G.BG and _G.BG.updateFrame
                    if bgFrame and bgFrame:IsVisible() then
                        f:ClearAllPoints()
                        f:SetPoint("TOP", bgFrame, "BOTTOM", 0, -10)
                    end
                    local w = 15
                    for i, text in ipairs(ns.updateText_now) do
                        local t = f:CreateFontString()
                        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                        t:SetText(text)
                        t:SetWidth(f:GetWidth() - w * 2)
                        if i == 1 then
                            t:SetPoint("TOPLEFT", w, -35)
                            t:SetJustifyH("CENTER")
                        else
                            t:SetPoint("TOPLEFT", f.texts[i - 1], "BOTTOMLEFT", 0, -15)
                            t:SetJustifyH("LEFT")
                        end
                        t:SetTextColor(1, .82, 0)
                        tinsert(f.texts, t)
                    end
                    f:SetHeight(f:GetTop() - f.texts[#f.texts]:GetBottom())
                end
            end
            TuanJian.options.lastVer = TJ.ver
        end)
    end
    tinsert(UISpecialFrames, "TJ.MainFrame2")

    -- 版本号显示
    do
        TJ.raidVersion = {}

        local function SendMyVer()
            C_ChatInfo.SendAddonMessage("TuanJian", format("MyVer-%s-%s",
                TJ.ver, ""), "RAID")
        end
        local f = CreateFrame("Frame")
        f:RegisterEvent("GROUP_ROSTER_UPDATE")
        f:RegisterEvent("CHAT_MSG_SYSTEM")
        f:RegisterEvent("CHAT_MSG_ADDON")
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
        f:SetScript("OnEvent", function(self, event, ...)
            if event == "GROUP_ROSTER_UPDATE" then
                if TJ.CanSend() then
                    After(1, function()
                        if IsInRaid(1) then
                            SendMyVer()
                        end
                    end)
                end
            elseif event == "CHAT_MSG_SYSTEM" then
                local text = ...
                if TJ.IsSecret(text) then return end
                local leave = ERR_RAID_MEMBER_REMOVED_S:gsub("%%s", "(.+)")
                local name = strmatch(text, leave)
                if name then
                    TJ.raidVersion[name] = nil
                end
            elseif event == "CHAT_MSG_ADDON" then
                local prefix, msg, distType, _, sender = ...
                if prefix ~= "TuanJian" then return end
                if distType == "RAID" then
                    if msg == "VersionCheck" then
                        SendMyVer()
                    elseif strfind(msg, "MyVer") then
                        local _, version = strsplit("-", msg)
                        TJ.raidVersion[sender] = version
                    end
                end
            elseif event == "PLAYER_ENTERING_WORLD" then
                self:UnregisterEvent("PLAYER_ENTERING_WORLD")
                After(5, function()
                    if IsInRaid(1) then
                        C_ChatInfo.SendAddonMessage("TuanJian", "VersionCheck", "RAID")
                    end
                end)
            end
        end)

        if _G.BG and _G.BG.ButtonRaidVer then
            _G.BG.ButtonRaidVer:HookScript("OnEnter", function(self)
                local parent = GameTooltip
                TuanJianTooltip2:SetOwner(parent, "ANCHOR_NONE", 0, 0)
                TuanJianTooltip2:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", 0, 0)
                TuanJianTooltip2:ClearLines()
                TuanJianTooltip2:AddLine(L["TuanJian版本(团队)"], 0, 1, 0)
                TuanJianTooltip2:AddLine(" ")
                local line = 2
                for i, v in ipairs(TJ.SortRaidRosterInfo()) do
                    local Ver
                    if v.online then
                        Ver = L["无"]
                    else
                        Ver = L["未知"]
                    end

                    if TJ.raidVersion[v.name] then
                        Ver = TJ.raidVersion[v.name]
                    end

                    local role = ""
                    local y
                    if v.rank == 2 then
                        role = role .. AddTexture("interface/groupframe/ui-group-leadericon", y)
                    elseif v.rank == 1 then
                        role = role .. AddTexture("interface/groupframe/ui-group-assistanticon", y)
                    end
                    if v.isML then
                        role = role .. AddTexture("interface/groupframe/ui-group-masterlooter", y)
                    end
                    local c1, c2, c3 = GetClassRGB(v.name)
                    TuanJianTooltip2:AddDoubleLine(v.name .. role, Ver, c1, c2, c3, 1, 1, 1)
                    if Ver == L["无"] or Ver == L["未知"] then
                        local alpha = 0.4
                        if _G["TuanJianTooltip2TextLeft" .. (i + line)] then
                            _G["TuanJianTooltip2TextLeft" .. (i + line)]:SetAlpha(alpha)
                        end
                        if _G["TuanJianTooltip2TextRight" .. (i + line)] then
                            _G["TuanJianTooltip2TextRight" .. (i + line)]:SetAlpha(alpha)
                        end
                    end
                end
                TuanJianTooltip2:Show()
            end)
            _G.BG.ButtonRaidVer:HookScript("OnLeave", function(self)
                TuanJianTooltip2:Hide()
            end)
        end
    end

    -- 模块切换
    do
        TJ.canUseTips = true
        TuanJian.lastFrameNum = TuanJian.lastFrameNum or (TJ.canUseTips and 1 or 2)

        TJ.tabButtons = {}
        TJ.raidMainFrameTabNum = 1
        TJ.raidTargetMainFrameTabNum = 2
        TJ.tjMainFrameTabNum = 3
        TJ.buffMainFrameTabNum = 4
        TJ.optionMainFrameTabNum = 5
        TJ.dpsMainFrameTabNum = 6
        TJ.ssMainFrameTabNum = 7
        TJ.gjMainFrameTabNum = 8
        TJ.equipMainFrameTabNum = 9
        TJ.thanksMainFrameTabNum = 10
        TJ.suppliesMainFrameTabNum = 11
        TJ.dispelPageTabNum = 12

        local r, g, b = GetClassRGB(nil, "player")
        local blackup = CreateColor(.3, .3, .3, .7)
        local blackdown = CreateColor(0, 0, 0, .7)
        local classColorup = CreateColor(r, g, b, .7)
        local classColordown = CreateColor(r, g, b, .1)
        local function SetColor(bt, isOnEnter)
            local alpha = .8
            local r, g, b
            if isOnEnter then
                r, g, b = GetClassRGB(nil, "player")
            else
                r, g, b = 0, 0, 0
            end
            bt.bg:SetColorTexture(r, g, b)
            bt.bg:SetAlpha(alpha)
        end
        function TJ.ClickTabButton(num)
            LibBG:CloseDropDownMenus()
            TuanJian.lastFrameNum = num
            local yes
            for _, v in ipairs(TJ.tabButtons) do
                local bt = v.button
                if v.num ~= num then
                    bt:Enable()
                    SetColor(bt, false)
                    bt:GetFontString():SetTextColor(1, .82, 0)
                    v.frame:Hide()
                end
            end
            for _, v in ipairs(TJ.tabButtons) do
                local bt = v.button
                if v.num == num then
                    yes = true
                    bt:Disable()
                    SetColor(bt, true)
                    bt:GetFontString():SetTextColor(1, 1, 1)
                    v.frame:Show()
                    TJ.sendButton:UpdateParent(v.frame)
                    TJ.autoButton:UpdateParent(v.frame)
                    TJ.talentButton:UpdateParent(v.frame)
                    local showActionButtons = v.frame ~= TJ.thanksMainFrame and v.frame ~= TJ.suppliesMainFrame
                    TJ.sendButton:SetShown(showActionButtons)
                    TJ.autoButton:SetShown(showActionButtons)
                    TJ.talentButton:SetShown(showActionButtons)
                    break
                end
            end
            if not TJ.canUseTips then
                TJ.raidMainFrame:Hide()
            end
            if not yes then
                TJ.ClickTabButton(1)
            end
        end

        function TJ.Create_TabButton(num, text, frame, width)
            local bt = CreateFrame("Button", nil, TJ.MainFrame, "BackdropTemplate")
            bt:SetBackdrop({
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = 1,
            })
            bt:SetBackdropBorderColor(GetClassRGB(nil, "player", TJ.borderAlpha))
            bt:SetSize(width or (TJ.IsForever and 55 or 60), 28)
            if #TJ.tabButtons == 0 then
                bt:SetPoint("TOPLEFT", TJ.MainFrame, "BOTTOMLEFT", 20, 1)
            else
                bt:SetPoint("LEFT", TJ.tabButtons[#TJ.tabButtons].button, "RIGHT", 2, 0)
            end
            bt.bg = bt:CreateTexture(nil, "BACKGROUND")
            bt.bg:SetAllPoints()
            bt.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
            local t = bt:CreateFontString()
            t:SetAllPoints()
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetText(text)
            t:SetWordWrap(false)
            bt:SetFontString(t)
            tinsert(TJ.tabButtons, {
                button = bt,
                frame = frame,
                num = num,
            })
            bt:SetScript("OnClick", function(self)
                TJ.ClickTabButton(num)
                TJ.PlaySound(1)
            end)
            bt:SetScript("OnEnter", function(self)
                SetColor(bt, true)
            end)
            bt:SetScript("OnLeave", function(self)
                GameTooltip:Hide()
                SetColor(bt)
            end)
            return bt
        end

        if TJ.canUseTips then
            local bt = TJ.Create_TabButton(TJ.raidMainFrameTabNum, L["战术"], TJ.raidMainFrame)
        end
        if TJ.IsForever then
            TJ.Create_TabButton(TJ.dispelPageTabNum, L["驱散"], TJ.dispelPage)
        end
        if not TJ.IsForever then
            local bt = TJ.Create_TabButton(TJ.raidTargetMainFrameTabNum, L["锁标"], TJ.raidTargetMainFrame)
            local bt = TJ.Create_TabButton(TJ.tjMainFrameTabNum, TJ.IsTBC and L["个减"] or L["团减"], TJ.tjMainFrame)
        end
        if TJ.IsMOP then
            local bt = TJ.Create_TabButton(TJ.dpsMainFrameTabNum, L["增伤"], TJ.dpsMainFrame)
            local bt = TJ.Create_TabButton(TJ.gjMainFrameTabNum, L["个减"], TJ.gjMainFrame)
        end
        if TJ.IsForever or TJ.IsWLK then
            local bt = TJ.Create_TabButton(TJ.ssMainFrameTabNum, TJ.IsForever and L["术士"] or L["灵魂石"], TJ.ssMainFrame)
            local bt = TJ.Create_TabButton(TJ.buffMainFrameTabNum, L["BUFF"], TJ.buffMainFrame)
        end
        if TJ.IsForever then
            TJ.Create_TabButton(TJ.suppliesMainFrameTabNum, L["消耗品"], TJ.suppliesMainFrame)
        end
        local bt = TJ.Create_TabButton(TJ.equipMainFrameTabNum, L["团队"], TJ.equipMainFrame)
        local bt = TJ.Create_TabButton(TJ.optionMainFrameTabNum, L["设置"], TJ.optionMainFrame)
        local bt = TJ.Create_TabButton(TJ.thanksMainFrameTabNum, L["感谢"], TJ.thanksMainFrame)

        After(0, function()
            TJ.ClickTabButton(TuanJian.lastFrameNum)
        end)
    end

    -- 设置
    TJ.InitOptions()

    -- 副本选择
    do
        local dropDown = LibBG:Create_UIDropDownMenu(nil, TJ.raidMainFrame)
        dropDown:SetPoint("TOPLEFT", TJ.MainFrame, "TOPLEFT", 10, -30)
        dropDown:SetWidth(130)
        LibBG:UIDropDownMenu_SetAnchor(dropDown, 0, 0, "TOP", dropDown, "BOTTOM")
        dropDown.Text:SetJustifyH("LEFT")
        TJ.FBDropDown = dropDown
        for _, v in pairs(TJ.FBtbl) do
            if TuanJian.FB == v.FB then
                LibBG:UIDropDownMenu_SetText(dropDown, v.localName)
                break
            end
        end
        LibBG:UIDropDownMenu_Initialize(dropDown, function(self, level)
            for _, v in ipairs(TJ.FBtbl) do
                local info = LibBG:UIDropDownMenu_CreateInfo()
                local text = (v.phase and v.phase ~= TJ.nowPhase and "|cffaaaaaa" or "")
                    .. (v.phase and v.phase .. L["："] or "") .. v.localName
                info.text = text
                info.func = function()
                    TuanJian.FB = v.FB
                    TJ.UpdateBossChooseFrame()
                    TJ.UpdateBossFrame(TuanJian[TuanJian.FB].lastBoss or 1)
                end
                info.checked = text:find(LibBG:UIDropDownMenu_GetText(dropDown))
                LibBG:UIDropDownMenu_AddButton(info)
            end
        end)
    end

    -- 内容
    do
        local f = CreateFrame("Frame", nil, TJ.raidMainFrame)
        f:SetPoint("TOP", TJ.MainFrame, 0, -70)
        f:SetHeight(20)
        local t = f:CreateFontString()
        t:SetFont(BIAOGE_TEXT_FONT, 16, "OUTLINE")
        t:SetPoint("CENTER")
        t:SetTextColor(1, 1, 1)
        t:SetJustifyH("LEFT")
        t.owner = f
        TJ.bossNameText = t

        local f = CreateFrame("Frame", nil, TJ.raidMainFrame, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(.3, .3, .3, 0.2)
        f:SetBackdropBorderColor(1, 1, 1, .3)
        f:SetPoint("TOPLEFT", TJ.MainFrame, "TOPLEFT", 10, -92)
        f:SetPoint("BOTTOMRIGHT", TJ.MainFrame, "BOTTOMRIGHT", -10, 60)
        TJ.raidChild = f

        local f = CreateFrame("Frame", nil, TJ.raidChild, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
        })
        f:SetBackdropColor(.5, .5, .5, 0.5)
        TJ.spChild = f
        function f:UpdateSize()
            if TJ.IsForever then self:Hide() return end
            local FB = TuanJian.FB
            local bossIndex = TuanJian.bossIndex
            self:ClearAllPoints()
            local count = #TJ.spChild[FB .. bossIndex]
            local rows = TJ.GetSPTitleRowCount(count)
            self:SetPoint("TOPLEFT", TJ.raidChild, "BOTTOMLEFT", 10, 10 + rows * 30)
            self:SetPoint("BOTTOMRIGHT", TJ.raidChild, "BOTTOMRIGHT", -10, 10)
        end

        -- 战斗分析
        if not TJ.IsForever then
            local f = CreateFrame("Frame", nil, TJ.spChild, "BackdropTemplate")
            f:SetSize(150, 20)
            f:SetPoint("TOPLEFT", TJ.spChild, "TOPLEFT", 0, -5)
            local t = f:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetPoint("BOTTOMRIGHT")
            t:SetSize(f:GetSize())
            t:SetText(L["战斗分析："])
            t:SetJustifyH("RIGHT")
            t:SetWordWrap(false)
            f.Text = t
            TJ.spChild.title = f

            local bt = CreateFrame("Button", nil, f)
            bt:SetSize(18, 18)
            local tex = bt:CreateTexture()
            tex:SetPoint("CENTER")
            tex:SetSize(bt:GetWidth() + 10, bt:GetHeight() + 10)
            tex:SetTexture(616343)
            local tex = bt:CreateTexture()
            tex:SetPoint("CENTER")
            tex:SetSize(bt:GetWidth() + 10, bt:GetHeight() + 10)
            tex:SetTexture(616343)
            bt:SetHighlightTexture(tex)
            f.tips = bt
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["战斗分析"], 1, 1, 1, true)
                GameTooltip:AddLine(L["BOSS战结束后，任务名字会变成绿色，点击查看其战斗分析。"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end)
            bt:SetScript("OnLeave", GameTooltip_Hide)
        end

        -- 重置按钮
        do
            local bt = CreateFrame("Button", nil, TJ.raidChild)
            bt:SetSize(18, 18)
            bt:SetPoint("TOPRIGHT", TJ.raidChild, "BOTTOMRIGHT", 0, 0)
            bt:SetNormalTexture("interface/raidframe/readycheck-notready")
            bt:SetHighlightTexture("interface/raidframe/readycheck-notready")
            bt:RegisterForClicks("AnyUp")
            TJ.raidChild.resetButton = bt
            bt:SetScript("OnClick", function(self, button)
                TJ.PlaySound(1)
                if button == "LeftButton" then
                    TJ.ClearBoss()
                elseif button == "RightButton" then
                    local FB = TuanJian.FB
                    for bossIndex in ipairs(TJ.FBinfo[FB]) do
                        TJ.ClearBoss(FB, bossIndex)
                    end
                end
            end)
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["重置任务/减伤链/站位图"], 1, 1, 1, true)
                GameTooltip:AddLine(AddTexture("LEFT") .. L["重置当前BOSS"], 1, .82, 0, true)
                GameTooltip:AddLine(AddTexture("RIGHT") .. L["重置所有BOSS"], 1, .82, 0, true)
                GameTooltip:Show()
            end)
            bt:SetScript("OnLeave", GameTooltip_Hide)
        end
    end

    -- 选择日志
    do
        local dropDown = LibBG:Create_UIDropDownMenu(nil, TJ.raidMainFrame)
        dropDown:SetPoint("BOTTOMLEFT", TJ.raidChild, "TOPLEFT", 0, 2)
        dropDown:SetWidth(200)
        LibBG:UIDropDownMenu_SetAnchor(dropDown, 0, 0, "TOP", dropDown, "BOTTOM")
        dropDown.Text:SetJustifyH("LEFT")
        dropDown:SetScale(.85)
        TJ.logDropDown = dropDown
        if TJ.IsForever then dropDown:Hide() end

        function dropDown:FormatText(v, i)
            return format("%s%s |cff808080(%s)|r",
                i and i .. L["、"] or "",
                date("%H:%M:%S", v.time),
                TJ.SecondsToTime(v.duration))
        end

        LibBG:UIDropDownMenu_Initialize(dropDown, function(self, level)
            if TJ.IsForever then return end
            local logs = {}
            for _, v in ipairs(TuanJian.combatLog) do
                if v.FB == TuanJian.FB and v.bossIndex == TuanJian.bossIndex then
                    tinsert(logs, { time = v.time, duration = v.duration })
                end
            end
            if not TJ.lastChooseLog and next(logs) then
                TJ.lastChooseLog = logs[1].time
            end
            for i, v in ipairs(logs) do
                local info = LibBG:UIDropDownMenu_CreateInfo()
                local text = dropDown:FormatText(v, i)
                info.text = text
                info.func = function()
                    TJ.lastChooseLog = v.time
                    LibBG:UIDropDownMenu_SetText(dropDown, text)
                    TJ.LoadCombatLog()
                end
                info.checked = TJ.lastChooseLog == v.time
                LibBG:UIDropDownMenu_AddButton(info)
            end
        end)

        function TJ.UpdateLogDropDown()
            if TJ.IsForever then dropDown:Hide() return end
            local logs = {}
            for _, v in ipairs(TuanJian.combatLog) do
                if v.FB == TuanJian.FB and v.bossIndex == TuanJian.bossIndex then
                    tinsert(logs, { time = v.time, duration = v.duration })
                end
            end
            if #logs > 0 then
                dropDown:Show()
                local yes
                if TJ.lastChooseLog then
                    for i, v in ipairs(logs) do
                        if v.time == TJ.lastChooseLog then
                            yes = true
                            LibBG:UIDropDownMenu_SetText(dropDown, dropDown:FormatText(v, #logs > 1 and i))
                            break
                        end
                    end
                end
                if not yes then
                    if #logs > 1 then
                        TJ.lastChooseLog = logs[1].time
                    end
                    LibBG:UIDropDownMenu_SetText(dropDown, dropDown:FormatText(logs[1], #logs > 1 and 1))
                end
                if #logs == 1 then
                    LibBG:UIDropDownMenu_DisableDropDown(dropDown)
                    dropDown:SetAlpha(.6)
                else
                    LibBG:UIDropDownMenu_EnableDropDown(dropDown)
                    dropDown:SetAlpha(1)
                end
            else
                dropDown:Hide()
            end
        end

        After(0, TJ.UpdateLogDropDown)
    end

    -- 副本切换
    do
        local CreateNextBossButton
        do
            local nextBossMixin = {}
            local function GetNextBossButton(self)
                for i, v in ipairs(self.buttons) do
                    if v.bossIndex == TuanJian.bossIndex then
                        if self.buttons[i + 1] then
                            return self.buttons[i + 1].bt
                        else
                            return self.buttons[1].bt
                        end
                    end
                end
                return self.buttons[1].bt
            end
            function nextBossMixin:OnEnter()
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["切换到下一个BOSS"], 1, 1, 1, true)
                local bt = GetNextBossButton(self)
                GameTooltip:AddLine(format("%s. %s", bt.bossIndex, bt.bossName), 1, .82, 0, true)
                GameTooltip:Show()
            end

            function nextBossMixin:OnLeave()
                GameTooltip_Hide()
            end

            function nextBossMixin:OnClick()
                GetNextBossButton(self):Click()
                self:GetScript("OnEnter")(self)
            end

            CreateNextBossButton = function(lastButton, buttons)
                local bt = CreateFrame("Button", nil, lastButton)
                bt:SetSize(25, 25)
                bt:SetNormalTexture("interface/buttons/ui-spellbookicon-nextpage-up")
                bt:SetPushedTexture("interface/buttons/ui-spellbookicon-nextpage-down")
                bt:SetHighlightTexture("Interface/Buttons/UI-Common-MouseHilight")
                bt:SetPoint("LEFT", lastButton, "RIGHT", 0, 0)
                bt.buttons = buttons
                TJ.SetMixin(bt, nextBossMixin)
            end
        end
        function TJ.UpdateBossChooseFrame(FB)
            local onlyLoad = FB
            if not onlyLoad then
                for _, f in pairs(TJ.tabFrame) do
                    f:Hide()
                end
                for _, v in pairs(TJ.FBtbl) do
                    if TuanJian.FB == v.FB then
                        LibBG:UIDropDownMenu_SetText(TJ.FBDropDown, v.localName)
                        break
                    end
                end
            end
            local FB = FB or TuanJian.FB
            if not TJ.tabFrame[FB] then
                TJ.frame[FB] = {}
                local f = CreateFrame("Frame", nil, TJ.raidMainFrame, "BackdropTemplate")
                f:SetPoint("LEFT", TJ.FBDropDown, "RIGHT", 5, 0)
                f:SetSize(1, 30)
                f:Hide()
                TJ.tabFrame[FB] = f
                local last
                local buttons = {}
                for bossIndex, v in ipairs(TJ.FBinfo[FB]) do
                    if not v.hide then
                        TJ.LoadBoss(FB, bossIndex, true)

                        local bt = CreateFrame("Button", nil, f)
                        bt:SetNormalFontObject(TJ.FontBlue15)
                        bt:SetDisabledFontObject(TJ.FontWhite15)
                        bt:SetHighlightFontObject(TJ.FontWhite15)
                        bt:SetSize(25, f:GetHeight())
                        bt:SetAlpha(v.notFinish and .5 or 1)
                        bt:SetHighlightTexture("Interface/PaperDollInfoFrame/UI-Character-Tab-Highlight")
                        bt:SetText(bossIndex)
                        bt.bossIndex = bossIndex
                        bt.bossName = v.name
                        if not last then
                            bt:SetPoint("LEFT", 0, 0)
                        else
                            bt:SetPoint("LEFT", TJ.tabFrame[FB][last], "RIGHT", 0, 0)
                        end
                        TJ.tabFrame[FB][bossIndex] = bt
                        last = bossIndex
                        bt:SetScript("OnEnter", function(self)
                            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                            GameTooltip:ClearLines()
                            GameTooltip:AddLine(v.name, 1, 1, 1, true)
                            if v.notFinish then
                                GameTooltip:AddLine(L["待施工...请等待后续更新"], 1, 0, 0, true)
                            end
                            GameTooltip:Show()
                        end)
                        bt:SetScript("OnLeave", GameTooltip_Hide)
                        bt:SetScript("OnClick", function(self)
                            TJ.UpdateBossFrame(bossIndex)
                            TJ.PlaySound(1)
                        end)
                        tinsert(buttons, { bossIndex = bossIndex, bt = bt })
                    end
                end
                if #buttons > 1 then
                    CreateNextBossButton(TJ.tabFrame[FB][last], buttons)
                end
            end
            if not onlyLoad then
                TJ.tabFrame[FB]:Show()
            end
        end

        function TJ.LoadCombatLog(FB, bossIndex)
            if TJ.IsForever then
                TJ.combatLogIndex = nil
                TJ.UpdateLogDropDown()
                return
            end
            FB = TuanJian.FB
            bossIndex = TuanJian.bossIndex
            TJ.combatLogIndex = nil
            local logs = {}
            for i, v in ipairs(TuanJian.combatLog) do
                if v.FB == FB and v.bossIndex == bossIndex then
                    tinsert(logs, { log = v, logIndex = i })
                end
            end
            if #logs > 1 then
                local yes
                if TJ.lastChooseLog then
                    for i, v in ipairs(logs) do
                        if v.log.time == TJ.lastChooseLog then
                            TJ.combatLogIndex = v.logIndex
                            yes = true
                            break
                        end
                    end
                end
                if not yes then
                    TJ.combatLogIndex = logs[1].logIndex
                end
            elseif #logs == 1 then
                TJ.combatLogIndex = logs[1].logIndex
            end

            TJ.UpdateLogDropDown()
            TJ.DeCompressCombatEvents(FB, bossIndex) -- 解压日志战斗事件

            if TJ.combatFrame then
                TJ.combatFrame:Hide()
            end

            After(0, function()
                TJ.UpdateTitleColor()
            end)
        end

        function TJ.UpdateBossEmptyText(FB, bossIndex)
            local frame = TJ.frame[FB] and TJ.frame[FB][bossIndex]
            if not (frame and frame.emptyText) then return end

            local hasTask
            if frame.all then
                local combatTitles = {}
                for _, title in ipairs(TJ.spChild[FB .. bossIndex] or {}) do
                    combatTitles[title] = true
                end
                for _, v in ipairs(frame.all) do
                    if not combatTitles[v.title] then
                        hasTask = true
                        break
                    end
                end
            end

            local hasMap
            TJ.PairAllMap(function()
                hasMap = true
            end, FB, bossIndex)
            frame.emptyText:SetShown(not hasTask and not hasMap)
        end

        function TJ.LoadBoss(FB, bossIndex, hide)
            if not TJ.frame[FB][bossIndex] then
                local f = CreateFrame("Frame", nil, TJ.tabFrame[FB])
                if hide then
                    f:Hide()
                end
                TJ.frame[FB][bossIndex] = f
                if TJ.Load[FB .. bossIndex] then
                    TJ.Load[FB .. bossIndex]()
                    if ns.tt then
                        TJ.frame[FB][bossIndex].saveAura = TJ.frame[FB][bossIndex].saveAura or {}
                        for _, spellID in ipairs(ns.tt) do
                            TJ.frame[FB][bossIndex].saveAura[spellID] = true
                        end
                    end
                end

                local t = f:CreateFontString(nil, "OVERLAY")
                t:SetPoint("TOP", TJ.raidChild, "TOP", 0, -20)
                t:SetFont(BIAOGE_TEXT_FONT, 16, "OUTLINE")
                t:SetTextColor(.6, .6, .6)
                t:SetText(L["该Boss暂无任务安排"])
                t:SetWordWrap(false)
                f.emptyText = t
                TJ.UpdateBossEmptyText(FB, bossIndex)

                f:SetScript("OnShow", function(self)
                    TJ.UpdateEditIcon()
                    TJ.UpdateEditIcon_Board()
                    TJ.UpdateSpecialEdit()
                    TJ.ReSetCombatFrame()
                    TJ.LoadCombatLog(FB, bossIndex)
                end)
            end
        end

        TJ.UpdateBossChooseFrame()

        TJ.RegisterEvent("RAID_INSTANCE_WELCOME", function(_, _, mapname, timeLeft, locked, extended)
            After(2, function()
                local instanceID = select(8, GetInstanceInfo())
                for i, v in ipairs(TJ.FBtbl) do
                    if v.ID == instanceID and v.FB ~= TuanJian.FB then
                        TuanJian.FB = v.FB
                        TJ.UpdateBossChooseFrame()
                        TJ.UpdateBossFrame(1)
                        return
                    end
                end
            end)
        end)
    end

    -- BOSS选择
    do
        function TJ.UpdateBossFrame(bossIndex)
            if TJ.lastFrame then
                TJ.lastFrame:Hide()
            end
            local FB = TuanJian.FB
            if not TJ.frame[FB][bossIndex] then
                for index, info in ipairs(TJ.FBinfo[FB]) do
                    if not info.hide then
                        bossIndex = index
                        break
                    end
                end
                if not TJ.frame[FB][bossIndex] then
                    return
                end
            end
            TuanJian.bossIndex = bossIndex
            TuanJian[FB].lastBoss = bossIndex
            for i, bt in pairs(TJ.tabFrame[FB]) do
                if type(i) == "number" and i > 0 then
                    if bossIndex == i then
                        bt:Disable()
                    else
                        bt:Enable()
                    end
                end
            end
            TJ.UpdateMainFrameSize()
            TJ.bossNameText:SetText(TJ.FBinfo[FB][bossIndex].name)
            TJ.bossNameText.owner:SetWidth(TJ.bossNameText:GetWidth())
            TJ.frame[FB][bossIndex]:Show()
            TJ.lastFrame = TJ.frame[FB][bossIndex]
            TJ.spChild:UpdateSize()
            TJ.PairAllMap(function(map)
                map:ShowOrHide()
            end)
            TJ.UpdateDispelButton()
            if TJ.exportTJButton_UpdateShow then
                TJ.exportTJButton_UpdateShow()
            end
        end

        TJ.UpdateBossFrame(TuanJian.bossIndex)
    end

    -- 通报
    do
        local bar
        function TJ.StartWhisper(t, playerTbl)
            if TuanJian.options.sendWhisper == 1 then
                After(t, function()
                    local newTbl = {}
                    for i, v in ipairs(playerTbl) do
                        if (BGDEBUG or v.player ~= TJ.myName) and UnitInRaid(v.player) then
                            if not newTbl[v.player] then
                                newTbl[v.player] = {}
                            end
                            tinsert(newTbl[v.player], v.quest)
                        end
                    end
                    local messages = {}
                    local prefix = format(L["通知: 你的任务=>%s"], "")
                    for player, quests in pairs(newTbl) do
                        local text = ""
                        for _, quest in ipairs(quests) do
                            local combined = text == "" and quest or text .. L["，"] .. quest
                            if #prefix + #combined > 255 and text ~= "" then
                                for _, msg in ipairs(TJ.SplitChatMessage(text, prefix)) do
                                    messages[#messages + 1] = { player = player, text = msg }
                                end
                                text = quest
                            else
                                text = combined
                            end
                        end
                        for _, msg in ipairs(TJ.SplitChatMessage(text, prefix)) do
                            messages[#messages + 1] = { player = player, text = msg }
                        end
                    end
                    local maxCount = #messages
                    if maxCount ~= 0 then
                        bar:Start(maxCount)
                        local t = 0
                        local count = 0
                        for _, message in ipairs(messages) do
                            After(t, function()
                                count = count + 1
                                SendChatMessage(message.text, "WHISPER", nil, TJ.GFN(message.player))
                                bar:SetValue(count)
                                bar.rightText:SetText(format("%s/%s", count, maxCount))
                                if count == maxCount then
                                    After(1, function()
                                        bar:AlphaHide()
                                    end)
                                end
                            end)
                            t = t + 0.5
                        end
                    end
                end)
            end
        end

        local function Ban(self, event, msg, _, l, cs, t, flag, channelId, ...)
            if TuanJian.options.banSendWhisper == 1 then
                if msg:find(L["通知: 你的任务=>"]) then
                    if event ~= "CHAT_MSG_WHISPER" or t == TJ.myName then
                        return true
                    end
                end
            end
        end
        ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER_INFORM", Ban)
        ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", Ban)

        local bt = TJ.CreateButton(TJ.raidMainFrame)
        bt:SetSize(100, 25)
        bt:SetPoint("BOTTOM", TJ.MainFrame, "BOTTOM", 0, 20)
        bt:SetText(L["通报任务"])
        TJ.sendButton = bt
        bt:SetScript("OnClick", function(self)
            if not IsInRaid(1) then return end
            if self.isdoing then return end
            self.isdoing = true
            After(2, function() self.isdoing = nil end)
            local tbl, playerTbl = self.GetAllQuestText()
            if next(tbl[1]) then
                if TJ.raidMainFrame:IsVisible() then
                    tinsert(tbl, 1, { L["——通报任务安排——"] })
                elseif TJ.tjMainFrame:IsVisible() then
                    tinsert(tbl, 1, { L["——通报团减安排——"] })
                elseif TJ.ssMainFrame:IsVisible() then
                    tinsert(tbl, 1, { TJ.IsForever and L["——通报术士任务——"] or L["——通报灵魂石任务——"] })
                elseif TJ.dispelPage and TJ.dispelPage:IsVisible() then
                    tinsert(tbl, 1, { L["——通报驱散任务——"] })
                elseif TJ.dpsMainFrame:IsVisible() then
                    tinsert(tbl, 1, { L["——通报增伤安排——"] })
                elseif TJ.buffMainFrame:IsVisible() then
                    tinsert(tbl, 1, { L["——通报BUFF任务——"] })
                elseif TJ.gjMainFrame:IsVisible() then
                    tinsert(tbl, 1, { L["——通报个减任务——"] })
                end
                if #tbl > 5 then
                    tinsert(tbl, { L["—感谢使用团减插件—"] })
                end
                local t = TJ.SendMsgToRaid(tbl)
                TJ.StartWhisper(t, playerTbl)
                TJ.PlaySound(2)
            end
        end)
        TJ.OnEnterDelay(bt, function(self)
            local tbl = self.GetAllQuestText(true)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
            if not IsInRaid(1) then
                GameTooltip:AddLine(L["只有在团队中才能通报。"], 1, 0, 0, true)
            end
            if tbl[1] and next(tbl[1]) then
                for _, v in ipairs(tbl) do
                    for _, text in ipairs(v) do
                        GameTooltip:AddLine(TJ.GsubRaidTargetingIcons(text), 1, 0.82, 0)
                    end
                end
            else
                GameTooltip:AddLine(L["任务是空的。"], 1, 0, 0, true)
            end
            GameTooltip:Show()
        end)
        TJ.OnLeaveDelay(bt)

        function bt:UpdateParent(parent)
            if parent ~= TJ.raidTargetMainFrame and parent ~= TJ.optionMainFrame and parent ~= TJ.equipMainFrame then
                self:SetParent(parent)
                if parent == TJ.buffMainFrame then
                    self.GetAllQuestText = TJ.GetAllQuestText_Buff
                elseif parent == TJ.dispelPage then
                    self.GetAllQuestText = TJ.dispelPage.GetMessages
                else
                    self.GetAllQuestText = TJ.GetAllQuestText
                end
            end
        end

        -- 密语进度条
        do
            bar = CreateFrame("StatusBar", nil, UIParent, "BackdropTemplate")
            bar:SetBackdrop({
                bgFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = 2,
            })
            bar:SetBackdropColor(0, 0, 0, 0.8)
            bar:SetBackdropBorderColor(0, 0, 0, 1)
            bar:SetPoint("TOP", 0, -200)
            bar:SetSize(300, 30)
            bar:SetFrameStrata("HIGH")
            bar:SetStatusBarTexture("Interface/ChatFrame/ChatFrameBackground")
            bar:SetStatusBarColor(1, 1, 0, 1)
            bar:SetToplevel(true)
            bar:SetMovable(true)
            bar:Hide()
            bar:SetScript("OnMouseUp", function(self)
                self:StopMovingOrSizing()
            end)
            bar:SetScript("OnMouseDown", function(self)
                self:StartMoving()
            end)
            function bar:Start(maxCount)
                bar:Show()
                bar:SetAlpha(1)
                bar:SetMinMaxValues(0, maxCount)
            end

            function bar:AlphaHide()
                bar.t = 1
                bar:SetScript("OnUpdate", function(self, t)
                    self.t = self.t - t
                    if self.t <= 0 then
                        self:SetScript("OnUpdate", nil)
                        self:Hide()
                    else
                        self:SetAlpha(self.t)
                    end
                end)
            end

            local t = bar:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetPoint("LEFT", 10, 0)
            t:SetTextColor(1, 1, 1)
            t:SetText(L["密语发送中"])

            local t = bar:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetPoint("RIGHT", -10, 0)
            t:SetTextColor(1, 1, 1)
            bar.rightText = t
        end
    end

    -- 一键安排
    do
        local bt = TJ.CreateButton(TJ.raidMainFrame)
        bt:SetSize(100, 25)
        bt:SetPoint("RIGHT", TJ.sendButton, "LEFT", -20, 0)
        bt:SetText(L["一键安排"])
        TJ.autoButton = bt
        bt:SetScript("OnClick", function(self)
            if not IsInRaid(1) then return end
            TJ.PlaySound(1)
            if TJ.buffMainFrame:IsVisible() then
                TJ.SetAutoChoose_Buff()
            elseif TJ.dispelPage and TJ.dispelPage:IsVisible() then
                TJ.dispelPage.Fill()
            elseif TJ.raidTargetMainFrame:IsVisible() then
                TJ.raidTargetMainFrame.SetAutoChoose()
            elseif TJ.tjMainFrame:IsVisible() and TJ.IsMOP then
                TJ.tjMainFrame.SetAutoChoose()
            elseif TJ.equipMainFrame:IsVisible() then
                self:SetEnabled(false)
                if TJ.StartMoveTeam then
                    TJ.StartMoveTeam()
                else
                    self:SetEnabled(true)
                end
            else
                TJ.SetAutoChoose()
            end
        end)
        TJ.OnEnterDelay(bt, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
            if not TJ.equipMainFrame:IsVisible() then
                GameTooltip:AddLine(L["根据团员的天赋/职责和以下原则自动安排全部任务。如果安排不正确，请点击更新天赋按钮。"], 1, 0.82, 0, true)
                if not IsInRaid(1) then
                    GameTooltip:AddLine(L["只有在团队中才能一键安排。"], 1, 0, 0, true)
                end
            end

            if TJ.buffMainFrame:IsVisible() or (TJ.dispelPage and TJ.dispelPage:IsVisible()) then
                GameTooltip:Show()
                return
            elseif TJ.raidTargetMainFrame:IsVisible() then
                GameTooltip:AddLine(" ", 1, 0.82, 0, true)
                for i, text in ipairs(TJ.raidTargetMainFrame:GetAutoText()) do
                    GameTooltip:AddLine(text, 1, .82, 0, true)
                end
                GameTooltip:Show()
                return
            elseif TJ.equipMainFrame:IsVisible() then
                local chooseInfo = TJ.autoSetTeamChooseInfo
                if chooseInfo then
                    GameTooltip:AddLine(L['当前调队方案：'] .. chooseInfo[TuanJian.options.autoSetTeam or 1], 1, .82, 0, true)
                end
                if not IsInRaid(1) then
                    GameTooltip:AddLine(L["只有在团队中才能使用。"], 1, 0, 0, true)
                end
                if not TJ.IsLeader() then
                    GameTooltip:AddLine(L["你不是团长或助理，该功能无法使用。"], 1, 0, 0, true)
                end
                if InCombatLockdown() then
                    GameTooltip:AddLine(L["战斗中，该功能无法使用。"], 1, 0, 0, true)
                end
                if GetNumGroupMembers() > 30 then
                    GameTooltip:AddLine(L["团队人数超过30人，该功能无法使用。"], 1, 0, 0, true)
                end
                GameTooltip:Show()
                return
            end
            GameTooltip:AddLine(" ", 1, 0.82, 0, true)
            local FB = TuanJian.FB
            local bossIndex = TuanJian.bossIndex
            if TJ.tjMainFrame:IsVisible() then
                if TJ.IsMOP then
                    local tbl = {
                        all = L["全部"],
                        mage = L["魔法"],
                        physics = L["物理"],
                    }
                    GameTooltip:AddLine(format(L["当前团减类型：|cffffffff%s"], tbl[TuanJian.MOPTJ.type]), 1, .82, 0, true)
                    GameTooltip:AddLine(format(L["当前团减轮数：|cffffffff%s"], TuanJian.MOPTJ.num), 1, .82, 0, true)
                    GameTooltip:Show()
                    return
                end
                FB = "TJ"
                bossIndex = 1
            elseif TJ.ssMainFrame:IsVisible() then
                FB = "SS"
                bossIndex = 1
            elseif TJ.dpsMainFrame:IsVisible() then
                FB = "DPS"
                bossIndex = 1
            elseif TJ.gjMainFrame:IsVisible() then
                FB = "GJ"
                bossIndex = 1
            end
            local parent = TJ.frame[FB][bossIndex]
            local board = parent.board
            if board then
                GameTooltip:AddLine(L["|cffffffff减伤链：|r"] .. L["根据当前阵容安排合适的减伤顺序。"], 1, .82, 0, true)
            end
            for i, v in ipairs(parent.all) do
                local icon = v.title.icon
                local titleName = v.titleName
                local autoText = v.title.autoText
                if autoText then
                    if type(autoText) == "string" then
                        GameTooltip:AddLine(AddTexture(icon) .. TJ.STC_w1(titleName .. L["："]) .. autoText, 1, 0.82, 0, true)
                    else
                        GameTooltip:AddLine(AddTexture(icon) .. TJ.STC_w1(titleName .. L["："]))
                        for i, text in ipairs(autoText) do
                            GameTooltip:AddLine(text, 1, 0.82, 0, true)
                        end
                    end
                end
            end
            GameTooltip:Show()
        end)
        TJ.OnLeaveDelay(bt)

        function bt:UpdateParent(parent)
            if parent ~= TJ.optionMainFrame then
                self:SetParent(parent)
            end
            self:ClearAllPoints()
            if parent == TJ.raidTargetMainFrame then
                self:SetWidth(100)
                self:SetText(L["一键安排"])
                self:SetPoint("RIGHT", parent.startButton, "LEFT", -40, 0)
            elseif parent == TJ.equipMainFrame then
                self:SetWidth(100)
                self:SetText(L["一键调队"])
                self:SetPoint("BOTTOMRIGHT", TJ.MainFrame, "BOTTOM", -70, 20)
            else
                self:SetWidth(100)
                self:SetText(L["一键安排"])
                self:SetPoint("RIGHT", TJ.sendButton, "LEFT", -20, 0)
            end
        end
    end

    -- 天赋按钮
    do
        local bt = TJ.CreateButton(TJ.raidMainFrame)
        bt:SetSize(100, 25)
        bt:SetPoint("LEFT", TJ.sendButton, "RIGHT", 20, 0)
        bt:SetText(L["更新天赋"])
        TJ.talentButton = bt
        bt:SetScript("OnClick", function(self)
            if self.isdoing then return end
            self.isdoing = true
            After(2, function() self.isdoing = nil end)
            TJ.PlaySound(1)
            TJ.GetTalentInfo(true)
        end)
        TJ.OnEnterDelay(bt, function(self)
            self:ShowRaidMember()
            self.isOnEnter = true
        end)
        TJ.OnLeaveDelay(bt, function(self)
            if self.raidMemberFrame then
                self.raidMemberFrame:Hide()
            end
            self.isOnEnter = nil
            GameTooltip:Hide()
        end)

        function bt:ShowRaidMember()
            if TJ.equipMainFrame:IsVisible() then return end

            if not self.raidMemberFrame then
                local mainFrame = CreateFrame("Frame", nil, self, "BackdropTemplate")
                mainFrame:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                mainFrame:SetBackdropColor(0, 0, 0, .9)
                mainFrame:SetBackdropBorderColor(1, 1, 1, .8)
                mainFrame:SetSize(405, 295)
                mainFrame:SetPoint("BOTTOM", self, "TOP", 0, 5)
                mainFrame:SetFrameLevel(150)
                mainFrame:Hide()
                mainFrame.buttons = {}
                self.raidMemberFrame = mainFrame

                local function CreateRaidButton(i)
                    local f = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
                    f:SetBackdrop({
                        bgFile = "Interface/ChatFrame/ChatFrameBackground",
                        edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                        edgeSize = 1,
                    })
                    f:SetBackdropColor(0, 0, 0, .2)
                    f:SetBackdropBorderColor(1, 1, 1, .2)
                    f:SetSize(90, 22)
                    if i == 1 then
                        f:SetPoint("TOPLEFT", 15, -25)

                        local text = f:CreateFontString()
                        text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                        text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                        text:SetText(1)
                        text:SetTextColor(.5, .5, .5)
                    elseif i == 21 then
                        f:SetPoint("TOPLEFT", mainFrame.buttons[5], "BOTTOMLEFT", 0, -30)

                        local text = f:CreateFontString()
                        text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                        text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                        text:SetText((i - 1) / 5 + 1)
                        text:SetTextColor(.5, .5, .5)
                    elseif (i - 1) % 5 == 0 then
                        f:SetPoint("TOPLEFT", mainFrame.buttons[i - 5], "TOPRIGHT", 5, 0)

                        local text = f:CreateFontString()
                        text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                        text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                        text:SetText((i - 1) / 5 + 1)
                        text:SetTextColor(.5, .5, .5)
                    else
                        f:SetPoint("TOPLEFT", mainFrame.buttons[i - 1], "BOTTOMLEFT", 0, -1)
                    end
                    tinsert(mainFrame.buttons, f)

                    local tex = f:CreateTexture()
                    tex:SetPoint("LEFT", 2, 0)
                    tex:SetSize(15, 15)
                    f.talent = tex

                    local text = f:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                    text:SetPoint("LEFT", f.talent, "RIGHT", 0, 0)
                    text:SetWidth(f:GetWidth() - f.talent:GetWidth() - 5)
                    text:SetJustifyH("LEFT")
                    text:SetWordWrap(false)
                    f.nameText = text

                    local tex = f:CreateTexture(nil, "OVERLAY")
                    tex:SetPoint("CENTER", f, "TOPLEFT", 2, -2)
                    tex:SetSize(10, 10)
                    f.icon = tex
                end

                for i = 1, 40 do
                    CreateRaidButton(i)
                end
            end

            local mainFrame = self.raidMemberFrame
            mainFrame:Show()
            for i = 1, 40 do
                local bt = mainFrame.buttons[i]
                bt.nameText:SetText("")
                bt.icon:SetTexture(nil)
                bt.talent:SetTexture(nil)
                bt.talent:SetAtlas(nil)
                bt.talent:SetTexCoord(0, 1, 0, 1)
            end

            for i, v in ipairs(TJ.raidRosterInfo) do
                local team = v.subgroup
                local num
                for ii = (team - 1) * 5 + 1, team * 5 do
                    local bt = mainFrame.buttons[ii]
                    local text = bt.nameText:GetText()
                    if not text or text == "" then
                        num = ii
                        break
                    end
                end
                local bt = mainFrame.buttons[num]
                local name = v.name
                local color = "ffFFFFFF"
                if v.class then
                    color = select(4, GetClassColor(v.class))
                end
                bt.nameText:SetText("|c" .. color .. name)
                if v.rank == 2 then
                    bt.icon:SetTexture("interface/groupframe/ui-group-leadericon")
                elseif v.role == "MAINTANK" then
                    bt.icon:SetTexture(132064)
                elseif v.role == "MAINASSIST" then
                    bt.icon:SetTexture(132063)
                elseif v.rank == 1 then
                    bt.icon:SetTexture("interface/groupframe/ui-group-assistanticon")
                end

                local talent = TuanJian.talentInfo[name]
                if talent then
                    bt.talent:SetTexture(TJ.talentIcon[v.class][talent])
                    bt.talent:SetTexCoord(unpack(TJ.iconTexCoord))
                else
                    if TJ.IsForever then
                        ns.SetForeverRoleTexture(bt.talent, v.combatRole)
                    elseif v.combatRole == "TANK" then
                        bt.talent:SetAtlas("ui-lfg-roleicon-tank")
                    elseif v.combatRole == "HEALER" then
                        bt.talent:SetAtlas("ui-lfg-roleicon-healer")
                    elseif v.combatRole == "DAMAGER" then
                        bt.talent:SetAtlas("ui-lfg-roleicon-dps")
                    end
                end
            end
        end

        function bt:UpdateParent(parent)
            self:Show()
            if parent ~= TJ.optionMainFrame then
                self:SetParent(parent)
            end
            self:ClearAllPoints()
            if parent == TJ.raidTargetMainFrame then
                self:SetPoint("LEFT", parent.startButton, "RIGHT", 20, 0)
            elseif parent == TJ.equipMainFrame then
                self:SetPoint("BOTTOMLEFT", TJ.MainFrame, "BOTTOM", 70, 20)
            else
                self:SetPoint("LEFT", TJ.sendButton, "RIGHT", 20, 0)
            end
        end
    end

    -- 读取天赋
    do
        local talentUpdateFrame = CreateFrame("Frame")
        local canInspect
        local num = 1
        local equipDelay = 0.2

        local function InspectFrameIsShow()
            return InspectFrame and InspectFrame:IsVisible()
        end

        function TJ.IsEquipParty()
            return IsInGroup() and not IsInRaid() and not IsInRaid(1)
        end

        local GetMemberItemInfo
        local nextPartyScan = 0
        function TJ.GetTalentInfo(OnClick)
            local party = TJ.IsEquipParty()
            if party and not OnClick then
                if not TJ.equipMainFrame:IsVisible() or TJ.talentButton.isUpdating or GetTime() < nextPartyScan then return end
            end
            if (party or IsInRaid(1)) and not InCombatLockdown()
            -- and not BGDEBUG
            then
                if OnClick then
                    TJ.talentButton:SetText(L["正在更新"])
                    if InspectFrame then
                        HideUIPanel(InspectFrame)
                    end
                else
                    if InspectFrameIsShow() then return end
                end
                if party then
                    nextPartyScan = GetTime() + 15
                    TJ.ReadPlayerEquipment()
                end
                ClearInspectPlayer()
                local updateTime = 1.5
                local limit = party and GetNumSubgroupMembers() or 40
                local i, add
                if num == 1 then
                    i = 0
                    add = 1
                else
                    i = limit + 1
                    add = -1
                end
                num = (num + 1) % 2
                TJ.talentButton.isUpdating = true
                talentUpdateFrame:SetScript("OnUpdate", nil)
                talentUpdateFrame.t = updateTime
                talentUpdateFrame:SetScript("OnUpdate", function(self, t)
                    self.t = self.t + t
                    if self.t >= updateTime then
                        i = i + add
                        if InCombatLockdown() or InspectFrameIsShow() or i < 1 or i > limit or party ~= TJ.IsEquipParty() then
                            self:SetScript("OnUpdate", nil)
                            After(1, function()
                                TJ.talentButton.isUpdating = nil
                                TJ.talentButton:SetText(L["更新天赋"])
                            end)
                            return
                        else
                            local unit = (party and "party" or "raid") .. i
                            if UnitName(unit) and UnitIsConnected(unit) and (not party or CanInspect(unit)) then
                                if TJ.IsNewUI or CheckInteractDistance(unit, 1) then
                                    self.t = 0
                                    NotifyInspect(unit)
                                else
                                    self.t = updateTime
                                end
                            end
                        end
                    end
                end)
            end
        end

        local function UpdateEditTalent(lastUpdatePlayer)
            TJ.PairAllEdit(function(edit)
                if edit.player == lastUpdatePlayer then
                    local talent = TuanJian.talentInfo[lastUpdatePlayer]
                    edit.talent = talent
                    edit:SetText(AddTexture(TJ.talentIcon[edit.class][talent]) .. lastUpdatePlayer)
                end
            end)
            if TJ.PairAllEdit_Buff then
                TJ.PairAllEdit_Buff(function(edit)
                    if edit.player == lastUpdatePlayer then
                        local talent = TuanJian.talentInfo[lastUpdatePlayer]
                        edit.talent = talent
                        edit:SetText(AddTexture(TJ.talentIcon[edit.class][talent]) .. lastUpdatePlayer)
                    end
                end)
            end
            TJ.PairAllEdit_BoardPlayer(function(edit)
                if edit.player == lastUpdatePlayer then
                    local talent = TuanJian.talentInfo[lastUpdatePlayer]
                    edit.talent = talent
                    edit:SetText(AddTexture(TJ.talentIcon[edit.class][talent]) .. lastUpdatePlayer)
                end
            end)
        end

        local matchStr = ITEM_LEVEL:gsub("%%d", "(%%d+)")
        local function GetMOPLevel(unit, slot, level)
            if TJ.IsMOP then
                TuanJianTooltip:SetOwner(UIParent, "ANCHOR_NONE")
                TuanJianTooltip:ClearLines()
                TuanJianTooltip:SetInventoryItem(unit, slot)
                for i = 1, 5 do
                    local text = _G["TuanJianTooltipTextLeft" .. i]:GetText()
                    if text then
                        local level = tonumber(text:match(matchStr))
                        if level then
                            return level
                        end
                    end
                end
            end
            return level
        end

        local slots = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
        local function GetAllLink(unit, name)
            local itemCount = 0
            for _, slot in ipairs(slots) do
                local icon = GetInventoryItemTexture(unit, slot)
                itemCount = itemCount + (icon and 1 or 0)
            end
            local links = {}
            for _, slot in ipairs(slots) do
                local link = GetInventoryItemLink(unit, slot)
                if link then
                    tinsert(links, { slot = slot, link = link })
                end
            end
            if itemCount == #links then
                local items = {}
                for _, v in ipairs(links) do
                    local slot = v.slot
                    local link = v.link
                    local _, _, quality, level = GetItemInfo(link)
                    level = GetMOPLevel(unit, slot, level)
                    if level == nil then return end
                    items[slot] = {
                        link = link,
                        itemID = ns.GetItemID(link),
                        level = level,
                        quality = quality,
                    }
                end
                TuanJian.itemInfo[name] = items
                return true
            end
        end
        local function DoCallbacks(callbacks, name)
            for _, callback in pairs(callbacks) do
                callback(name)
            end
        end
        GetMemberItemInfo = function(name, unit, guid, callbacks)
            if not (name and guid and UnitGUID(unit) == guid) then return end
            if GetAllLink(unit, name) then
                DoCallbacks(callbacks, name)
            else
                After(equipDelay, function()
                    if UnitGUID(unit) == guid then
                        if GetAllLink(unit, name) then
                            DoCallbacks(callbacks, name)
                        else
                            After(equipDelay, function()
                                if UnitGUID(unit) == guid then
                                    if GetAllLink(unit, name) then
                                        DoCallbacks(callbacks, name)
                                    end
                                end
                            end)
                        end
                    end
                end)
            end
        end

        function TJ.ReadPlayerEquipment()
            GetMemberItemInfo(TJ.GN("player"), "player", UnitGUID("player"), { TJ.UpdateEquipFrame })
        end

        local function UpdateTargetCombatRole(unit, guid, name, talent)
            if not (TuanJian.options.autoSetRaidCombatRole == 1 and TJ.ImLeader) then return end
            if InCombatLockdown() or not UnitIsConnected(unit) then return end
            local roles = TJ.talentToCombatRole[select(2, UnitClass(unit))]
            local spec = roles and roles[talent]
            -- 熊德和猫德共用野性天赋时无法确定职责，保留团员当前的选择。
            if not spec or not spec.role then
                pendingCombatRoles[guid] = nil
                return
            end
            local currentRole = UnitGroupRolesAssigned(unit)
            if TJ.IsSecret(currentRole) or not currentRole then return end
            if currentRole == spec.role then
                pendingCombatRoles[guid] = nil
                return
            end
            local pending = pendingCombatRoles[guid]
            if pending and pending.from == currentRole and pending.to == spec.role then return end
            pendingCombatRoles[guid] = { from = currentRole, to = spec.role }
            UnitSetRole(unit, spec.role)
            ns.SendSystemMessage(format(L["已把%s的战斗职责修改为正确的职责。"], SetClassCFF(name)))
        end
        local function CheckOtherTalent(name, ii, inspect, talentGroup)
            if select(2, UnitClass(name)) == "DEATHKNIGHT" and ii == 1 then -- DPS血DK
                ii = 4
                -- 如果学了大墓地就是DKT，没学就是DPSDK
                for i = 1, 31 do
                    local name, iconTexture, tier, column, rank, maxRank = GetTalentInfo(1, i, inspect, nil, talentGroup)
                    if name and tier == 9 and column == 1 and maxRank > 0 and rank > 0 then
                        ii = 1
                        break
                    end
                end
            elseif select(2, UnitClass(name)) == "PALADIN" and ii == 3 then -- 检查惩戒骑是大牺牲还是光掌
                for i = 1, 31 do
                    local name, iconTexture, tier, column, rank, maxRank = GetTalentInfo(2, i, inspect, nil, talentGroup)
                    if name and tier == 3 and column == 1 and maxRank > 0 and rank > 0 then
                        ii = 4
                        break
                    end
                end
            elseif select(2, UnitClass(name)) == "WARRIOR" and ii == 1 then -- 复仇战
                -- 如果学了强化复仇，就是复仇战
                for i = 1, 31 do
                    local name, iconTexture, tier, column, rank, maxRank = GetTalentInfo(3, i, inspect, nil, talentGroup)
                    if name and tier == 3 and column == 2 and maxRank > 0 and rank > 0 then
                        ii = 3
                        break
                    end
                end
            end
            return ii
        end

        function TJ.SaveTalentTree(name, guid, unit, inspect)
            local talents = {}
            local trees = {}
            local talentGroup = GetActiveTalentGroup(inspect)
            for tab = 1, 3 do
                trees[tab] = select(5, GetTalentTabInfo(tab, inspect, nil, talentGroup)) or 0
                for index = 1, 31 do
                    local talentName, _, _, _, rank, maxRank = GetTalentInfo(tab, index, inspect, nil, talentGroup)
                    if talentName and rank and rank > 0 then
                        talents[talentName] = {
                            rank = rank,
                            maxRank = maxRank or 0,
                        }
                    end
                end
            end
            TuanJian.talentTreeInfo[name] = {
                guid = guid,
                class = select(2, UnitClass(unit)),
                updateTime = time(),
                trees = trees,
                talents = talents,
            }
        end
        local function GetClassicTalent(unit, inspect)
            local talentGroup = GetActiveTalentGroup and GetActiveTalentGroup(inspect)
            local best, maxPoints = nil, 0
            for tab = 1, 3 do
                local _, _, third, _, fifth = GetTalentTabInfo(tab, inspect, nil, talentGroup)
                local points = type(fifth) == "number" and fifth or type(third) == "number" and third
                if points and points > 0 and points >= maxPoints then
                    best, maxPoints = tab, points
                end
            end
            if best and TJ.IsWLK then
                return CheckOtherTalent(unit, best, inspect, talentGroup)
            end
            return best
        end

        local function GetForeverTalent(configID, unit)
            if not configID then return end
            local configInfo = C_Traits.GetConfigInfo(configID)
            local treeID = configInfo and configInfo.treeIDs and configInfo.treeIDs[1]
            if not treeID then return end
            if select(2, UnitClass(unit)) == "PALADIN" then
                -- 学了圣光誓约的奶骑可能在防护系投入更多点数。
                for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
                    local node = C_Traits.GetNodeInfo(configID, nodeID)
                    if node then
                        for _, entryID in ipairs(node.entryIDsWithCommittedRanks) do
                            local entry = C_Traits.GetEntryInfo(configID, entryID)
                            local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                            if definition and definition.spellID == 1328548 then return 1 end
                        end
                    end
                end
            end
            local displayInfos = C_Traits.GetGroupDisplayInfoByTreeID(treeID)
            if not displayInfos or #displayInfos ~= 3 then return end
            local groupIDs = {}
            for i, info in ipairs(displayInfos) do
                groupIDs[i] = info.groupID
            end
            local groupInfos = C_Traits.GetGroupCurrencyInfo(configID, groupIDs)
            if not groupInfos then return end
            local pointsByGroup = {}
            for _, info in ipairs(groupInfos) do
                local currency = info.currencyInfos and info.currencyInfos[1]
                local spent = currency and currency.spent
                if TJ.IsSecret(info.traitNodeGroupID) or TJ.IsSecret(spent) then return end
                if info.traitNodeGroupID and type(spent) == "number" then
                    pointsByGroup[info.traitNodeGroupID] = spent
                end
            end
            local maxPoints, specIndex = 0, nil
            -- 按暴雪天赋页的显示顺序对应三系，通过 groupID 匹配点数。
            for i, groupID in ipairs(groupIDs) do
                local points = pointsByGroup[groupID] or 0
                if points > 0 and points >= maxPoints then
                    maxPoints, specIndex = points, i
                end
            end
            return specIndex
        end

        function TJ.GetPlayerTalentIndex()
            if TJ.IsForever then
                local group = C_SpecializationInfo.GetActiveSpecGroup()
                local configID = group and C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
                return GetForeverTalent(configID, "player")
            elseif TJ.verLess3 then
                return GetClassicTalent("player", false)
            else
                local getSpec = C_SpecializationInfo and C_SpecializationInfo.GetSpecialization or GetSpecialization or GetPrimaryTalentTree
                local index = getSpec and getSpec()
                if index and index >= 1 and index <= 4 then return index end
            end
        end

        local tbl = {}
        TJ.RegisterEvent("INSPECT_READY", function(self, event, guid)
            if InCombatLockdown() or not canInspect then return end
            local unit, name
            local party = TJ.IsEquipParty()
            if party then
                for i = 1, GetNumSubgroupMembers() do
                    local candidate = "party" .. i
                    if UnitGUID(candidate) == guid then
                        unit, name = candidate, TJ.GN(candidate)
                        break
                    end
                end
            elseif IsInRaid(1) then
                local member = TJ.raidRosterGUID[guid]
                if member then
                    unit, name = "raid" .. member.i, member.name
                end
            end
            if not name or UnitGUID(unit) ~= guid then return end
            local _time = time()
            if tbl[name] and _time - tbl[name] <= 1 then return end
            tbl[name] = _time
            local specIndex
            if TJ.IsForever then
                -- 查看配置在 INSPECT_READY 后更新；读取失败时不覆盖已有天赋。
                local ok, index = pcall(GetForeverTalent, Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID, unit)
                if ok then specIndex = index end
            elseif TJ.verLess3 then
                specIndex = GetClassicTalent(unit, true)
                if TJ.IsWLK then
                    TJ.SaveTalentTree(name, guid, unit, true)
                end
            elseif TJ.IsMOP then
                local specID = GetInspectSpecialization(unit)
                if specID and specID ~= 0 then
                    local classID = select(3, UnitClass(unit))
                    for i = 1, C_SpecializationInfo.GetNumSpecializationsForClassID(classID) do
                        if GetSpecializationInfoForClassID(classID, i) == specID then
                            specIndex = i
                            break
                        end
                    end
                end
            end
            if specIndex then
                TuanJian.talentInfo[name] = specIndex
            end
            if party then
                GetMemberItemInfo(name, unit, guid, { TJ.UpdateEquipFrame })
                if specIndex then TJ.UpdateEquipFrame(name) end
                return
            end
            GetMemberItemInfo(name, unit, guid, { TJ.UpdateEquipFrame, TJ.UpdateRaidMemberFrame })
            if not specIndex then return end
            UpdateEditTalent(name, specIndex)
            if TJ.dispelPage and TJ.dispelPage:IsVisible() then TJ.dispelPage.Refresh() end
            UpdateTargetCombatRole(unit, guid, name, specIndex)
            if TJ.talentButton.isOnEnter then
                TJ.talentButton:ShowRaidMember()
            end
            TJ.UpdateSpecialEdit()
            TJ.UpdateMapIcon()
            TJ.UpdateEditIcon_RaidTarget()
            if TJ.UpdateRaidDamageBuffFrame then
                TJ.UpdateRaidDamageBuffFrame()
            end
        end)

        local updateFrame = CreateFrame("Frame")
        TJ.RegisterEvent("ROLE_CHANGED_INFORM", function(self, event, targetName)
            if TJ.talentButton.isUpdating then return end
            if BGDEBUG then return end
            updateFrame.t = 0
            updateFrame:SetScript("OnUpdate", function(self, t)
                self.t = self.t + t
                if self.t >= 2 then
                    if not InspectFrameIsShow() and UnitIsConnected(targetName) then
                        NotifyInspect(targetName)
                    end
                    self:SetScript("OnUpdate", nil)
                end
            end)
        end)

        TJ.Init2(function()
            if IsAddOnLoaded("MRT") then
                C_Timer.NewTicker(65, function()
                    if not InCombatLockdown() and not InspectFrameIsShow() then
                        NotifyInspect("player")
                    end
                end)
            else
                C_Timer.NewTicker(65, function()
                    TJ.GetTalentInfo()
                end)
            end
            After(5, TJ.GetTalentInfo)
        end)

        hooksecurefunc("NotifyInspect", function(unit)
            canInspect = true
        end)
        hooksecurefunc("ClearInspectPlayer", function()
            canInspect = false
        end)
    end

    -- 悬浮框
    do
        local frameName = "TJ.MainIcon"
        local f = CreateFrame("Frame", frameName, UIParent, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(0, 0, 0, 0)
        f:SetBackdropBorderColor(0, 0, 0, 0)
        f:SetSize(100, 22)
        f:SetFrameStrata(TuanJian.options.mainIconFrameLevel)
        f:SetScale(TuanJian.options.mainIconScale)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetToplevel(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f.homepoin = { "TOP", "TOP", 0, -25 }
        local savedPoint = TuanJian.point[frameName]
        if savedPoint then
            f:SetPoint(savedPoint[1], UIParent, savedPoint[2], savedPoint[3], savedPoint[4])
        else
            f:SetPoint(f.homepoin[1], UIParent, f.homepoin[2], f.homepoin[3], f.homepoin[4])
        end
        f:SetShown(TuanJian.options.mainIcon == 1)
        TJ.MainIcon = f

        f:SetScript("OnDragStart", function(self)
            self:StartMoving()
            self.isMoving = true
        end)
        f:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local point, _, relativePoint, x, y = self:GetPoint(1)
            TuanJian.point[frameName] = { point, relativePoint, x, y }
            self.isMoving = false
            self.wasDragged = true
            After(0, function()
                self.wasDragged = false
            end)
        end)
        f:SetScript("OnMouseUp", function(self, button)
            if self.isMoving or self.wasDragged then return end
            if button == "LeftButton" then
                TJ.MainFrame:SetShown(not TJ.MainFrame:IsVisible())
            elseif button == "RightButton" then
                TJ.MainFrame:Show()
                TJ.ClickTabButton(TJ.optionMainFrameTabNum)
            end
            TJ.PlaySound(1)
        end)

        local icon = f:CreateTexture()
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT")
        icon:SetTexture(ns.Interface .. "Media\\icon\\icon.png")

        local t = f:CreateFontString()
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetPoint("LEFT", icon, "RIGHT", 0, -1)
        t:SetTextColor(0, .75, 1)
        t:SetText(AddonName)
        function f:UpdateNameVisibility()
            local showName = TuanJian.options.mainIconShowName ~= 0
            t:SetShown(showName)
            self:SetWidth(icon:GetWidth() + (showName and t:GetStringWidth() or 0))
        end
        f:UpdateNameVisibility()
    end
end)

-- 团队成员
do
    TJ.raidRosterInfo = {}
    TJ.raidRosterName = {}
    TJ.raidRosterGUID = {}
    TJ.ImLeader = nil
    local updateFrame = CreateFrame("Frame")
    function TJ.UpdateRaidRosterInfo()
        wipe(TJ.raidRosterInfo)
        wipe(TJ.raidRosterName)
        wipe(TJ.raidRosterGUID)
        TJ.ImLeader = nil
        if IsInRaid(1) then
            for i = 1, GetNumGroupMembers(1) do
                local name, rank, subgroup, level, class2, class, zone, online, isDead, role, isML, combatRole =
                    GetRaidRosterInfo(i)
                if name then
                    local guid = UnitGUID("raid" .. i)
                    local v = {
                        name = name,
                        rank = rank,
                        subgroup = subgroup,
                        level = level,
                        class2 = class2,
                        class = class,
                        zone = zone,
                        online = online,
                        isDead = isDead,
                        role = role,
                        isML = isML,
                        combatRole = combatRole,
                        guid = guid,
                        petUnit = "raidpet" .. i,
                    }
                    tinsert(TJ.raidRosterInfo, v)
                    TJ.raidRosterName[name] = i
                    if name == TJ.myName and rank == 2 then
                        TJ.ImLeader = true
                    end
                    if guid then
                        TJ.raidRosterGUID[guid] = {
                            name = name,
                            class = class,
                            i = i,
                        }
                    end
                end
            end
            if not TJ.raidTargetMainFrame.startButton:IsEnabled() then
                TJ.raidTargetMainFrame.startButton:Enable()
            end
        else
            if TJ.raidTargetMainFrame.startButton:IsEnabled() then
                TJ.raidTargetMainFrame.startButton:Disable()
            end

            if TJ.IsEquipParty() or not IsInGroup() then
                local members = {}
                for i = 0, GetNumSubgroupMembers() do
                    local name = TJ.GN(i == 0 and "player" or "party" .. i)
                    if name then members[name] = true end
                end
                for _, cache in ipairs({ TuanJian.talentInfo, TuanJian.itemInfo, TuanJian.talentTreeInfo }) do
                    for name in pairs(cache) do
                        if not members[name] then cache[name] = nil end
                    end
                end
            else
                wipe(TuanJian.talentInfo)
                wipe(TuanJian.itemInfo)
                if TuanJian.talentTreeInfo then wipe(TuanJian.talentTreeInfo) end
            end
            TJ.ClearRaidTarget(true)
            if TuanJian.options.autoClear_leaveRaid == 1 then
                TJ.ClearQuest()
                TJ.ClearMap()
                TJ.ClearBoard()
                if TJ.ClearTJ then
                    TJ.ClearTJ()
                end
                if TJ.ClearSS then
                    TJ.ClearSS()
                end
                if TJ.dispelPage then TJ.dispelPage.Reset() end
                if TJ.ClearDPS then
                    TJ.ClearDPS()
                end
                if TJ.ClearBuff then
                    TJ.ClearBuff()
                end
                if TJ.ClearGJ then
                    TJ.ClearGJ()
                end
            end
        end
        for guid in pairs(pendingCombatRoles) do
            if not TJ.ImLeader or not TJ.raidRosterGUID[guid] then
                pendingCombatRoles[guid] = nil
            end
        end
        updateFrame.t = 0
        updateFrame:SetScript("OnUpdate", function(self, t)
            self.t = self.t + t
            if self.t >= .5 then
                self:SetScript("OnUpdate", nil)
                TJ.UpdateEditIcon()
                if TJ.UpdateEditIcon_Buff then
                    TJ.UpdateEditIcon_Buff()
                end
                if TJ.dispelPage and TJ.dispelPage:IsVisible() then TJ.dispelPage.Refresh() end
                TJ.UpdateEditIcon_Board()
                TJ.UpdateEditIcon_RaidTarget()
                TJ.UpdateSpecialEdit()
                TJ.UpdateMapIcon()
                TJ.UpdateMapAddon()
                TJ.UpdateRaidMemberFrame()
            end
        end)
    end

    TJ.Init2(function()
        After(1, TJ.UpdateRaidRosterInfo)
    end)
    TJ.RegisterEvent("GROUP_ROSTER_UPDATE", function(self, event, ...)
        After(0.5, function()
            TJ.UpdateRaidRosterInfo()
        end)
    end)
end

-- 插件命令
do
    SlashCmdList["TUANJIAN"] = function()
        TJ.MainFrame:SetShown(not TJ.MainFrame:IsVisible())
    end
    SLASH_TUANJIAN1 = "/tuanjian"
    SLASH_TUANJIAN2 = "/tj"

    SlashCmdList["TUANJIANDPS"] = function()
        TJ.StartSendDPSTips()
    end
    SLASH_TUANJIANDPS1 = "/tjdps"
    SLASH_TUANJIANDPS2 = "/tuanjiandps"
end

-- 鼠标提示工具美化
TJ.Init2(function()
    local color
    if IsAddOnLoaded("NDui") then
        color = { 0, 0, 0, 0.6 }
    elseif IsAddOnLoaded("ElvUI") then
        color = { .05, .05, .05, 0.6 }
    end
    if IsAddOnLoaded("NDui") or IsAddOnLoaded("ElvUI") then
        if TuanJianTooltip2.NineSlice then TuanJianTooltip2.NineSlice:SetAlpha(0) end
        if TuanJianTooltip2.SetBackdrop then TuanJianTooltip2:SetBackdrop(nil) end

        local f = CreateFrame("Frame", nil, TuanJianTooltip2, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(unpack(color))
        f:SetBackdropBorderColor(0, 0, 0, 1)
        f:SetAllPoints()
        f:SetFrameLevel(f:GetParent():GetFrameLevel())
    end
end)

TJ.Init2(function()
    if not IsAddOnLoaded("TuanJianPlus") then return end
    StaticPopupDialogs["TUANJIANPLUS_DISABLE_TUANJIAN_"] = {
        text = L["你同时安装了：\n|cff00ff00TuanJianPlus|r和|cffffff00TuanJian|r插件。\n\n请禁用TuanJianPlus插件！"],
        button1 = L["禁用TuanJianPlus插件"],
        OnAccept = function()
            DisableAddOn("TuanJianPlus")
            ReloadUI()
        end,
        whileDead = true,
        showAlert = true,
    }
    StaticPopup_Show("TUANJIANPLUS_DISABLE_TUANJIAN_")
end)
