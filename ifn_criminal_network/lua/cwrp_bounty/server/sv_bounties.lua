CWRP_Bounty = CWRP_Bounty or {}

local Config = CWRP_Bounty.Config

local function getStatusFilterList(statusList)
    local values = {}
    for _, status in ipairs(statusList or {}) do
        values[#values + 1] = tonumber(status) or 0
    end
    return table.concat(values, ",")
end

local function getBountyByID(bountyID)
    bountyID = tonumber(bountyID)
    if not bountyID then
        return nil
    end

    local active = CWRP_Bounty.ActiveBounties[bountyID]
    if active then
        return active
    end

    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_bounties WHERE id = " .. bountyID .. " LIMIT 1;")
    if not rows or not rows[1] then
        return nil
    end

    return CWRP_Bounty.DB.MapBountyRow(rows[1])
end

function CWRP_Bounty.GetBountyByID(bountyID)
    return getBountyByID(bountyID)
end

function CWRP_Bounty.CanViewBountyEntry(ply, bounty)
    if not IsValid(ply) or not bounty then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") or CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") then
        return true
    end

    local steamID64 = CWRP_Bounty.GetPlayerIdentifier(ply)
    return bounty.placerSteamID64 == steamID64 or bounty.targetSteamID64 == steamID64 or bounty.acceptedBySteamID64 == steamID64
end

local function canEditBounty(ply, bounty)
    if not IsValid(ply) or not bounty then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") or CWRP_Bounty.GetCachedPermission(ply, "CanEditAnyBounties") then
        return true
    end

    return bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply)
end

local function canRemoveBounty(ply, bounty)
    if not IsValid(ply) or not bounty then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") or CWRP_Bounty.GetCachedPermission(ply, "CanRemoveAnyBounties") then
        return true
    end

    return bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply)
end

function CWRP_Bounty.FormatBountyForViewer(ply, bounty)
    local canManage = CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem")
    local out = {
        id = bounty.id,
        targetName = bounty.targetName,
        targetSteamID64 = bounty.targetSteamID64,
        amount = bounty.amount,
        escrowAmount = bounty.escrowAmount,
        reason = bounty.reason,
        contractType = bounty.contractType,
        status = bounty.status,
        statusName = CWRP_Bounty.StatusNames[bounty.status] or "Unknown",
        acceptedByName = bounty.acceptedByName,
        acceptedBySteamID64 = bounty.acceptedBySteamID64,
        createdTime = bounty.createdTime,
        expirationTime = bounty.expirationTime,
        completionTime = bounty.completionTime,
        completionNote = bounty.completionNote,
        completionRequested = bounty.completionRequested,
        completionRequestedBySteamID64 = bounty.completionRequestedBySteamID64,
        completionRequestedByName = bounty.completionRequestedByName,
        completionRequestedAt = bounty.completionRequestedAt,
        anonymous = bounty.anonymous
    }

    local viewerIsPlacer = bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply)
    if canManage or viewerIsPlacer or not (Config.Bounties.HidePlacerIdentityFromHunters and bounty.anonymous) then
        out.placerName = bounty.placerName
        out.placerSteamID64 = bounty.placerSteamID64
    elseif Config.Bounties.HidePlacerIdentityFromHunters then
        out.placerName = bounty.anonymous and "Anonymous Broker" or "Restricted"
        out.placerSteamID64 = ""
    end

    return out
end

