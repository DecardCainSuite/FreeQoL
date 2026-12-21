-- Free QoL - settings shipped with the addon (Decard's choices). Used only for a new profile.

local ADDON, ns = ...

ns.DEFAULTS = {
    uprank = true,            -- a new spell rank replaces the lower ranks on the action bars
    uprankPet = true,         -- same for the pet's spells
    uprankReport = true,      -- one chat line per spell swapped

    fastLoot = true,          -- 0.2.1: take all the loot at once when auto loot applies (Faster Loot / Leatrix Plus)
    fastLootDelay = 0.3,      -- seconds between two loots (0.1 - 0.3)
    autoLootCVar = true,      -- switch the game's auto loot on
    skipBindConfirm = false,  -- no "Bind on Pickup" question when looting alone

    repair = true,            -- repair everything at a merchant who can
    repairGuild = true,       -- with the guild's money when the guild allows it
    sellJunk = true,          -- sell grey items (hold Shift when opening the merchant to skip)
    merchantReport = true,    -- one chat line: repaired for ..., sold junk for ...

    durability = true,        -- warn when an equipped item falls low
    durabilityAt = 20,        -- percent

    declineDuels = false,     -- decline duel requests by themselves

    bestReward = true,        -- gold coin on the quest reward that sells for the most
    autoQuests = false,       -- accept and hand in quests by themselves (hold Shift to do it yourself)
    autoResurrect = false,    -- accept a resurrection out of combat (not in battlegrounds)

    -- 0.4.0: requests from other players, automation (all off by default)
    acceptSummons = false,      -- take a summon (never in combat, only where you can teleport)
    summonInInstances = false,  -- ... also inside an instance
    blockInvites = false,       -- decline party invitations from anyone who is not a friend or in your guild
    inviteWhispers = false,     -- invite a player who whispers one of the keywords below
    inviteKeywords = "",        -- comma-separated, empty = nothing to do
    releaseInBG = false,        -- release from a battleground at once after death
    fillDelete = false,         -- type DELETE in the "delete this rare item" box
    skipCinematics = false,     -- cancel cinematics and movies as they start
    openContainers = false,     -- open the containers listed below, out of combat, one at a time
    openItemIDs = "",           -- comma-separated item IDs
    openAllContainers = false,  -- also every container item that is not a bag
    questListMode = "off",      -- "off", "deny" (never these quests) or "allow" (only these) - with autoQuests
    questIDs = "",              -- comma-separated quest IDs for questListMode
    shareQuests = false,        -- share a quest you accept with your group
    trainerLearnAll = false,    -- a "Learn all" button at class trainers (asks first, never buys by itself)
}
