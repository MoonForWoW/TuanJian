local AddonName, ns = ...

ns.Interface =  "Interface\\AddOns\\" .. AddonName .. "\\"

local GetAddOnMetadata = GetAddOnMetadata or C_AddOns.GetAddOnMetadata
ns.ver = "v" .. GetAddOnMetadata(AddonName, "Version")

local L = setmetatable({}, {
    __index = function(table, key)
        return tostring(key)
    end
})
ns.L = L

local c1 = "|cff" .. "ffff66"
ns.c1 = c1

do --简体说明书
    ns.instructionsText = {
        "|cff00BFFF< 说明书 >（本插件支持MOP/CTM/WLK/时光服）",
        " ",
        "|cffFFFFFF-作者：|r苍穹之霜",
        "|cffFFFFFF-打开命令：|r/TuanJian或/TJ，或游戏设置里绑定按键。小地图图标：" .. "|T" .. ns.Interface .. "Media\\icon\\icon.png:0|t",
        "|cffFFFFFF-快捷操作：|r右键输入框可以清除内容",
        " ",
        -- "|cff00FF00" ..[[]] ,
        -- [[]] ,
        -- [[]] ,
        -- [[]] ,
        -- " " ,
    }
    ns.updateText_now = {

    }
    ns.updateText_before = {
        "|cff00FF00" ..[[12月8日更新 v2.3.3]] ,
        [[-<无限>消耗品：过滤器现在可以过滤具体物品]] ,
        [[-<无限>消耗品：现在可以调节消耗品界面高度（在界面右下角）]] ,
        " " ,
        "|cff00FF00" ..[[12月7日更新 v2.3.2]] ,
        [[-<无限>增加功能：消耗品清单（数据参考了NGA帖子：全dps职业团本战备物资参考）]],
        [[-团队：在单人或小队状态现在也可查看成员的装备详情]],
        " " ,
        "|cff00FF00" ..[[11月23日更新 v2.3.1]] ,
        [[-<无限>已适配无限服]] ,
        " " ,
        "|cff00FF00" ..[[10月17日更新 v2.2.5]] ,
        [[-增加战斗分析：施法记录（支持从死亡记录里跳转）]],
        [[-<时光>观星坦克减伤链：增加熊+防骑、DKT+ZST组合]] ,
        [[-<时光>尤格萨隆站位图：站位编号调整为对应钟点方位]],
        [[-<时光>尤格萨隆：增加自动标记P2死缠目标]],
    }
end

local l = GetLocale()
if (l == "zhTW" or l == "enUS") then return end

local L = {}

do
    L["显示悬浮框"] = true
    L["悬浮框缩放"] = true
    L["调整悬浮框UI的大小。"] = true
    L["悬浮框层级"] = true
    L["左键：打开/关闭主界面"] = true
    L["右键：打开设置"] = true
    L["左键拖动：移动悬浮框"] = true
end
