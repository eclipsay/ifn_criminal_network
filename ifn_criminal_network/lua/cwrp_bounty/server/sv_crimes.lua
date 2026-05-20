CWRP_Bounty = CWRP_Bounty or {}

local Config = CWRP_Bounty.Config

local function isAllowedCharge(charge)
    for _, allowed in ipairs(Config.CrimeRecords.Charges or {}) do
        if allowed == charge then
            return true
        end
    end

    return false
end

local function sendCrimeRecordWebhook(title, description, fields)
    local discordConfig = Config.Discord or {}
    local crimeConfig = Config.CrimeRecords or {}
    if not discordConfig.SendCrimeRecordAlerts or not crimeConfig.WebhookEnabled then
        return
    end

    local webhookURL = crimeConfig.WebhookURL or ""
    if webhookURL == "" then
        webhookURL = discordConfig.CrimeWebhookURL or ""
    end

    local payloadFields = table.Copy(fields or {})
    local channelID = CWRP_Bounty.SanitizeText(crimeConfig.ChannelID, 32)
    if channelID ~= "" then
        payloadFields[#payloadFields + 1] = {
            name = "Channel ID",
            value = channelID,
            inline = true
        }
    end

    CWRP_Bounty.SendDiscordWebhookURL(webhookURL, "crime", title, description, payloadFields, discordConfig.EmbedColor)
end

local function getCrimeRecordByID(recordID)
    recordID = tonumber(recordID)
    if not recordID then
        return nil
    end

    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_crime_records WHERE id = " .. recordID .. " LIMIT 1;")
    return rows and rows[1] or nil
end

local function canEditCrimeRecord(ply, row)
    if not IsValid(ply) or not row then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") or CWRP_Bounty.GetCachedPermission(ply, "CanEditAnyCrimeRecords") then
        return true
    end

    return tostring(row.officer_steamid64 or "") == ply:SteamID64()
end

local function canRemoveCrimeRecord(ply, row)
    if not IsValid(ply) or not row then
        return false
    end

    if CWRP_Bounty.GetCachedPermission(ply, "CanManageSystem") or CWRP_Bounty.GetCachedPermission(ply, "CanRemoveAnyCrimeRecords") then
        return true
    end

    return tostring(row.officer_steamid64 or "") == ply:SteamID64()
end

function CWRP_Bounty.AddCrimeRecord(data)
    if not Config.Modules.CrimeRecords or not Config.CrimeRecords.Enabled then
        return false, "Crime module is disabled."
    end

    local officer = data.officer
    if not IsValid(officer) or not CWRP_Bounty.GetCachedPermission(officer, "CanAddCrimeRecord") then
        return false, "You are not cleared to add crime records."
    end

    local suspectSteamID64 = CWRP_Bounty.SanitizeText(data.suspectSteamID64, Config.CrimeRecords.SteamIDMaxLength or 17)
    if suspectSteamID64 ~= "" and not CWRP_Bounty.IsValidSteamID64(suspectSteamID64) then
        return false, "Invalid suspect SteamID64."
    end

    local suspect = suspectSteamID64 ~= "" and (data.suspect or CWRP_Bounty.GetPlayerBySteamID64(suspectSteamID64)) or nil
    local suspectName = IsValid(suspect) and suspect:Nick() or CWRP_Bounty.SanitizeText(data.suspectName, Config.CrimeRecords.NameMaxLength or 64)
    local charge = CWRP_Bounty.SanitizeText(data.charge, Config.CrimeRecords.ChargeMaxLength)
    local description = CWRP_Bounty.SanitizeText(data.description, Config.CrimeRecords.DescriptionMaxLength)
    local severity = CWRP_Bounty.SanitizeText(data.severity, 16)
    local fineAmount = math.max(0, math.floor(tonumber(data.fineAmount) or 0))

    if suspectName == "" or charge == "" or description == "" then
        return false, "Crime record fields cannot be empty."
    end

    if not isAllowedCharge(charge) then
        return false, "Charge is not approved in config."
    end

    if not table.HasValue(CWRP_Bounty.CrimeSeverity, severity) then
        return false, "Invalid severity."
    end

    if not Config.CrimeRecords.AllowFines then
        fineAmount = 0
    end

    if fineAmount > Config.CrimeRecords.FineMaxAmount then
        return false, "Fine amount exceeds the configured limit."
    end

    local now = os.time()
    local query = string.format(
        "INSERT INTO cwrp_crime_records (suspect_steamid64, suspect_name, officer_steamid64, officer_name, charge, description, severity, fine_amount, created_at, status) VALUES ('%s','%s','%s','%s','%s','%s','%s',%d,%d,%d);",
        CWRP_Bounty.DB.Escape(suspectSteamID64),
        CWRP_Bounty.DB.Escape(suspectName),
        CWRP_Bounty.DB.Escape(officer:SteamID64()),
        CWRP_Bounty.DB.Escape(officer:Nick()),
        CWRP_Bounty.DB.Escape(charge),
        CWRP_Bounty.DB.Escape(description),
        CWRP_Bounty.DB.Escape(severity),
        fineAmount,
        now,
        CWRP_Bounty.CrimeStatus.Active
    )

    local _, errorText = CWRP_Bounty.DB.Query(query)
    if errorText then
        return false, "Database error."
    end

    if fineAmount > 0 and IsValid(suspect) and CWRP_Bounty.CanAffordCredits(suspect, fineAmount) then
        CWRP_Bounty.AddCredits(suspect, -fineAmount)
    end

    local record = {
        id = CWRP_Bounty.DB.LastInsertID(),
        suspectSteamID64 = suspectSteamID64,
        suspectName = suspectName,
        officerSteamID64 = officer:SteamID64(),
        officerName = officer:Nick(),
        charge = charge,
        description = description,
        severity = severity,
        fineAmount = fineAmount,
        createdTime = now,
        status = CWRP_Bounty.CrimeStatus.Active
    }

    CWRP_Bounty.AddAuditLog(officer, "crime_added", suspectSteamID64, suspectName, charge)
    hook.Run("CWRP_CrimeRecordAdded", officer, record)

    if Config.Discord.SendCrimeRecordAlerts then
        sendCrimeRecordWebhook("Republic Notice Filed", "A new crime record has been posted to the archive.", {
            { name = "Record ID", value = tostring(record.id), inline = true },
            { name = "Suspect", value = suspectSteamID64 ~= "" and (suspectName .. " [" .. suspectSteamID64 .. "]") or suspectName, inline = true },
            { name = "Officer", value = officer:Nick() .. " [" .. officer:SteamID64() .. "]", inline = true },
            { name = "Charge", value = charge, inline = true },
            { name = "Severity", value = severity, inline = true },
            { name = "Fine", value = tostring(fineAmount) .. " " .. Config.CurrencyName, inline = true },
            { name = "Description", value = description, inline = false }
        })
    end

    return true, record
