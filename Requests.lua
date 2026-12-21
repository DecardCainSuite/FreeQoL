-- Free QoL - requests from other players (0.4.0). Every option is off by default.
--   * Summons: take a summon (never in combat, never when you cannot teleport; inside an instance only if you ask).
--   * Party invitations: decline those from anyone who is not a friend or a guild member.
--   * Whispered invitations: a whisper containing a keyword invites the sender, only when you are alone or the leader,
--     with a debounce (3 s) and a cap (5 invitations a minute).
-- Read before writing (no code copied): Polestar's QoL/Social.lua (summon: C_SummonInfo.ConfirmSummon with the summoner
-- and area names, PlayerCanTeleport, not in combat; invitations: AcceptGroup / DeclineGroup, friends through
-- C_FriendList and guild members through C_GuildInfo.MemberExistsByName), Leatrix Plus' auto-accept summon (the game's
-- summon window is closed after the answer), FastGuildInvite and LayerSwap for whispered invitations.
-- Not done: friend requests. Forever's client only has a toast option for them, no call to refuse one.
-- The invited name is the one the whisper event gives (names have a space on this server): never built by hand.

local ADDON, ns = ...

-- ------------------------------------------------------------ pure helpers
-- "a, b ,c" -> { "a", "b", "c" } (lower case, trimmed, empty pieces dropped)
function ns.ParseWords(text)
    local t = {}
    for w in (text or ""):gmatch("[^,;]+") do
        w = w:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then t[#t + 1] = w end
    end
    return t
end

-- "123, 456" -> { [123] = true, [456] = true }
function ns.ParseIDSet(text)
    local set = {}
    for n in (text or ""):gmatch("%d+") do set[tonumber(n)] = true end
    return set
end

-- does the message contain one of the keywords (plain text, case ignored)?
function ns.WhisperMatches(msg, words)
    if type(msg) ~= "string" or #words == 0 then return false end
    local low = msg:lower()
    for _, w in ipairs(words) do
        if low:find(w, 1, true) then return true end
    end
    return false
end

-- may we take a summon now?
function ns.SummonAllowed(p, inInstance, inCombat, canTeleport, shift)
    if not p.acceptSummons or shift then return false end
    if inInstance and not p.summonInInstances then return false end
    if inCombat or not canTeleport then return false end
    return true
end

-- decline a party invitation? isFriend: the inviter is a friend or a guild member
function ns.InviteDeclined(p, isFriend)
    return (p.blockInvites and not isFriend) and true or false
end

-- may we invite now? inGroup/leader: our state; members: group size; raid: in a raid (40 max, else 5 max)
function ns.CanInviteNow(inGroup, leader, members, raid)
    if inGroup and not leader then return false end
    local cap = raid and 40 or 5
    if members and members >= cap then return false end
    return true
end

-- rate limit: stamps = times of the invitations sent; at most 5 in 60 s, 3 s between two
function ns.InviteRateOK(stamps, now)
    local n, last = 0, nil
    for _, t in ipairs(stamps) do
        if now - t < 60 then
            n = n + 1
            if not last or t > last then last = t end
        end
    end
    if n >= 5 then return false end
    if last and now - last < 3 then return false end
    return true
end

-- ------------------------------------------------------------ friends and guild
local function IsFriendOrGuild(name)
    if not name or name == "" then return false end
    local F = C_FriendList
    if F and F.GetFriendInfo and F.GetFriendInfo(name) then return true end
    local G = C_GuildInfo
    if G and G.MemberExistsByName and G.MemberExistsByName(name) then return true end
    return false
end

-- ------------------------------------------------------------ summons
local function OnSummon()
    local S = C_SummonInfo
    if not (S and S.ConfirmSummon) then return end
    local p = ns.P()
    local inInstance = IsInInstance() and true or false
    local inCombat = UnitAffectingCombat("player") and true or false
    local canTeleport = (not PlayerCanTeleport) or (PlayerCanTeleport() and true or false)
    if not ns.SummonAllowed(p, inInstance, inCombat, canTeleport, IsShiftKeyDown() and true or false) then return end
    local who = S.GetSummonConfirmSummoner and ns.Str(S.GetSummonConfirmSummoner())
    local where = S.GetSummonConfirmAreaName and ns.Str(S.GetSummonConfirmAreaName())
    S.ConfirmSummon()
    if StaticPopup_Hide then StaticPopup_Hide("CONFIRM_SUMMON") end
    ns.Print("accepted a summon" .. (who and (" from " .. who) or "") .. (where and (" to " .. where) or "") .. ".")
end

-- ------------------------------------------------------------ party invitations
local function OnPartyInvite(_, who)
    local p = ns.P()
    if not p.blockInvites then return end
    local name = ns.Str(who)
    if not ns.InviteDeclined(p, IsFriendOrGuild(name)) then return end
    if DeclineGroup then DeclineGroup() end
    if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
    ns.Print("declined a group invitation" .. (name and (" from " .. name) or "") .. ".")
end

-- ------------------------------------------------------------ whispered invitations
local stamps = {}

local function OnWhisper(_, msg, sender)
    local p = ns.P()
    if not p.inviteWhispers then return end
    local words = ns.ParseWords(p.inviteKeywords)
    local text, name = ns.Str(msg), ns.Str(sender)
    if #words == 0 or not text or not name or name == "" then return end
    if not ns.WhisperMatches(text, words) then return end
    local inGroup = IsInGroup() and true or false
    local leader = (not inGroup) or (UnitIsGroupLeader("player") and true or false)
    local raid = IsInRaid() and true or false
    if not ns.CanInviteNow(inGroup, leader, GetNumGroupMembers() or 0, raid) then return end
    local now = GetTime()
    if not ns.InviteRateOK(stamps, now) then return end
    if not (C_PartyInfo and C_PartyInfo.InviteUnit) then return end
    C_PartyInfo.InviteUnit(name)
    stamps[#stamps + 1] = now
    while #stamps > 5 do table.remove(stamps, 1) end
    ns.Print("invited " .. name .. ".")
end

ns.Module("requests", function()
    ns.On("CONFIRM_SUMMON", OnSummon)
    ns.On("PARTY_INVITE_REQUEST", OnPartyInvite)
    ns.On("CHAT_MSG_WHISPER", OnWhisper)
end)
