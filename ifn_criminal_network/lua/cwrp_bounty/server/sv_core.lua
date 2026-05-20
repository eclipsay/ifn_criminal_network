CWRP_Bounty = CWRP_Bounty or {}

local Config = CWRP_Bounty.Config

CWRP_Bounty.ActiveBounties = CWRP_Bounty.ActiveBounties or {}
CWRP_Bounty.ActiveByTarget = CWRP_Bounty.ActiveByTarget or {}
CWRP_Bounty.ActiveByPlacer = CWRP_Bounty.ActiveByPlacer or {}
CWRP_Bounty.PermissionCache = CWRP_Bounty.PermissionCache or {}
CWRP_Bounty.RefreshCooldowns = CWRP_Bounty.RefreshCooldowns or {}

function CWRP_Bounty.SanitizeText(text, maxLength)
    text = tostring(text or "")
    text = string.gsub(text, "[\r\n\t]", " ")
    text = string.Trim(text)
    text = string.gsub(text, "%s+", " ")

    if maxLength and maxLength > 0 then
        text = string.sub(text, 1, maxLength)
    end

    return text
end

function CWRP_Bounty.IsValidSteamID64(value)
    value = tostring(value or "")
    return string.match(value, "^%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

function CWRP_Bounty.GetPlayerIdentifier(ply)
    if not IsValid(ply) then
        return ""
    end

    if ply:IsBot() then
        return "bot:" .. tostring(ply:EntIndex())
    end

    return tostring(ply:SteamID64() or "")
end

function CWRP_Bounty.IsValidTargetIdentifier(value)
    value = tostring(value or "")
    return CWRP_Bounty.IsValidSteamID64(value) or string.match(value, "^bot:%d+$") ~= nil
end

function CWRP_Bounty.GetPlayerBySteamID64(steamID64)
    for _, ply in ipairs(player.GetAll()) do
        if ply:SteamID64() == steamID64 then
            return ply
        end
    end
end

function CWRP_Bounty.GetPlayerByIdentifier(identifier)
    identifier = tostring(identifier or "")
    if identifier == "" then
        return nil
    end

    for _, ply in ipairs(player.GetAll()) do
        if CWRP_Bounty.GetPlayerIdentifier(ply) == identifier then
            return ply
        end
    end

    return nil
end

function CWRP_Bounty.GetCredits(ply)
    return tonumber(IsValid(ply) and ply:getDarkRPVar("money") or 0) or 0
end

function CWRP_Bounty.CanAffordCredits(ply, amount)
    if not IsValid(ply) or amount < 0 then
        return false
    end

    if not ply.canAfford then
        return CWRP_Bounty.GetCredits(ply) >= amount
    end

    return ply:canAfford(amount)
end

function CWRP_Bounty.AddCredits(ply, amount)
    if not IsValid(ply) or amount == 0 then
        return
    end

    ply:addMoney(amount)
end

function CWRP_Bounty.Notify(ply, message)
    if not IsValid(ply) then
        return
    end

    net.Start("CWRP_Bounty_Notice")
        net.WriteString(tostring(message or ""))
    net.Send(ply)
end

function CWRP_Bounty.GetPermissionSnapshot(ply)
    local out = {}
    for _, permission in ipairs(CWRP_Bounty.PermissionList) do
        out[permission] = CWRP_Bounty.HasPermission(ply, permission)
    end

    return out
end

function CWRP_Bounty.GetCachedPermission(ply, permission)
    if not IsValid(ply) then
        return false
    end

    local steamID64 = ply:SteamID64()
    local now = CurTime()
    local entry = CWRP_Bounty.PermissionCache[steamID64]

    if entry and entry.expiresAt > now and entry.permissions[permission] ~= nil then
        return entry.permissions[permission]
    end

    local permissions = {}
    for _, key in ipairs(CWRP_Bounty.PermissionList) do
        permissions[key] = CWRP_Bounty.HasPermission(ply, key)
    end

    CWRP_Bounty.PermissionCache[steamID64] = {
        permissions = permissions,
        expiresAt = now + Config.PermissionCacheSeconds
    }

    return permissions[permission] or false
end

function CWRP_Bounty.InvalidatePermissionCacheForPlayer(ply)
    if not IsValid(ply) then
        return
    end

    CWRP_Bounty.PermissionCache[ply:SteamID64()] = nil
end

function CWRP_Bounty.CheckCooldown(ply, key, seconds)
    if not IsValid(ply) then
        return false
    end

    seconds = tonumber(seconds) or 0
    if seconds <= 0 then
        return true
    end

    ply.CWRP_BountyCooldowns = ply.CWRP_BountyCooldowns or {}
    local expiresAt = ply.CWRP_BountyCooldowns[key] or 0

    if expiresAt > CurTime() then
        return false, math.ceil(expiresAt - CurTime())
    end

    ply.CWRP_BountyCooldowns[key] = CurTime() + seconds
    return true
end

function CWRP_Bounty.IsProtectedTarget(ply)
    if not IsValid(ply) then
        return true
    end

    if Config.Bounties.PreventStaffOnDutyTargets and (ply.IsAdminOnDuty and ply:IsAdminOnDuty()) then
        return true
    end

    if not Config.Bounties.PreventProtectedJobs then
        return false
    end

    local job = RPExtraTeams and RPExtraTeams[ply:Team()] or nil
    if not job then
        return false
    end

    local command = string.lower(job.command or "")
    local category = string.lower(job.category or "")
    local protectedJobs = Config.ProtectedJobs or {}

    for _, entry in ipairs(protectedJobs.Commands or {}) do
        if command == string.lower(entry) then
            return true
        end
    end

    for _, entry in ipairs(protectedJobs.Categories or {}) do
        if category == string.lower(entry) then
            return true
        end
    end

    return false
end

local function addIndexBucket(container, key, bountyID)
    if key == "" then
        return
    end

    container[key] = container[key] or {}
    container[key][bountyID] = true
end

local function removeIndexBucket(container, key, bountyID)
    local bucket = container[key]
    if not bucket then
        return
    end

    bucket[bountyID] = nil
    if next(bucket) == nil then
        container[key] = nil
    end
end

function CWRP_Bounty.IndexBounty(bounty)
    if not bounty or not bounty.id then
        return
    end

    CWRP_Bounty.ActiveBounties[bounty.id] = bounty
    addIndexBucket(CWRP_Bounty.ActiveByTarget, bounty.targetSteamID64, bounty.id)
    addIndexBucket(CWRP_Bounty.ActiveByPlacer, bounty.placerSteamID64, bounty.id)
end

function CWRP_Bounty.UnindexBounty(bounty)
    if not bounty or not bounty.id then
        return
    end

    CWRP_Bounty.ActiveBounties[bounty.id] = nil
    removeIndexBucket(CWRP_Bounty.ActiveByTarget, bounty.targetSteamID64, bounty.id)
    removeIndexBucket(CWRP_Bounty.ActiveByPlacer, bounty.placerSteamID64, bounty.id)
end

function CWRP_Bounty.BootstrapActiveBounties()
    CWRP_Bounty.ActiveBounties = {}
    CWRP_Bounty.ActiveByTarget = {}
    CWRP_Bounty.ActiveByPlacer = {}

    for _, bounty in ipairs(CWRP_Bounty.DB.LoadActiveBounties()) do
        CWRP_Bounty.IndexBounty(bounty)
    end
end

function CWRP_Bounty.GetActiveBountiesForPlayer(ply)
    if not IsValid(ply) then
        return {}
    end

    local out = {}
    local steamID64 = CWRP_Bounty.GetPlayerIdentifier(ply)

    for bountyID in pairs(CWRP_Bounty.ActiveByTarget[steamID64] or {}) do
        local bounty = CWRP_Bounty.ActiveBounties[bountyID]
        if bounty then
            out[#out + 1] = bounty
        end
    end

    for bountyID in pairs(CWRP_Bounty.ActiveByPlacer[steamID64] or {}) do
        local bounty = CWRP_Bounty.ActiveBounties[bountyID]
        if bounty then
            out[#out + 1] = bounty
        end
    end

    return out
end

function CWRP_Bounty.CountActiveBountiesForSteamID64(steamID64, bucket)
    local set = bucket[steamID64]
    if not set then
        return 0
    end

    local count = 0
    for _ in pairs(set) do
        count = count + 1
    end

    return count
end

function CWRP_Bounty.BuildRecipientList(bounty, includeEligibleViewers)
    local recipients = {}

    local function addPlayer(ply)
        if IsValid(ply) then
            recipients[ply] = true
        end
    end

    addPlayer(CWRP_Bounty.GetPlayerByIdentifier(bounty.placerSteamID64))
    addPlayer(CWRP_Bounty.GetPlayerByIdentifier(bounty.targetSteamID64))
    addPlayer(CWRP_Bounty.GetPlayerByIdentifier(bounty.acceptedBySteamID64))

    if includeEligibleViewers then
        for _, ply in ipairs(player.GetAll()) do
            if CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") then
                addPlayer(ply)
            end
        end
    end

    return recipients
end

local function writePermissionSnapshot(ply)
    local snapshot = CWRP_Bounty.GetPermissionSnapshot(ply)
    for _, key in ipairs(CWRP_Bounty.PermissionList) do
        net.WriteBool(snapshot[key] or false)
    end
end

function CWRP_Bounty.SendOpenUI(ply, focusTab)
    if not IsValid(ply) then
        return
    end

    net.Start("CWRP_Bounty_OpenUI")
        net.WriteString(focusTab or "bounties")
        writePermissionSnapshot(ply)
        net.WriteInt(CWRP_Bounty.GetCredits(ply), 32)
        net.WriteBool(Config.Modules.Bounties and Config.Bounties.Enabled)
        net.WriteBool(Config.Modules.CrimeRecords and Config.CrimeRecords.Enabled)
    net.Send(ply)
end

hook.Add("Initialize", "CWRP_Bounty_InitializeDatabase", function()
    CWRP_Bounty.DB.Initialize()
    CWRP_Bounty.BootstrapActiveBounties()
end)

hook.Add("OnReloaded", "CWRP_Bounty_ReloadBootstrap", function()
    timer.Simple(0, function()
        CWRP_Bounty.DB.Initialize()
        CWRP_Bounty.BootstrapActiveBounties()
    end)
end)

hook.Add("OnPlayerChangedTeam", "CWRP_Bounty_ClearPermissionCache", function(ply)
    CWRP_Bounty.InvalidatePermissionCacheForPlayer(ply)
end)

hook.Add("PlayerDisconnected", "CWRP_Bounty_ClearDisconnectCache", function(ply)
    CWRP_Bounty.PermissionCache[ply:SteamID64()] = nil
end)
