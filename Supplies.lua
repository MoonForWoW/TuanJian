local addonName, ns = ...

local GetItemCount = GetItemCount or (C_Item and C_Item.GetItemCount)
local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
if not TJ.IsForever then return end

local L = ns.L
local expandIcon = ns.Interface .. "Media\\textures\\supplies-expand.tga"
local collapseIcon = ns.Interface .. "Media\\textures\\supplies-collapse.tga"
local items = {
    [13512] = { L["超级能量合剂"], L["法伤+150"] },
    [13511] = { L["精炼智慧合剂"], L["法力上限+2000"] },
    [13510] = { L["泰坦合剂"], L["生命上限+1200"] },
    [13513] = { L["多重抗性合剂"], L["全抗性+25"] },
    [21546] = { L["神圣能量药剂"], L["神圣法伤+40"] },
    [13455] = { L["强效石盾药水"], L["护甲+2000 (2分钟)"] },
    [9036] = { L["抗魔药水"], L["全抗性+50 (3分钟)"] },
    [13442] = { L["强效怒气药水"], L["怒气+45，力量+60 (2分钟)"] },
    [250333] = { L["强效牧师药剂"], L["治疗+40"] },
    [249870] = { L["先知茶"], L["治疗+44"] },
    [250066] = { L["翱翔的潘普洛纳"], L["智力+20"] },
    [250067] = { L["蝙蝠肉碎"], L["智力+20"] },
    [250075] = { L["史前手撕迅猛龙肉"], L["智力+20"] },
    [13444] = { L["特效法力药水"], L["回蓝1350~2250"] },
    [11952] = { L["夜龙之息"], L["恢复生命和法力"] },
    [20747] = { L["次级法力之油"], L["每5秒回蓝10，治疗+20"] },
    [274273] = { L["自然精准合剂"], L["耐力+30，命中+2%"] },
    [274274] = { L["自然侵攻合剂"], L["耐力+30，暴击+2%"] },
    [274275] = { L["自然精确合剂"], L["耐力+30，精准+2%"] },
    [274276] = { L["自然迅捷合剂"], L["耐力+30，急速+2%"] },
    [13452] = { L["猫鼬药剂"], L["敏捷+25，暴击+2%"] },
    [12451] = { L["魂能之力"], L["力量+30"] },
    [9206] = { L["强效力量药剂"], L["力量+25"] },
    [250351] = { L["灰熊药剂"], L["力量+25，暴击+2%"] },
    [9187] = { L["强效敏捷药剂"], L["敏捷+25"] },
    [12460] = { L["魂能之击"], L["攻强+40"] },
    [12820] = { L["冬泉火酒"], L["近战攻强+35"] },
    [246948] = { L["提纯火酒"], L["近战攻强+35"] },
    [250329] = { L["密集阵药剂"], L["生命+400，护甲+500"] },
    [9088] = { L["阿尔萨斯的礼物"], L["暗抗+10，概率触发易伤"] },
    [250341] = { L["强效魔血药剂"], L["每5秒回蓝20"] },
    [13454] = { L["强效奥法药剂"], L["法伤+35"] },
    [250343] = { L["自然能量药剂"], L["自然法伤+40"] },
    [6373] = { L["火力药剂"], L["火焰法伤+10"] },
    [250337] = { L["夜枭药剂"], L["智力+25，暴击+2%"] },
    [250338] = { L["先知药剂"], L["精神+25，暴击+2%"] },
    [250348] = { L["巨鲸药剂"], L["精神+25，暴击+2%"] },
    [20452] = { L["沙漠肉丸子"], L["力量+20"] },
    [250071] = { L["冒热气的雄鹿排"], L["力量+20"] },
    [250070] = { L["熊肉普切塔"], L["力量+20"] },
    [21023] = { L["迪尔格的超美味奇美拉肉片"], L["耐力+25"] },
    [250068] = { L["美味海龟肉汤"], L["耐力+20"] },
    [21151] = { L["黑标美味朗姆酒"], L["耐力+15"] },
    [250072] = { L["迅击肉排"], L["敏捷+20"] },
    [250069] = { L["黑椒侧腹肉"], L["敏捷+20"] },
    [13935] = { L["烤鲑鱼"], L["法伤+28"] },
    [13933] = { L["炖龙虾"], L["法伤+28"] },
    [250943] = { L["特效狂乱药水"], L["攻强+80 (30秒)"] },
    [250937] = { L["特效法术爆破药水"], L["法伤+47 (30秒)"] },
    [9224] = { L["屠魔药水"], L["对恶魔攻强+180 (5分钟)"] },
    [250955] = { L["屠兽药水"], L["对野兽攻强+180 (5分钟)"] },
    [250954] = { L["元素清除药水"], L["对元素法伤+105 (5分钟)"] },
    [20520] = { L["黑暗符文"], L["回蓝900~1500"] },
    [12662] = { L["恶魔符文"], L["回蓝900~1500"] },
    [18262] = { L["元素磨刀石"], L["近战暴击+2%"] },
    [12404] = { L["致密磨刀石"], L["武器伤害+8"] },
    [12643] = { L["致密平衡石"], L["武器伤害+8"] },
    [20750] = { L["巫师之油"], L["法强+24"] },
    [3824] = { L["暗影之油"], L["概率施放暗影箭"] },
    [17708] = { L["冰霜之力药剂"], L["冰霜法伤+15"] },
    [9264] = { L["暗影之力药剂"], L["暗影法伤+40"] },
    [7676] = { L["蓟叶茶"], L["回能100"] },
}

