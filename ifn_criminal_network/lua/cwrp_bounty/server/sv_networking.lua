CWRP_Bounty = CWRP_Bounty or {}

for _, name in ipairs(CWRP_Bounty.NetStrings) do
    util.AddNetworkString(name)
end

local function getConfig()
    CWRP_Bounty.Config = CWRP_Bounty.Config or {}
    return CWRP_Bounty.Config
end

local function writeBountyList(ply, requestType, entries, total, page, limit)
    net.Start("CWRP_Bounty_SendList")
        net.WriteString(requestType or "board")
        net.WriteUInt(page, 16)
        net.WriteUInt(limit, 8)
        net.WriteUInt(total, 16)
        net.WriteUInt(#entries, 8)
        for _, bounty in ipairs(entries) do
            net.WriteUInt(bounty.id, 32)
            net.WriteString(bounty.targetName or "")
            net.WriteString(bounty.targetSteamID64 or "")
            net.WriteString(bounty.placerName or "")
            net.WriteString(bounty.placerSteamID64 or "")
            net.WriteUInt(math.max(0, bounty.amount or 0), 32)
            net.WriteString(bounty.reason or "")
            net.WriteString(bounty.contractType or "")
            net.WriteUInt(bounty.status or 0, 8)
            net.WriteString(bounty.statusName or "")
            net.WriteString(bounty.acceptedByName or "")
            net.WriteString(bounty.acceptedBySteamID64 or "")
            net.WriteInt(bounty.createdTime or 0, 32)
            net.WriteInt(bounty.expirationTime or 0, 32)
            net.WriteInt(bounty.completionTime or 0, 32)
            net.WriteString(bounty.completionNote or "")
            net.WriteBool(bounty.completionRequested or false)
            net.WriteString(bounty.completionRequestedBySteamID64 or "")
            net.WriteString(bounty.completionRequestedByName or "")
            net.WriteInt(bounty.completionRequestedAt or 0, 32)
            net.WriteBool(bounty.anonymous or false)
        end
    net.Send(ply)
end

local function writeCrimeList(ply, entries, total, page, limit)
    net.Start("CWRP_Crime_SendRecords")
        net.WriteUInt(page, 16)
        net.WriteUInt(limit, 8)
        net.WriteUInt(total, 16)
        net.WriteUInt(#entries, 8)
        for _, record in ipairs(entries) do
            net.WriteUInt(record.id, 32)
            net.WriteString(record.suspectName or "")
            net.WriteString(record.suspectSteamID64 or "")
            net.WriteString(record.officerName or "")
            net.WriteString(record.officerSteamID64 or "")
            net.WriteString(record.charge or "")
            net.WriteString(record.description or "")
            net.WriteString(record.severity or "")
            net.WriteUInt(record.fineAmount or 0, 32)
            net.WriteInt(record.createdTime or 0, 32)
            net.WriteUInt(record.status or 0, 8)
            net.WriteString(record.statusName or "")
            net.WriteInt(record.clearedTime or 0, 32)
            net.WriteString(record.clearedByName or "")
        end
    net.Send(ply)
end

local function pushBountyViewsForPlayer(ply)
    if not IsValid(ply) then
        return
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") or CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        local boardEntries, boardTotal, boardPage, boardLimit = CWRP_Bounty.QueryBountiesForViewer(ply, "board", 1, "")
        writeBountyList(ply, "board", boardEntries, boardTotal, boardPage, boardLimit)
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") or CWRP_Bounty.GetCachedPermission(ply, "CanPlaceBounties") or CWRP_Bounty.GetCachedPermission(ply, "CanAcceptBounties") then
        local mineEntries, mineTotal, minePage, mineLimit = CWRP_Bounty.QueryBountiesForViewer(ply, "mine", 1, "")
        writeBountyList(ply, "mine", mineEntries, mineTotal, minePage, mineLimit)
    end
end

local function pushCrimeViewForPlayer(ply)
    if not IsValid(ply) or not CWRP_Bounty.GetCachedPermission(ply, "CanSeeCrimeRecords") then
        return
    end

    local entries, total, page, limit = CWRP_Bounty.QueryCrimeRecords("", 1)
    writeCrimeList(ply, entries, total, page, limit)
end

local function writeAuditLogs(ply, page)
    local config = getConfig()
    page = math.max(1, tonumber(page) or 1)
    local limit = math.Clamp(config.PageSize or 12, 5, 50)
    local offset = (page - 1) * limit
    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_audit_logs ORDER BY created_at DESC LIMIT " .. limit .. " OFFSET " .. offset .. ";") or {}
    local total = tonumber(CWRP_Bounty.DB.QueryValue("SELECT COUNT(*) FROM cwrp_audit_logs;")) or 0

    net.Start("CWRP_Admin_SendLogs")
        net.WriteUInt(page, 16)
        net.WriteUInt(limit, 8)
        net.WriteUInt(total, 16)
        net.WriteUInt(#rows, 8)
        for _, row in ipairs(rows) do
            net.WriteUInt(tonumber(row.id) or 0, 32)
            net.WriteString(tostring(row.actor_name or ""))
            net.WriteString(tostring(row.actor_steamid64 or ""))
            net.WriteString(tostring(row.action_type or ""))
            net.WriteString(tostring(row.target_name or ""))
            net.WriteString(tostring(row.target_steamid64 or ""))
            net.WriteString(tostring(row.details or ""))
            net.WriteInt(tonumber(row.created_at) or 0, 32)
        end
    net.Send(ply)
end

net.Receive("CWRP_Bounty_RequestList", function(_, ply)
    if not IsValid(ply) then return end
    if not CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") and not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return
    end

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "refresh_bounties", getConfig().RefreshCooldown or 4)
    local requestType = CWRP_Bounty.SanitizeText(net.ReadString(), 16)
    local page = net.ReadUInt(16)
    local search = CWRP_Bounty.SanitizeText(net.ReadString(), 48)
    local isManual = net.ReadBool()

    if not allowed then
        if isManual then
            CWRP_Bounty.Notify(ply, "Holonet refresh available in " .. waitTime .. "s.")
        end
        return
    end
    local entries, total, currentPage, limit = CWRP_Bounty.QueryBountiesForViewer(ply, requestType, page, search)
    writeBountyList(ply, requestType, entries, total, currentPage, limit)
end)

net.Receive("CWRP_Bounty_Create", function(_, ply)
    local targetSteamID64 = net.ReadString()
    local targetName = net.ReadString()
    local amount = net.ReadUInt(32)
    local contractType = net.ReadString()
    local reason = net.ReadString()
    local anonymous = net.ReadBool()

    local ok, result = CWRP_Bounty.CreateBounty({
        placer = ply,
        targetSteamID64 = targetSteamID64,
        targetName = targetName,
        amount = amount,
        contractType = contractType,
        reason = reason,
        anonymous = anonymous
    })

    if ok then
        CWRP_Bounty.Notify(ply, "Contract #" .. result.id .. " posted to the Holonet.")
        pushBountyViewsForPlayer(ply)
    else
        CWRP_Bounty.Notify(ply, result)
    end
end)

net.Receive("CWRP_Bounty_Edit", function(_, ply)
    local bountyID = net.ReadUInt(32)
    local contractType = net.ReadString()
    local reason = net.ReadString()
    local anonymous = net.ReadBool()

    local ok, result = CWRP_Bounty.UpdateBounty(ply, bountyID, {
        contractType = contractType,
        reason = reason,
        anonymous = anonymous
    })

    CWRP_Bounty.Notify(ply, ok and ("Contract #" .. result.id .. " updated.") or result)
    if ok then
        pushBountyViewsForPlayer(ply)
    end
end)

net.Receive("CWRP_Bounty_Accept", function(_, ply)
    local bountyID = net.ReadUInt(32)
    local ok, result = CWRP_Bounty.AcceptBounty(ply, bountyID)
    CWRP_Bounty.Notify(ply, ok and ("Accepted contract #" .. result.id .. ".") or result)
    if ok then
        pushBountyViewsForPlayer(ply)
    end
end)

net.Receive("CWRP_Bounty_Complete", function(_, ply)
    local bountyID = net.ReadUInt(32)
    local note = net.ReadString()
    local ok, result = CWRP_Bounty.CompleteBounty(ply, bountyID, note)
    local successMessage = "Completed contract #" .. result.id .. "."
    if ok and result.completionTime == 0 and result.completionRequested then
        successMessage = "Completion request submitted for contract #" .. result.id .. "."
    end

    CWRP_Bounty.Notify(ply, ok and successMessage or result)
    if ok then
        pushBountyViewsForPlayer(ply)

        local placer = CWRP_Bounty.GetPlayerByIdentifier(result.placerSteamID64 or "")
        if IsValid(placer) and placer ~= ply then
            pushBountyViewsForPlayer(placer)
        end

        local requester = CWRP_Bounty.GetPlayerByIdentifier(result.completionRequestedBySteamID64 or "")
        if IsValid(requester) and requester ~= ply and requester ~= placer then
            pushBountyViewsForPlayer(requester)
        end
    end
end)

net.Receive("CWRP_Bounty_Cancel", function(_, ply)
    local bountyID = net.ReadUInt(32)
    local reason = net.ReadString()
    local ok, result = CWRP_Bounty.CancelBounty(ply, bountyID, reason)
    CWRP_Bounty.Notify(ply, ok and ("Cancelled contract #" .. result.id .. ".") or result)
    if ok then
        pushBountyViewsForPlayer(ply)
    end
end)

net.Receive("CWRP_Bounty_Remove", function(_, ply)
    local bountyID = net.ReadUInt(32)
    local reason = net.ReadString()
    local ok, result = CWRP_Bounty.RemoveBounty(ply, bountyID, reason)
    CWRP_Bounty.Notify(ply, ok and ("Removed contract #" .. result.id .. ".") or result)
    if ok then
        pushBountyViewsForPlayer(ply)
    end
end)

net.Receive("CWRP_Crime_RequestRecords", function(_, ply)
    if not IsValid(ply) or not CWRP_Bounty.GetCachedPermission(ply, "CanSeeCrimeRecords") then
        return
    end

    local page = net.ReadUInt(16)
    local search = CWRP_Bounty.SanitizeText(net.ReadString(), (getConfig().CrimeRecords or {}).SearchMaxLength or 48)
    local isManual = net.ReadBool()

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "refresh_crimes", getConfig().RefreshCooldown or 4)
    if not allowed then
        if isManual then
            CWRP_Bounty.Notify(ply, "Archive refresh available in " .. waitTime .. "s.")
        end
        return
    end
    local entries, total, currentPage, limit = CWRP_Bounty.QueryCrimeRecords(search, page)
    writeCrimeList(ply, entries, total, currentPage, limit)
end)

net.Receive("CWRP_Crime_AddRecord", function(_, ply)
    local suspectSteamID64 = net.ReadString()
    local suspectName = net.ReadString()
    local charge = net.ReadString()
    local description = net.ReadString()
    local severity = net.ReadString()
    local fineAmount = net.ReadUInt(32)

    local ok, result = CWRP_Bounty.AddCrimeRecord({
        officer = ply,
        suspectSteamID64 = suspectSteamID64,
        suspectName = suspectName,
        charge = charge,
        description = description,
        severity = severity,
        fineAmount = fineAmount
    })

    CWRP_Bounty.Notify(ply, ok and ("Crime record #" .. result.id .. " added.") or result)
    if ok then
        pushCrimeViewForPlayer(ply)
    end
end)

net.Receive("CWRP_Crime_EditRecord", function(_, ply)
    local recordID = net.ReadUInt(32)
    local suspectSteamID64 = net.ReadString()
    local suspectName = net.ReadString()
    local charge = net.ReadString()
    local description = net.ReadString()
    local severity = net.ReadString()
    local fineAmount = net.ReadUInt(32)

    local ok, result = CWRP_Bounty.UpdateCrimeRecord(ply, recordID, {
        suspectSteamID64 = suspectSteamID64,
        suspectName = suspectName,
        charge = charge,
        description = description,
        severity = severity,
        fineAmount = fineAmount
    })

    CWRP_Bounty.Notify(ply, ok and ("Crime record #" .. recordID .. " updated.") or result)
    if ok then
        pushCrimeViewForPlayer(ply)
    end
end)

net.Receive("CWRP_Crime_ClearRecord", function(_, ply)
    local recordID = net.ReadUInt(32)
    local ok, result = CWRP_Bounty.ClearCrimeRecord(ply, recordID)
    CWRP_Bounty.Notify(ply, ok and ("Crime record #" .. recordID .. " cleared.") or result)
    if ok then
        pushCrimeViewForPlayer(ply)
    end
end)

net.Receive("CWRP_Crime_RemoveRecord", function(_, ply)
    local recordID = net.ReadUInt(32)
    local ok, result = CWRP_Bounty.RemoveCrimeRecord(ply, recordID)
    CWRP_Bounty.Notify(ply, ok and ("Crime record #" .. recordID .. " removed.") or result)
    if ok then
        pushCrimeViewForPlayer(ply)
    end
end)

net.Receive("CWRP_Admin_RequestLogs", function(_, ply)
    if not IsValid(ply) or not CWRP_Bounty.GetCachedPermission(ply, "CanViewAuditLogs") then
        return
    end

    local page = net.ReadUInt(16)
    local isManual = net.ReadBool()

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "refresh_audit", getConfig().RefreshCooldown or 4)
    if not allowed then
        if isManual then
            CWRP_Bounty.Notify(ply, "Audit refresh available in " .. waitTime .. "s.")
        end
        return
    end
    writeAuditLogs(ply, page)
end)

