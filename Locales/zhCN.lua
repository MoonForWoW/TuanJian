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
        "|cff00FF00" ..[[12月19日更新 v2.3.8]] ,
        [[-自动修改职责：该功能现在不会对野德生效]] ,
        [[-<无限>BUFF监控：增加灵魂石；力量祝福现在会忽略兽王/射击猎]] ,
        [[-<无限>修正元素磨刀石物品ID]] ,
        " " ,
        "|cff00FF00" ..[[12月17日更新 v2.3.7]] ,
        [[-<无限>BUFF监控：增加药剂检测；修正猎人常驻BUFF会漏掉野兽守护的问题]] ,
        [[-<无限>消耗品：惩戒骑和增强萨增加巫师之油、暗影之油、元素清除药水]] ,
        [[-<无限>消耗品：坦克增加黑标美味朗姆酒、阿尔萨斯的礼物]] ,
        " " ,
        "|cff00FF00" ..[[12月11日更新 v2.3.4]] ,
        [[-<无限>消耗品：增加一键添加购物清单]] ,
        [[-<无限>消耗品：价格现在会在完整扫描后立刻刷新]],
        [[-<无限>消耗品：猫德和熊德增加武器附魔物品]],
        [[-<无限>BUFF监控：增加显示食物和合剂]] ,
        " " ,
        "|cff00FF00" ..[[12月8日更新 v2.3.3]] ,
        [[-<无限>消耗品：过滤器现在可以过滤具体物品]] ,
        [[-<无限>消耗品：现在可以调节消耗品界面高度（在界面右下角）]] ,
        " " ,
        "|cff00FF00" ..[[12月7日更新 v2.3.2]] ,
        [[-<无限>增加功能：消耗品清单（数据参考了NGA帖子：全dps职业团本战备物资参考）]],
        [[-团队：在单人或小队状态现在也可查看成员的装备详情]],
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