-- 每个选项是一件物品或一套物品；同套内必须全部携带。
local roleGroups = {
    TANK = { { "守护药剂", false, 250329 } },
}
local mana = { "回蓝药剂", false, 250341 }
local crit = { "属性药剂", L["互斥"], 250351, 13452, 250337, 250338, 250348 }
local meleeStatElixirs = { "属性药剂", L["任选一套"], { 13452, 12451 }, { 13452, 9206 }, { 250351, 9187 } }
local spell = { "法强药剂", false, { 13454, 250343, 6373 } }
local recovery = { "回复道具", L["共享冷却"], 20520, 12662 }
local healingElixir = { "法强药剂", false, 250333 }
local healingFood = { "食物", L["互斥"], 249870, 250066, 250067, 250075 }
local function potions(...)
    local group = { "药水", L["共享冷却"], ... }
    table.insert(group, 9036)
    return group
end
local manaPotion = potions(13444)
local tankPotions = potions(13455)
local manaOil = { "武器附魔", false, 20747 }
local holyDamage = { "法强药剂", false, { 13454, 21546 } }
local staminaFood = { "食物", L["互斥"], 21023, 250068 }
local specialItems = { "特殊物品", false, 9088, 21151 }
local strengthFood = { "食物", L["互斥"], 20452, 250071, 250070 }
local agilityFood = { "食物", L["互斥"], 250072, 250069 }
local attackPower = { "攻强药剂", L["互斥"], 12460, 12820, }
local warriorFlasks = { "合剂", L["互斥"], 13510, 274273, 274274, 274275, 274276, }
local tankFlasks = { "合剂", L["互斥"], 13510, 13513 }
local meleeWeaponStones = { "武器附魔", L["互斥"], 18262, 12404, 12643 }
local hybridWeaponEnchants = { "武器附魔", L["互斥"], 18262, 12404, 12643, 20750, 3824 }
local warriorBurst = potions(13442, 250943, 9224, 250955)
local casterFlask = { "合剂", false, 13512 }
local casterFood = { "食物", L["互斥"], 13935, 13933 }
local casterOil = { "武器附魔", false, 20750 }
local casterPotions = potions(250937, 250954, 13444)
local physicalBurst = potions(250943, 9224, 250955)
local physicalManaPotions = potions(250943, 9224, 250955, 13444)
local hybridPotions = potions(250943, 9224, 250955, 250954, 13444)
local energyTea = { "回复道具", false, 7676 }
local shadowElixirs = { "法强药剂", false, { 13454, 9264 } }
local fireElixirs = { "法强药剂", false, { 13454, 6373 } }

local function casterSpec(name, index, elixirs)
    return {
        name = name,
        talentIndex = index,
        role = "DAMAGER",
        casterFlask,
        crit,
        elixirs,
        mana,
        casterFood,
        casterOil,
        casterPotions,
        recovery,
    }
end

local function healerSpec(name, index)
    return {
        name = name,
        talentIndex = index,
        role = "HEALER",
        { "合剂", false, 13511 },
        crit,
        healingElixir,
        mana,
        healingFood,
        manaOil,
        manaPotion,
        recovery,
    }
end

local function rogueSpec(name, index)
    return {
        name = name,
        talentIndex = index,
        role = "DAMAGER",
        warriorFlasks,
        meleeStatElixirs,
        attackPower,
        agilityFood,
        meleeWeaponStones,
        physicalBurst,
        energyTea,
    }
end

local hunterFlasks = { unpack(warriorFlasks) }
table.insert(hunterFlasks, 4, 13511)

local function rangedHunterSpec(name, index)
    return {
        name = name,
        talentIndex = index,
        role = "DAMAGER",
        hunterFlasks,
        { "属性药剂", false, 13452 },
        mana,
        agilityFood,
        physicalManaPotions,
        recovery,
    }