function CWRP_Bounty.QueryBountiesForViewer(ply, requestType, page, search)
    page = math.max(1, tonumber(page) or 1)
    local limit = math.Clamp(Config.PageSize, 5, 50)
    local offset = (page - 1) * limit
    search = CWRP_Bounty.SanitizeText(search or "", 48)
    local steamID64 = IsValid(ply) and CWRP_Bounty.GetPlayerIdentifier(ply) or "0"
    local whereParts = {}

    if requestType == "mine" then
        whereParts[#whereParts + 1] = "(placer_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "' OR accepted_by_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "' OR target_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "')"
    else
        if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
            whereParts[#whereParts + 1] = "1=1"
        elseif CWRP_Bounty.GetCachedPermission(ply, "CanSeeBounties") then
            whereParts[#whereParts + 1] = "(status = " .. CWRP_Bounty.Status.Open .. " OR status = " .. CWRP_Bounty.Status.Accepted .. ")"
        else
            whereParts[#whereParts + 1] = "(placer_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "' OR accepted_by_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "' OR target_steamid64 = '" .. CWRP_Bounty.DB.Escape(steamID64) .. "')"
        end
    end

    if search ~= "" then
        local escaped = CWRP_Bounty.DB.Escape("%" .. search .. "%")
        whereParts[#whereParts + 1] = "(target_name LIKE '" .. escaped .. "' OR placer_name LIKE '" .. escaped .. "' OR target_steamid64 LIKE '" .. escaped .. "')"
    end

    local whereClause = " WHERE " .. table.concat(whereParts, " AND ")
    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_bounties" .. whereClause .. " ORDER BY created_at DESC LIMIT " .. limit .. " OFFSET " .. offset .. ";") or {}
    local total = tonumber(CWRP_Bounty.DB.QueryValue("SELECT COUNT(*) FROM cwrp_bounties" .. whereClause .. ";")) or 0
    local mapped = {}

    for _, row in ipairs(rows) do
        local bounty = CWRP_Bounty.DB.MapBountyRow(row)
        if CWRP_Bounty.CanViewBountyEntry(ply, bounty) then
            mapped[#mapped + 1] = CWRP_Bounty.FormatBountyForViewer(ply, bounty)
        end
    end

    return mapped, total, page, limit
end

local function notifyRecipients(bounty, message, includeEligibleViewers)
    local recipients = CWRP_Bounty.BuildRecipientList(bounty, includeEligibleViewers)
    for ply in pairs(recipients) do
        CWRP_Bounty.Notify(ply, message)
    end
end

local function sendBountyWebhook(eventType, bounty, actorName)
    local discord = Config.Discord or {}
    if eventType == "created" and not discord.SendNewBountyAlerts then return end
    if eventType == "accepted" and not discord.SendBountyAcceptedAlerts then return end
    if eventType == "completed" and not discord.SendBountyCompletedAlerts then return end
    if eventType == "cancelled" and not discord.SendBountyCancelledAlerts then return end
    if eventType == "expired" and not discord.SendBountyExpiredAlerts then return end

    local fields = {
        { name = "Bounty ID", value = tostring(bounty.id), inline = true },
        { name = "Target", value = bounty.targetName .. " [" .. bounty.targetSteamID64 .. "]", inline = true },
        { name = "Reward", value = tostring(bounty.amount) .. " " .. Config.CurrencyName, inline = true },
        { name = "Contract Type", value = bounty.contractType, inline = true },
        { name = "Status", value = CWRP_Bounty.StatusNames[bounty.status] or "Unknown", inline = true },
        { name = "Expires", value = os.date("%m/%d/%Y %I:%M %p", bounty.expirationTime), inline = true },
        { name = "Reason", value = bounty.reason, inline = false }
    }

    if not (bounty.anonymous and discord.HidePlacerOnAnonymousBounties) then
        fields[#fields + 1] = { name = "Placer", value = bounty.placerName .. " [" .. bounty.placerSteamID64 .. "]", inline = false }
    end

    if bounty.acceptedByName ~= "" then
        fields[#fields + 1] = { name = "Accepted By", value = bounty.acceptedByName .. " [" .. bounty.acceptedBySteamID64 .. "]", inline = false }
    end

    if actorName then
        fields[#fields + 1] = { name = "Actioned By", value = actorName, inline = false }
    end

    local titles = {
        created = "New Underworld Contract Posted",
        accepted = "Underworld Contract Accepted",
        completed = "Contract Marked Completed",
        cancelled = "Contract Cancelled",
        expired = "Contract Expired"
    }

    local descriptions = {
        created = "A new bounty has been placed on the holonet.",
        accepted = "A hunter has claimed a contract from the network.",
        completed = "A contract has been completed and escrow released.",
        cancelled = "A contract has been cancelled and escrow adjusted.",
        expired = "A contract expired on the holonet."
    }

    CWRP_Bounty.SendDiscordWebhook("bounty", titles[eventType], descriptions[eventType], fields, discord.EmbedColor)
end

function CWRP_Bounty.CreateBounty(data)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    local placer = data.placer
    if not IsValid(placer) then
        return false, "Invalid placing player."
    end

    if not CWRP_Bounty.GetCachedPermission(placer, "CanPlaceBounties") then
        return false, "You do not have access to place contracts."
    end

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(placer, "create_bounty", Config.Bounties.PlacementCooldown)
    if not allowed then
        return false, "Contract uplink cooling down for " .. waitTime .. "s."
    end

    local targetSteamID64 = tostring(data.targetSteamID64 or "")
    local targetPlayer = data.target or CWRP_Bounty.GetPlayerByIdentifier(targetSteamID64)

    if not CWRP_Bounty.IsValidTargetIdentifier(targetSteamID64) then
        return false, "Invalid target identification."
    end

    if targetSteamID64 == CWRP_Bounty.GetPlayerIdentifier(placer) then
        return false, "You cannot place a contract on yourself."
    end

    if Config.Bounties.RequireTargetOnline and not IsValid(targetPlayer) then
        return false, "Target must be online."
    end

    if not Config.Bounties.AllowOfflineTargets and not IsValid(targetPlayer) then
        return false, "Offline targets are disabled."
    end

    if IsValid(targetPlayer) and CWRP_Bounty.IsProtectedTarget(targetPlayer) then
        return false, "That target is currently protected."
    end

    local reason = CWRP_Bounty.SanitizeText(data.reason, Config.Bounties.ReasonMaxLength)
    if reason == "" then
        return false, "Contract reason cannot be empty."
    end

    local contractType = CWRP_Bounty.SanitizeText(data.contractType, 32)
    if not table.HasValue(CWRP_Bounty.ContractTypes, contractType) then
        return false, "Invalid contract type."
    end

    local amount = math.floor(tonumber(data.amount) or 0)
    if amount < Config.Bounties.MinimumAmount or amount > Config.Bounties.MaximumAmount then
        return false, "Contract reward is outside allowed range."
    end

    if CWRP_Bounty.CountActiveBountiesForSteamID64(CWRP_Bounty.GetPlayerIdentifier(placer), CWRP_Bounty.ActiveByPlacer) >= Config.Bounties.MaxActivePerPlacer then
        return false, "You already have the maximum active contracts."
    end

    if CWRP_Bounty.CountActiveBountiesForSteamID64(targetSteamID64, CWRP_Bounty.ActiveByTarget) >= Config.Bounties.MaxActivePerTarget then
        return false, "That target already has the maximum active contracts."
    end

    local tax = math.max(0, math.floor(amount * (Config.Bounties.PlacementFeePercent / 100)))
    local totalCost = amount + tax
    if not CWRP_Bounty.CanAffordCredits(placer, totalCost) then
        return false, "Insufficient credits."
    end

    CWRP_Bounty.AddCredits(placer, -totalCost)

    local now = os.time()
    local expirationTime = now + (math.max(1, Config.Bounties.ExpirationMinutes) * 60)
    local anonymous = Config.Bounties.AllowAnonymousBounties and data.anonymous and true or false
    local targetName = IsValid(targetPlayer) and targetPlayer:Nick() or (CWRP_Bounty.SanitizeText(data.targetName, 64) ~= "" and CWRP_Bounty.SanitizeText(data.targetName, 64) or targetSteamID64)

    local query = string.format(
        "INSERT INTO cwrp_bounties (target_steamid64, target_name, placer_steamid64, placer_name, amount, escrow_amount, reason, contract_type, status, created_at, expires_at, anonymous) VALUES ('%s','%s','%s','%s',%d,%d,'%s','%s',%d,%d,%d,%d);",
        CWRP_Bounty.DB.Escape(targetSteamID64),
        CWRP_Bounty.DB.Escape(targetName),
        CWRP_Bounty.DB.Escape(CWRP_Bounty.GetPlayerIdentifier(placer)),
        CWRP_Bounty.DB.Escape(placer:Nick()),
        amount,
        amount,
        CWRP_Bounty.DB.Escape(reason),
        CWRP_Bounty.DB.Escape(contractType),
        CWRP_Bounty.Status.Open,
        now,
        expirationTime,
        anonymous and 1 or 0
    )

    local _, errorText = CWRP_Bounty.DB.Query(query)
    if errorText then
        CWRP_Bounty.AddCredits(placer, totalCost)
        return false, "Database error."
    end

    local bounty = {
        id = CWRP_Bounty.DB.LastInsertID(),
        targetSteamID64 = targetSteamID64,
        targetName = targetName,
        placerSteamID64 = CWRP_Bounty.GetPlayerIdentifier(placer),
        placerName = placer:Nick(),
        amount = amount,
        escrowAmount = amount,
        reason = reason,
        contractType = contractType,
        status = CWRP_Bounty.Status.Open,
        acceptedBySteamID64 = "",
        acceptedByName = "",
        createdTime = now,
        expirationTime = expirationTime,
        completionTime = 0,
        completionNote = "",
        anonymous = anonymous,
        paidOut = false,
        cancellationReason = "",
        refundedAmount = 0
    }

    CWRP_Bounty.IndexBounty(bounty)
    CWRP_Bounty.AddAuditLog(placer, "bounty_placed", targetSteamID64, targetName, reason)
    notifyRecipients(bounty, "New contract posted for " .. bounty.targetName .. ".", Config.Bounties.NotifyEligibleViewersOnCreate)
    sendBountyWebhook("created", bounty)
    hook.Run("CWRP_BountyPlaced", placer, bounty)

    return true, bounty
end

function CWRP_Bounty.AcceptBounty(ply, bountyID)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    if not IsValid(ply) or not CWRP_Bounty.GetCachedPermission(ply, "CanAcceptBounties") then
        return false, "You are not cleared to accept contracts."
    end

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "accept_bounty", Config.Bounties.AcceptCooldown)
    if not allowed then
        return false, "Contract uplink cooling down for " .. waitTime .. "s."
    end

    local bounty = getBountyByID(bountyID)
    if not bounty then
        return false, "Contract not found."
    end

    if bounty.status ~= CWRP_Bounty.Status.Open and not (Config.Bounties.AllowMultipleAccepts and bounty.status == CWRP_Bounty.Status.Accepted) then
        return false, "Contract is not open."
    end

    local actorIdentifier = CWRP_Bounty.GetPlayerIdentifier(ply)
    if bounty.targetSteamID64 == actorIdentifier or bounty.placerSteamID64 == actorIdentifier then
        return false, "You cannot accept your own linked contract."
    end

    if not Config.Bounties.AllowMultipleAccepts then
        if bounty.acceptedBySteamID64 ~= "" then
            return false, "Another hunter already accepted that contract."
        end

        bounty.status = CWRP_Bounty.Status.Accepted
        bounty.acceptedBySteamID64 = actorIdentifier
        bounty.acceptedByName = ply:Nick()

        local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
            "UPDATE cwrp_bounties SET status = %d, accepted_by_steamid64 = '%s', accepted_by_name = '%s' WHERE id = %d AND status = %d;",
            CWRP_Bounty.Status.Accepted,
            CWRP_Bounty.DB.Escape(bounty.acceptedBySteamID64),
            CWRP_Bounty.DB.Escape(bounty.acceptedByName),
            bounty.id,
            CWRP_Bounty.Status.Open
        ))

        if not ok or errorText then
            return false, "Database error."
        end

        if affected < 1 then
            return false, "Another hunter already accepted that contract."
        end
    end

    CWRP_Bounty.DB.Query(string.format(
        "INSERT INTO cwrp_bounty_accepts (bounty_id, hunter_steamid64, hunter_name, accepted_at) VALUES (%d, '%s', '%s', %d);",
        bounty.id,
        CWRP_Bounty.DB.Escape(actorIdentifier),
        CWRP_Bounty.DB.Escape(ply:Nick()),
        os.time()
    ))

    if Config.Bounties.AllowMultipleAccepts and bounty.status == CWRP_Bounty.Status.Open then
        bounty.status = CWRP_Bounty.Status.Accepted
        CWRP_Bounty.DB.Query("UPDATE cwrp_bounties SET status = " .. CWRP_Bounty.Status.Accepted .. " WHERE id = " .. bounty.id .. ";")
    end

    CWRP_Bounty.AddAuditLog(ply, "bounty_accepted", bounty.targetSteamID64, bounty.targetName, "Accepted bounty #" .. bounty.id)
    notifyRecipients(bounty, ply:Nick() .. " accepted contract #" .. bounty.id .. ".", false)
    sendBountyWebhook("accepted", bounty, ply:Nick())
    hook.Run("CWRP_BountyAccepted", ply, bounty)

    return true, bounty
end

function CWRP_Bounty.UpdateBounty(ply, bountyID, data)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    if not IsValid(ply) then
        return false, "Invalid player."
    end

    local bounty = getBountyByID(bountyID)
    if not bounty then
        return false, "Contract not found."
    end

    if bounty.status ~= CWRP_Bounty.Status.Open and bounty.status ~= CWRP_Bounty.Status.Accepted then
        return false, "Only active contracts can be edited."
    end

    if not canEditBounty(ply, bounty) then
        return false, "You are not cleared to edit that contract."
    end

    local contractType = CWRP_Bounty.SanitizeText(data.contractType, 32)
    if not table.HasValue(CWRP_Bounty.ContractTypes, contractType) then
        return false, "Invalid contract type."
    end

    local reason = CWRP_Bounty.SanitizeText(data.reason, Config.Bounties.ReasonMaxLength)
    if reason == "" then
        return false, "Contract reason cannot be empty."
    end

    local anonymous = Config.Bounties.AllowAnonymousBounties and data.anonymous and true or false
    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_bounties SET reason = '%s', contract_type = '%s', anonymous = %d WHERE id = %d AND status IN (%s);",
        CWRP_Bounty.DB.Escape(reason),
        CWRP_Bounty.DB.Escape(contractType),
        anonymous and 1 or 0,
        bounty.id,
        getStatusFilterList({ CWRP_Bounty.Status.Open, CWRP_Bounty.Status.Accepted })
    ))

    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Contract state changed before the edit completed."
    end

    bounty.reason = reason
    bounty.contractType = contractType
    bounty.anonymous = anonymous

    local actionType = bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply) and "bounty_edited" or "bounty_admin_edited"
    CWRP_Bounty.AddAuditLog(ply, actionType, bounty.targetSteamID64, bounty.targetName, "Edited bounty #" .. bounty.id)
    return true, bounty
end

local function canCompleteBounty(ply, bounty)
    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return true
    end

    if not CWRP_Bounty.GetCachedPermission(ply, "CanCompleteBounties") then
        return false
    end

    if Config.Bounties.RequireAcceptedCompleter and bounty.acceptedBySteamID64 ~= "" and bounty.acceptedBySteamID64 ~= CWRP_Bounty.GetPlayerIdentifier(ply) then
        return false
    end

    return true
end

local function canApproveBountyCompletion(ply, bounty)
    if not IsValid(ply) or not bounty then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        return true
    end

    return bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply)
end

local function requestBountyCompletion(ply, bounty, cleanNote)
    if not canCompleteBounty(ply, bounty) then
        return false, "You are not cleared to submit completion for that contract."
    end

    local actorIdentifier = CWRP_Bounty.GetPlayerIdentifier(ply)
    if bounty.placerSteamID64 == actorIdentifier then
        return false, "Issuers must approve completions instead of submitting them."
    end

    if Config.Bounties.RequireAcceptedCompleter and bounty.acceptedBySteamID64 ~= "" and bounty.acceptedBySteamID64 ~= actorIdentifier then
        return false, "Only the assigned hunter can submit completion for that contract."
    end

    if bounty.contractType ~= "Eliminate" and cleanNote == "" then
        return false, "Completion note is required."
    end

    if bounty.contractType == "Capture" and Config.Bounties.AllowCaptureCompletion and not CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") then
        local target = CWRP_Bounty.GetPlayerByIdentifier(bounty.targetSteamID64)
        local captured = IsValid(target) and ((target.isArrested and target:isArrested()) or target:getDarkRPVar("Arrested"))
        if not captured then
            return false, "Target must be detained for capture completion."
        end
    end

    if bounty.completionRequested then
        return false, "A completion request is already pending issuer review."
    end

    local now = os.time()
    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_bounties SET completion_requested = 1, completion_requested_by_steamid64 = '%s', completion_requested_by_name = '%s', completion_requested_at = %d, completion_note = '%s' WHERE id = %d AND completion_requested = 0 AND paid_out = 0 AND status IN (%s);",
        CWRP_Bounty.DB.Escape(actorIdentifier),
        CWRP_Bounty.DB.Escape(ply:Nick()),
        now,
        CWRP_Bounty.DB.Escape(cleanNote),
        bounty.id,
        getStatusFilterList({ CWRP_Bounty.Status.Open, CWRP_Bounty.Status.Accepted })
    ))

    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Contract state changed before completion request could be recorded."
    end

    bounty.completionRequested = true
    bounty.completionRequestedBySteamID64 = actorIdentifier
    bounty.completionRequestedByName = ply:Nick()
    bounty.completionRequestedAt = now
    bounty.completionNote = cleanNote

    CWRP_Bounty.AddAuditLog(ply, "bounty_completion_requested", bounty.targetSteamID64, bounty.targetName, "Requested completion for bounty #" .. bounty.id)

    local placer = CWRP_Bounty.GetPlayerByIdentifier(bounty.placerSteamID64)
    if IsValid(placer) then
        CWRP_Bounty.Notify(placer, "Completion request submitted for contract #" .. bounty.id .. ".")
    end

    notifyRecipients(bounty, ply:Nick() .. " submitted completion for contract #" .. bounty.id .. ".", false)
    return true, bounty, true