end

function CWRP_Bounty.ClearCrimeRecord(ply, recordID)
    if not Config.Modules.CrimeRecords or not Config.CrimeRecords.Enabled then
        return false, "Crime module is disabled."
    end

    if not IsValid(ply) or not CWRP_Bounty.GetCachedPermission(ply, "CanClearCrimeRecord") then
        return false, "You are not cleared to clear crime records."
    end

    recordID = tonumber(recordID)
    if not recordID then
        return false, "Invalid record identifier."
    end

    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_crime_records WHERE id = " .. recordID .. " LIMIT 1;")
    if not rows or not rows[1] then
        return false, "Crime record not found."
    end

    local row = rows[1]
    if tonumber(row.status) ~= CWRP_Bounty.CrimeStatus.Active then
        return false, "Crime record is already cleared."
    end

    local now = os.time()
    local _, errorText = CWRP_Bounty.DB.Query(string.format(
        "UPDATE cwrp_crime_records SET status = %d, cleared_at = %d, cleared_by_steamid64 = '%s', cleared_by_name = '%s' WHERE id = %d AND status = %d;",
        CWRP_Bounty.CrimeStatus.Cleared,
        now,
        CWRP_Bounty.DB.Escape(ply:SteamID64()),
        CWRP_Bounty.DB.Escape(ply:Nick()),
        recordID,
        CWRP_Bounty.CrimeStatus.Active
    ))

    if errorText then
        return false, "Database error."
    end

    CWRP_Bounty.AddAuditLog(ply, "crime_cleared", tostring(row.suspect_steamid64), tostring(row.suspect_name), "Cleared record #" .. recordID)
    hook.Run("CWRP_CrimeRecordCleared", ply, recordID)

    if Config.Discord.SendCrimeRecordAlerts then
        sendCrimeRecordWebhook("Crime Record Cleared", "A record has been cleared from the Republic archive.", {
            { name = "Record ID", value = tostring(recordID), inline = true },
            { name = "Suspect", value = tostring(row.suspect_steamid64 or "") ~= "" and (tostring(row.suspect_name) .. " [" .. tostring(row.suspect_steamid64) .. "]") or tostring(row.suspect_name), inline = true },
            { name = "Cleared By", value = ply:Nick() .. " [" .. ply:SteamID64() .. "]", inline = true }
        })
    end

    return true
end