end
local lists = {
    enhancement = {
        name = L["增强"],
        talentIndex = 2,
        role = "DAMAGER",
        { "合剂", L["互斥"], 13512, 274273, 274274, 274275, 274276 },
        meleeStatElixirs,
        attackPower,
        spell,
        mana,
        { "食物", L["互斥"], 20452, 250071, 250070, 250066, 250067, 250075 },
        hybridWeaponEnchants,
        hybridPotions,
        recovery,
    },
    elemental = {
        name = L["元素"],
        talentIndex = 1,
        role = "DAMAGER",
        { "合剂", false, 13512 },
        crit,
        spell,
        mana,
        { "食物", L["互斥"], 13935, 13933 },
        { "武器附魔", false, 20750 },
        casterPotions,
        recovery,
    },
    restoration = {
        name = L["恢复"],
        talentIndex = 3,
        role = "HEALER",
        { "合剂", false, 13511 },
        crit,
        healingElixir,
        mana,
        healingFood,
        manaOil,
        manaPotion,
        recovery,
    },
    paladinHoly = {
        name = L["神圣"],
        talentIndex = 1,
        role = "HEALER",
        { "合剂", false, 13511 },
        crit,
        healingElixir,
        mana,
        healingFood,
        manaOil,
        manaPotion,
        recovery,
    },
    paladinProtection = {
        name = L["防护"],
        talentIndex = 2,
        role = "TANK",
        { "合剂", L["互斥"], 13510, 13512, 13513 },
        meleeStatElixirs,
        holyDamage,
        mana,
        staminaFood,
        specialItems,
        { "武器附魔", false, 20750 },
        tankPotions,
        recovery,
    },
    paladinRetribution = {
        name = L["惩戒"],
        talentIndex = 3,
        role = "DAMAGER",
        { "合剂", L["互斥"], 13512, 274273, 274274, 274275, 274276 },
        meleeStatElixirs,
        attackPower,
        holyDamage,
        mana,
        { "食物", L["互斥"], 20452, 250071, 250070, 13935, 13933 },
        hybridWeaponEnchants,
        hybridPotions,
        recovery,
    },
    warriorArms = {
        name = L["武器"],
        talentIndex = 1,
        role = "DAMAGER",
        warriorFlasks,
        meleeStatElixirs,
        attackPower,
        strengthFood,
        meleeWeaponStones,
        warriorBurst,
    },
    warriorFury = {
        name = L["狂怒"],
        talentIndex = 2,
        role = "DAMAGER",
        warriorFlasks,
        meleeStatElixirs,
        attackPower,
        strengthFood,
        meleeWeaponStones,
        warriorBurst,
    },
    warriorProtection = {
        name = L["防护"],
        talentIndex = 3,
        role = "TANK",
        tankFlasks,
        meleeStatElixirs,
        attackPower,
        staminaFood,
        specialItems,
        meleeWeaponStones,
        tankPotions,
    },
    hunterBeastMastery = rangedHunterSpec(L["野兽控制"], 1),
    hunterMarksmanship = rangedHunterSpec(L["射击"], 2),
    hunterSurvival = {
        name = L["生存"],
        talentIndex = 3,
        role = "DAMAGER",
        hunterFlasks,
        meleeStatElixirs,
        attackPower,
        agilityFood,
        meleeWeaponStones,
        physicalManaPotions,
        recovery,
    },
    rogueAssassination = rogueSpec(L["奇袭"], 1),
    rogueCombat = rogueSpec(L["战斗"], 2),
    rogueSubtlety = rogueSpec(L["敏锐"], 3),
    priestDiscipline = healerSpec(L["戒律"], 1),
    priestHoly = healerSpec(L["神圣"], 2),
    priestShadow = casterSpec(L["暗影"], 3, shadowElixirs),
    mageArcane = casterSpec(L["奥术"], 1, { "法强药剂", false, 13454 }),
    mageFire = casterSpec(L["火焰"], 2, fireElixirs),
    mageFrost = casterSpec(L["冰霜"], 3, { "法强药剂", false, { 13454, 17708 } }),
    warlockAffliction = casterSpec(L["痛苦"], 1, shadowElixirs),
    warlockDemonology = casterSpec(L["恶魔学识"], 2, shadowElixirs),
    warlockDestruction = casterSpec(L["毁灭"], 3, { "法强药剂", false, { 13454, 6373, 9264 } }),
    druidBalance = casterSpec(L["平衡"], 1, { "法强药剂", false, { 13454, 250343 } }),
    druidFeral = {
        name = L["野性（猫）"],
        talentIndex = 2,
        icon = "Interface/Icons/Ability_Druid_CatForm",
        role = "DAMAGER",
        warriorFlasks,
        meleeStatElixirs,
        attackPower,
        agilityFood,
        meleeWeaponStones,
        physicalBurst,
    },
    druidBear = {
        name = L["野性（熊）"],
        talentIndex = 2,
        role = "TANK",
        tankFlasks,
        meleeStatElixirs,
        attackPower,
        staminaFood,
        specialItems,
        meleeWeaponStones,
        tankPotions,
    },
    druidRestoration = healerSpec(L["恢复"], 3),
}

for _, list in pairs(lists) do
    if roleGroups[list.role] then
        for _, group in ipairs(roleGroups[list.role]) do
            table.insert(list, 2, group)
        end
    end
end

local classes = {
    SHAMAN = { name = L["萨满祭司"], "enhancement", "elemental", "restoration" },
    PALADIN = { name = L["圣骑士"], "paladinHoly", "paladinProtection", "paladinRetribution" },
    WARRIOR = { name = L["战士"], "warriorArms", "warriorFury", "warriorProtection" },
    HUNTER = { name = L["猎人"], "hunterBeastMastery", "hunterMarksmanship", "hunterSurvival" },
    ROGUE = { name = L["潜行者"], "rogueAssassination", "rogueCombat", "rogueSubtlety" },
    PRIEST = { name = L["牧师"], "priestDiscipline", "priestHoly", "priestShadow" },
    MAGE = { name = L["法师"], "mageArcane", "mageFire", "mageFrost" },
    WARLOCK = { name = L["术士"], "warlockAffliction", "warlockDemonology", "warlockDestruction" },
    DRUID = { name = L["德鲁伊"], "druidBalance", "druidFeral", "druidBear", "druidRestoration" },
}
local classOrder = { "PALADIN", "WARRIOR", "SHAMAN", "HUNTER", "DRUID", "ROGUE", "PRIEST", "MAGE", "WARLOCK", }
local categoryLabels = {
    ["合剂"] = L["合剂"],
    ["属性药剂"] = L["属性药剂"],
    ["攻强药剂"] = L["攻强药剂"],
    ["法强药剂"] = L["法强药剂"],
    ["回蓝药剂"] = L["回蓝药剂"],
    ["守护药剂"] = L["守护药剂"],
    ["食物"] = L["食物"],
    ["特殊物品"] = L["特殊物品"],
    ["武器附魔"] = L["武器附魔"],
    ["药水"] = L["药水"],
    ["回复道具"] = L["回复道具"],
}
local categoryNames = {
    "合剂", "属性药剂", "攻强药剂", "法强药剂", "回蓝药剂", "守护药剂",
    "食物", "特殊物品", "武器附魔", "药水", "回复道具",
}
-- 新分类尚未指定位置时，自动追加到过滤器末尾。
local categoryItems = {}
for _, name in ipairs(categoryNames) do
    categoryItems[name] = {}
