-- Free QoL - settings shipped with the addon (Decard's choices). Used only for a new profile.

local ADDON, ns = ...

ns.DEFAULTS = {
    uprank = true,            -- a new spell rank replaces the lower ranks on the action bars
    uprankPet = true,         -- same for the pet's spells
    uprankReport = true,      -- one chat line per spell swapped

    repair = true,            -- repair everything at a merchant who can
    repairGuild = true,       -- with the guild's money when the guild allows it
    sellJunk = true,          -- sell grey items (hold Shift when opening the merchant to skip)
    merchantReport = true,    -- one chat line: repaired for ..., sold junk for ...

    durability = true,        -- warn when an equipped item falls low
    durabilityAt = 20,        -- percent

    declineDuels = false,     -- decline duel requests by themselves
}