function CWRP_Bounty.UpdateCrimeRecord(ply, recordID, data)
    if not Config.Modules.CrimeRecords or not Config.CrimeRecords.Enabled then
        return false, "Crime module is disabled."
    end

    local row = getCrimeRecordByID(recordID)
    if not row then
        return false, "Crime record not found."
    end

    if not canEditCrimeRecord(ply, row) then
        return false, "You are not cleared to edit that crime record."
    end

    local suspectSteamID64 = CWRP_Bounty.SanitizeText(data.suspectSteamID64, Config.CrimeRecords.SteamIDMaxLength or 17)
    if suspectSteamID64 ~= "" and not CWRP_Bounty.IsValidSteamID64(suspectSteamID64) then
        return false, "Invalid suspect SteamID64."
    end

    local suspectName = CWRP_Bounty.SanitizeText(data.suspectName, Config.CrimeRecords.NameMaxLength or 64)
    local charge = CWRP_Bounty.SanitizeText(data.charge, Config.CrimeRecords.ChargeMaxLength)
    local description = CWRP_Bounty.SanitizeText(data.description, Config.CrimeRecords.DescriptionMaxLength)
    local severity = CWRP_Bounty.SanitizeText(data.severity, 16)
    local fineAmount = math.max(0, math.floor(tonumber(data.fineAmount) or 0))

    if suspectName == "" or charge == "" or description == "" then
        return false, "Crime record fields cannot be empty."
    end

    if not isAllowedCharge(charge) then
        return false, "Charge is not approved in config."
    end

    if not table.HasValue(CWRP_Bounty.CrimeSeverity, severity) then
        return false, "Invalid severity."
    end

    if not Config.CrimeRecords.AllowFines then
        fineAmount = 0
    end

    if fineAmount > Config.CrimeRecords.FineMaxAmount then
        return false, "Fine amount exceeds the configured limit."
    end

    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite(string.format(
        "UPDATE cwrp_crime_records SET suspect_steamid64 = '%s', suspect_name = '%s', charge = '%s', description = '%s', severity = '%s', fine_amount = %d WHERE id = %d;",
        CWRP_Bounty.DB.Escape(suspectSteamID64),
        CWRP_Bounty.DB.Escape(suspectName),
        CWRP_Bounty.DB.Escape(charge),
        CWRP_Bounty.DB.Escape(description),
        CWRP_Bounty.DB.Escape(severity),
        fineAmount,
        tonumber(recordID) or 0
    ))

    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Crime record could not be updated."
    end

    local actionType = tostring(row.officer_steamid64 or "") == ply:SteamID64() and "crime_edited" or "crime_admin_edited"
    CWRP_Bounty.AddAuditLog(ply, actionType, suspectSteamID64, suspectName, "Edited crime record #" .. tostring(recordID))
    return true
end

function CWRP_Bounty.RemoveCrimeRecord(ply, recordID)
    if not Config.Modules.CrimeRecords or not Config.CrimeRecords.Enabled then
        return false, "Crime module is disabled."
    end

    local row = getCrimeRecordByID(recordID)
    if not row then
        return false, "Crime record not found."
    end

    if not canRemoveCrimeRecord(ply, row) then
        return false, "You are not cleared to remove that crime record."
    end

    local ok, affected, errorText = CWRP_Bounty.DB.RunWrite("DELETE FROM cwrp_crime_records WHERE id = " .. (tonumber(recordID) or 0) .. ";")
    if not ok or errorText then
        return false, "Database error."
    end

    if affected < 1 then
        return false, "Crime record could not be removed."
    end

    local actionType = tostring(row.officer_steamid64 or "") == ply:SteamID64() and "crime_removed" or "crime_admin_removed"
    CWRP_Bounty.AddAuditLog(ply, actionType, tostring(row.suspect_steamid64 or ""), tostring(row.suspect_name or ""), "Removed crime record #" .. tostring(recordID))
    return true
end

function CWRP_Bounty.QueryCrimeRecords(search, page)
    page = math.max(1, tonumber(page) or 1)
    local limit = math.Clamp(Config.PageSize, 5, 50)
    local offset = (page - 1) * limit
    search = CWRP_Bounty.SanitizeText(search or "", Config.CrimeRecords.SearchMaxLength)
    local whereClause = ""

    if search ~= "" then
        local escaped = CWRP_Bounty.DB.Escape("%" .. search .. "%")
        whereClause = " WHERE suspect_name LIKE '" .. escaped .. "' OR suspect_steamid64 LIKE '" .. escaped .. "' OR charge LIKE '" .. escaped .. "' OR officer_name LIKE '" .. escaped .. "' OR description LIKE '" .. escaped .. "'"
    end

    local rows = CWRP_Bounty.DB.Query("SELECT * FROM cwrp_crime_records" .. whereClause .. " ORDER BY created_at DESC LIMIT " .. limit .. " OFFSET " .. offset .. ";") or {}
    local total = tonumber(CWRP_Bounty.DB.QueryValue("SELECT COUNT(*) FROM cwrp_crime_records" .. whereClause .. ";")) or 0
    local out = {}

    for _, row in ipairs(rows) do
        out[#out + 1] = {
            id = tonumber(row.id) or 0,
            suspectName = tostring(row.suspect_name or ""),
            suspectSteamID64 = tostring(row.suspect_steamid64 or ""),
            officerName = tostring(row.officer_name or ""),
            officerSteamID64 = tostring(row.officer_steamid64 or ""),
            charge = tostring(row.charge or ""),
            description = tostring(row.description or ""),
            severity = tostring(row.severity or ""),
            fineAmount = tonumber(row.fine_amount) or 0,
            createdTime = tonumber(row.created_at) or 0,
            status = tonumber(row.status) or 0,
            statusName = CWRP_Bounty.CrimeStatusNames[tonumber(row.status) or 0] or "Unknown",
            clearedTime = tonumber(row.cleared_at) or 0,
            clearedByName = tostring(row.cleared_by_name or "")
        }
    end

    return out, total, page, limit
end
