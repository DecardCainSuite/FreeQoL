-- Checks for 0.4.0: requests (summons, invitations), automation (battlegrounds, containers), quest list.
-- Run: python tests/run.py . tests/test_automation.lua
local ns = NS
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end

FIRE("ADDON_LOADED", "FreeQoL")
FIRE("PLAYER_LOGIN")
local p = ns.P()
local errors0 = #(FreeQoLDB.errors or {})

-- ------------------------------------------------------------ pure helpers
local w = ns.ParseWords("Foo, bar ,, BAZ;qux")
eq("words", table.concat(w, "|"), "foo|bar|baz|qux")
eq("words empty", #ns.ParseWords(""), 0)
local ids = ns.ParseIDSet("12, 34x 56")
eq("ids", (ids[12] and 1 or 0) + (ids[34] and 1 or 0) + (ids[56] and 1 or 0), 3)
eq("whisper match", ns.WhisperMatches("hey INV please", { "inv" }), true)
eq("whisper no match", ns.WhisperMatches("hello", { "inv" }), false)
eq("whisper no words", ns.WhisperMatches("inv", {}), false)

local sp = { acceptSummons = true, summonInInstances = false }
eq("summon off", ns.SummonAllowed({ acceptSummons = false }, false, false, true, false), false)
eq("summon ok", ns.SummonAllowed(sp, false, false, true, false), true)
eq("summon instance refused", ns.SummonAllowed(sp, true, false, true, false), false)
eq("summon instance allowed", ns.SummonAllowed({ acceptSummons = true, summonInInstances = true }, true, false, true, false), true)
eq("summon in combat", ns.SummonAllowed(sp, false, true, true, false), false)
eq("summon cannot teleport", ns.SummonAllowed(sp, false, false, false, false), false)
eq("summon shift", ns.SummonAllowed(sp, false, false, true, true), false)

eq("invite declined stranger", ns.InviteDeclined({ blockInvites = true }, false), true)
eq("invite kept friend", ns.InviteDeclined({ blockInvites = true }, true), false)
eq("invite off", ns.InviteDeclined({ blockInvites = false }, false), false)

eq("invite alone", ns.CanInviteNow(false, true, 0, false), true)
eq("invite not leader", ns.CanInviteNow(true, false, 2, false), false)
eq("invite party full", ns.CanInviteNow(true, true, 5, false), false)
eq("invite party room", ns.CanInviteNow(true, true, 4, false), true)
eq("invite raid room", ns.CanInviteNow(true, true, 39, true), true)
eq("invite raid full", ns.CanInviteNow(true, true, 40, true), false)

eq("rate empty", ns.InviteRateOK({}, 10), true)
eq("rate five in a minute", ns.InviteRateOK({ 0, 0, 0, 0, 0 }, 10), false)
eq("rate too soon", ns.InviteRateOK({ 9 }, 10), false)
eq("rate spaced", ns.InviteRateOK({ 5 }, 10), true)
eq("rate old ones", ns.InviteRateOK({ 1, 1, 1, 1, 1 }, 100), true)

eq("bg release", ns.ShouldReleaseInBG({ releaseInBG = true }, true, false, false, false, false), true)
eq("bg release off", ns.ShouldReleaseInBG({ releaseInBG = false }, true, false, false, false, false), false)
eq("bg release outside", ns.ShouldReleaseInBG({ releaseInBG = true }, false, false, false, false, false), false)
eq("bg release offered", ns.ShouldReleaseInBG({ releaseInBG = true }, true, false, false, true, false), false)
eq("bg release self res", ns.ShouldReleaseInBG({ releaseInBG = true }, true, false, true, false, false), false)
eq("bg release hardcore", ns.ShouldReleaseInBG({ releaseInBG = true }, true, true, false, false, false), false)

local cp = { openItemIDs = "100, 200", openAllContainers = false }
eq("container by id", ns.ContainerWanted(cp, 200, 15, 0), true)
eq("container not listed", ns.ContainerWanted(cp, 300, 1, 2), false)
eq("container all off", ns.ContainerWanted(cp, 300, 1, 2), false)
local ca = { openItemIDs = "", openAllContainers = true }
eq("container all", ns.ContainerWanted(ca, 300, 1, 2), true)
eq("bag never", ns.ContainerWanted(ca, 301, 1, 0), false)
eq("other class", ns.ContainerWanted(ca, 302, 2, 0), false)

local qd = { questListMode = "deny", questIDs = "10, 11" }
eq("deny listed", ns.QuestAllowed(qd, 10), false)
eq("deny other", ns.QuestAllowed(qd, 12), true)
eq("deny unknown", ns.QuestAllowed(qd, nil), true)
local qa = { questListMode = "allow", questIDs = "10" }
eq("allow listed", ns.QuestAllowed(qa, 10), true)
eq("allow other", ns.QuestAllowed(qa, 12), false)
eq("allow unknown", ns.QuestAllowed(qa, nil), false)
eq("list off", ns.QuestAllowed({ questListMode = "off", questIDs = "10" }, 10), true)

-- ------------------------------------------------------------ handlers
-- summons
local confirmed = 0
C_SummonInfo = { ConfirmSummon = function() confirmed = confirmed + 1 end,
                 GetSummonConfirmSummoner = function() return "Megas Magisos" end,
                 GetSummonConfirmAreaName = function() return "Orgrimmar" end }
IsInInstance = function() return false end
UnitAffectingCombat = function() return false end
PlayerCanTeleport = function() return true end
IsShiftKeyDown = function() return false end
p.acceptSummons = true
FIRE("CONFIRM_SUMMON")
eq("summon taken", confirmed, 1)
p.acceptSummons = false
FIRE("CONFIRM_SUMMON")
eq("summon left alone when off", confirmed, 1)
p.acceptSummons = true

-- whispered invitations
local invited = {}
C_PartyInfo = { InviteUnit = function(name) invited[#invited + 1] = name end }
IsInGroup = function() return false end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
UnitIsGroupLeader = function() return false end
GetTime = function() return NOWT or 1000 end
p.inviteWhispers = true
p.inviteKeywords = "inv"
FIRE("CHAT_MSG_WHISPER", "inv pls", "Megas Magisos")
eq("whisper invited with its own name", invited[1], "Megas Magisos")
NOWT = 1001
FIRE("CHAT_MSG_WHISPER", "inv", "Other One")
eq("debounce: no second invite at once", #invited, 1)
NOWT = 1010
FIRE("CHAT_MSG_WHISPER", "hello", "Third One")
eq("no keyword, no invite", #invited, 1)
p.inviteKeywords = ""
NOWT = 1020
FIRE("CHAT_MSG_WHISPER", "inv", "Fourth One")
eq("no keywords set, nothing", #invited, 1)
p.inviteKeywords = "inv"

-- party invitations
local declined, hid = 0, 0
DeclineGroup = function() declined = declined + 1 end
StaticPopup_Hide = function() hid = hid + 1 end
C_FriendList = { GetFriendInfo = function(n) if n == "Ami Proche" then return { name = n } end end }
C_GuildInfo = { MemberExistsByName = function(n) return n == "Frere Guilde" end }
p.blockInvites = true
FIRE("PARTY_INVITE_REQUEST", "Inconnu Total")
eq("stranger declined", declined, 1)
FIRE("PARTY_INVITE_REQUEST", "Ami Proche")
eq("friend kept", declined, 1)
FIRE("PARTY_INVITE_REQUEST", "Frere Guilde")
eq("guild kept", declined, 1)
p.blockInvites = false

-- battleground release
local repop = 0
RepopMe = function() repop = repop + 1 end
ResurrectGetOfferer = function() return nil end
C_PvP = { IsBattleground = function() return true end }
UnitIsDeadOrGhost = function() return true end
p.releaseInBG = true
FIRE("PLAYER_DEAD")
for _, fn in ipairs(TIMERS or {}) do fn() end
TIMERS = {}
eq("released in battleground", repop, 1)
p.releaseInBG = false

-- containers: one at a time, out of combat
local used = {}
NUM_BAG_SLOTS = 0
C_Container = {
    GetContainerNumSlots = function() return 2 end,
    GetContainerItemInfo = function(bag, slot)
        if slot == 1 and not CONSUMED then return { itemID = 100, isLocked = false } end
        return nil
    end,
    UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot; CONSUMED = true end,
}
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(id) return id, "", "", "", "", 15, 0 end
InCombatLockdown = function() return false end
p.openContainers = true
p.openItemIDs = "100"
FIRE("BAG_UPDATE_DELAYED")
local guard = 0
while TIMERS and #TIMERS > 0 and guard < 10 do
    local fn = table.remove(TIMERS, 1)
    fn()
    guard = guard + 1
end
eq("container opened once", #used, 1)
eq("container right slot", used[1], "0:1")
p.openContainers = false
p.openItemIDs = ""
CONSUMED = false

-- quest list and sharing: the list lookup goes through GetQuestID
GetQuestID = function() return 10 end
local accepted = 0
QuestGetAutoAccept = function() return false end
AcceptQuest = function() accepted = accepted + 1 end
p.autoQuests = true
p.questListMode = "deny"
p.questIDs = "10"
FIRE("QUEST_DETAIL")
eq("listed quest not accepted", accepted, 0)
p.questListMode = "off"
FIRE("QUEST_DETAIL")
eq("quest accepted with list off", accepted, 1)
p.autoQuests = false


-- trainer: the purchase only goes ahead for the list the player confirmed
local svc = { { "Fireball", "available", cost = 100 }, { "Frost Nova", "used", cost = 0 }, { "Blizzard", "available", cost = 250 }, { "Mining", "available", cost = 50, prof = true } }
GetNumTrainerServices = function() return #svc end
GetTrainerServiceInfo = function(i) return svc[i][1], svc[i][2] end
GetTrainerServiceCost = function(i) return svc[i].cost, svc[i].prof or false end
GetMoney = function() return 1000 end
local bought, shown = {}, nil
BuyTrainerService = function(i) bought[#bought + 1] = i end
StaticPopup_Show = function(which, text, _, data) shown = { which = which, text = text, data = data } end
FIRE("TRAINER_UPDATE")
-- the popup's OnAccept receives the confirmed list; start from a list built like the button does
local confirmed = { total = 350, { index = 1, cost = 100 }, { index = 3, cost = 250 } }
StaticPopupDialogs["FREEQOL_LEARN_ALL"].OnAccept(nil, confirmed)
eq("bought last to first", table.concat(bought, ","), "3,1")
bought = {}
local stale = { total = 100, { index = 1, cost = 100 } }
StaticPopupDialogs["FREEQOL_LEARN_ALL"].OnAccept(nil, stale)
eq("stale list refused", #bought, 0)

eq("no runtime errors", #(FreeQoLDB.errors or {}) - errors0, 0)
for _, e in ipairs(FreeQoLDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
io.write(string.format("0.4.0 automation: %d passed, %d failed\n", pass, fail))
