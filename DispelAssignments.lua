local _, ns = ...
if not TJ.IsForever then return end

local L = ns.L
local tasks = {
    { name = L["驱散魔法"], spell = 527, classes = { "PRIEST", "PALADIN" } },
    { name = L["驱毒"], spell = 526, classes = { "SHAMAN", "DRUID", "PALADIN" } },
    { name = L["驱诅咒"], spell = 475, classes = { "MAGE", "DRUID" } },
}

local function GroupText(groups)
    return L["%s队"]:format(table.concat(groups, ","))
end

local function PlayerText(v)
    return "|c" .. select(4, GetClassColor(v.class)) .. TJ.GetIconAndName(v) .. "|r"
end

function TJ.CreateDispelPage()
    local page = CreateFrame("Frame", nil, TJ.MainFrame)
    page:SetAllPoints()
    page:Hide()
    TuanJian.dispelAssignments = TuanJian.dispelAssignments or {}
    local db = TuanJian.dispelAssignments
    local cells = {}

    -- 团队名单包含离线成员，只有离队后才需要补位。
    local function ReadAssignments()
        for _, cell in ipairs(cells) do
            local name = db[cell.index]
            local v = TJ.raidRosterInfo[TJ.raidRosterName[name]]
            cell.member = v and v.name == name and v or nil
        end
    end

    local function FinishEditing()
        for _, cell in ipairs(cells) do
            if cell:HasFocus() then cell:ClearFocus() end
        end
    end

    function page.Fill()
        FinishEditing()
        local limit = math.min(8, math.ceil(#TJ.raidRosterInfo / 5))
        -- 重新计算自动安排，保留手动指定的负责人。
        db.auto = db.auto or {}
        for i in pairs(db.auto) do db[i] = nil end
        wipe(db.auto)
        ReadAssignments()

        -- 同一人承担同队的多种驱散只算一个小队。
        local loads, assigned = {}, {}
        for group = 1, limit do assigned[group] = {} end
        local function CountGroup(group, name)
            if not assigned[group][name] then
                assigned[group][name] = true
                loads[name] = (loads[name] or 0) + 1
            end
        end
        for _, cell in ipairs(cells) do
            if cell.group > limit then break end
            if cell.member then CountGroup(cell.group, cell.member.name) end
        end

        local candidates = {}
        for _, task in ipairs(tasks) do
            local list = {}
            for _, v in ipairs(TJ.SortRaidRosterInfo(task.classes)) do
                if v.role ~= "MAINTANK" and v.combatRole ~= "TANK" and not TJ.Istank(v) then
                    list[#list + 1] = v
                end
            end
            candidates[task] = list
        end
        for _, cell in ipairs(cells) do
            if cell.group > limit then break end
            if not cell.member then
                local best, bestLoad, bestCoverage
                for _, v in ipairs(candidates[cell.task]) do
                    -- 优先复用本队负责人，再按负责队数、能兼顾的空位和所在小队选择。
                    local load = assigned[cell.group][v.name] and -1 or (loads[v.name] or 0)
                    local coverage = 0
                    for i = cell.index, cell.group * #tasks do
                        if not cells[i].member and TJ.ValueInTable(cells[i].task.classes, v.class) then
                            coverage = coverage + 1
                        end
                    end
                    if not best or load < bestLoad
                        or (load == bestLoad and coverage > bestCoverage)
                        or (load == bestLoad and coverage == bestCoverage
                            and v.subgroup == cell.group and best.subgroup ~= cell.group) then
                        best, bestLoad, bestCoverage = v, load, coverage
                    end
                end
                if best then
                    db[cell.index] = best.name
                    db.auto[cell.index] = true
                    CountGroup(cell.group, best.name)
                end
            end
        end
        page.Refresh()
    end

    function page.GetMessages(preview)
        if not preview then FinishEditing() end
        ReadAssignments()
        local lines, whispers = {}, {}
        for _, task in ipairs(tasks) do
            local groups, players, parts = {}, {}, {}
            for _, cell in ipairs(cells) do
                local v = cell.member
                if cell.task == task and v then
                    if not groups[v.name] then
                        players[#players + 1] = v
                        groups[v.name] = {}
                    end
                    table.insert(groups[v.name], cell.group)
                end
            end
            for _, v in ipairs(players) do
                local teams = GroupText(groups[v.name])
                local name = preview and PlayerText(v) or v.name
                parts[#parts + 1] = name .. "(" .. teams .. ")"
                whispers[#whispers + 1] = { player = v.name, quest = task.name .. " " .. teams }
            end
            if #parts > 0 then
                lines[#lines + 1] = task.name .. L["："] .. table.concat(parts, L["，"])
            end
        end
        return { lines }, whispers
    end

    local function SavePlayer(self)
        if TJ.lastfocus == self then
            TJ.lastfocus = nil
            if TJ.FramePlayerList then TJ.FramePlayerList:Hide() end
        end
        local name = TJ.ClearCode(self:GetText())
        local v = TJ.raidRosterInfo[TJ.raidRosterName[name]]
        if name == "" or (v and v.name == name and TJ.ValueInTable(self.task.classes, v.class)) then
            if db.auto and db[self.index] ~= name then db.auto[self.index] = nil end
            db[self.index] = name ~= "" and name or nil
        end
        page.Refresh()
    end

    -- 沿用 BUFF 页的表头和行距，按三列输入框的总宽度居中。
    local editWidth, gap, groupWidth = 100, 15, 45
    local previousTitle = page:CreateFontString(nil, "OVERLAY")
    previousTitle:SetPoint("TOPRIGHT", TJ.MainFrame, "TOP", (groupWidth - #tasks * (editWidth + gap)) / 2, -40)
    previousTitle:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    previousTitle:SetText(L["小队"])
    previousTitle:SetTextColor(1, .82, 0)
    for group = 1, 8 do
        local title = page:CreateFontString(nil, "OVERLAY")
        title:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        title:SetSize(groupWidth, 20)
        title:SetJustifyH("RIGHT")
        title:SetText(GroupText({ group }))
        title:SetPoint("TOPRIGHT", previousTitle, "BOTTOMRIGHT", 0, -10)
        previousTitle = title
        local previous = title
        for _, task in ipairs(tasks) do
            local cell = CreateFrame("EditBox", nil, page, TJ.editTemplate)
            TJ.SetEditStickyFocus(cell)
            cell.index, cell.task, cell.group = #cells + 1, task, group
            cells[cell.index] = cell
            cell:SetSize(editWidth, 20)
            cell:SetAutoFocus(false)
            cell:SetPoint("LEFT", previous, "RIGHT", gap, 0)
            previous = cell
            if group == 1 then
                local label = cell:CreateFontString(nil, "OVERLAY")
                label:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                label:SetPoint("BOTTOM", cell, "TOP", 0, 10)
                label:SetTextColor(1, .82, 0)
                label:SetWordWrap(false)
                label:SetText(task.name)
            end
            cell:HookScript("OnEditFocusGained", function(self)
                GameTooltip:Hide()
                TJ.lastfocus = self
                TJ.ListPlayer(self, self.task.classes)
            end)
            cell:HookScript("OnEditFocusLost", SavePlayer)
            cell:SetScript("OnEnterPressed", EditBox_ClearFocus)
            cell:SetScript("OnTabPressed", function(self)
                cells[self.index % #cells + 1]:SetFocus()
            end)
            cell:SetScript("OnMouseDown", function(self, button)
                if button == "RightButton" then
                    self:SetEnabled(false)
                    self:ClearFocus()
                    db[self.index] = nil
                    if db.auto then db.auto[self.index] = nil end
                    GameTooltip:Hide()
                    page.Refresh()
                end
            end)
            cell:SetScript("OnMouseUp", function(self) self:SetEnabled(true) end)
            cell:HookScript("OnHide", EditBox_ClearFocus)
        end
    end

    function page.Refresh()
        ReadAssignments()
        for _, cell in ipairs(cells) do
            if not cell:HasFocus() then
                local v, name = cell.member, db[cell.index]
                if v then
                    cell:SetText(TJ.GetIconAndName(v))
                    local r, g, b = GetClassColor(v.class)
                    cell:SetTextColor(r, g, b)
                else
                    cell:SetText(name or "")
                    cell:SetTextColor(1, name and .45 or 1, name and .45 or 1)
                end
                cell:SetCursorPosition(0)
            end
        end
    end

    function page.Reset()
        FinishEditing()
        wipe(db)
        page.Refresh()
    end

    local reset = CreateFrame("Button", nil, page)
    reset:SetSize(18, 18)
    reset:SetPoint("BOTTOMRIGHT", -20, 23)
    reset:SetNormalTexture("Interface/RaidFrame/ReadyCheck-NotReady")
    reset:SetHighlightTexture("Interface/RaidFrame/ReadyCheck-NotReady")
    reset:SetScript("OnClick", function()
        TJ.PlaySound(1)
        page.Reset()
    end)
    reset:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["重置"])
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", GameTooltip_Hide)
    page:SetScript("OnShow", function()
        TJ.exportTJButton_UpdateShow()
        page.Refresh()
    end)
    return page
end