end
for _, class in ipairs(classOrder) do
    for _, key in ipairs(classes[class]) do
        lists[key].class = class
        for _, group in ipairs(lists[key]) do
            local name = group[1]
            if not categoryItems[name] then
                categoryItems[name] = {}
                table.insert(categoryNames, name)
                categoryLabels[name] = L[name]
            end
            local ids = categoryItems[name]
            for i = 3, #group do
                local option = group[i]
                for _, id in ipairs(type(option) == "table" and option or { option }) do
                    if not tContains(ids, id) then table.insert(ids, id) end
                end
            end
        end
    end
end

local function coloredClassName(class)
    local color = select(4, GetClassColor(class))
    return "|c" .. color .. classes[class].name .. "|r"
end

local function label(parent, size, point, x, y, heading, relativePoint)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetPoint(point, parent, relativePoint or point, x, y)
    text:SetFont(BIAOGE_TEXT_FONT, size, "OUTLINE")
    if heading then
        text:SetTextColor(1, .82, 0)
    else
        text:SetTextColor(1, 1, 1)
    end
    text:SetWordWrap(false)
    return text
end

local function formatAuctionPrice(copper)
    local silverIcon = "|TInterface/MoneyFrame/UI-SilverIcon:10|t"
    local totalSilver = math.floor(copper / 100)
    if totalSilver == 0 then
        return (copper > 0 and "<1" or "0") .. silverIcon
    end
    local gold = math.floor(totalSilver / 100)
    local silver = totalSilver % 100
    if gold == 0 then return silver .. silverIcon end
    local goldText = gold .. "|TInterface/MoneyFrame/UI-GoldIcon:10|t"
    if silver == 0 then return goldText end
    return goldText .. " " .. silver .. silverIcon
end

local openAuctionFrame = TJ.GetOpenAuctionFrame

local pendingAuctionItem
local function openItemListings(frame, id)
    local key = C_AuctionHouse.MakeItemKey(id)
    local info = C_AuctionHouse.GetItemKeyInfo(key)
    if not info then
        pendingAuctionItem = id
        return
    end
    pendingAuctionItem = nil
    local detail = info.isCommodity and frame.CommoditiesBuyFrame or frame.ItemBuyFrame
    local alreadyOpen = detail and detail:IsVisible()
    if not alreadyOpen and frame.SearchBar and not frame.SearchBar:IsVisible() and AuctionHouseFrameBuyTab then
        AuctionHouseFrameBuyTab:Click()
    end
    frame:SelectBrowseResult({ itemKey = key, minPrice = 0, totalQuantity = 0 })
    if alreadyOpen then
        -- 切换到同类物品时详情面板不会重新触发 OnShow，需刷新新物品的挂单。
        local context = info.isCommodity and AuctionHouseSearchContext.BuyCommodities or AuctionHouseSearchContext.BuyItems
        frame:RefreshSearchResults(context, key)
    end
end

local function searchAuctionHouse(row)
    local frame = openAuctionFrame()
    if not frame then return end

    if frame == AuctionHouseFrame then
        TJ.PlaySound(1)
        openItemListings(frame, row.id)
    elseif BrowseName and AuctionFrameTab1 and AuctionFrameBrowse_Search then
        TJ.PlaySound(1)
        AuctionFrameTab1:Click()
        if BrowseResetButton then BrowseResetButton:Click() end
        BrowseName:SetText(GetItemInfo(row.id) or items[row.id][1])
        AuctionFrameBrowse_Search()
    end
end

local function tooltip(row)
    GameTooltip:SetOwner(row, TJ.ButtonIsInRight(row) and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. row.itemID)
    if openAuctionFrame() then
        GameTooltip:AddLine(L["点击：在拍卖行搜索此物品。"], 1, .82, 0, true)
    end
    GameTooltip:AddLine(L["Alt+右键：隐藏此物品。"], 1, .82, 0, true)
    GameTooltip:Show()
end

