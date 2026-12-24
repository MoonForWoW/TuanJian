local AddonName, ns = ...

local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)

if not (TJ.IsWLK or TJ.IsMOP or TJ.IsForever) then return end

local Menu = ns.Menu
local L = ns.L

local Size = ns.Size
local RGB = ns.RGB
local AddTexture = ns.AddTexture
local SendSystemMessage = ns.SendSystemMessage

local pt = print
local After = C_Timer.After
local BG = TJ

local GetAddOnMetadata = GetAddOnMetadata or C_AddOns.GetAddOnMetadata
local IsAddOnLoaded = IsAddOnLoaded or C_AddOns.IsAddOnLoaded

local logo = AddonName .. ': '
local buffTbl
local EXPIRE_TIME = 60 * 3
local foreverFoodName
local soulstoneIDs = { [20707] = true, [20762] = true, [20763] = true, [20764] = true, [20765] = true }

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function ForeverPauseReason()
    if InCombatLockdown() then return L["战斗中暂停"] end
    if IsEncounterInProgress and IsEncounterInProgress() then return L["遭遇战中暂停"] end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, restricted = pcall(C_Secrets.ShouldAurasBeSecret)
        if not ok or IsSecret(restricted) or restricted then return L["光环读取受限"] end
    end
end

-- nil表示不可查询；未知光环不能被当作缺失，时间受限时仅确认存在。
-- 调用方在整批扫描前检查暂停状态。每个成员独占一个可复用的扫描表。
local function ScanForeverAuras(unit, now, result, elixirIDs)
    local connected = UnitIsConnected(unit)
    if IsSecret(connected) or not connected then return end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    wipe(result.spells)
    result.complete, result.opaque, result.unknownName = false, nil, nil
    result.soulstoneExpiration, result.elixirState = nil, nil
    for index = 1, 255 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, "HELPFUL")
        if not ok or IsSecret(aura) then return end
        if not aura then
            result.complete = not result.opaque
            break
        end
        local spellID = aura.spellId
        if IsSecret(spellID) or type(spellID) ~= "number" then
            result.opaque = true
        else
            local duration, expiration = aura.duration, aura.expirationTime
            if soulstoneIDs[spellID] and not IsSecret(expiration) and type(expiration) == "number" and expiration > 0 then
                result.soulstoneExpiration = expiration
            end
            local state = "present"
            if IsSecret(duration) or IsSecret(expiration) then
                state = "timeUnknown"
            elseif duration == 0 or expiration == 0 then
                state = "present"
            elseif type(duration) ~= "number" or type(expiration) ~= "number" then
                state = "timeUnknown"
            elseif expiration - now < EXPIRE_TIME then
                state = "expiring"
            end
            local name = aura.name
            if IsSecret(name) then
                result.unknownName = true
            elseif name and name == foreverFoodName then
                -- 同名食物光环统一按代表光环统计。
                spellID = 19705
            end
            local old = result.spells[spellID]
            if not old or old == "expiring" or state == "present" then result.spells[spellID] = state end
            -- 保留各药剂明细供鼠标提示使用，统计时直接读取优先级最高的状态。
            if elixirIDs and elixirIDs[spellID] then
                local best = result.elixirState
                if not best or best == "expiring" or state == "present" then result.elixirState = state end
            end
        end
    end
    return result
end

