-- Free QoL - options window (LibFreeUI): free-standing (/fqol) or inside Free Hub.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeQoLOptions", title = "Free QoL", sub = "Quality of life", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 780, h = 600,
                     nav = {
                         { "Helpers", { { "ranks", "Spell ranks" }, { "loot", "Loot" }, { "merchants", "Merchants" }, { "gear", "Durability and duels" },
                                        { "quests", "Quests and resurrection" }, { "requests", "Requests" }, { "auto", "Automation" } } },
                         { false, { { "profiles", "Profiles" } } },
                     } })
-- kit.o.tabs = { { "main", "Helpers" }, { "profiles", "Profiles" } }   -- 0.2: two tabs; 0.3: side list (LibFreeUI 6)

local function P() return ns.P() end
local function Get(k) return function() return P()[k] end end
local function Set(k) return function(v) P()[k] = v; kit:Refresh() end end

local function Build()
    local pages = kit:Build()
    local c = kit:Column(pages.ranks)
    c:Section("Spell ranks")
    c:Switch("New ranks replace old ones on the bars", Get("uprank"), Set("uprank"))
    c:Switch("Pet spells too", Get("uprankPet"), Set("uprankPet"))
    c:Switch("Say it in chat", Get("uprankReport"), Set("uprankReport"))
    c:Hint("Only a spell whose best rank just changed is swapped: a lower rank you put on a bar on purpose stays. Waits for the end of a fight. /fqol uprank checks now.", true)

    c = kit:Column(pages.loot)
    c:Section("Faster auto loot")
    c:Switch("Take all the loot at once", Get("fastLoot"), Set("fastLoot"))
    c:Slider("Delay between corpses (s)", Get("fastLootDelay"), function(v) P().fastLootDelay = math.floor(v * 10 + 0.5) / 10 end, { lo = 0.1, hi = 0.3, step = 0.1, min = 0.1, max = 0.3 })
    c:Switch("Turn the game's auto loot on", Get("autoLootCVar"), function(v)
        P().autoLootCVar = v
        if v and SetCVar then pcall(SetCVar, "autoLootDefault", "1") end
        kit:Refresh()
    end)
    c:Hint("Works with the game's auto loot: the items are taken before the loot window is drawn. Hold the auto-loot key (Shift) to loot by hand. Lower delays are faster but may miss items; 0.3 is the safe value.", true)
    c:Section("Warnings")
    c:Switch("No \"Bind on Pickup\" question when alone", Get("skipBindConfirm"), Set("skipBindConfirm"))
    c:Hint("Only when you are not in a group.", true)

    c = kit:Column(pages.merchants)
    c:Section("Merchants")
    c:Switch("Repair everything", Get("repair"), Set("repair"))
    c:Switch("Use guild money when allowed", Get("repairGuild"), Set("repairGuild"))
    c:Switch("Sell grey items", Get("sellJunk"), Set("sellJunk"))
    c:Switch("Say what it cost and earned", Get("merchantReport"), Set("merchantReport"))
    c:Hint("Hold Shift while opening a merchant to do neither.", true)

    c = kit:Column(pages.gear)
    c:Section("Durability")
    c:Switch("Warn when equipment gets low", Get("durability"), Set("durability"))
    c:Slider("Warn under (%)", Get("durabilityAt"), function(v) P().durabilityAt = math.floor(v) end, { lo = 5, hi = 60, step = 5, min = 1, max = 99 })
    c:Section("Duels")
    c:Switch("Decline duel requests", Get("declineDuels"), Set("declineDuels"))

    c = kit:Column(pages.quests)
    c:Section("Quests")
    c:Switch("Gold coin on the most valuable reward", Get("bestReward"), Set("bestReward"))
    c:Switch("Accept and hand in quests by themselves", Get("autoQuests"), Set("autoQuests"))
    c:Hint("Hold Shift when talking to the NPC to do it yourself. A reward with several choices is always left to you.", true)
    c:Section("Resurrection")
    c:Switch("Accept resurrections out of combat", Get("autoResurrect"), Set("autoResurrect"))
    c:Section("Quest list")
    c:Choice(nil, { { "off", "Off" }, { "deny", "Never these" }, { "allow", "Only these" } }, Get("questListMode"), Set("questListMode"))
    c:Input("Quest IDs (comma-separated)", Get("questIDs"), Set("questIDs"))
    c:Hint("Used with the automation above: \"Never these\" skips the listed quests, \"Only these\" takes nothing else. Quests with several rewards stay yours.", true)
    c:Section("Sharing")
    c:Switch("Share accepted quests with my group", Get("shareQuests"), Set("shareQuests"))
    c:Hint("Only when someone is in your group, and not in combat. Each quest is offered once.", true)

    c = kit:Column(pages.requests)
    c:Section("Summons")
    c:Switch("Accept summons", Get("acceptSummons"), Set("acceptSummons"))
    c:Switch("Also inside instances", Get("summonInInstances"), Set("summonInInstances"))
    c:Hint("Never in combat, and never when you cannot teleport. Hold Shift to answer by yourself.", true)
    c:Section("Party invitations")
    c:Switch("Decline invitations from strangers", Get("blockInvites"), Set("blockInvites"))
    c:Hint("Friends and guild members are always let through.", true)
    c:Section("Whispered invitations")
    c:Switch("Invite whispers that contain a keyword", Get("inviteWhispers"), Set("inviteWhispers"))
    c:Input("Keywords (comma-separated)", Get("inviteKeywords"), Set("inviteKeywords"))
    c:Hint("Invites only when you are alone or the group leader, not to a full group. At most 5 invitations a minute.", true)

    c = kit:Column(pages.auto)
    c:Section("Battlegrounds")
    c:Switch("Release at once after death", Get("releaseInBG"), Set("releaseInBG"))
    c:Hint("Only in a battleground, and never when a resurrection is offered or you can resurrect yourself.", true)
    c:Section("Dialogs")
    c:Switch("Type DELETE in the delete box", Get("fillDelete"), Set("fillDelete"))
    c:Hint("Only fills the box: you still press the button.", true)
    c:Switch("Skip cinematics and movies", Get("skipCinematics"), Set("skipCinematics"))
    c:Section("Containers")
    c:Switch("Open the containers listed below", Get("openContainers"), Set("openContainers"))
    c:Input("Item IDs (comma-separated)", Get("openItemIDs"), Set("openItemIDs"))
    c:Switch("Also every container that is not a bag", Get("openAllContainers"), Set("openAllContainers"))
    c:Hint("Out of combat, one at a time. Bags are never opened.", true)
    c:Section("Trainers")
    c:Switch("Learn all button at class trainers", Get("trainerLearnAll"), Set("trainerLearnAll"))
    c:Hint("Shows the number of spells and the total first. Never buys without your yes.", true)

    kit:ProfilesPage(pages.profiles, { mgr = function() return ns.profiles end, title = "Free QoL" })
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeQoL", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)
function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeQoL", DoBuild)
    kit:Refresh()
end
