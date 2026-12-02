-- Free QoL - options window (LibFreeUI): free-standing (/fqol) or inside Free Hub.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeQoLOptions", title = "Free QoL", sub = "Quality of life", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 860, h = 700 })
kit.o.tabs = { { "main", "Helpers" }, { "profiles", "Profiles" } }

local function P() return ns.P() end
local function Get(k) return function() return P()[k] end end
local function Set(k) return function(v) P()[k] = v; kit:Refresh() end end

local function Build()
    local pages = kit:Build()
    local LX, RX, COLW = kit.LX, kit.RX, kit.COLW
    local p = pages.main
    kit:Caption(p, "Spell ranks", LX, 0)
    kit:SwitchRow(p, "New ranks replace old ones on the bars", LX, kit:Y(1), COLW, Get("uprank"), Set("uprank"))
    kit:SwitchRow(p, "Pet spells too", LX, kit:Y(2), COLW, Get("uprankPet"), Set("uprankPet"))
    kit:SwitchRow(p, "Say it in chat", LX, kit:Y(3), COLW, Get("uprankReport"), Set("uprankReport"))
    kit:Hint(p, "Only a spell whose best rank just changed is swapped: a lower rank you put on a bar on purpose stays. Waits for the end of a fight. /fqol uprank checks now.", LX, kit:Y(4) + 4, COLW)
    kit:Caption(p, "Durability", LX, kit:Y(6))
    kit:SwitchRow(p, "Warn when equipment gets low", LX, kit:Y(7), COLW, Get("durability"), Set("durability"))
    kit:SliderRow(p, "Warn under (%)", LX, kit:Y(8), COLW, Get("durabilityAt"), function(v) P().durabilityAt = math.floor(v) end,
        { lo = 5, hi = 60, step = 5, min = 1, max = 99 })

    kit:Caption(p, "Merchants", RX, 0)
    kit:SwitchRow(p, "Repair everything", RX, kit:Y(1), COLW, Get("repair"), Set("repair"))
    kit:SwitchRow(p, "Use guild money when allowed", RX, kit:Y(2), COLW, Get("repairGuild"), Set("repairGuild"))
    kit:SwitchRow(p, "Sell grey items", RX, kit:Y(3), COLW, Get("sellJunk"), Set("sellJunk"))
    kit:SwitchRow(p, "Say what it cost and earned", RX, kit:Y(4), COLW, Get("merchantReport"), Set("merchantReport"))
    kit:Hint(p, "Hold Shift while opening a merchant to do neither.", RX, kit:Y(5) + 4, COLW)
    kit:Caption(p, "Duels", RX, kit:Y(6))
    kit:SwitchRow(p, "Decline duel requests", RX, kit:Y(7), COLW, Get("declineDuels"), Set("declineDuels"))

    kit:Caption(p, "Quests", LX, kit:Y(10))
    kit:SwitchRow(p, "Gold coin on the most valuable reward", LX, kit:Y(11), COLW, Get("bestReward"), Set("bestReward"))
    kit:SwitchRow(p, "Accept and hand in quests by themselves", LX, kit:Y(12), COLW, Get("autoQuests"), Set("autoQuests"))
    kit:Hint(p, "Hold Shift when talking to the NPC to do it yourself. A reward with several choices is always left to you.", LX, kit:Y(13) + 4, COLW)
    kit:Caption(p, "Resurrection", RX, kit:Y(10))
    kit:SwitchRow(p, "Accept resurrections out of combat", RX, kit:Y(11), COLW, Get("autoResurrect"), Set("autoResurrect"))

    -- profiles (same page as the other Free addons)
    local pp = pages.profiles
    local PM = function() return ns.profiles end
    local function items(except)
        local out, m = {}, PM()
        if not m then return out end
        for _, name in ipairs(m:List()) do
            if not (except and name == m:Current()) then out[#out + 1] = { key = name, label = name } end
        end
        return out
    end
    kit:Caption(pp, "Profile", LX, 0)
    kit:Dropdown(pp, "This character", LX, kit:Y(1), COLW, function() return items(false) end,
        function() return PM() and PM():Current() end, function(v) if PM() then PM():Set(v); kit:Refresh() end end)
    kit:Dropdown(pp, "Copy settings", LX, kit:Y(2), COLW, function() return items(true) end,
        function() return "from another profile..." end, function(v) if PM() then PM():CopyFrom(v); kit:Refresh() end end)
    kit:Dropdown(pp, "Delete", LX, kit:Y(3), COLW, function() return items(true) end,
        function() return "choose a profile..." end, function(v) if PM() then PM():Delete(v); kit:Refresh() end end)
    local LFP = LibStub("LibFreeProfiles-1.0", true)
    local bExp = kit:Button(pp, "Export profile", 150, false, function()
        if LFP and PM() then LFP:ShowExport("Export Free QoL profile: " .. PM():Current(), PM():Export()) end
    end)
    bExp:SetPoint("TOPLEFT", RX, kit:Y(1)); kit:Flow(bExp, "TOPLEFT", RX, kit:Y(1))
    local bImp = kit:Button(pp, "Import profile", 150, false, function()
        if LFP and PM() then
            LFP:ShowImport("Import a Free QoL profile", "Imported", function(text, name)
                local ok, res = PM():Import(text, name)
                if ok then kit:Refresh() end
                return ok, res
            end)
        end
    end)
    bImp:SetPoint("LEFT", bExp, "RIGHT", 8, 0)
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeQoL", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)
function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeQoL", DoBuild)
    kit:Refresh()
end
