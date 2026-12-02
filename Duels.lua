-- Free QoL - decline duel requests by themselves (off by default). Seen in Leatrix Plus ("Block duels"): the game's
-- CancelDuel() answers the request, then the game's own request box is closed. Not while you are in a duel zone event
-- you asked for: only incoming requests (DUEL_REQUESTED) are declined.

local ADDON, ns = ...

ns.Module("duels", function()
    ns.On("DUEL_REQUESTED", function(_, who)
        if not ns.P().declineDuels then return end
        if CancelDuel then CancelDuel() end
        if StaticPopup_Hide then StaticPopup_Hide("DUEL_REQUESTED") end
        local name = ns.Str(who)
        ns.Print("declined a duel" .. (name and (" from " .. name) or "") .. ".")
    end)
end)
