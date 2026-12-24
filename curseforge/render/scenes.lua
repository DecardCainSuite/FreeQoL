-- Free QoL: the game's side of a merchant, a trainer, a summon... with made-up data. The chat lines of the gallery are
-- the ones the addon printed when these events reached its own code.

SlashCmdList, UISpecialFrames = SlashCmdList or {}, UISpecialFrames or {}
local MONEY, REPAIR = 384215, 12040
function GetMoney() return MONEY end
function CanMerchantRepair() return true end
function GetRepairAllCost() return REPAIR, REPAIR > 0 end
function RepairAllItems() MONEY, REPAIR = MONEY - REPAIR, 0; Fire("PLAYER_MONEY") end
function CanGuildBankRepair() return false end
local BAG = { { "item:1", 3, 415 }, { "item:2", 5, 290 }, { "item:3", 2, 910 } }        -- grey items: link, count, price
C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(_, s) local i = BAG[s]; return i and { itemID = s, quality = 0, stackCount = i[2], hyperlink = i[1] } end,
}
C_Item = { GetItemInfo = function(l) for _, i in ipairs(BAG) do if i[1] == l then return l, l, 0, 1, 1, "", "", 5, "", 1, i[3] end end end,
           GetItemInfoInstant = function() end }
C_MerchantFrame = { SellAllJunkItems = function() BAG = {} end }
local WEAR = 100
function GetInventoryItemDurability() return WEAR, 100 end

-- the spellbook: Aimed Shot, then a higher rank from the trainer
local SPELLS = { [101] = { "Aimed Shot", "Rank 1" }, [102] = { "Aimed Shot", "Rank 2" }, [201] = { "Serpent Sting", "Rank 3" }, [202] = { "Serpent Sting", "Rank 4" } }
local BOOK, BAR, CURSOR = { 101, 201 }, { [1] = 101, [14] = 101, [3] = 201 }, nil
Enum = { SpellBookItemType = { Spell = 1 }, SpellBookSpellBank = { Player = 0, Pet = 1 }, ItemClass = { Container = 1 } }
C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
    GetSpellBookItemType = function() return 1 end, IsSpellBookItemPassive = function() return false end,
    GetSpellBookItemInfo = function(s) return { spellID = BOOK[s], name = SPELLS[BOOK[s]][1] } end,
    HasPetSpells = function() return 0 end, IsSpellKnown = function() return true end,
}
C_Spell = {
    GetSpellName = function(id) return SPELLS[id] and SPELLS[id][1] end, GetSpellSubtext = function(id) return SPELLS[id][2] end,
    GetSpellLink = function(id) return "|cff71d5ff|Hspell:" .. id .. "|h[" .. SPELLS[id][1] .. "]|h|r" end,
    PickupSpell = function(id) CURSOR = id end,
}
function GetActionInfo(a) if BAR[a] then return "spell", BAR[a] end end
function PlaceAction(a) BAR[a] = CURSOR end
function ClearCursor() CURSOR = nil end
function GetCursorInfo() return CURSOR end
function UnitCreatureFamily() end

-- other players
function IsInInstance() return false end
function UnitAffectingCombat() return false end
function UnitIsGroupLeader() return true end
function GetNumGroupMembers() return 0 end
function PlayerCanTeleport() return true end
C_SummonInfo = { ConfirmSummon = function() end, GetSummonConfirmSummoner = function() return "Morgrun" end, GetSummonConfirmAreaName = function() return "Desolace" end }
C_PartyInfo = { InviteUnit = function() end }
C_FriendList, C_GuildInfo = { GetFriendInfo = function() end }, { MemberExistsByName = function() return false end }

local function Page(p) if not FreeQoLOptions or not FreeQoLOptions:IsShown() then ns.Toggle() end; Press(FreeQoLOptions, p); Advance(0.2); return FreeQoLOptions end
local function Chat(fn) local from = #PRINTED + 1; fn(); return ChatBox(from, 430) end

SCENES = {
    { "ranks", function() Fire("SPELLS_CHANGED"); Advance(0.5); return Page("Spell ranks") end },
    { "ranks_chat", function() return Chat(function() BOOK = { 102, 202 }; Fire("SPELLS_CHANGED"); Fire("PLAYER_TALENT_UPDATE"); Advance(0.5) end) end },
    { "merchants", function() return Page("Merchants") end },
    { "merchants_chat", function() return Chat(function() Fire("MERCHANT_SHOW"); Advance(5); Fire("MERCHANT_CLOSED") end) end },
    { "gear_chat", function() return Chat(function() WEAR = 18; Fire("UPDATE_INVENTORY_DURABILITY"); WEAR = 0; Fire("UPDATE_INVENTORY_DURABILITY") end) end },
    { "requests", function()
        local p = ns.P(); p.acceptSummons, p.blockInvites, p.inviteWhispers, p.inviteKeywords = true, true, true, "inv, invite"
        return Page("Requests")
    end },
    { "requests_chat", function()
        return Chat(function() Fire("CONFIRM_SUMMON"); Fire("PARTY_INVITE_REQUEST", "Corveth"); Fire("CHAT_MSG_WHISPER", "inv please", "Velisse") end)
    end },
    { "quests", function() return Page("Quests and resurrection") end },
    { "auto", function() return Page("Automation") end },
}
