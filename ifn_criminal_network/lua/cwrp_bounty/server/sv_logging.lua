CWRP_Bounty = CWRP_Bounty or {}

function CWRP_Bounty.DebugLog(message)
    if not CWRP_Bounty.Config.Debug then
        return
    end

    print("[CWRP Bounty] " .. tostring(message))
end

function CWRP_Bounty.AddAuditLog(actorPly, actionType, targetSteamID64, targetName, details)
    local actorSteamID64 = IsValid(actorPly) and actorPly:SteamID64() or "0"
    local actorName = IsValid(actorPly) and actorPly:Nick() or "Console"
    local safeDetails = CWRP_Bounty.SanitizeText and CWRP_Bounty.SanitizeText(details or "", 240) or tostring(details or "")

    CWRP_Bounty.DB.Query(string.format(
        "INSERT INTO cwrp_audit_logs (actor_steamid64, actor_name, action_type, target_steamid64, target_name, details, created_at) VALUES ('%s','%s','%s','%s','%s','%s',%d);",
        CWRP_Bounty.DB.Escape(actorSteamID64),
        CWRP_Bounty.DB.Escape(actorName),
        CWRP_Bounty.DB.Escape(actionType or "unknown"),
        CWRP_Bounty.DB.Escape(targetSteamID64 or ""),
        CWRP_Bounty.DB.Escape(targetName or ""),
        CWRP_Bounty.DB.Escape(safeDetails),
        os.time()
    ))
end