end

function CWRP_Bounty.CompleteBounty(ply, bountyID, note)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    if not IsValid(ply) then
        return false, "Invalid player."
    end

    local allowed, waitTime = CWRP_Bounty.CheckCooldown(ply, "complete_bounty", Config.Bounties.CompletionCooldown)
    if not allowed then
        return false, "Contract uplink cooling down for " .. waitTime .. "s."
    end

    local bounty = getBountyByID(bountyID)
    if not bounty then
        return false, "Contract not found."
    end

    if bounty.status == CWRP_Bounty.Status.Completed or bounty.status == CWRP_Bounty.Status.Cancelled or bounty.status == CWRP_Bounty.Status.Expired then
        return false, "Contract can no longer be completed."
    end

    local cleanNote = CWRP_Bounty.SanitizeText(note or "", Config.Bounties.CompletionNoteMaxLength)

    if bounty.paidOut or bounty.escrowAmount <= 0 then
        return false, "Escrow is no longer available for this contract."
    end

    local actorIdentifier = CWRP_Bounty.GetPlayerIdentifier(ply)
    local canForceComplete = CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem")
    local canApprove = canApproveBountyCompletion(ply, bounty)

    if not canForceComplete and not canApprove then
        return requestBountyCompletion(ply, bounty, cleanNote)
    end

    if not canForceComplete then
        if not bounty.completionRequested then
            return false, "No completion request is pending for issuer approval."
        end
    elseif bounty.contractType ~= "Eliminate" and cleanNote == "" and not bounty.completionRequested then
        return false, "Completion note is required."
    end

    local now = os.time()
    bounty.status = CWRP_Bounty.Status.Completed
    bounty.completionTime = now
    bounty.completionNote = bounty.completionRequested and bounty.completionNote ~= "" and bounty.completionNote or cleanNote
    bounty.paidOut = true
    local payoutSteamID64 = bounty.completionRequestedBySteamID64 ~= "" and bounty.completionRequestedBySteamID64
        or (bounty.acceptedBySteamID64 ~= "" and bounty.acceptedBySteamID64 or actorIdentifier)
    local payoutPlayer = CWRP_Bounty.GetPlayerByIdentifier(payoutSteamID64)

    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_bounties SET status = %d, completed_at = %d, completion_note = '%s', paid_out = 1, completion_requested = 0, completion_requested_by_steamid64 = '', completion_requested_by_name = '', completion_requested_at = 0 WHERE id = %d AND paid_out = 0 AND status IN (%s);",
        CWRP_Bounty.Status.Completed,
        now,
        CWRP_Bounty.DB.Escape(bounty.completionNote),
        bounty.id,
        getStatusFilterList({ CWRP_Bounty.Status.Open, CWRP_Bounty.Status.Accepted })
    ))

    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Contract state changed before completion could be confirmed."
    end

    CWRP_Bounty.UnindexBounty(bounty)
    if IsValid(payoutPlayer) then
        CWRP_Bounty.AddCredits(payoutPlayer, bounty.escrowAmount)
        if payoutPlayer ~= ply then
            CWRP_Bounty.Notify(payoutPlayer, "Contract #" .. bounty.id .. " was approved and paid out to you.")
        end
    end
    bounty.escrowAmount = 0
    bounty.completionRequested = false
    bounty.completionRequestedBySteamID64 = ""
    bounty.completionRequestedByName = ""
    bounty.completionRequestedAt = 0

    CWRP_Bounty.AddAuditLog(ply, canForceComplete and "bounty_force_completed" or "bounty_completed", bounty.targetSteamID64, bounty.targetName, "Completed bounty #" .. bounty.id)
    notifyRecipients(bounty, "Contract #" .. bounty.id .. " has been completed.", false)
    sendBountyWebhook("completed", bounty, ply:Nick())
    hook.Run("CWRP_BountyCompleted", ply, bounty)

    return true, bounty