net.Receive("CWRP_Admin_TestWebhook", function(_, ply)
    if not IsValid(ply) then
        return
    end

    if not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return CWRP_Bounty.Notify(ply, "You do not have access to test admin webhooks.")
    end

    CWRP_Bounty.SendDiscordWebhook("admin", "IFN Criminal Network Webhook Test", "This is a diagnostic transmission from the IFN Criminal Network.", {
        { name = "Triggered By", value = ply:Nick() .. " [" .. ply:SteamID64() .. "]", inline = true },
        { name = "Timestamp", value = os.date("%m/%d/%Y %I:%M %p"), inline = true }
    }, ((getConfig().Discord or {}).EmbedColor) or 16753920)

    CWRP_Bounty.Notify(ply, "Discord webhook test dispatched.")
end)

net.Receive("CWRP_Admin_TestCrimeWebhook", function(_, ply)
    if not IsValid(ply) then
        return
    end

    if not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return CWRP_Bounty.Notify(ply, "You do not have access to test crime record webhooks.")
    end

    local crimeConfig = getConfig().CrimeRecords or {}
    local fields = {
        { name = "Triggered By", value = ply:Nick() .. " [" .. ply:SteamID64() .. "]", inline = true },
        { name = "Timestamp", value = os.date("%m/%d/%Y %I:%M %p"), inline = true },
        { name = "Configured Channel ID", value = tostring(crimeConfig.ChannelID or ""), inline = true },
        { name = "Webhook URL Set", value = tostring((crimeConfig.WebhookURL or "") ~= ""), inline = true }
    }

    local webhookURL = crimeConfig.WebhookURL or ""
    if webhookURL == "" then
        webhookURL = (getConfig().Discord or {}).CrimeWebhookURL or ""
    end

    CWRP_Bounty.SendDiscordWebhookURL(webhookURL, "crime", "Crime Record Webhook Test", "This is a diagnostic transmission from the criminal database relay.", fields, ((getConfig().Discord or {}).EmbedColor) or 16753920)
    CWRP_Bounty.Notify(ply, "Crime record webhook test dispatched.")
end)