function TJ.CreateSuppliesPage()
    local page = CreateFrame("Frame", nil, TJ.MainFrame)
    page:SetAllPoints()
    page:Hide()
    local db = TuanJian.supplies
    local hiddenItems = db.hiddenItems
    if not hiddenItems["特殊物品"] then
        hiddenItems["特殊物品"] = {
            [9088] = hiddenItems["特殊药剂"] and hiddenItems["特殊药剂"][9088],
            [21151] = hiddenItems["特殊食物"] and hiddenItems["特殊食物"][21151],
        }
    end
    for name, ids in pairs(categoryItems) do
        hiddenItems[name] = hiddenItems[name] or {}
        if db.hiddenGroups and db.hiddenGroups[name] then
            for _, id in ipairs(ids) do hiddenItems[name][id] = true end
        end
    end
    db.hiddenGroups = nil
    local character = TJ.playerDB.supplies
    if not lists[character.spec] then
        local _, class = UnitClass("player")
        character.spec = (classes[class] or classes.SHAMAN)[1]
    end

    local scroll = CreateFrame("ScrollFrame", nil, page, TJ.scrollTemplate)
    local borderGap = 4
    scroll:SetPoint("TOPLEFT", 16, -92 - borderGap)
    scroll:SetPoint("BOTTOMRIGHT", -34, 15)
    local border = CreateFrame("Frame", nil, page, "BackdropTemplate")
    border:SetPoint("TOPLEFT", scroll, "TOPLEFT", -borderGap, borderGap)
    border:SetPoint("BOTTOMRIGHT", scroll.ScrollBar, "BOTTOMRIGHT", borderGap, -borderGap)
    border:SetBackdrop({ edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })
    border:SetBackdropBorderColor(.45, .45, .45, .8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll:HookScript("OnSizeChanged", function(_, width) content:SetWidth(width) end)
    local columns = CreateFrame("Frame", nil, page)
    columns:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT", 0, borderGap)
    columns:SetPoint("BOTTOMRIGHT", scroll, "TOPRIGHT", 0, borderGap)
    columns:SetHeight(22)
    local headerFontSize = 15
    local rowFontSize = 14
    local attributeLeft = -315
    local attributeWidth = 160
    label(columns, headerFontSize, "LEFT", 6, 0, true):SetText(L["物品"])
    local function attributeLabel(parent, size, heading)
        local text = label(parent, size, "LEFT", attributeLeft, 0, heading, "RIGHT")
        text:SetWidth(attributeWidth)
        text:SetJustifyH("LEFT")
        return text
    end
    attributeLabel(columns, headerFontSize, true):SetText(L["效果"])
    label(columns, headerFontSize, "RIGHT", -120, 0, true):SetText(L["已有"])
    label(columns, headerFontSize, "RIGHT", -6, 0, true):SetText(L["价格"])

    local buttons, views = {}, {}
    local menu = ns.LibBG
    local classDropdown = menu:Create_UIDropDownMenu(nil, page)
    classDropdown:SetWidth(120)
    classDropdown:SetPoint("BOTTOMLEFT", columns, "TOPLEFT", 0, 11)
    menu:UIDropDownMenu_SetAnchor(classDropdown, 0, 0, "TOPLEFT", classDropdown, "BOTTOMLEFT")
    local refresh
    local filter = TJ.CreateButton(page)
    filter:SetSize(78, 22)
    filter:SetText(L["过滤器"])
    filter:SetPoint("BOTTOMRIGHT", columns, "TOPRIGHT", 26, 11)
    menu:UIDropDownMenu_SetAnchor(filter, 0, 0, "TOP", filter, "BOTTOM")
    filter:SetScript("OnClick", function(self)
        TJ.PlaySound(1)
        if menu:IsOpen(self) then
            menu:Close()
            return
        end
        local options = {}
        for _, name in ipairs(categoryNames) do
            local ids, hidden = categoryItems[name], hiddenItems[name]
            local function allSelected()
                for _, id in ipairs(ids) do
                    if hidden[id] then return false end
                end
                return true
            end
            local function toggleCategory()
                local hideAll = allSelected() or nil
                for _, id in ipairs(ids) do hidden[id] = hideAll end
                refresh()
            end
            local submenu = {
                {
                    text = L["全选"],
                    isNotRadio = true,
                    keepShownOnClick = true,
                    checked = allSelected,
                    func = toggleCategory,
                },
                { separator = true },
            }
            for _, id in ipairs(ids) do
                local icon = select(5, GetItemInfoInstant(id)) or 134400
                table.insert(submenu, {
                    text = ("|T%s:16:16|t %s"):format(icon, GetItemInfo(id) or items[id][1]),
                    tooltipLink = "item:" .. id,
                    isNotRadio = true,
                    keepShownOnClick = true,
                    checked = function() return not hidden[id] end,
                    func = function()
                        hidden[id] = not hidden[id] or nil
                        refresh()
                    end,
                })
            end
            table.insert(options, {
                text = categoryLabels[name],
                notCheckable = true,
                menuList = submenu,
                keepShownOnClick = true,
                func = toggleCategory,
                textGray = function()
                    local hiddenCount = 0
                    for _, id in ipairs(ids) do
                        if hidden[id] then hiddenCount = hiddenCount + 1 end
                    end
                    if hiddenCount == #ids then return .45 end
                    if hiddenCount > 0 then return .72 end
                end,
            })
        end
        menu:EasyMenu(options, self, self, 0, 0, "MENU", 2)
    end)
    filter:SetScript("OnHide", function(self)
        if menu:IsOpen(self) then menu:Close() end
    end)
    local emptyText = label(content, rowFontSize, "TOP", 0, -12)
    emptyText:SetText(L["请在过滤器中勾选要显示的物品。"])
    local visibleRows = {}
    local shoppingItemIDs = {}
    local shopping = TJ.CreateButton(page)
    shopping:SetSize(78, 22)
    shopping:SetText(L["购物清单"])
    shopping:SetPoint("RIGHT", filter, "LEFT", -4, 0)
    do
        local function listName(prefix)
            local spec = lists[character.spec]
            return (prefix or L["消耗品"]) .. " - " .. classes[spec.class].name .. " - " .. spec.name
        end
        shopping:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, TJ.ButtonIsInRight(self) and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
            GameTooltip:SetText(L["购物清单"])
            GameTooltip:AddLine(listName(), 1, .82, 0)
            GameTooltip:AddLine(L["将当前专精的物品添加到Auctionator插件的购物清单。"], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        shopping:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local function appendShoppingItems(manager, name, oldName, ids, names)
            if not manager:GetIndexForName(name) then
                if manager:GetIndexForName(oldName) then
                    manager:GetByName(oldName):Rename(name)
                else
                    manager:Create(name)
                end
            end
            local list = manager:GetByName(name)
            local terms, seen = {}, {}
            for _, id in ipairs(ids) do
                local term = '"' .. names[id] .. '"'
                if not seen[term] and not list:GetIndexForItem(term) then
                    seen[term] = true
                    table.insert(terms, term)
                end
            end
            if #terms > 0 then list:AppendItems(terms) end
            ns.SendSystemMessage(L["购物清单「%s」新增 %d 项。"]:format(name, #terms))
        end
        shopping:SetScript("OnClick", function()
            TJ.PlaySound(1)
            local manager = Auctionator and Auctionator.Shopping and Auctionator.Shopping.ListManager
            if not manager then ns.SendSystemMessage(L["请先启用Auctionator插件。"]) return end
            if #shoppingItemIDs == 0 then ns.SendSystemMessage(L["当前没有可添加的物品。"]) return end
            local name, oldName = listName(), listName(L["团减助手"])
            local ids = CopyTable(shoppingItemIDs)
            local names, missing = {}, {}
            for _, id in ipairs(ids) do
                names[id] = GetItemInfo(id)
                if not names[id] then missing[id] = true end
            end
            if not next(missing) then
                appendShoppingItems(manager, name, oldName, ids, names)
                return
            end

            shopping:Disable()
            shopping:RegisterEvent("ITEM_DATA_LOAD_RESULT")
            shopping:SetScript("OnEvent", function(self, _, id, success)
                if not missing[id] then return end
                missing[id] = nil
                names[id] = success and GetItemInfo(id)
                if names[id] and next(missing) then return end
                self:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
                self:SetScript("OnEvent", nil)
                self:Enable()
                if names[id] then
                    appendShoppingItems(manager, name, oldName, ids, names)
                else
                    ns.SendSystemMessage(L["物品名称加载失败，请重新添加购物清单。"])
                end
            end)
            for id in pairs(missing) do
                C_Item.RequestLoadItemDataByID(id)
            end
        end)
    end
    local toggleAll = TJ.CreateButton(page)
    toggleAll:SetSize(78, 22)
    toggleAll:SetPoint("RIGHT", shopping, "LEFT", -4, 0)
    toggleAll:SetScript("OnClick", function()
        TJ.PlaySound(1)
        for _, name in ipairs(categoryNames) do
            db.collapsed[name] = toggleAll.collapse or nil
        end
        scroll:SetVerticalScroll(0)
        refresh()
    end)

    local function build(spec)
        local groups = {}
        for index, group in ipairs(lists[spec]) do
            local header = CreateFrame("Button", nil, content)
            local bg = header:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.18, .28, .37, .4)
            header:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
            header.toggleIcon = header:CreateTexture(nil, "ARTWORK")
            header.toggleIcon:SetSize(16, 16)
            header.toggleIcon:SetPoint("LEFT", 4, 0)
            header.title = label(header, 15, "LEFT", 23, 0, true)
            header.toggleIcon:SetVertexColor(header.title:GetTextColor())
            header.status = label(header, 15, "RIGHT", -6, 0)
            header:SetScript("OnClick", function()
                TJ.PlaySound(1)
                local folded = db.collapsed
                folded[group[1]] = not folded[group[1]] or nil
                refresh()
            end)
            local view = { header = header, options = {} }
            groups[index] = view
            for i = 3, #group do
                local option = group[i]
                local rows = {}
                table.insert(view.options, rows)
                for _, id in ipairs(type(option) == "table" and option or { option }) do
                    local row = CreateFrame("Button", nil, content)
                    row.id = id
                    row.icon = row:CreateTexture(nil, "ARTWORK")
                    row.icon:SetSize(18, 18)
                    row.icon:SetPoint("LEFT", 10, 0)
                    row.name = label(row, rowFontSize, "LEFT", 34, 0)
                    row.name:SetPoint("RIGHT", row, "RIGHT", attributeLeft - 6, 0)
                    row.name:SetJustifyH("LEFT")
                    attributeLabel(row, rowFontSize):SetText(items[id][2])
                    row.count = label(row, rowFontSize, "RIGHT", -120, 0)
                    row.price = label(row, rowFontSize, "RIGHT", -6, 0)
                    row.price:SetWidth(108)
                    row.price:SetJustifyH("RIGHT")
                    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                    row:SetScript("OnClick", function(self, button)
                        if button == "LeftButton" and IsShiftKeyDown() then
                            local _, link = GetItemInfo(self.id)
                            TJ.InsertLink(link or ("|Hitem:%d|h[%s]|h"):format(self.id, items[self.id][1]))
                            return
                        end
                        if button == "RightButton" and IsAltKeyDown() then
                            hiddenItems[group[1]][self.id] = true
                            TJ.PlaySound(1)
                            GameTooltip:Hide()
                            refresh()
                            return
                        end
                        searchAuctionHouse(self)
                    end)
                    row:SetScript("OnEnter", tooltip)
                    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    table.insert(rows, row)
                end
            end
        end
        return groups
    end

    local pending = {}
    local function refreshPrices()
        local api = Auctionator and Auctionator.API and Auctionator.API.v1
        for _, row in ipairs(visibleRows) do
            local price = api and api.GetAuctionPriceByItemID and api.GetAuctionPriceByItemID(addonName, row.id)
            row.price:SetText(price and formatAuctionPrice(price) or (Auctionator and L["暂无价格"] or L["-"]))
        end
    end
    local function hideGroup(view)
        view.header:Hide()
        for _, rows in ipairs(view.options) do
            for _, row in ipairs(rows) do row:Hide() end
        end
    end
    refresh = function()
        local spec = character.spec
        views[spec] = views[spec] or build(spec)
        local y = 0
        local anyExpanded = false
        local function place(frame, height)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
            frame:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
            frame:SetHeight(height)
            frame:Show()
            y = y + height
        end
        wipe(pending)
        wipe(visibleRows)
        wipe(shoppingItemIDs)
        local function showGroup(view, group)
            local folded = db.collapsed[group[1]]
            local header = view.header
            header:Hide()
            header.toggleIcon:SetTexture(folded and expandIcon or collapseIcon)
            header.title:SetText(categoryLabels[group[1]] .. (group[2] and L["（%s）"]:format(group[2]) or ""))
            local ready = false
            local hidden = hiddenItems[group[1]]
            for n, rows in ipairs(view.options) do
                local hideSet = false
                if group[2] == L["任选一套"] then
                    for _, row in ipairs(rows) do
                        if hidden[row.id] then hideSet = true break end
                    end
                end
                local complete = true
                local visible = false
                for _, row in ipairs(rows) do
                    local id, item = row.id, items[row.id]
                    local selected = not hideSet and not hidden[id]
                    local count
                    if selected then
                        table.insert(shoppingItemIDs, id)
                        visible = true
                        if not header:IsShown() then place(header, 22) end
                        count = GetItemCount(id, false)
                        if count == 0 then complete = false end
                    end
                    if folded or not selected then
                        row:Hide()
                    else
                        place(row, 22)
                        row.itemID = id
                        local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(id)
                        if not name then pending[id] = true end
                        local prefix = #rows > 1 and #view.options > 1 and L["%d："]:format(n) or ""
                        row.name:SetText(prefix .. (name or item[1]))
                        row.icon:SetTexture(icon or select(5, GetItemInfoInstant(id)) or 134400)
                        row.count:SetText(count)
                        local brightness = count == 0 and .55 or 1
                        row.count:SetTextColor(brightness, brightness, brightness)
                        table.insert(visibleRows, row)
                    end
                end
                if visible and complete then ready = true end
            end
            header.status:SetText(ready and "|cff77dd88" .. L["已携带"] .. "|r" or L["未备齐"])
            if header:IsShown() then
                y = y + 3
                anyExpanded = anyExpanded or not folded
            end
        end
        for index, view in ipairs(views[spec]) do
            local group = lists[spec][index]
            showGroup(view, group)
        end
        refreshPrices()
        toggleAll.collapse = anyExpanded
        local enabled = y > 0
        if toggleAll:IsEnabled() ~= enabled then
            toggleAll:SetEnabled(enabled)
        end
        emptyText:SetShown(y == 0)
        toggleAll:SetText(anyExpanded and L["全部折叠"] or L["全部展开"])
        content:SetHeight(math.max(40, y))
        content:SetWidth(math.max(1, scroll:GetWidth()))
        for key, button in pairs(buttons) do
            local selected = key == spec
            button:SetShown(lists[key].class == lists[spec].class)
            button.icon:SetDesaturated(not selected)
            button.selectedMark:SetShown(selected)
        end
        classDropdown:SetText(coloredClassName(lists[spec].class))
    end

    local function selectSpec(key)
        local previous = character.spec
        if previous == key then return end
        if menu:IsOpen(filter) then menu:Close() end
        for _, view in ipairs(views[previous]) do
            hideGroup(view)
        end
        db.lastSpec[lists[previous].class] = previous
        character.spec = key
        scroll:SetVerticalScroll(0)
        refresh()
    end
    menu:UIDropDownMenu_Initialize(classDropdown, function()
        for _, class in ipairs(classOrder) do
            local current = lists[character.spec].class == class
            menu:UIDropDownMenu_AddButton({
                text = coloredClassName(class),
                checked = current,
                func = function()
                    if current then return end
                    local last = lists[db.lastSpec[class]]
                    selectSpec(last and last.class == class and db.lastSpec[class] or classes[class][1])
                end
            })
        end
    end)

    local function createSpecButton(key, i)
        local button = CreateFrame("Button", nil, page)
        buttons[key] = button
        button:SetSize(30, 30)
        button:SetPoint("LEFT", classDropdown, "RIGHT", 8 + (i - 1) * 32, 0)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetPoint("TOPLEFT", 2, -2)
        button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        button.icon:SetTexture(lists[key].icon or TJ.talentIcon[lists[key].class][lists[key].talentIndex])
        button.selectedMark = button:CreateTexture(nil, "BACKGROUND")
        button.selectedMark:SetSize(38, 38)
        button.selectedMark:SetPoint("CENTER", button.icon)
        button.selectedMark:SetTexture("Interface/SpellActivationOverlay/IconAlert")
        button.selectedMark:SetTexCoord(2 / 256, 130 / 256, 71 / 256, 135 / 256)
        button.selectedMark:SetDesaturated(true)
        button.selectedMark:SetBlendMode("ADD")
        button.selectedMark:SetVertexColor(.12, .72, 1)
        button:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square", "ADD")
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(lists[key].name)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function()
            if character.spec ~= key then TJ.PlaySound(1) end
            selectSpec(key)
        end)
    end
    for _, class in ipairs(classOrder) do
        local specs = classes[class]
        for i, key in ipairs(specs) do createSpecButton(key, i) end
    end

    -- 拖动调整消耗品页高度
    do
        local main = TJ.MainFrame
        local previousHeight, startY, startHeight
        local resize = CreateFrame("Button", nil, page)
        resize:SetSize(18, 18)
        resize:SetPoint("BOTTOMRIGHT", -1, 1)
        resize:SetNormalTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Down")
        resize:SetHighlightTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Highlight")
        resize:SetPushedTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Up")

        local function setHeightKeepingTop(height)
            local delta = main:GetHeight() - height
            if delta == 0 then return end
            local point, relativeTo, relativePoint, x, y = main:GetPoint()
            main:SetHeight(height)
            if not point:find("TOP") then
                -- 沿用主窗口的锚点，仅补偿高度变化引起的顶边位移。
                local offset = point:find("BOTTOM") and delta or delta / 2
                main:SetPoint(point, relativeTo, relativePoint, x, y + offset)
            end
        end
        local function setPageHeight(height)
            setHeightKeepingTop(math.min(1000, math.max(previousHeight, math.floor(height + .5))))
        end
        local function moveIntoView()
            local left, bottom, width, height = main:GetRect()
            local right, top = left + width, bottom + height
            for _, tab in ipairs(TJ.tabButtons) do
                local button = tab.button
                if button:IsShown() then
                    right = math.max(right, button:GetRight())
                    bottom = math.min(bottom, button:GetBottom())
                end
            end
            local scale = UIParent:GetEffectiveScale() / main:GetEffectiveScale()
            local dx = math.max(-left, math.min(0, UIParent:GetWidth() * scale - right))
            local dy = math.min(UIParent:GetHeight() * scale - top, math.max(0, -bottom))
            if dx ~= 0 or dy ~= 0 then
                local point, relativeTo, relativePoint, x, y = main:GetPoint()
                main:SetPoint(point, relativeTo, relativePoint, x + dx, y + dy)
            end
        end
        local function dragHeight()
            local _, y = GetCursorPosition()
            setPageHeight(startHeight + (startY - y) / main:GetEffectiveScale())
        end
        local function stopResize()
            if not startY then return end
            resize:SetScript("OnUpdate", nil)
            db.height = main:GetHeight()
            startY = nil
        end
        resize:RegisterForDrag("LeftButton")
        resize:SetScript("OnDragStart", function()
            startHeight = main:GetHeight()
            startY = select(2, GetCursorPosition())
            resize:SetScript("OnUpdate", dragHeight)
            GameTooltip:Hide()
        end)
        resize:SetScript("OnDragStop", stopResize)
        resize:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(L["上下拖动以调整界面高度"])
            GameTooltip:Show()
        end)
        resize:SetScript("OnLeave", function() GameTooltip:Hide() end)

        page:SetScript("OnShow", function()
            if TJ.UpdateMainFrameSizeFrame then TJ.UpdateMainFrameSizeFrame:SetScript("OnUpdate", nil) end
            previousHeight = main:GetHeight()
            if db.height then
                setPageHeight(db.height)
            end
            moveIntoView()
        end)
        page:SetScript("OnHide", function()
            stopResize()
            if previousHeight then setHeightKeepingTop(previousHeight) end
        end)
    end

    local priceTicker
    local function setPricePolling(active)
        if active then
            if not priceTicker then priceTicker = C_Timer.NewTicker(1, refreshPrices) end
        elseif priceTicker then
            priceTicker:Cancel()
            priceTicker = nil
        end
    end
    local queued = false
    page:SetScript("OnEvent", function(_, event, arg, success)
        if event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
            if pendingAuctionItem and arg == pendingAuctionItem and openAuctionFrame() == AuctionHouseFrame and AuctionHouseFrame then
                openItemListings(AuctionHouseFrame, arg)
            end
            return
        end
        if event == "AUCTION_HOUSE_CLOSED" then pendingAuctionItem = nil end
        if event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
            setPricePolling(event == "AUCTION_HOUSE_SHOW")
            refreshPrices()
            C_Timer.After(0, function()
                local row = GameTooltip:GetOwner()
                if GameTooltip:IsShown() and row and row:GetScript("OnEnter") == tooltip then
                    tooltip(row)
                end
            end)
            return
        end
        if event == "GET_ITEM_INFO_RECEIVED" and not (pending[arg] and success) then return end
        if event == "ADDON_LOADED" and arg ~= "Auctionator" then return end
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if page:IsVisible() then refresh() end
        end)
    end)
    page:HookScript("OnShow", function()
        TJ.exportTJButton_UpdateShow()
        page:RegisterEvent("BAG_UPDATE_DELAYED")
        page:RegisterEvent("GET_ITEM_INFO_RECEIVED")
        page:RegisterEvent("ADDON_LOADED")
        page:RegisterEvent("AUCTION_HOUSE_SHOW")
        page:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
        page:RegisterEvent("AUCTION_HOUSE_CLOSED")
        refresh()
        setPricePolling(openAuctionFrame())
    end)
    page:HookScript("OnHide", function()
        setPricePolling(false)
        pendingAuctionItem = nil
        page:UnregisterAllEvents()
    end)
    return page
end