end

function CWRP_Bounty.CancelBounty(ply, bountyID, reason)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    if not IsValid(ply) then
        return false, "Invalid player."
    end

    local bounty = getBountyByID(bountyID)
    if not bounty then
        return false, "Contract not found."
    end

    if bounty.status == CWRP_Bounty.Status.Completed or bounty.status == CWRP_Bounty.Status.Cancelled or bounty.status == CWRP_Bounty.Status.Expired then
        return false, "Contract can no longer be cancelled."
    end

    local isOwner = bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply)
    local canCancel = isOwner and CWRP_Bounty.GetCachedPermission(ply, "CanCancelOwnBounties") or CWRP_Bounty.GetCachedPermission(ply, "CanCancelAnyBounties") or CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem")
    if not canCancel then
        return false, "You are not cleared to cancel that contract."
    end

    local cancelReason = CWRP_Bounty.SanitizeText(reason or "", 120)
    local refund = math.floor(bounty.escrowAmount * (Config.Bounties.CancellationRefundPercent / 100))

    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_bounties SET status = %d, cancellation_reason = '%s', refunded_amount = %d, escrow_amount = 0 WHERE id = %d AND status IN (%s);",
        CWRP_Bounty.Status.Cancelled,
        CWRP_Bounty.DB.Escape(cancelReason),
        refund,
        bounty.id,
        getStatusFilterList({ CWRP_Bounty.Status.Open, CWRP_Bounty.Status.Accepted })
    ))

    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Contract state changed before cancellation could be confirmed."
    end

    bounty.status = CWRP_Bounty.Status.Cancelled
    bounty.cancellationReason = cancelReason
    bounty.refundedAmount = refund
    bounty.escrowAmount = 0

    CWRP_Bounty.UnindexBounty(bounty)

    local placer = CWRP_Bounty.GetPlayerByIdentifier(bounty.placerSteamID64)
    if IsValid(placer) and refund > 0 then
        CWRP_Bounty.AddCredits(placer, refund)
        CWRP_Bounty.Notify(placer, "Refunded " .. refund .. " " .. Config.CurrencyName .. " from cancelled contract #" .. bounty.id .. ".")
    end

    local actionType = isOwner and "bounty_cancelled" or "bounty_force_cancelled"
    CWRP_Bounty.AddAuditLog(ply, actionType, bounty.targetSteamID64, bounty.targetName, "Cancelled bounty #" .. bounty.id)
    notifyRecipients(bounty, "Contract #" .. bounty.id .. " has been cancelled.", false)
    sendBountyWebhook("cancelled", bounty, ply:Nick())
    hook.Run("CWRP_BountyCancelled", ply, bounty)

    return true, bounty