-- 每轮按规则记录受限的法术，已读到的光环仍以实际状态为准。
local function HasRestrictedAura(scan, info, cache)
    if not (C_Secrets and C_Secrets.ShouldSpellAuraBeSecret) then return false end
    local ids = cache[info]
    if ids == nil then
        ids = false
        for spellID in pairs(info.id) do
            local ok, restricted = pcall(C_Secrets.ShouldSpellAuraBeSecret, spellID)
            if not ok or IsSecret(restricted) or restricted then
                ids = ids or {}
                ids[#ids + 1] = spellID
            end
        end
        cache[info] = ids
    end
    if ids then
        for _, id in ipairs(ids) do
            if not scan.spells[id] then return true end
        end
    end
    return false
end

local function GetForeverBuffState(scan, info, cache)
    if not scan then return "unknown" end
    local expiring, timeUnknown
    if info.monitorKey == "elixir" then
        local state = scan.elixirState
        if state == "present" or state == "timeUnknown" then return state end
        expiring = state == "expiring"
    else
        for spellID in pairs(info.id) do
            local state = scan.spells[spellID]
            if state == "present" or (info.ignoreExpiration and state) then return "present" end
            if state == "timeUnknown" then timeUnknown = true end
            if state == "expiring" then expiring = true end
        end
    end
    if timeUnknown then return "timeUnknown" end
    if not scan.complete or (info.matchConsumableName and scan.unknownName)
        or HasRestrictedAura(scan, info, cache) then return "unknown" end
    return expiring and "expiring" or "missing"
end

if TJ.IsForever then
    buffTbl = {
        { id = { [25898] = true, [20217] = true }, displayID = 25898, class = { "PALADIN" }, monitor = true, tipKey = L["王者"], },
        { id = { [19740] = true, [19834] = true, [19835] = true, [19836] = true, [19837] = true, [19838] = true, [25291] = true, [25782] = true, [25916] = true }, displayID = 25916, class = { "PALADIN" }, monitor = true, monitorFilter = "physical", tipKey = L["力量"], },
        { id = { [19742] = true, [19850] = true, [19852] = true, [19853] = true, [19854] = true, [25290] = true, [25894] = true, [25918] = true }, displayID = 25918, class = { "PALADIN" }, monitor = true, monitorFilter = "wisdom", tipKey = L["智慧 回蓝"], shortName = L["智慧"], },
        { id = { [976] = true, [10957] = true, [10958] = true, [27683] = true }, displayID = 27683, class = { "PRIEST" }, monitor = true, tipKey = L["暗抗"], },
        { id = { [1243] = true, [1244] = true, [1245] = true, [2791] = true, [10937] = true, [10938] = true, [21562] = true, [21564] = true }, displayID = 21564, class = { "PRIEST" }, monitor = true, tipKey = L["耐力"], },
        { id = { [14752] = true, [14818] = true, [14819] = true, [27841] = true, [27681] = true }, displayID = 27681, class = { "PRIEST" }, monitor = true, monitorFilter = "foreverSpirit", tipKey = L["精神"], },
        { id = { [1126] = true, [5232] = true, [6756] = true, [5234] = true, [8907] = true, [9884] = true, [9885] = true, [21849] = true, [21850] = true }, displayID = 21850, class = { "DRUID" }, monitor = true, tipKey = L["爪子"], },
        { id = { [1459] = true, [1460] = true, [1461] = true, [10156] = true, [10157] = true, [23028] = true }, displayID = 23028, class = { "MAGE" }, monitor = true, monitorFilter = "mana", tipKey = L["智力"], },
    }
elseif TJ.IsWLK then
    buffTbl = {
        { id = { [25899] = true, [20911] = true }, displayID = 25899, class = { "PALADIN" }, Pally = "4444444444", tipKey = L["庇护"], monitor = true, }, -- 庇护
        { id = { [48934] = true, [48932] = true }, displayID = 48934, class = { "PALADIN" }, Pally = "22n222n222", tipKey = L["力量"], monitor = true, monitorFilter = "physical", monitorPet = true, }, -- 力量
        { id = { [25898] = true, [20217] = true }, displayID = 25898, class = { "PALADIN" }, Pally = "3333333333", tipKey = L["王者"], monitor = true, monitorPet = true, }, -- 王者
        { id = { [48938] = true, [48936] = true }, displayID = 48938, class = { "PALADIN" }, Pally = "nn1111111n", tipKey = L["智慧 回蓝"], shortName = L["智慧"], monitor = true, monitorFilter = "wisdom", }, -- 智慧
        { id = { [48170] = true, [48169] = true }, displayID = 48170, class = { "PRIEST" }, tipKey = L["暗抗"], monitor = true, monitorOrder = 7.5, }, -- 暗抗
        { id = { [48162] = true, [48161] = true }, displayID = 48162, class = { "PRIEST" }, tipKey = L["耐力"], monitor = true, monitorPet = true, }, -- 耐力
        { id = { [48074] = true, [48073] = true }, displayID = 48074, class = { "PRIEST" }, tipKey = L["精神"], monitor = true, monitorFilter = "caster", }, -- 精神
        { id = { [48470] = true, [48469] = true }, displayID = 48470, class = { "DRUID" }, tipKey = L["爪子"], monitor = true, monitorPet = true, }, -- 爪子
        { id = { [43002] = true, [42995] = true, [61024] = true, [61316] = true }, displayID = 43002, class = { "MAGE" }, tipKey = L["智力"], monitor = true, monitorFilter = "mana", }, -- 智力
        { id = { [58659] = true }, displayID = 58659, class = { "MAGE" }, tipKey = L["大餐 桌子 吃喝"], }, -- 桌子
        { id = { [43015] = true }, displayID = 43015, auraID = { [57399] = true }, monitorDisplayID = 57399, auraName = L["进食充分"], class = nil, isItem = true, tipKey = L["鱼"], shortName = L["食物"], monitor = true, noBroadcast = true, noWhisper = true, whisperMissing = true, }, -- 放鱼
    }
elseif TJ.IsMOP then
    buffTbl = {
        { key = "stamina", id = { [90364] = true, [21562] = true, [109773] = true, [469] = true }, displayID = 21562, class = { "PRIEST", "WARRIOR", "WARLOCK", "HUNTER" }, tipKey = L["耐力"], monitor = true, providers = { { class = "PRIEST" }, { class = "WARRIOR" }, { class = "WARLOCK" }, { class = "HUNTER", talents = { 1 } } }, },
        { key = "stats", id = { [1126] = true, [115921] = true, [90363] = true, [20217] = true, [117666] = true, [117667] = true }, displayID = 1126, class = { "DRUID", "PALADIN", "MONK", "HUNTER" }, tipKey = L["属性"], monitor = true, providers = { { class = "DRUID" }, { class = "PALADIN" }, { class = "MONK" }, { class = "HUNTER", talents = { 1 } } }, },
        { key = "mastery", id = { [93435] = true, [128997] = true, [19740] = true, [116956] = true, [127830] = true }, displayID = 19740, class = { "PALADIN", "SHAMAN", "HUNTER" }, tipKey = L["精通"], monitor = true, providers = { { class = "PALADIN" }, { class = "SHAMAN" }, { class = "HUNTER" } }, },
        { key = "critical_strike", id = { [17007] = true, [90309] = true, [126309] = true, [24604] = true, [1459] = true, [116781] = true, [24932] = true, [61316] = true, [24597] = true }, displayID = 116781, class = { "DRUID", "HUNTER", "MAGE", "MONK" }, tipKey = L["暴击"], monitor = true, providers = { { class = "DRUID", talents = { 2, 3 } }, { class = "HUNTER" }, { class = "MAGE" }, { class = "MONK", talents = { 3 } } }, },
        { key = "attack_power", id = { [57330] = true, [19506] = true, [6673] = true }, displayID = 57330, class = { "DEATHKNIGHT", "HUNTER", "WARRIOR" }, tipKey = L["攻击强度"], shortName = L["攻强"], monitor = true, monitorFilter = "physical", providers = { { class = "DEATHKNIGHT" }, { class = "HUNTER" }, { class = "WARRIOR" } }, },
        { key = "spell_power", id = { [1459] = true, [126309] = true, [77747] = true, [109773] = true, [61316] = true }, displayID = 1459, class = { "MAGE", "WARLOCK", "SHAMAN", "HUNTER" }, tipKey = L["法术强度"], shortName = L["法强"], monitor = true, monitorFilter = "caster", providers = { { class = "MAGE" }, { class = "WARLOCK" }, { class = "SHAMAN" }, { class = "HUNTER", talents = { 1 } } }, },
        { key = "food", id = { [87226] = true }, displayID = 87226, monitorDisplayID = 104273, auraName = L["进食充分"], class = nil, isItem = true, tipKey = L["大餐"], shortName = L["食物"], monitor = true, noBroadcast = true, noWhisper = true, whisperMissing = true, },
    }
end

function TJ.CreateBuffMonitorToggleButton()
    local monitorToggle
    if TJ.IsWLK or TJ.IsForever then
        monitorToggle = TJ.CreateButton(TJ.buffMainFrame)
        monitorToggle:SetPoint("TOPRIGHT", TJ.MainFrame, "TOPRIGHT", -20, -35)
        monitorToggle:SetSize(110, 25)
        monitorToggle.name = L['监控界面']
    else
        monitorToggle = TJ.CreateButton(TJ.optionMainFrame)
        monitorToggle:SetPoint("TOPRIGHT", TJ.optionMainFrame.optionFrame, "TOPRIGHT", -0, -10)
        monitorToggle:SetFrameLevel(8)
        monitorToggle:SetSize(120, 25)
        monitorToggle.name = L['BUFF监控']
    end
    monitorToggle:SetScript("OnClick", function(self)
        TJ.PlaySound(1)
        if TJ.SetBuffMonitorShown then
            TJ.SetBuffMonitorShown(TuanJian.Buff.monitor.show ~= 1)
        end
    end)
    monitorToggle:SetScript("OnEnter", function(self)
        if IsInRaid(1) then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM", 0, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
        GameTooltip:AddLine(L["你当前不在团队中，监控界面不会显示。"], 1, .2, .2, true)
        GameTooltip:Show()
    end)
    monitorToggle:SetScript("OnLeave", GameTooltip_Hide)
    function monitorToggle:Update()
        local text = TJ.IsWLK and L['监控界面'] or L['BUFF监控']
        if TuanJian.Buff.monitor.show == 1 then
            self:SetText(L["关闭%s"]:format(self.name))
        else
            self:SetText(L["打开%s"]:format(self.name))
        end
    end

    monitorToggle:Update()
    TJ.BuffMonitorToggleButton = monitorToggle
end

TJ.Init(function()
    TuanJian.Buff = TuanJian.Buff or {}
    TuanJian.Buff.edit = TuanJian.Buff.edit or {}
    TuanJian.Buff.monitor = TuanJian.Buff.monitor or {}
    for i, v in ipairs(buffTbl) do
        TuanJian.Buff.edit[i] = TuanJian.Buff.edit[i] or {}
    end
    TJ.Buff = {}

    TJ.CreateBuffMonitorToggleButton()
    if not (TJ.IsWLK or TJ.IsForever) then return end
    C_ChatInfo.RegisterAddonMessagePrefix("PLPWR")


    do
        local t = TJ.buffMainFrame:CreateFontString()
        t:SetPoint("TOPRIGHT", TJ.MainFrame, "TOPLEFT", 170, -40)
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetText(L["团队BUFF"])
        t:SetTextColor(1, 0.82, 0)
        TJ.Buff.topTitle = t

        After(0, function()
            local t = TJ.buffMainFrame:CreateFontString()
            t:SetPoint("BOTTOM", TJ.Buff[1].edit, "TOP", 0, 10)
            -- t:SetPoint("BOTTOMLEFT", TJ.Buff[1].edit, "TOPLEFT", 0, 5)
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetText(L["负责人"])
            t:SetTextColor(1, 0.82, 0)
        end)

        local bt = CreateFrame("Button", nil, TJ.buffMainFrame)
        bt:SetSize(18, 18)
        bt:SetPoint("BOTTOMRIGHT", TJ.MainFrame, "BOTTOMRIGHT", -20, 23)
        bt:SetNormalTexture("interface/raidframe/readycheck-notready")
        bt:SetHighlightTexture("interface/raidframe/readycheck-notready")
        bt:RegisterForClicks("AnyUp")
        bt:SetScript("OnClick", function(self)
            TJ.PlaySound(1)
            TJ.ClearBuff()
        end)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["重置"], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", GameTooltip_Hide)
    end

    local function CreateSpellFrame(ID, isItem)
        local f = CreateFrame("Frame", nil, TJ.buffMainFrame)
        if #TJ.Buff == 0 then
            f:SetPoint("TOPRIGHT", TJ.Buff.topTitle, "BOTTOMRIGHT", 0, -10)
        else
            f:SetPoint("TOPRIGHT", TJ.Buff[#TJ.Buff].title, "BOTTOMRIGHT", 0, -10)
        end
        f:SetSize(0, 20)
        f.ID = ID
        local t = f:CreateFontString()
        t:SetAllPoints()
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetJustifyH("RIGHT")
        t:SetWordWrap(false)
        tinsert(TJ.Buff, { title = f })
        f:SetScript("OnMouseDown", function(self)
            if IsShiftKeyDown() then
                TJ.PlaySound(1)
                TJ.InsertLink(self.link)
            end
        end)
        f:SetScript("OnEnter", function(self)
            if not self.ds then
                local tex = self:CreateTexture(nil, "BACKGROUND")
                tex:SetPoint("CENTER")
                tex:SetSize(t:GetWrappedWidth() + 3, 20)
                tex:SetColorTexture(1, 1, 1, 0.2)
                self.ds = tex
            end
            self.ds:Show()
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
            GameTooltip:ClearLines()
            if isItem then
                GameTooltip:SetItemByID(ID)
            else
                GameTooltip:SetSpellByID(ID)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            self.ds:Hide()
        end)
        if isItem then
            local item = Item:CreateFromItemID(ID)
            item:ContinueOnItemLoad(function()
                local icon = select(5, GetItemInfoInstant(ID))
                local link = select(2, GetItemInfo(ID))
                f.link = link
                t:SetText("|T" .. icon .. ":18:18|t" .. link)
                f:SetWidth(t:GetUnboundedStringWidth() + 10)
            end)
        else
            TJ.OnSpellLoad(ID, function()
                local icon = C_Spell.GetSpellTexture(ID)
                local link = C_Spell.GetSpellLink(ID)
                local name = C_Spell.GetSpellName(ID)
                if link and name then
                    link = link:gsub("|h%[.-%]|h", function()
                        return "|h[" .. name .. "]|h"
                    end)
                end
                f.link = link
                t:SetText("|T" .. icon .. ":18:18|t" .. link)
                f:SetWidth(t:GetUnboundedStringWidth() + 10)
            end)
        end

        return f
    end

    local function CreateEdit()
        local i = #TJ.Buff
        local edit = CreateFrame("EditBox", nil, TJ.Buff[i].title, TJ.editTemplate)
        TJ.SetEditStickyFocus(edit)
        edit:SetSize(130, 20)
        edit:SetAutoFocus(false)
        edit:SetPoint("LEFT", TJ.Buff[i].title, "RIGHT", 15, 0)
        edit.i = i
        edit.Pally = buffTbl[i].Pally
        edit.spell = TJ.Buff[i].title
        local db = TuanJian.Buff.edit[i]
        if db then
            local r, g, b = GetClassColor(db.class)
            edit:SetText(db and db.text or "")
            edit:SetTextColor(r, g, b)
            edit.player = db.player
            edit.class = db.class
            edit.role = db.role
            edit.combatRole = db.combatRole
            edit.talent = db.talent
        end
        TJ.Buff[i].edit = edit

        function edit:ClearAll()
            local i = self.i
            if self:GetText() ~= "" then
                self:SetText("")
            end
            self:SetTextColor(1, 1, 1)
            self.player = nil
            self.class = nil
            self.role = nil
            self.combatRole = nil
            self.talent = nil
            wipe(TuanJian.Buff.edit[i])
        end

        function edit:Save()
            local i = self.i
            TuanJian.Buff.edit[i].text = self:GetText()
            TuanJian.Buff.edit[i].player = self.player
            TuanJian.Buff.edit[i].class = self.class
            TuanJian.Buff.edit[i].role = self.role
            TuanJian.Buff.edit[i].combatRole = self.combatRole
            TuanJian.Buff.edit[i].talent = self.talent
        end

        edit:SetScript("OnTextChanged", function(self)
            if self:GetText() == "" then
                self:ClearAll()
            else
                self:Save()
            end
        end)
        edit:HookScript("OnEditFocusGained", function(self)
            TJ.lastfocus = self
            TJ.ListPlayer(self, buffTbl[i].class)
        end)
        edit:HookScript("OnEditFocusLost", function(self)
            if TJ.FramePlayerList then
                TJ.FramePlayerList:Hide()
            end
        end)
        edit:SetScript("OnMouseDown", function(self, enter)
            if enter == "RightButton" then
                self:SetEnabled(false)
                self:SetText("")
                self:ClearFocus()
                return
            end
        end)
        edit:SetScript("OnMouseUp", function(self, enter)
            self:SetEnabled(true)
        end)
    end

    for i, v in ipairs(buffTbl) do
        CreateSpellFrame(v.displayID, v.isItem)
        CreateEdit()
    end

    -- 通报
    function TJ.GetAllQuestText_Buff(OnEnter)
        local tbl = {}
        local playerTbl = {}
        local text = "{rt1}"
        TJ.PairAllEdit_Buff(function(edit)
            if edit:GetText() ~= "" then
                local spell = edit.spell
                if OnEnter then
                    local r, g, b = edit:GetTextColor()
                    local player = ns.RGB_16(edit:GetText(), r, g, b)
                    tinsert(tbl, { text .. spell.link .. L["："] .. player })
                else
                    tinsert(tbl, { text .. spell.link .. L["："] .. TJ.ClearCode(edit:GetText()) })
                end
                tinsert(playerTbl, {
                    player = TJ.ClearCode(edit:GetText()),
                    quest = spell.link,
                })
            end
        end)
        if not OnEnter then
            TJ.SendPally()
        end
        return tbl, playerTbl
    end

    -- 发送祝福通讯消息
    do
        function TJ.SendPally()
            if TuanJian.options.sendBuffPally == 1 and IsInRaid(1) and TJ.IsLeader() then
                TJ.PairAllEdit_Buff(function(edit)
                    if edit:GetText() ~= "" and edit.Pally then
                        local msg = format("PASSIGN %s@%s", TJ.ClearCode(edit:GetText()), edit.Pally)
                        ChatThrottleLib:SendAddonMessage("NORMAL", "PLPWR", msg, "RAID")
                    end
                end)
            end
        end

        TJ.Init2(function()
            if not TJ.IsWLK then return end
            if IsAddOnLoaded("PallyPower") then
                TJ.RegisterEvent("CHAT_MSG_ADDON", function(self, event, ...)
                    local prefix, msg, distType, _, sender = ...
                    if prefix == "PLPWR" and sender == TJ.myName and strfind(msg, "^PASSIGN") then
                        local _, _, name, assign = strfind(msg, "^PASSIGN (.*)@([0-9n]*)")
                        name = TJ.GSN(name)
                        if not PallyPower_Assignments[name] then
                            PallyPower_Assignments[name] = {}
                        end
                        if assign then
                            for i = 1, PALLYPOWER_MAXCLASSES do
                                local tmp = strsub(assign, i, i)
                                if tmp == "n" or tmp == "" then
                                    tmp = 0
                                end
                                PallyPower_Assignments[name][i] = tmp + 0
                            end
                        end
                        PallyPower:UpdateLayout()
                    end
                end)

                -- 禁用PallyPower插件自身的同步功能
                local PallyPower = LibStub("AceAddon-3.0"):GetAddon("PallyPower", "AceConsole-3.0", "AceEvent-3.0", "AceBucket-3.0", "AceTimer-3.0")
                if PallyPower then
                    PallyPower.SendMessage = function() end
                end
            end
        end)
    end

    -- 一键安排BUFF
    local function SetEditTextFormNum(v, i)
        -- 自动分配沿用WLK的顺序；无限服移除庇护、餐桌，并将王者放在力量前。
        if TJ.IsForever then
            if i == 1 or i >= 10 then return end
            if i == 3 then
                i = 1
            elseif i ~= 2 then
                i = i - 1
            end
        end
        if not TJ.Buff[i] then return end
        local edit = TJ.Buff[i].edit
        if edit:GetText() == "" then
            edit:SetText(TJ.GetIconAndName(v))
            edit:SetCursorPosition(0)
            local r, g, b = GetClassColor(v.class)
            edit:SetTextColor(r, g, b)
            edit.player = v.name
            edit.class = v.class
            edit.role = v.role
            edit.combatRole = v.combatRole
            edit.talent = TuanJian.talentInfo[v.name]
        end
    end
    local function AssignWrathBlessings()
        local tbl_fq = TJ.SortRaidRosterInfo({ "PALADIN" }, "tank", true)
        for i, v in ipairs(tbl_fq) do
            SetEditTextFormNum(v, 1)
        end
        local tbl_nq = TJ.SortRaidRosterInfo({ "PALADIN" }, "healer", true)
        local tbl_cjq = TJ.SortRaidRosterInfo({ "PALADIN" }, "dps", true)
        if #tbl_nq == 1 and #tbl_cjq >= 2 then
            local done = {}
            for _, v in ipairs(tbl_cjq) do
                for _, i in ipairs({ 2, 3 }) do
                    if not done[i] then
                        SetEditTextFormNum(v, i)
                        done[i] = true
                        break
                    end
                end
            end
            for i, v in ipairs(tbl_nq) do
                SetEditTextFormNum(v, 4)
            end
        elseif #tbl_nq == 0 then
            local done = {}
            for _, v in ipairs(tbl_cjq) do
                for _, i in ipairs({ 2, 3, 4 }) do
                    if not done[i] then
                        SetEditTextFormNum(v, i)
                        done[i] = true
                        break
                    end
                end
            end
        else
            local done = {}
            for _, v in ipairs(tbl_nq) do
                for _, i in ipairs({ 3, 4 }) do
                    if not done[i] then
                        SetEditTextFormNum(v, i)
                        done[i] = true
                        break
                    end
                end
            end
            for i, v in ipairs(tbl_cjq) do
                SetEditTextFormNum(v, 2)
            end
        end
    end

    function TJ.SetAutoChoose_Buff()
        TJ.PairAllEdit_Buff(function(edit)
            edit:ClearAll()
        end)

        if TJ.IsForever then
            local paladins = TJ.SortRaidRosterInfo({ "PALADIN" }, nil, true)
            if paladins[1] then
                SetEditTextFormNum(paladins[1], 3) -- ??
            end
            if paladins[2] then
                SetEditTextFormNum(paladins[2], 2)                -- ??
                SetEditTextFormNum(paladins[3] or paladins[2], 4) -- ??
            end
        else
            AssignWrathBlessings()
        end

        local tbl_am = TJ.SortRaidRosterInfo({ "PRIEST" }, "dps", true)
        local tbl_nm = TJ.SortRaidRosterInfo({ "PRIEST" }, "healer", true)
        if next(tbl_am) then
            for i, v in ipairs(tbl_am) do
                SetEditTextFormNum(v, 5)
            end
            if #tbl_nm >= 2 then
                local done = {}
                for _, v in ipairs(tbl_nm) do
                    for _, i in ipairs({ 6, 7 }) do
                        if not done[i] then
                            SetEditTextFormNum(v, i)
                            done[i] = true
                            break
                        end
                    end
                end
            else
                for _, v in ipairs(tbl_nm) do
                    SetEditTextFormNum(v, 6)
                    SetEditTextFormNum(v, 7)
                    break
                end
            end
        else
            if #tbl_nm >= 3 then
                local done = {}
                for _, v in ipairs(tbl_nm) do
                    for _, i in ipairs({ 5, 6, 7 }) do
                        if not done[i] then
                            SetEditTextFormNum(v, i)
                            done[i] = true
                            break
                        end
                    end
                end
            elseif #tbl_nm == 2 then
                for i, v in ipairs(tbl_nm) do
                    SetEditTextFormNum(v, 6)
                    SetEditTextFormNum(v, 7)
                    tremove(tbl_nm, i)
                    break
                end
                for i, v in ipairs(tbl_nm) do
                    SetEditTextFormNum(v, 5)
                end
            else
                for _, v in ipairs(tbl_nm) do
                    SetEditTextFormNum(v, 5)
                    SetEditTextFormNum(v, 6)
                    SetEditTextFormNum(v, 7)
                    break
                end
            end
        end

        local tbl_xd = TJ.SortRaidRosterInfo({ "DRUID" }, "healer", true)
        for _, v in pairs(CopyTable(TJ.SortRaidRosterInfo({ "DRUID", }, "dps", true))) do
            tinsert(tbl_xd, v)
        end
        for i, v in ipairs(tbl_xd) do
            SetEditTextFormNum(v, 8)
        end

        local tbl_fs = TJ.SortRaidRosterInfo({ "MAGE" }, "", true)
        if #tbl_fs == 1 then
            for i, v in ipairs(tbl_fs) do
                SetEditTextFormNum(v, 9)
                SetEditTextFormNum(v, 10)
            end
        elseif #tbl_fs >= 2 then
            local done = {}
            for _, v in ipairs(tbl_fs) do
                for _, i in ipairs({ 9, 10 }) do
                    if not done[i] then
                        SetEditTextFormNum(v, i)
                        done[i] = true
                        break
                    end
                end
            end
        end
    end

    function TJ.PairAllEdit_Buff(func)
        for i, v in ipairs(TJ.Buff) do
            func(v.edit)
        end
    end

    function TJ.UpdateEditIcon_Buff()
        if TJ.buffMainFrame:IsVisible() then
            for i, v in ipairs(TJ.raidRosterInfo) do
                TJ.PairAllEdit_Buff(function(edit)
                    if edit.player == v.name then
                        local text = TJ.GetIconAndName(v, edit.talent)
                        edit:SetText(text)
                        edit:Save()
                    end
                end)
            end
        end
    end

    function TJ.ClearBuff()
        TJ.PairAllEdit_Buff(function(edit)
            edit:ClearAll()
        end)
    end

    -- 发送提醒
    if not TJ.IsForever then
        local blackList = {
            "|H",
            "检测",
            "检查",
            "交易",
            "光环",
            "宝宝",
            "BB",
            '鱼肉筵席',
            --'',
            --'',
            --'',
        }

        local CD = 8
        local sended = {}
        local function SaveSended(player, buffID)
            local CD = CD
            if player == "" then
                CD = 60
            end
            sended[player .. buffID] = true
            After(CD, function()
                sended[player .. buffID] = nil
            end)
        end
        local function GetAura(unit, spellIDs)
            for i = 1, 60 do
                local name, icon, count, dispelType, duration, expirationTime, source,
                isStealable, nameplateShowPersonal, spellID = UnitBuff(unit, i)
                if not spellID then break end
                if spellIDs[spellID] then
                    return expirationTime - GetTime(), spellID
                end
            end
        end

        local fishFeastSpellID = 57426
        local link
        TJ.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(self, event, ...)
            if not (TuanJian.options.sendTips == 1 and TJ.IsLeader() and IsInRaid(1)) then return end
            local _, subevent, _, _, sourceName, _, _, _, _, _, _, spellID = ...
            if subevent ~= "SPELL_CAST_SUCCESS" or spellID ~= fishFeastSpellID or not sourceName then return end
            local name = TJ.GSN(sourceName)
            if not UnitInRaid(name) then return end
            if link then
                SendChatMessage(format(logo .. L["%s放鱼了%s，大家快吃！"], name, link), "RAID_WARNING")
            else
                Item:CreateFromItemID(43015):ContinueOnItemLoad(function()
                    link = select(2, GetItemInfo(43015))
                    SendChatMessage(format(logo .. L["%s放鱼了%s，大家快吃！"], name, link), "RAID_WARNING")
                end)
            end
        end)

        local f = CreateFrame("Frame")
        f:RegisterEvent("CHAT_MSG_RAID")
        f:RegisterEvent("CHAT_MSG_RAID_LEADER")
        f:SetScript("OnEvent", function(self, event, msg, playerName, ...)
            if not (TuanJian.options.sendTips == 1 and TJ.IsLeader() and IsInRaid(1)) then return end
            for i, text in ipairs(blackList) do
                if strfind(msg, text, 1, true) then
                    return
                end
            end
            playerName = TJ.GSN(playerName)
            -- 查找关键词是否匹配
            for i, v in pairs(buffTbl) do
                local fullText = v.tipKey
                for _, text in ipairs({ strsplit(" ", fullText) }) do
                    if text and strfind(msg, text) then
                        local buffMan = TJ.ClearCode(TJ.Buff[i].edit:GetText())
                        if buffMan ~= "" and UnitInRaid(buffMan) then
                            local num = TJ.raidRosterName[playerName]
                            if num then
                                local expirationTime, spellID
                                if not v.isItem then
                                    expirationTime, spellID = GetAura("raid" .. num, v.id)
                                end
                                local buff = spellID and C_Spell.GetSpellLink(spellID) or TJ.Buff[i].title.link
                                local buffID
                                if v.isItem then
                                    buffID = buff:match("item:(%d+):")
                                    if not sended[buffID] then
                                        local text = format(logo .. L["部分团员缺少%s"], buff)
                                        SendChatMessage(text, "WHISPER", nil, TJ.GFN(buffMan))
                                        SaveSended("", buffID)
                                    end
                                else
                                    buffID = buff:match("spell:(%d+):")
                                    if not sended[playerName .. buffID] then
                                        if not (expirationTime and expirationTime >= EXPIRE_TIME) then
                                            local team = TJ.GetRaidPoint()
                                            if team[playerName] then
                                                if expirationTime then
                                                    local text = format(logo .. L["%s%s的%s只剩%s分钟了"], team[playerName], playerName, buff, floor(expirationTime / 60) + 1)
                                                    SendChatMessage(text, "WHISPER", nil, TJ.GFN(buffMan))
                                                else
                                                    local text = format(logo .. L["%s%s缺少%s"], team[playerName], playerName, buff)
                                                    SendChatMessage(text, "WHISPER", nil, TJ.GFN(buffMan))
                                                end
                                                SaveSended(playerName, buffID)
                                            end
                                        end
                                    end
                                end
                            end
                            break
                        end
                    end
                end
            end
        end)
    end
end)

-- 团队BUFF常驻监控
TJ.Init(function()
    local CLICK_ALL_CD = 12
    local CLICK_CD = 8
    local BURST_POTION_RESET_DELAY = 60 * 2 -- 战斗后爆发药水重置时间
    local monitorSaved = TuanJian.Buff.monitor or {}
    if monitorSaved.layout ~= 2 and monitorSaved.layout ~= 3 then
        monitorSaved.layout = 1
    end
    local frameStrataOptions = {
        { value = "BACKGROUND", text = L["BACKGROUND"] },
        { value = "LOW", text = L["LOW"] },
        { value = "MEDIUM", text = L["MEDIUM"] },
        { value = "HIGH", text = L["HIGH"] },
        { value = "DIALOG", text = L["DIALOG"] },
        { value = "FULLSCREEN", text = L["FULLSCREEN"] },
        { value = "FULLSCREEN_DIALOG", text = L["FULLSCREEN_DIALOG"] },
        { value = "TOOLTIP", text = L["TOOLTIP"] },
    }
    local validFrameStrata = {}
    for _, option in ipairs(frameStrataOptions) do
        validFrameStrata[option.value] = true
    end
    if not validFrameStrata[monitorSaved.frameStrata] then
        monitorSaved.frameStrata = "MEDIUM"
    end
    local frameScaleOptions = { 80, 85, 90, 95, 100, 105, 110, 115, 120 }
    local validFrameScale = {}
    for _, percent in ipairs(frameScaleOptions) do
        validFrameScale[percent / 100] = true
    end
    if not validFrameScale[monitorSaved.scale] then
        monitorSaved.scale = 1
    end
    if monitorSaved.monitorPet == nil then
        monitorSaved.monitorPet = 1
    end
    monitorSaved.filters = monitorSaved.filters or {}
    if TJ.IsForever then
        monitorSaved.disabledPersonalClasses = monitorSaved.disabledPersonalClasses or {}
    end
    local rows = {}
    local soulstoneRow
    local clickCD = {}
    local broadcastCD
    local missingWhisperCD = {}
    local burstPotionUsed = {}
    local burstPotionActive
    local burstPotionResetPending
    local burstPotionResetGeneration = 0
    local SendMissingWhisper, OpenMonitorMenu, GetResponsibilityUnit, UpdateMonitorLayout, UpdateMonitor
    local IsMonitorRowEnabled
    local StartMonitorMoving, StopMonitorMoving
    local title, broadcastButton, monitorFrame
    local foreverStatus, foreverPaused, foreverHasSnapshot
    local RefreshForeverMonitor
    local flaskInfo = TJ.IsMOP and {
        auraID = {
            [105694] = true, -- 冬噬合剂
            [105693] = true, -- 秋叶合剂
            [105691] = true, -- 暖阳合剂
            [105689] = true, -- 春华合剂
            [105696] = true, -- 大地合剂
        },
        monitorDisplayID = 105694,
        monitorKey = "flask",
        shortName = L["合剂"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        whisperMissing = true,
    } or {
        auraID = {
            [53755] = true, -- 冰霜巨龙合剂
            [53758] = true, -- 石血合剂
            [53760] = true, -- 无尽怒气合剂
            [54212] = true, -- 纯净魔精合剂
            [53752] = true, -- 次级坚韧合剂
            [62380] = true, -- 次级抗性合剂
            [60347] = true, -- 强效思维 45智力
            [17627] = true, -- 精炼智慧合剂
        },
        monitorDisplayID = 53755,
        monitorKey = "flask",
        shortName = L["合剂"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        whisperMissing = true,
    }
    local burstPotionInfo = TJ.IsMOP and {
        auraID = {
            [105702] = true, -- 青龙药水
            [105697] = true, -- 兔妖之啮
            [105706] = true, -- 魔古之力药水
            [105698] = true, -- 群山药水
        },
        monitorDisplayID = 105702,
        monitorKey = "burst_potion",
        shortName = L["吃药"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        countMode = "burstPotion",
        missingTitle = L["未使用："],
        inactiveText = L["等待下一轮首领战"],
    } or {
        auraID = {
            [28714] = true,   -- 烈焰菇
            [53908] = true,   -- 速度药水
            [53909] = true,   -- 狂野魔法药水
            [53762] = true,   -- 不灭药水
            [1282971] = true, -- 狂野魔精
            -- [20217] = true,   -- test
        },
        monitorDisplayID = 53908,
        monitorKey = "burst_potion",
        shortName = L["吃药"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        countMode = "burstPotion",
        missingTitle = L["未使用："],
        inactiveText = L["等待下一轮首领战"],
    }
    local focusMagicInfo = {
        auraID = { [54646] = true },
        monitorDisplayID = 54646,
        monitorKey = "focus_magic",
        shortName = L["专注"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        countMode = "casterClass",
        casterClass = "MAGE",
        missingTitle = L["未使用："],
    }
    local personalBuffInfo = {
        monitorDisplayID = TJ.IsMOP and 30482 or 25780,
        monitorKey = "personal_buff",
        shortName = L["常驻"],
        monitor = true,
        noBroadcast = true,
        noWhisper = true,
        whisperMissing = true,
        countMode = "personalBuff",
        ignoreExpiration = true,
    }
    local wlkPersonalBuffRules = {
        MAGE = {
            id = { [43046] = true, [43045] = true, [30482] = true },
            displayID = 43046, -- 熔岩护甲
            ignoreExpiration = true,
        },
        WARLOCK = {
            id = { [47893] = true },
            displayID = 47893, -- 邪甲术
            ignoreExpiration = true,
        },
        HUNTER = {
            id = { [61847] = true, [34074] = true, [5118] = true }, -- 龙鹰、蝰蛇、猎豹守护
            displayID = 61847,                                      -- 龙鹰守护
            ignoreExpiration = true,
        },
        PRIEST = {
            id = { [48168] = true },
            displayID = 48168, -- 心灵之火
            ignoreExpiration = true,
        },
    }
    local mopShamanLightningShieldRule = {
        id = { [324] = true }, -- 闪电之盾
        displayID = 324,
        ignoreExpiration = true,
    }
    local mopShamanWaterShieldRule = {
        id = { [52127] = true }, -- 水之护盾
        displayID = 52127,
        ignoreExpiration = true,
    }
    local mopPersonalBuffRules = {
        MAGE = {
            id = { [6117] = true, [7302] = true, [30482] = true }, -- 法师、冰霜、熔岩护甲
            displayID = 30482,
            ignoreExpiration = true,
        },
        HUNTER = {
            id = { [13165] = true, [109260] = true, [5118] = true, [13159] = true }, -- 雄鹰、铁鹰、猎豹、豹群守护
            displayID = 13165,
            ignoreExpiration = true,
        },
        PRIEST = {
            id = { [588] = true, [73413] = true }, -- 心灵之火、心灵意志
            displayID = 588,
            ignoreExpiration = true,
        },
    }
    local foreverPersonalBuffRules = {
        MAGE = {
            id = {
                [168] = true,
                [7300] = true,
                [7301] = true,
                [7302] = true,
                [7320] = true,
                [10219] = true,
                [10220] = true,
                [6117] = true,
                [22782] = true,
                [22783] = true
            },
            displayID = 6117,
            expectedText = L["护甲术"],
            ignoreExpiration = true,
        },
        HUNTER = {
            id = {
                [13165] = true,
                [14318] = true,
                [14319] = true,
                [14320] = true,
                [14321] = true,
                [14322] = true,
                [25296] = true,
                [13163] = true,
                [5118] = true,
                [13159] = true,
                [13161] = true,
                [1299447] = true, -- 野兽守护
                [20043] = true,
                [20190] = true
            },
            displayID = 13165,
            expectedText = L["猎人守护"],
            ignoreExpiration = true,
        },
    }
    local personalBuffRules = TJ.IsForever and foreverPersonalBuffRules or
        (TJ.IsMOP and mopPersonalBuffRules or wlkPersonalBuffRules)
    local paladinPersonalBuffRule = {
        id = { [25780] = true },
        displayID = 25780, -- 正义之怒
        ignoreExpiration = true,
    }
    local deathKnightPersonalBuffRule = {
        id = { [48263] = true },
        displayID = 48263, -- WLK冰霜灵气/MOP鲜血灵气
        ignoreExpiration = true,
    }
    OpenMonitorMenu = function(anchor)
        local filterMenu = {}
        for _, row in ipairs(rows) do
            local filterRow = row
            tinsert(filterMenu, {
                text = AddTexture(filterRow.icon:GetTexture()) .. filterRow.name,
                checked = function()
                    return IsMonitorRowEnabled(filterRow)
                end,
                isNotRadio = true,
                keepShownOnClick = true,
                func = function()
                    if IsMonitorRowEnabled(filterRow) then
                        local enabledCount = 0
                        for _, otherRow in ipairs(rows) do
                            if IsMonitorRowEnabled(otherRow) then
                                enabledCount = enabledCount + 1
                            end
                        end
                        if enabledCount <= 4 then
                            UIErrorsFrame:AddMessage(L["至少需要保留4种BUFF监控"], 1, 0, 0)
                            return
                        end
                        monitorSaved.filters[filterRow.monitorKey] = 0
                    else
                        monitorSaved.filters[filterRow.monitorKey] = nil
                    end
                    UpdateMonitorLayout()
                    UpdateMonitor()
                end,
            })
        end
        local frameStrataMenu = {}
        for _, option in ipairs(frameStrataOptions) do
            local strata = option.value
            tinsert(frameStrataMenu, {
                text = option.text,
                checked = function()
                    return monitorSaved.frameStrata == strata
                end,
                func = function()
                    monitorSaved.frameStrata = strata
                    monitorFrame:SetFrameStrata(strata)
                    Menu:Close()
                end,
            })
        end
        local frameScaleMenu = {}
        for _, percent in ipairs(frameScaleOptions) do
            local scale = percent / 100
            tinsert(frameScaleMenu, {
                text = format(L["%s%%"], percent),
                checked = function()
                    return monitorSaved.scale == scale
                end,
                func = function()
                    monitorSaved.scale = scale
                    monitorFrame:SetScale(scale)
                    Menu:Close()
                end,
            })
        end
        local menu = {
            {
                text = L["团队BUFF常驻监控"],
                isTitle = true,
                notCheckable = true,
            },
            {
                text = monitorSaved.lock == 1 and L["解锁界面"] or L["锁定界面"],
                notCheckable = true,
                func = function()
                    monitorSaved.lock = monitorSaved.lock == 1 and 0 or 1
                    Menu:Close()
                end,
            },
            {
                text = L["隐藏界面"],
                notCheckable = true,
                func = function()
                    TJ.SetBuffMonitorShown(false)
                    Menu:Close()
                end,
            },
            { separator = true },
            {
                text = L["重置爆发药水记录"],
                notCheckable = true,
                func = function()
                    if TJ.ResetBurstPotionMonitor then
                        TJ.ResetBurstPotionMonitor()
                    end
                    Menu:Close()
                end,
            },
            {
                text = L["BUFF过滤"],
                hasArrow = true,
                notCheckable = true,
                menuList = filterMenu,
            },
            {
                text = L["框架层级"],
                hasArrow = true,
                notCheckable = true,
                menuList = frameStrataMenu,
            },
            {
                text = L["界面缩放"],
                hasArrow = true,
                notCheckable = true,
                menuList = frameScaleMenu,
            },
            {
                text = L["监控宠物"],
                checked = function()
                    return monitorSaved.monitorPet == 1
                end,
                isNotRadio = true,
                func = function()
                    monitorSaved.monitorPet = monitorSaved.monitorPet == 1 and 0 or 1
                    UpdateMonitor()
                end,
            },

            { separator = true },
            {
                text = L["布局"],
                isTitle = true,
                notCheckable = true,
            },
            {
                text = L["单列布局"],
                checked = monitorSaved.layout == 1,
                func = function()
                    monitorSaved.layout = 1
                    UpdateMonitorLayout()
                    Menu:Close()
                end,
            },
            {
                text = L["双列布局"],
                checked = monitorSaved.layout == 2,
                func = function()
                    monitorSaved.layout = 2
                    UpdateMonitorLayout()
                    Menu:Close()
                end,
            },
            {
                text = L["单行布局"],
                checked = monitorSaved.layout == 3,
                func = function()
                    monitorSaved.layout = 3
                    UpdateMonitorLayout()
                    Menu:Close()
                end,
            },

            { separator = true },
            {
                text = CANCEL,
                notCheckable = true,
                func = function()
                    Menu:Close()
                end,
            }
        }
        if TJ.IsForever then
            local classMenu = {}
            local disabled = monitorSaved.disabledPersonalClasses
            for _, class in ipairs({ "MAGE", "HUNTER", "PALADIN" }) do
                tinsert(classMenu, {
                    text = ns.GetClassName(class) or class,
                    checked = function() return not disabled[class] end,
                    isNotRadio = true,
                    keepShownOnClick = true,
                    func = function()
                        disabled[class] = not disabled[class] or nil
                        UpdateMonitor()
                    end,
                })
            end
            for i = #menu, 1, -1 do
                if menu[i].text == L["监控宠物"] or menu[i].text == L["重置爆发药水记录"] then
                    tremove(menu, i)
                elseif menu[i].text == L["BUFF过滤"] then
                    tinsert(menu, i + 1, {
                        text = L["常驻过滤"],
                        hasArrow = true,
                        notCheckable = true,
                        menuList = classMenu,
                    })
                end
            end
        end
        if TJ.IsMOP then
            for i, info in ipairs(menu) do
                if info.text == L["监控宠物"] then
                    tremove(menu, i)
                    break
                end
            end
        end
        Menu:Open(anchor, menu, { cursor = true, closeDelay = 2 })
    end

    -- 主界面
    monitorFrame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    do
        monitorFrame:SetSize(150, 28)
        monitorFrame:SetScale(monitorSaved.scale)
        monitorFrame:SetFrameStrata(monitorSaved.frameStrata)
        monitorFrame:SetClampedToScreen(true)
        monitorFrame:SetMovable(true)
        monitorFrame:EnableMouse(true)
        monitorFrame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        monitorFrame:SetFrameLevel(20)
        monitorFrame:SetToplevel(true)
        monitorFrame:SetBackdropColor(.02, .02, .02, .85)
        local r, g, b = ns.GetClassRGB(nil, "player")
        monitorFrame:SetBackdropBorderColor(r, g, b, TJ.borderAlpha)
        TJ.BuffMonitorFrame = monitorFrame

        local savedPoint = monitorSaved.point
        if savedPoint then
            monitorFrame:SetPoint(savedPoint.point or "CENTER", UIParent,
                savedPoint.relativePoint or savedPoint.point or "CENTER", savedPoint.x or 0, savedPoint.y or 0)
        else
            monitorFrame:SetPoint("LEFT", UIParent, "LEFT", 0, 0)
        end

        StartMonitorMoving = function()
            Menu:Close()
            monitorFrame.isMoving = true
            monitorFrame:StartMoving()
        end
        StopMonitorMoving = function()
            if not monitorFrame.isMoving then return end
            monitorFrame.isMoving = nil
            monitorFrame:StopMovingOrSizing()
            local point, _, relativePoint, x, y = monitorFrame:GetPoint(1)
            monitorSaved.point = { point = point, relativePoint = relativePoint, x = x, y = y }
        end

        monitorFrame:SetScript("OnMouseDown", function(self, button)
            if button == "LeftButton" and (monitorSaved.lock ~= 1 or IsShiftKeyDown()) then
                StartMonitorMoving()
            end
        end)
        monitorFrame:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" and self.isMoving then
                StopMonitorMoving()
            elseif button == "RightButton" then
                OpenMonitorMenu(self)
            end
        end)
        monitorFrame:SetScript("OnLeave", GameTooltip_Hide)

        title = monitorFrame:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", 7, -5)
        title:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
        title:SetText(L["团队BUFF"])
        title:SetTextColor(1, .82, 0)
        title:SetWidth(title:GetStringWidth() + 10)
        title:SetWordWrap(false)
        title:SetJustifyH("LEFT")

        -- 批量密语
        if TJ.IsWLK or TJ.IsForever then
            broadcastButton = CreateFrame("Button", nil, monitorFrame)
            broadcastButton:SetSize(20, 20)
            broadcastButton:SetPoint("TOPRIGHT", monitorFrame, "TOPRIGHT", -3, -2)
            broadcastButton:SetNormalTexture("Interface\\Common\\VoiceChat-Speaker")
            broadcastButton:SetPushedTexture("Interface\\Common\\VoiceChat-Speaker")
            broadcastButton:SetHighlightTexture("Interface\\Common\\VoiceChat-Speaker")
            broadcastButton:SetScript("OnClick", function()
                if not TJ.IsLeader() then return end
                if TJ.IsForever and not RefreshForeverMonitor() then return end
                if broadcastCD then
                    UIErrorsFrame:AddMessage(L["批量提醒正在冷却中"], 1, 0, 0)
                    return
                end
                local hasReminder
                for _, row in ipairs(rows) do
                    local buffInfo = row.buffInfo
                    if IsMonitorRowEnabled(row) and not buffInfo.noBroadcast and row.missing and #row.missing > 0 then
                        hasReminder = true
                        SendMissingWhisper(row, true)
                    end
                end
                if hasReminder then
                    broadcastCD = true
                    After(CLICK_ALL_CD, function()
                        broadcastCD = nil
                    end)
                end
            end)
            broadcastButton:SetScript("OnEnter", function(self)
                if TJ.ButtonIsInRight(self) then
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
                else
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
                end
                GameTooltip:AddLine(L["批量提醒%s"]:format(TJ.IsLeader() and '' or L['|cffff0000（仅团长/助理可用）']), 1, 1, 1)
                GameTooltip:AddLine(L["密语提醒所有团队BUFF的负责人（不含食物）。"], 1, .82, 0, true)
                local c = 0
                for _, row in ipairs(rows) do
                    if IsMonitorRowEnabled(row) and not row.buffInfo.noBroadcast and row.missing and #row.missing > 0 then
                        local responsibility, responsibilityUnit = GetResponsibilityUnit(row.buffIndex)
                        if responsibility then
                            if c == 0 then
                                GameTooltip:AddLine(' ')
                            end
                            local icon = AddTexture(row.icon:GetTexture())
                            local buffLink = row.buffLink or TJ.Buff[row.buffIndex].title.link or row.name
                            GameTooltip:AddLine(format(L["%s%s：%s"], icon, buffLink, ns.SetClassCFF(responsibility)), 1, .82, 0)
                            c = c + 1
                        end
                    end
                end
                GameTooltip:Show()
            end)
            broadcastButton:SetScript("OnLeave", GameTooltip_Hide)
        end
    end

    GetResponsibilityUnit = function(buffIndex)
        if not buffIndex then return end
        local edit = TJ.Buff[buffIndex].edit
        local responsibility = edit.player or TJ.ClearCode(edit:GetText())
        if not responsibility or responsibility == "" then return end
        local raidIndex = TJ.raidRosterName[responsibility]
        if not raidIndex then
            responsibility = TJ.GSN(responsibility)
            raidIndex = TJ.raidRosterName[responsibility]
        end
        if not raidIndex then return responsibility end
        return responsibility, "raid" .. raidIndex
    end

    local function GetMissingClassSuffix(row)
        if not row.buffInfo.Pally then return "" end
        local classAdded = {}
        local classNames = {}
        for _, missing in ipairs(row.missing) do
            local class = missing.class
            if class and not classAdded[class] then
                classAdded[class] = true
                tinsert(classNames, ns.GetClassName(class) or class)
            end
        end
        if #classNames == 0 then return "" end
        return format(L["（职业：%s）"], table.concat(classNames, L["、"]))
    end

    SendMissingWhisper = function(row, ignoreClickCD)
        if not IsInRaid(1) then return end
        if TJ.IsForever and not RefreshForeverMonitor() then return end
        if clickCD[row.buffIndex] and not ignoreClickCD then
            UIErrorsFrame:AddMessage(L["该BUFF提醒正在冷却中"], 1, 0, 0)
            return
        end
        if not row.missing or #row.missing == 0 then
            return
        end

        local responsibility, responsibilityUnit = GetResponsibilityUnit(row.buffIndex)
        if not responsibility then
            return
        elseif not responsibilityUnit then
            UIErrorsFrame:AddMessage(format(L["%s已不在团队中"], ns.SetClassCFF(responsibility)), 1, 0, 0)
            return
        elseif not UnitIsConnected(responsibilityUnit) then
            UIErrorsFrame:AddMessage(format(L["%s当前离线"], ns.SetClassCFF(responsibility)), 1, 0, 0)
            return
        end

        local buffLink = row.buffLink or TJ.Buff[row.buffIndex].title.link or row.name
        local message
        if #row.missing > 5 then
            message = format(L["有%s名玩家缺少%s"], #row.missing, buffLink)
        else
            local players = {}
            for _, missing in ipairs(row.missing) do
                tinsert(players, missing.point .. missing.name)
            end
            message = format(L["有%s名玩家缺少%s：%s"], #row.missing, buffLink, table.concat(players, L["，"]))
        end
        message = message .. GetMissingClassSuffix(row)
        SendChatMessage(message, "WHISPER", nil, TJ.GFN(responsibility))
        clickCD[row.buffIndex] = true
        After(CLICK_CD, function()
            clickCD[row.buffIndex] = nil
        end)
    end
    local function SendMissingPlayersWhisper(row)
        if not IsInRaid(1) then return end
        if TJ.IsForever and not RefreshForeverMonitor() then return end
        if not row.missing or #row.missing == 0 or #row.missing > 5 then return end
        if missingWhisperCD[row.buffInfo] then
            UIErrorsFrame:AddMessage(format(L["%s提醒正在冷却中"], row.name), 1, 0, 0)
            return
        end
        for _, missing in ipairs(row.missing) do
            local missingBuff = missing.expected and TJ.ClearCode(missing.expected, true) or row.name
            SendChatMessage(format(L["你缺少%s，请及时补充。"], missingBuff), "WHISPER", nil, TJ.GFN(missing.name))
        end
        missingWhisperCD[row.buffInfo] = true
        After(CLICK_CD, function()
            missingWhisperCD[row.buffInfo] = nil
        end)
    end

    local burstPotionOrder = TJ.IsMOP and { 105702, 105697, 105706, 105707, 105698 } or
        { 28714, 53908, 53909, 53762, 1282971 }
    local function GetMonitorMemberRGB(member)
        if member.class then
            return GetClassColor(member.class)
        end
        return ns.GetClassRGB(member.name)
    end

    local function GetBurstPotionUsageText(used)
        local texts = {}
        local added = {}
        local function AddSpell(spellID)
            local count = used.potions[spellID]
            if not count then return end
            added[spellID] = true
            local c = C_Spell.GetSpellTexture(spellID)
            local icon = AddTexture(c)
            local spell = C_Spell.GetSpellLink(spellID) or GetSpellInfo(spellID) or spellID
            tinsert(texts, format(L["%s%s|cffffffff×%s|r"], icon, spell, count))
        end
        for _, spellID in ipairs(burstPotionOrder) do
            AddSpell(spellID)
        end
        for spellID in pairs(used.potions) do
            if not added[spellID] then
                AddSpell(spellID)
            end
        end
        return table.concat(texts, L["，"])
    end

    local function AddMonitorMemberLine(member, suffix)
        local r, g, b = GetMonitorMemberRGB(member)
        GameTooltip:AddLine("    " .. member.point .. TJ.GetIconFormName(member.name) .. (suffix or ""), r, g, b)
    end

    local function GetMonitorMemberSuffix(info, member)
        if not member.scan then return end
        if info.monitorKey == "soulstone" then
            local expiration = member.scan.soulstoneExpiration
            if not expiration then return "  |cffaaaaaa--:--|r" end
            local remaining = math.max(0, math.ceil(expiration - GetTime()))
            return format("  |cffffffff%02d:%02d|r", math.floor(remaining / 60), remaining % 60)
        end
        if not info.showConsumables then return end
        local names = {}
        for spellID, label in pairs(info.id) do
            local state = member.scan.spells[spellID]
            if state then
                if label == true then
                    label = C_Spell.GetSpellName(spellID) or info.shortName
                end
                local icon = C_Spell.GetSpellTexture(spellID)
                local name = AddTexture(icon) .. label
                if state == "expiring" then
                    tinsert(names, "|cffff9900" .. name .. L["（即将到期）"] .. "|r")
                else
                    tinsert(names, "|cffffffff" .. name .. "|r")
                end
            end
        end
        if #names == 0 then return end
        table.sort(names)
        return L["："] .. table.concat(names, "")
    end

    local function GetPlayerIcon(name)
        local text = TJ.GetIconFormName(name)
        if text == name then return "" end
        return text:sub(1, #text - #name)
    end

    local function OnEnter(self)
        if TJ.ButtonIsInRight(self) then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
        else
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
        end
        local combatText = TJ.IsForever and InCombatLockdown() and L["|cffff0000（当前战斗中，显示可能不准确）|r"] or ''
        GameTooltip:AddLine(AddTexture(self.icon:GetTexture()) .. self.name .. combatText, 1, 1, 1)
        local show = false
        if TJ.IsForever then
            -- if foreverPaused then
            --     GameTooltip:AddLine(foreverStatus, 1, .82, 0, true)
            -- end
            if (self.buffInfo.showConsumables or self.buffInfo.holdersOnly) and #self.used > 0 then
                GameTooltip:AddLine(L["已有："], .2, 1, .2)
                for _, member in ipairs(self.used) do
                    AddMonitorMemberLine(member, GetMonitorMemberSuffix(self.buffInfo, member))
                end
            end
            if #self.unknown > 0 then
                GameTooltip:AddLine(L["未知（离线或数据受限）："], .7, .7, .7, true)
                for _, member in ipairs(self.unknown) do
                    AddMonitorMemberLine(member, GetMonitorMemberSuffix(self.buffInfo, member))
                end
            end
            if self.timeUnknown and self.timeUnknown > 0 then
                GameTooltip:AddLine(L["部分BUFF剩余时间不可读，仅确认已存在。"], .7, .7, .7, true)
            end
            show = true
        end
        if self.buffInfo.countMode == "burstPotion" and self.isActive then
            if #self.used > 0 then
                GameTooltip:AddLine(L["已使用："], .2, 1, .2)
                for _, used in ipairs(self.used) do
                    AddMonitorMemberLine(used, L["："] .. GetBurstPotionUsageText(used))
                end
                show = true
            end
            if #self.missing > 0 then
                if show then
                    GameTooltip:AddLine(" ")
                end
                GameTooltip:AddLine(self.buffInfo.missingTitle, 1, .2, .2)
                for _, missing in ipairs(self.missing) do
                    AddMonitorMemberLine(missing)
                end
                show = true
            end
        elseif #self.missing > 0 then
            local missingTitle = self.buffInfo.missingTitle or
                (self.buffInfo.ignoreExpiration and L["缺少："] or L["缺少（含不足%s分钟）："]:format(floor(EXPIRE_TIME / 60)))
            GameTooltip:AddLine(missingTitle, 1, .2, .2)
            for _, v in ipairs(self.missing) do
                local suffix = GetMonitorMemberSuffix(self.buffInfo, v)
                if v.expected and v.expected ~= "" then
                    suffix = L["："] .. v.expected
                end
                AddMonitorMemberLine(v, suffix)
            end
            show = true
        end
        if self.buffInfo.inactiveText and not self.isActive then
            GameTooltip:AddLine(self.buffInfo.inactiveText, .7, .7, .7)
            show = true
        end
        if TJ.IsLeader() and not (TJ.IsForever and foreverPaused) then
            if self.buffInfo.whisperMissing and #self.missing > 0 then
                GameTooltip:AddLine(' ')
                if #self.missing <= 5 then
                    GameTooltip:AddLine(format(L["左键密语缺少%s的玩家"], self.name), 1, .82, 0)
                else
                    GameTooltip:AddLine(format(L["缺少%s的人数太多，无法密语。"], self.name), 1, .2, .2, true)
                end
            elseif (TJ.IsWLK or TJ.IsForever) and not self.buffInfo.noWhisper then
                local responsibility, responsibilityUnit = GetResponsibilityUnit(self.buffIndex)
                if responsibility then
                    GameTooltip:AddLine(' ')
                    local player = GetPlayerIcon(responsibility) .. ns.SetClassCFF(responsibility)
                    GameTooltip:AddLine(format(L["左键密语责任人：%s"], player), 1, .82, 0)
                end
            end
        end
        if show then
            GameTooltip:Show()
        end
    end

    local monitorEntries = {}
    for buffIndex, buffInfo in ipairs(buffTbl) do
        if buffInfo.monitor then
            tinsert(monitorEntries, { buffIndex = buffIndex, buffInfo = buffInfo })
        end
    end
    table.sort(monitorEntries, function(a, b)
        return (a.buffInfo.monitorOrder or a.buffIndex) < (b.buffInfo.monitorOrder or b.buffIndex)
    end)
    if TJ.IsForever then
        local foodInfo = {
            id = {},
            monitorDisplayID = 19705,
            monitorKey = "food",
            shortName = L["食物"],
            matchConsumableName = true,
            noBroadcast = true,
            noWhisper = true,
            whisperMissing = true,
        }
        for _, id in ipairs({ 19705, 19706, 19708, 19709, 19710, 19711, 24799, 18192, 18194, 22730,
            25661, 18141, 18125, 18222, 24870, 25694, 25941 }) do
            foodInfo.id[id] = true
        end
        tinsert(monitorEntries, { buffInfo = foodInfo })
        tinsert(monitorEntries, { buffInfo = personalBuffInfo })
        flaskInfo = {
            id = {
                [17626] = L["泰坦合剂"],
                [17627] = L["精炼智慧合剂"],
                [17628] = L["超级能量合剂"],
                [17629] = L["多重抗性合剂"],
                [1293740] = L["自然精准合剂"],
                [1293741] = L["自然侵攻合剂"],
                [1293742] = L["自然精确合剂"],
                [1293743] = L["自然迅捷合剂"],
            },
            monitorDisplayID = 17626,
            monitorKey = "flask",
            shortName = L["合剂"],
            showConsumables = true,
            noBroadcast = true,
            noWhisper = true,
            whisperMissing = true,
        }
        local disableLink = "addon:" .. AddonName .. ":disableReadyCheckFlask"
        EventRegistry:RegisterCallback("SetItemRef", function(_, link)
            if IsSecret(link) or link ~= disableLink or TuanJian.options.readyCheckFlask ~= 1 then return end
            TuanJian.options.readyCheckFlask = 0
            local button = TJ.options.buttonreadyCheckFlask
            if button then button:SetChecked(false) end
            SendSystemMessage(L["已禁用就位确认合剂提醒。"])
        end, flaskInfo)

        local nextFlaskReminder = 0
        TJ.RegisterEvent("READY_CHECK", function()
            if TuanJian.options.readyCheckFlask ~= 1 or GetTime() < nextFlaskReminder or not IsInRaid(1) or
                not UnitIsGroupLeader("player", 1) or ForeverPauseReason() then
                return
            end

            local missing, restrictions = {}, {}
            local now, scratch = GetTime(), { spells = {} }
            for index = 1, GetNumGroupMembers(1) do
                local unit = "raid" .. index
                local dead = UnitIsDeadOrGhost(unit)
                local assistant = GetPartyAssignment("MAINASSIST", unit)
                if not IsSecret(dead) and not IsSecret(assistant) and not dead and not assistant
                    and GetForeverBuffState(ScanForeverAuras(unit, now, scratch), flaskInfo, restrictions) == "missing" then
                    local name = TJ.GN(unit)
                    if not IsSecret(name) and name then
                        tinsert(missing, name)
                    end
                end
            end
            if #missing >= 9 then
                SendSystemMessage(format(L["有%d人缺少合剂，人数太多，无法密语。"], #missing))
                return
            end
            if #missing == 0 then return end
            nextFlaskReminder = GetTime() + 10
            if #missing > 1 or missing[1] ~= TJ.myName then
                SendSystemMessage(L["正在发送合剂提醒。"] .. " |cff00ccff|H" .. disableLink .. "|h[" .. L["禁用此提醒"] .. "]|h|r")
            end
            local message = format(L["你缺少%s，请及时补充。"], flaskInfo.shortName)
            for _, name in ipairs(missing) do
                if name == TJ.myName then
                    SendSystemMessage(message)
                else
                    SendChatMessage(message, "WHISPER", nil, TJ.GFN(name))
                end
            end
        end)
    end
    tinsert(monitorEntries, { buffInfo = flaskInfo })
    if TJ.IsForever then
        local elixirInfo = {
            id = ns.ForeverElixirSpells,
            monitorDisplayID = 17538,
            monitorKey = "elixir",
            shortName = L["药剂"],
            showConsumables = true,
            noBroadcast = true,
            noWhisper = true,
            whisperMissing = true,
        }
        tinsert(monitorEntries, { buffInfo = elixirInfo })
        tinsert(monitorEntries, {
            buffInfo = {
                id = soulstoneIDs,
                monitorDisplayID = 20707,
                monitorKey = "soulstone",
                shortName = L["灵魂"],
                holdersOnly = true,
                ignoreExpiration = true,
                noBroadcast = true,
                noWhisper = true,
            }
        })
    else
        tinsert(monitorEntries, { buffInfo = personalBuffInfo })
    end
    if TJ.IsWLK then
        tinsert(monitorEntries, { buffInfo = focusMagicInfo })
    end
    if not TJ.IsForever then
        tinsert(monitorEntries, { buffInfo = burstPotionInfo })
    end

    -- 条目
    for _, entry in ipairs(monitorEntries) do
        local buffIndex = entry.buffIndex
        local buffInfo = entry.buffInfo
        local row = CreateFrame("Frame", nil, monitorFrame)
        row:SetHeight(20)
        row:EnableMouse(true)
        row.buffIndex = buffIndex
        row.buffInfo = buffInfo
        row.monitorKey = tostring(buffInfo.monitorKey or buffInfo.displayID or buffInfo.monitorDisplayID)
        if row.monitorKey == "soulstone" then soulstoneRow = row end
        row.name = buffInfo.shortName or buffInfo.tipKey
        if buffInfo.monitorDisplayID then
            row.buffLink = C_Spell.GetSpellLink(buffInfo.monitorDisplayID)
        end
        row.missing = {}
        row.used = {}
        row.unknown = {}

        row.icon = row:CreateTexture(nil, "OVERLAY")
        row.icon:SetSize(row:GetHeight(), row:GetHeight())
        row.icon:SetPoint("LEFT", 1, 0)
        row.icon:SetTexCoord(unpack(TJ.iconTexCoord))
        local displayID = buffInfo.monitorDisplayID or buffInfo.displayID
        if buffInfo.monitorDisplayID or buffInfo.auraID or not buffInfo.isItem then
            row.icon:SetTexture(C_Spell.GetSpellTexture(displayID))
        else
            row.icon:SetTexture(select(5, GetItemInfoInstant(displayID)))
        end

        row.bar = CreateFrame("StatusBar", nil, row)
        row.bar:SetPoint("LEFT", row.icon, "RIGHT", 0, 0)
        row.bar:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.bar:SetHeight(row:GetHeight())
        row.bar:SetStatusBarTexture("Interface/ChatFrame/ChatFrameBackground")
        row.bar:SetMinMaxValues(0, 1)
        row.bar:SetValue(0)

        row.bar.bg = row.bar:CreateTexture(nil, "BACKGROUND")
        row.bar.bg:SetAllPoints()
        row.bar.bg:SetColorTexture(.12, .12, .12, .8)

        row.highlight = row.bar:CreateTexture(nil, "OVERLAY")
        row.highlight:SetAllPoints()
        row.highlight:SetColorTexture(1, 1, 1, .12)
        row.highlight:Hide()

        row.label = row.bar:CreateFontString(nil, "OVERLAY")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 3, 0)
        row.label:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
        row.label:SetJustifyH("LEFT")
        row.label:SetText(row.name)

        row.count = row.bar:CreateFontString(nil, "OVERLAY")
        row.count:SetPoint("RIGHT", row.bar, "RIGHT", -3, 0)
        row.count:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
        if TJ.IsForever then row.count:SetText("--") end
        row:SetScript("OnMouseDown", function(self, button)
            if button == "LeftButton" and IsShiftKeyDown() then
                self.isDraggingMonitor = true
                StartMonitorMoving()
            end
        end)
        row:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" then
                if self.isDraggingMonitor then
                    self.isDraggingMonitor = nil
                    StopMonitorMoving()
                    return
                end
                if TJ.IsLeader() then
                    if self.buffInfo.whisperMissing then
                        SendMissingPlayersWhisper(self)
                    elseif (TJ.IsWLK or TJ.IsForever) and not self.buffInfo.noWhisper then
                        SendMissingWhisper(self)
                    end
                end
            elseif button == "RightButton" then
                OpenMonitorMenu(self)
            end
        end)
        row:SetScript("OnEnter", function(self)
            self.highlight:Show()
            OnEnter(self)
        end)
        row:SetScript("OnLeave", function(self)
            self.highlight:Hide()
            GameTooltip_Hide()
        end)
        tinsert(rows, row)
    end

    IsMonitorRowEnabled = function(row)
        return monitorSaved.filters[row.monitorKey] ~= 0
    end

    UpdateMonitorLayout = function()
        title:ClearAllPoints()
        if broadcastButton then
            broadcastButton:ClearAllPoints()
        end
        local visibleRows = {}
        for _, row in ipairs(rows) do
            if IsMonitorRowEnabled(row) then
                row:Show()
                tinsert(visibleRows, row)
            else
                row:Hide()
            end
        end
        if monitorSaved.layout == 3 then
            title:SetPoint("LEFT", monitorFrame, "LEFT", 7, 0)
            local firstAnchor = title
            local broadcastWidth = 0
            if broadcastButton then
                broadcastButton:SetPoint("LEFT", title, "RIGHT", 3, 0)
                firstAnchor = broadcastButton
                broadcastWidth = 3 + broadcastButton:GetWidth()
            end
            local rowWidth = 100
            local rowGap = 2
            local previousRow
            for _, row in ipairs(visibleRows) do
                row:ClearAllPoints()
                if previousRow then
                    row:SetPoint("LEFT", previousRow, "RIGHT", rowGap, 0)
                else
                    row:SetPoint("LEFT", firstAnchor, "RIGHT", 3, 0)
                end
                row:SetWidth(rowWidth)
                previousRow = row
            end
            local titleWidth = max(55, title:GetWidth())
            local frameWidth = 5 + titleWidth + broadcastWidth + 3 +
                #visibleRows * rowWidth + max(0, #visibleRows - 1) * rowGap + 5
            monitorFrame:SetSize(frameWidth, 24)
            return
        end

        title:SetPoint("TOPLEFT", monitorFrame, "TOPLEFT", 7, -5)
        if broadcastButton then
            broadcastButton:SetPoint("TOPRIGHT", monitorFrame, "TOPRIGHT", -3, -2)
        end
        local columns = monitorSaved.layout == 2 and 2 or 1
        local frameWidth = columns == 2 and 240 or 150
        local columnGap = 2
        local columnWidth = (frameWidth - 10 - columnGap * (columns - 1)) / columns
        for index, row in ipairs(visibleRows) do
            local column = (index - 1) % columns
            local line = floor((index - 1) / columns)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", monitorFrame, "TOPLEFT",
                5 + column * (columnWidth + columnGap), -25 - line * 22)
            row:SetWidth(columnWidth)
        end
        local lineCount = floor((#visibleRows + columns - 1) / columns)
        monitorFrame:SetSize(frameWidth, 30 + lineCount * 22 - 2)
    end
    UpdateMonitorLayout()

    local manaClass = {
        PALADIN = true,
        HUNTER = true,
        PRIEST = true,
        SHAMAN = true,
        MAGE = true,
        WARLOCK = true,
        DRUID = true,
    }
    local petClassByOwnerClass = TJ.IsMOP and {
        DEATHKNIGHT = "DEATHKNIGHT",
        HUNTER = "HUNTER",
        MAGE = "MAGE",
        WARLOCK = "WARLOCK",
    } or {
        DEATHKNIGHT = "ROGUE",
        HUNTER = "WARRIOR",
        WARLOCK = "PALADIN",
    }
    local FELGUARD_NPC_ID = 17252
    local function ShouldCountMember(buffInfo, rosterInfo)
        local filter = buffInfo.monitorFilter
        if not filter then return true end
        if not rosterInfo then return false end
        if filter == "physical" then
            if TJ.IsForever and rosterInfo.class == "HUNTER" then
                local talent = rosterInfo.talent or TuanJian.talentInfo[rosterInfo.name]
                return talent ~= 1 and talent ~= 2 -- 力量祝福排除兽王和射击
            end
            return TJ.Istank(rosterInfo) or TJ.Isdps1(rosterInfo) or rosterInfo.class == "HUNTER"
        elseif filter == "wisdom" then
            if rosterInfo.class == "DEATHKNIGHT" or rosterInfo.class == "WARRIOR" or
                rosterInfo.class == "ROGUE" then
                return false
            elseif rosterInfo.class == "DRUID" then
                local talent = rosterInfo.talent or TuanJian.talentInfo[rosterInfo.name]
                if talent then
                    return talent ~= 2
                end
                return not (TJ.Istank(rosterInfo) or TJ.Isdps1(rosterInfo))
            end
            return true
        elseif filter == "foreverSpirit" then
            if rosterInfo.class == "SHAMAN" or rosterInfo.class == "HUNTER" then
                return true
            elseif rosterInfo.class == "PALADIN" then
                local talent = rosterInfo.talent or TuanJian.talentInfo[rosterInfo.name]
                if talent then return talent == 1 or talent == 3 end
                return TJ.Ishealer(rosterInfo) or TJ.Isdps(rosterInfo)
            end
            return TJ.Ishealer(rosterInfo) or TJ.Isdps2(rosterInfo)
        elseif filter == "caster" then
            return TJ.Ishealer(rosterInfo) or
                (rosterInfo.class ~= "HUNTER" and TJ.Isdps2(rosterInfo))
        elseif filter == "mana" then
            return manaClass[rosterInfo.class] == true
        end
        return true
    end

    local auraInfoBySpellID = {}
    local auraInfoByName = {}
    local registeredAuraInfo = {}
    local function RegisterAuraInfo(buffInfo)
        if not buffInfo or registeredAuraInfo[buffInfo] then return end
        registeredAuraInfo[buffInfo] = true
        if buffInfo.auraName then
            auraInfoByName[buffInfo.auraName] = auraInfoByName[buffInfo.auraName] or {}
            tinsert(auraInfoByName[buffInfo.auraName], buffInfo)
            return
        end
        for spellID in pairs(buffInfo.auraID or buffInfo.id or {}) do
            auraInfoBySpellID[spellID] = auraInfoBySpellID[spellID] or {}
            tinsert(auraInfoBySpellID[spellID], buffInfo)
        end
    end
    for _, row in ipairs(rows) do
        RegisterAuraInfo(row.buffInfo)
    end
    for _, rule in pairs(personalBuffRules) do
        RegisterAuraInfo(rule)
    end
    if TJ.IsMOP then
        RegisterAuraInfo(mopShamanLightningShieldRule)
        RegisterAuraInfo(mopShamanWaterShieldRule)
    end
    RegisterAuraInfo(paladinPersonalBuffRule)
    RegisterAuraInfo(deathKnightPersonalBuffRule)

    local function ScanUnitAuras(unit, focusMagicCasters)
        local matchedAuraInfo = {}
        local now = GetTime()
        for auraIndex = 1, 60 do
            local auraName, _, _, _, duration, expirationTime, source, _, _, spellID = UnitBuff(unit, auraIndex)
            if not auraName then break end
            if focusMagicCasters and spellID == focusMagicInfo.monitorDisplayID and source then
                local sourceGUID = UnitGUID(source)
                if sourceGUID then
                    focusMagicCasters[sourceGUID] = true
                end
            end
            local valid = not duration or duration == 0 or not expirationTime or expirationTime == 0 or
                expirationTime - now >= EXPIRE_TIME
            local infos = auraInfoByName[auraName]
            if infos then
                for _, buffInfo in ipairs(infos) do
                    if valid or buffInfo.ignoreExpiration then
                        matchedAuraInfo[buffInfo] = true
                    end
                end
            end
            if spellID then
                infos = auraInfoBySpellID[spellID]
                if infos then
                    for _, buffInfo in ipairs(infos) do
                        if valid or buffInfo.ignoreExpiration then
                            matchedAuraInfo[buffInfo] = true
                        end
                    end
                end
            end
        end
        return matchedAuraInfo
    end

    local function GetAuraState(auraState, buffInfo)
        return auraState[buffInfo] == true
    end

    local function GetPersonalBuffRule(rosterInfo)
        if not rosterInfo then return end
        if TJ.IsForever and monitorSaved.disabledPersonalClasses[rosterInfo.class] then return end
        if rosterInfo.class == "PALADIN" then
            return TJ.Istank(rosterInfo) and paladinPersonalBuffRule or nil
        elseif not TJ.IsForever and rosterInfo.class == "DEATHKNIGHT" then
            return TJ.Istank(rosterInfo) and deathKnightPersonalBuffRule or nil
        elseif TJ.IsMOP and rosterInfo.class == "SHAMAN" then
            local talent = rosterInfo.talent or TuanJian.talentInfo[rosterInfo.name]
            if talent == 1 or talent == 2 then
                return mopShamanLightningShieldRule
            elseif talent == 3 then
                return mopShamanWaterShieldRule
            end
            return
        end
        local rule = personalBuffRules[rosterInfo.class]
        if rule and rule.talents then
            local talent = rosterInfo.talent or TuanJian.talentInfo[rosterInfo.name]
            local matched
            for _, expectedTalent in ipairs(rule.talents) do
                if talent == expectedTalent then
                    matched = true
                    break
                end
            end
            if not matched then return end
        end
        return rule
    end

    local function GetPersonalBuffText(rule)
        if rule.cachedText then return rule.cachedText end
        local spellID = rule.displayID
        local icon = C_Spell.GetSpellTexture(spellID)
        local text = rule.expectedText or C_Spell.GetSpellLink(spellID) or C_Spell.GetSpellName(spellID) or ""
        local result = AddTexture(icon) .. text
        if TJ.IsForever and icon and text ~= "" then rule.cachedText = result end
        return result
    end

    local foreverMembers, groupCounts, restrictions = {}, {}, {}
    local function ScanForeverMembers(now, elixirIDs)
        local count = 0
        wipe(groupCounts)
        for _, roster in ipairs(TJ.raidRosterInfo) do
            -- 小队序号包含死亡和主助理，与 GetRaidPoint 保持一致。
            local group = roster.subgroup
            local position = (groupCounts[group] or 0) + 1
            groupCounts[group] = position
            local index = TJ.raidRosterName[roster.name]
            local unit = index and ("raid" .. index)
            local guid = unit and UnitGUID(unit)
            local unitStateUnknown = IsSecret(guid) or IsSecret(roster.guid) or not guid or guid ~= roster.guid
            local dead, assistant
            if not unitStateUnknown then
                dead = UnitIsDeadOrGhost(unit)
                assistant = GetPartyAssignment("MAINASSIST", unit)
                unitStateUnknown = IsSecret(dead) or IsSecret(assistant)
            end
            if unitStateUnknown or (not dead and not assistant) then
                count = count + 1
                local member = foreverMembers[count]
                if not member then
                    member = { scratch = { spells = {} }, personalMissing = {} }
                    foreverMembers[count] = member
                end
                member.name, member.class, member.rosterInfo = roster.name, roster.class, roster
                if member.group ~= group or member.position ~= position then
                    member.group, member.position = group, position
                    member.point = group .. "-" .. position .. " "
                end
                member.scan = not unitStateUnknown and ScanForeverAuras(unit, now, member.scratch, elixirIDs) or nil
            end
        end
        for i = #foreverMembers, count + 1, -1 do foreverMembers[i] = nil end
    end

    local function UpdateForeverRow(row)
        local info = row.buffInfo
        local holdersOnly = info.holdersOnly
        local personal = info.countMode == "personalBuff"
        local has, total, timeUnknown = 0, 0, 0
        for _, member in ipairs(foreverMembers) do
            local rule = info
            if personal then rule = GetPersonalBuffRule(member.rosterInfo) end
            if rule and ShouldCountMember(rule, member.rosterInfo) then
                total = total + 1
                local state = GetForeverBuffState(member.scan, rule, restrictions)
                if state == "present" or state == "timeUnknown" then
                    has = has + 1
                    if rule.showConsumables or holdersOnly then tinsert(row.used, member) end
                    if state == "timeUnknown" then timeUnknown = timeUnknown + 1 end
                elseif state == "unknown" then
                    if not holdersOnly then tinsert(row.unknown, member) end
                elseif personal then
                    local missing = member.personalMissing
                    missing.name, missing.class, missing.point = member.name, member.class, member.point
                    missing.expected = GetPersonalBuffText(rule)
                    tinsert(row.missing, missing)
                elseif not holdersOnly then
                    tinsert(row.missing, member)
                end
            end
        end
        row.timeUnknown = timeUnknown
        local empty = total == 0 or (holdersOnly and has == 0)
        local color = empty and "gray" or (#row.missing > 0 or #row.unknown > 0) and "yellow" or "green"
        if row.has ~= has or row.total ~= total then
            row.has, row.total = has, total
            row.count:SetText(holdersOnly and tostring(has) or has .. "/" .. total)
            row.bar:SetMinMaxValues(0, max(1, holdersOnly and has or total))
            row.bar:SetValue(has)
        end
        if row.lastColor ~= color then
            row.lastColor = color
            if empty then
                row.bar:SetStatusBarColor(.35, .35, .35, .6)
                row.count:SetTextColor(.7, .7, .7)
            else
                row.bar:SetStatusBarColor(color == "yellow" and 1 or 0, 1, 0, .6)
                row.count:SetTextColor(1, 1, 1)
            end
        end
    end

    RefreshForeverMonitor = function()
        local reason = ForeverPauseReason()
        foreverPaused = reason ~= nil
        if reason then
            foreverStatus = reason .. L[foreverHasSnapshot and "，显示上次检查结果" or "，暂无数据"]
            return false
        end
        if monitorSaved.show ~= 1 or not IsInRaid(1) then return false end
        foreverFoodName = foreverFoodName or C_Spell.GetSpellName(19705) or L["进食充分"]
        wipe(restrictions)
        local elixirIDs = monitorSaved.filters.elixir ~= 0 and ns.ForeverElixirSpells
        ScanForeverMembers(GetTime(), elixirIDs)
        for _, row in ipairs(rows) do
            row.isActive = IsMonitorRowEnabled(row)
            if row.isActive or row.has ~= nil then
                wipe(row.missing)
                wipe(row.unknown)
                wipe(row.used)
            end
            if row.isActive then
                UpdateForeverRow(row)
            elseif row.has ~= nil then
                row.has, row.total, row.timeUnknown = nil, nil, nil
                row.count:SetText("--")
                row.bar:SetValue(0)
            end
        end
        foreverHasSnapshot = true
        foreverStatus = ""
        return true
    end

    UpdateMonitor = function()
        if monitorSaved.show ~= 1 or not IsInRaid(1) then
            monitorFrame:Hide()
            return
        end
        monitorFrame:Show()
        if TJ.IsForever then
            RefreshForeverMonitor()
            if soulstoneRow and GameTooltip:IsOwned(soulstoneRow) and GameTooltip:IsShown() then
                OnEnter(soulstoneRow)
            end
            return
        end
        local raidPoint = TJ.GetRaidPoint()
        local members = {}
        local petMembers = {}
        local burstPotionMembers = {}
        local auraStateByRaidIndex = {}
        local focusMagicCasters = {}
        for raidIndex = 1, GetNumGroupMembers() do
            local unit = "raid" .. raidIndex
            if UnitExists(unit) and UnitIsConnected(unit) then
                auraStateByRaidIndex[raidIndex] = ScanUnitAuras(unit, focusMagicCasters)
                if not GetPartyAssignment("MAINASSIST", unit) then
                    local name = TJ.GSN(UnitName(unit))
                    local pointText = raidPoint[name] or "?-"
                    local subgroup, subgroupIndex = strmatch(pointText, "^(%d+)%-(%d+)$")
                    tinsert(burstPotionMembers, {
                        guid = UnitGUID(unit),
                        name = name,
                        point = pointText .. " ",
                        class = select(2, UnitClass(unit)),
                        sortIndex = subgroup and tonumber(subgroup) * 10 + tonumber(subgroupIndex) or 999,
                    })
                end
            end
        end
        for _, rosterInfo in ipairs(TJ.raidRosterInfo) do
            local raidIndex = TJ.raidRosterName[rosterInfo.name]
            local unit = raidIndex and ("raid" .. raidIndex)
            local guid = unit and UnitGUID(unit)
            local auraState = auraStateByRaidIndex[raidIndex]
            if auraState and not IsSecret(guid) and not IsSecret(rosterInfo.guid) and
                guid and guid == rosterInfo.guid and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and
                not GetPartyAssignment("MAINASSIST", unit) then
                local name = TJ.GSN(rosterInfo.name)
                local pointText = raidPoint[name] or "?-"
                local subgroup, subgroupIndex = strmatch(pointText, "^(%d+)%-(%d+)$")
                local sortIndex = subgroup and tonumber(subgroup) * 10 + tonumber(subgroupIndex) or 999
                local point = pointText .. " "
                tinsert(members, {
                    rosterInfo = rosterInfo,
                    guid = guid,
                    name = name,
                    point = point,
                    auraState = auraState,
                    class = rosterInfo.class or select(2, UnitClass(unit)),
                    sortIndex = sortIndex,
                })
                local petClass = petClassByOwnerClass[rosterInfo.class]
                local petUnit = "raidpet" .. raidIndex
                local isValidPet = TJ.IsWLK and monitorSaved.monitorPet == 1 and petClass and UnitExists(petUnit) and
                    not UnitIsDeadOrGhost(petUnit)
                if isValidPet and TJ.IsWLK and rosterInfo.class == "WARLOCK" then
                    isValidPet = TJ.GetNPCID(UnitGUID(petUnit)) == FELGUARD_NPC_ID
                end
                if isValidPet then
                    local petName = TJ.GSN(UnitName(petUnit))
                    if petName then
                        tinsert(petMembers, {
                            rosterInfo = {
                                name = petName,
                                class = petClass,
                                combatRole = "DAMAGER",
                            },
                            name = petName,
                            displayName = format(L["宠物:%s(%s)"], petName, name),
                            point = "",
                            auraState = ScanUnitAuras(petUnit),
                            isPet = true,
                            class = petClass,
                            sortIndex = sortIndex,
                        })
                    end
                end
            end
        end
        table.sort(members, function(a, b)
            return a.sortIndex < b.sortIndex
        end)
        table.sort(burstPotionMembers, function(a, b)
            return a.sortIndex < b.sortIndex
        end)
        table.sort(petMembers, function(a, b)
            return a.sortIndex < b.sortIndex
        end)
        for _, member in ipairs(petMembers) do
            tinsert(members, member)
        end
        for _, row in ipairs(rows) do
            wipe(row.missing)
            wipe(row.used)
            wipe(row.unknown)
            row.has = nil
            row.total = nil
            if IsMonitorRowEnabled(row) then
                local buffInfo = row.buffInfo
                row.isActive = nil
                if buffInfo.countMode == "burstPotion" and not burstPotionActive then
                    local total = #burstPotionMembers
                    row.has = 0
                    row.total = total
                    row.count:SetText("0/" .. total)
                    row.bar:SetMinMaxValues(0, max(1, total))
                    row.bar:SetValue(0)
                    row.bar:SetStatusBarColor(.35, .35, .35, .6)
                    row.count:SetTextColor(.5, .5, .5)
                else
                    row.isActive = true
                    local has, total = 0, 0
                    if buffInfo.countMode == "burstPotion" then
                        for _, member in ipairs(burstPotionMembers) do
                            total = total + 1
                            local potions = burstPotionUsed[member.guid]
                            if potions then
                                has = has + 1
                                tinsert(row.used, {
                                    name = member.name,
                                    point = member.point,
                                    class = member.class,
                                    potions = potions,
                                })
                            else
                                tinsert(row.missing, {
                                    name = member.name,
                                    point = member.point,
                                    class = member.class,
                                })
                            end
                        end
                    else
                        for _, member in ipairs(members) do
                            local rosterInfo = member.rosterInfo
                            if member.isPet and not buffInfo.monitorPet then
                                -- 宠物只参与力量、王者、耐力和爪子监控。
                            elseif buffInfo.countMode == "casterClass" then
                                if rosterInfo and rosterInfo.class == buffInfo.casterClass then
                                    total = total + 1
                                    if member.guid and focusMagicCasters[member.guid] then
                                        has = has + 1
                                    else
                                        tinsert(row.missing, {
                                            name = member.name,
                                            point = member.point,
                                            class = member.class,
                                        })
                                    end
                                end
                            elseif buffInfo.countMode == "personalBuff" then
                                local rule = GetPersonalBuffRule(rosterInfo)
                                if rule then
                                    total = total + 1
                                    if GetAuraState(member.auraState, rule) then
                                        has = has + 1
                                    else
                                        tinsert(row.missing, {
                                            name = member.name,
                                            point = member.point,
                                            expected = GetPersonalBuffText(rule),
                                            class = member.class,
                                        })
                                    end
                                end
                            elseif ShouldCountMember(buffInfo, rosterInfo) then
                                total = total + 1
                                if GetAuraState(member.auraState, buffInfo) then
                                    has = has + 1
                                else
                                    tinsert(row.missing, {
                                        name = member.displayName or member.name,
                                        point = member.point,
                                        class = member.class,
                                    })
                                end
                            end
                        end
                    end
                    row.has = has
                    row.total = total
                    row.count:SetText(has .. "/" .. total)
                    if total == 0 then
                        row.bar:SetMinMaxValues(0, 1)
                        row.bar:SetValue(0)
                        row.bar:SetStatusBarColor(.35, .35, .35, .6)
                        row.count:SetTextColor(.5, .5, .5)
                    elseif has >= total then
                        row.bar:SetMinMaxValues(0, 1)
                        row.bar:SetValue(1)
                        row.bar:SetStatusBarColor(0, 1, 0, .6)
                        row.count:SetTextColor(1, 1, 1)
                    else
                        row.bar:SetMinMaxValues(0, total)
                        row.bar:SetValue(has)
                        row.bar:SetStatusBarColor(1, 1, 0, .6)
                        row.count:SetTextColor(1, 1, 1)
                    end
                end
            end
        end
    end

    function TJ.SetBuffMonitorShown(shown)
        monitorSaved.show = shown and 1 or 0
        if TJ.BuffMonitorToggleButton then
            TJ.BuffMonitorToggleButton:Update()
        end
        UpdateMonitor()
    end

    local function CancelBurstPotionMonitorReset()
        burstPotionResetGeneration = burstPotionResetGeneration + 1
        burstPotionResetPending = nil
    end

    local function ClearBurstPotionMonitor()
        wipe(burstPotionUsed)
        burstPotionActive = nil
        UpdateMonitor()
    end

    function TJ.StartBurstPotionMonitor()
        if burstPotionResetPending then
            CancelBurstPotionMonitorReset()
            wipe(burstPotionUsed)
        end
        burstPotionActive = true
        UpdateMonitor()
    end

    function TJ.ResetBurstPotionMonitor()
        CancelBurstPotionMonitorReset()
        ClearBurstPotionMonitor()
    end

    function TJ.ScheduleBurstPotionMonitorReset()
        burstPotionResetGeneration = burstPotionResetGeneration + 1
        local generation = burstPotionResetGeneration
        burstPotionResetPending = true
        After(BURST_POTION_RESET_DELAY, function()
            if not burstPotionResetPending or burstPotionResetGeneration ~= generation then return end
            burstPotionResetPending = nil
            ClearBurstPotionMonitor()
        end)
    end

    if not TJ.IsForever then
        TJ.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(self, event, ...)
            if not IsInRaid(1) then return end
            local _, subevent, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID = ...
            local playerGUID
            if TJ.IsMOP and subevent == "SPELL_CAST_SUCCESS" then
                playerGUID = sourceGUID
            elseif TJ.IsWLK and (subevent == "SPELL_AURA_APPLIED" or subevent == "SPELL_AURA_REFRESH") then
                playerGUID = destGUID
            end
            if not playerGUID or not burstPotionInfo.auraID[spellID] or not TJ.raidRosterGUID[playerGUID] then
                return
            end
            if burstPotionResetPending then
                CancelBurstPotionMonitorReset()
                wipe(burstPotionUsed)
            end
            burstPotionUsed[playerGUID] = burstPotionUsed[playerGUID] or {}
            local potions = burstPotionUsed[playerGUID]
            potions[spellID] = (potions[spellID] or 0) + 1
            burstPotionActive = true
            UpdateMonitor()
        end)
    end

    UpdateMonitor()
    C_Timer.NewTicker(1, UpdateMonitor)
end)