local function openForPlayer(ply, focusTab)
    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "open_ui", getConfig().OpenCommandCooldown or 1)
    if not allowed then
        return CWRP_Bounty.Notify(ply, "Datapad uplink available in " .. waitTime .. "s.")
    end

    CWRP_Bounty.SendOpenUI(ply, focusTab)
end

local chatCommands = {
    ["!bounty"] = "bounties",
    ["!crime"] = "crime",
    ["!ifnbounty"] = "bounties",
    ["!ifncrime"] = "crime"
}

hook.Add("PlayerSay", "CWRP_Bounty_ChatCommands", function(ply, text)
    local lowered = string.lower(string.Trim(text or ""))
    local focus = chatCommands[lowered]
    if not focus then
        return
    end

    openForPlayer(ply, focus)
    return ""
end)

concommand.Add("ifn_criminal_network_open", function(ply)
    if IsValid(ply) then
        openForPlayer(ply, "bounties")
    end
end)

concommand.Add("ifn_criminal_network_crime_open", function(ply)
    if IsValid(ply) then
        openForPlayer(ply, "crime")
    end
end)

concommand.Add("ifn_criminal_network_test_webhook", function(ply)
    if IsValid(ply) then
        if not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
            return CWRP_Bounty.Notify(ply, "You do not have access to test admin webhooks.")
        end
        
        CWRP_Bounty.SendDiscordWebhook("admin", "IFN Criminal Network Webhook Test", "This is a diagnostic transmission from the IFN Criminal Network.", {
            { name = "Triggered By", value = ply:Nick() .. " [" .. ply:SteamID64() .. "]", inline = true },
            { name = "Timestamp", value = os.date("%m/%d/%Y %I:%M %p"), inline = true }
        }, ((getConfig().Discord or {}).EmbedColor) or 16753920)

        return CWRP_Bounty.Notify(ply, "Discord webhook test dispatched.")
    end

    CWRP_Bounty.SendDiscordWebhook("admin", "IFN Criminal Network Webhook Test", "This is a diagnostic transmission from the IFN Criminal Network.", {
        { name = "Triggered By", value = "Console", inline = true },
        { name = "Timestamp", value = os.date("%m/%d/%Y %I:%M %p"), inline = true }
    }, ((getConfig().Discord or {}).EmbedColor) or 16753920)
end)