end

function CWRP_Bounty.RemoveBounty(ply, bountyID, reason)
    if not Config.Modules.Bounties or not Config.Bounties.Enabled then
        return false, "Bounty module is disabled."
    end

    if not IsValid(ply) then
        return false, "Invalid player."
    end

    local bounty = getBountyByID(bountyID)
    if not bounty then
        return false, "Contract not found."
    end

    if not canRemoveBounty(ply, bounty) then
        return false, "You are not cleared to remove that contract."
    end

    local removalReason = CWRP_Bounty.SanitizeText(reason or "", 120)
    local refund = 0
    local activeState = bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted
    if activeState then
        refund = math.max(0, tonumber(bounty.escrowAmount) or 0)
    end

    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite("DELETE FROM cwrp_bounties WHERE id = " .. bounty.id .. ";")
    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Contract could not be removed."
    end

    if CWRP_Bounty.ActiveBounties[bounty.id] then
        CWRP_Bounty.UnindexBounty(bounty)
    end

    local placer = CWRP_Bounty.GetPlayerByIdentifier(bounty.placerSteamID64)
    if IsValid(placer) and refund > 0 then
        CWRP_Bounty.AddCredits(placer, refund)
        CWRP_Bounty.Notify(placer, "Refunded " .. refund .. " " .. Config.CurrencyName .. " from removed contract #" .. bounty.id .. ".")
    end

    local actionType = bounty.placerSteamID64 == CWRP_Bounty.GetPlayerIdentifier(ply) and "bounty_removed" or "bounty_admin_removed"
    CWRP_Bounty.AddAuditLog(ply, actionType, bounty.targetSteamID64, bounty.targetName, "Removed bounty #" .. bounty.id .. (removalReason ~= "" and (" | " .. removalReason) or ""))
    return true, bounty
