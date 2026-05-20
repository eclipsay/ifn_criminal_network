CWRP_Bounty = CWRP_Bounty or {}

local function normalizeValueMap(values)
    local map = {}
    for _, value in ipairs(values or {}) do
        if isstring(value) then
            map[string.lower(string.Trim(value))] = true
        end
    end
    return map
end

local function getPlayerJobData(ply)
    local teamID = ply:Team()
    local data = RPExtraTeams and RPExtraTeams[teamID] or nil
    if not data then
        return "", "", ""
    end

    return string.lower(data.command or ""), string.lower(data.name or ""), string.lower(data.category or "")
end

local function getExternalPermissionResult(ply, permission)
    local config = CWRP_Bounty.Config.Permissions or {}
    local mappedPermission = (config.SAdminPermissions and config.SAdminPermissions[permission]) or permission

    local hookResult = hook.Run("CWRP_Bounty_CheckExternalPermission", ply, permission, mappedPermission)
    if isbool(hookResult) then
        return hookResult
    end

    if not config.UseSAdmin then
        return nil
    end

    if sAdmin and isfunction(sAdmin.hasPermission) then
        local ok, result = pcall(sAdmin.hasPermission, ply, mappedPermission)
        if ok and isbool(result) then
            return result
        end
    end

    if sAdmin and isfunction(sAdmin.HasPermission) then
        local ok, result = pcall(sAdmin.HasPermission, ply, mappedPermission)
        if ok and isbool(result) then
            return result
        end
    end

    return nil
end

function CWRP_Bounty.GetResolvedPermissions()
    if CWRP_Bounty._resolvedPermissions then
        return CWRP_Bounty._resolvedPermissions
    end

    local resolved = {
        Categories = {},
        Jobs = {},
        UserGroups = {}
    }

    local config = CWRP_Bounty.Config.Permissions or {}
    for _, permission in ipairs(CWRP_Bounty.PermissionList) do
        resolved.Categories[permission] = normalizeValueMap(config.Categories and config.Categories[permission] or {})
        resolved.Jobs[permission] = normalizeValueMap(config.Jobs and config.Jobs[permission] or {})
        resolved.UserGroups[permission] = normalizeValueMap(config.UserGroups and config.UserGroups[permission] or {})
    end

    CWRP_Bounty._resolvedPermissions = resolved
    return resolved
end

function CWRP_Bounty.InvalidateResolvedPermissions()
    CWRP_Bounty._resolvedPermissions = nil
end

function CWRP_Bounty.HasPermission(ply, permission)
    if not IsValid(ply) or not permission then
        return false
    end

    if permission ~= "CanManageSystem" and CWRP_Bounty.HasPermission(ply, "CanManageSystem") then
        return true
    end

    local resolved = CWRP_Bounty.GetResolvedPermissions()
    local categoryMap = resolved.Categories[permission] or {}
    local jobMap = resolved.Jobs[permission] or {}
    local groupMap = resolved.UserGroups[permission] or {}

    local command, jobName, category = getPlayerJobData(ply)
    if category ~= "" and categoryMap[category] then
        return true
    end

    if command ~= "" and jobMap[command] then
        return true
    end

    if jobName ~= "" and jobMap[jobName] then
        return true
    end

    local userGroup = string.lower(ply:GetUserGroup() or "")
    if userGroup ~= "" and groupMap[userGroup] then
        return true
    end

    local externalResult = getExternalPermissionResult(ply, permission)
    if isbool(externalResult) then
        return externalResult
    end

    return false
end