concommand.Add("ifn_criminal_network_test_crime_webhook", function(ply)
    if IsValid(ply) then
        if not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
            return CWRP_Bounty.Notify(ply, "You do not have access to test crime record webhooks.")
        end

        local crimeConfig = getConfig().CrimeRecords or {}
        local fields = {
            { name = "Triggered By", value = ply:Nick() .. " [" .. ply:SteamID64() .. "]", inline = true },
            { name = "Timestamp", value = os.date("%m/%d/%Y %I:%M %p"), inline = true },
            { name = "Configured Channel ID", value = tostring(crimeConfig.ChannelID or ""), inline = true },
            { name = "Webhook URL Set", value = tostring((crimeConfig.WebhookURL or "") ~= ""), inline = true }
        }

        local webhookURL = crimeConfig.WebhookURL or ""
        if webhookURL == "" then
            webhookURL = (getConfig().Discord or {}).CrimeWebhookURL or ""
        end

        CWRP_Bounty.SendDiscordWebhookURL(webhookURL, "crime", "Crime Record Webhook Test", "This is a diagnostic transmission from the criminal database relay.", fields, ((getConfig().Discord or {}).EmbedColor) or 16753920)
        return CWRP_Bounty.Notify(ply, "Crime record webhook test dispatched.")
    end
end)

concommand.Add("ifn_criminal_network_reloadconfig", function(ply)
    if IsValid(ply) and not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return
    end

    CWRP_Bounty.InvalidateResolvedPermissions()
    include("cwrp_bounty/shared/sh_config.lua")
    include("cwrp_bounty/shared/sh_permissions.lua")

    for _, playerObj in ipairs(player.GetHumans()) do
        CWRP_Bounty.InvalidatePermissionCacheForPlayer(playerObj)
    end

    if IsValid(ply) then
        CWRP_Bounty.Notify(ply, "IFN Criminal Network config reloaded.")
    end
end)

concommand.Add("ifn_criminal_network_forceexpire", function(ply, _, args)
    if IsValid(ply) and not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return
    end

    local bountyID = tonumber(args[1] or "")
    local bounty = bountyID and CWRP_Bounty.GetBountyByID(bountyID) or nil
    if bounty then
        CWRP_Bounty.ExpireBounty(bounty)
        if IsValid(ply) then
            CWRP_Bounty.Notify(ply, "Contract #" .. bountyID .. " expired manually.")
        end
    end
end)