end

function CWRP_Bounty.ExpireBounty(bounty)
    if not bounty or bounty.status == CWRP_Bounty.Status.Completed or bounty.status == CWRP_Bounty.Status.Cancelled or bounty.status == CWRP_Bounty.Status.Expired then
        return false
    end

    local refund = math.floor(bounty.escrowAmount * (Config.Bounties.ExpirationRefundPercent / 100))
    local ok, affected = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_bounties SET status = %d, refunded_amount = %d, escrow_amount = 0 WHERE id = %d AND status IN (%s);",
        CWRP_Bounty.Status.Expired,
        refund,
        bounty.id,
        getStatusFilterList({ CWRP_Bounty.Status.Open, CWRP_Bounty.Status.Accepted })
    ))

    if not ok or affected < 1 then
        return false
    end

    bounty.status = CWRP_Bounty.Status.Expired
    bounty.refundedAmount = refund
    bounty.escrowAmount = 0
    CWRP_Bounty.UnindexBounty(bounty)

    local placer = CWRP_Bounty.GetPlayerByIdentifier(bounty.placerSteamID64)
    if IsValid(placer) and refund > 0 then
        CWRP_Bounty.AddCredits(placer, refund)
        CWRP_Bounty.Notify(placer, "Contract #" .. bounty.id .. " expired. Refunded " .. refund .. " " .. Config.CurrencyName .. ".")
    end

    CWRP_Bounty.AddAuditLog(nil, "bounty_expired", bounty.targetSteamID64, bounty.targetName, "Expired bounty #" .. bounty.id)
    notifyRecipients(bounty, "Contract #" .. bounty.id .. " has expired.", false)
    sendBountyWebhook("expired", bounty)
    hook.Run("CWRP_BountyExpired", bounty)
    return true
end

timer.Create("CWRP_Bounty_ExpireTimer", math.max(15, Config.ExpirationCheckInterval), 0, function()
    local now = os.time()
    for _, bounty in pairs(CWRP_Bounty.ActiveBounties) do
        if bounty.expirationTime <= now then
            CWRP_Bounty.ExpireBounty(bounty)
        end
    end
end)

hook.Add("PlayerDeath", "CWRP_Bounty_KillCompletion", function(victim, inflictor, attacker)
    if not Config.Bounties.AllowKillCompletion or Config.Bounties.ManualCompletionOnly then
        return
    end

    if not IsValid(victim) or not IsValid(attacker) or not attacker:IsPlayer() then
        return
    end

    local targetBounties = CWRP_Bounty.ActiveByTarget[CWRP_Bounty.GetPlayerIdentifier(victim)]
    if not targetBounties then
        return
    end

    for bountyID in pairs(targetBounties) do
        local bounty = CWRP_Bounty.ActiveBounties[bountyID]
        if bounty and bounty.contractType == "Eliminate" then
            if not bounty.completionRequested and (not Config.Bounties.RequireAcceptedCompleter or bounty.acceptedBySteamID64 == "" or bounty.acceptedBySteamID64 == CWRP_Bounty.GetPlayerIdentifier(attacker)) then
                CWRP_Bounty.CompleteBounty(attacker, bountyID, "Target eliminated in sector.")
            end
        end
    end
end)
