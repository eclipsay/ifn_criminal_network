CWRP_Bounty = CWRP_Bounty or {}
CWRP_Bounty.DB = CWRP_Bounty.DB or {}

local DB = CWRP_Bounty.DB

function DB.Escape(value)
    return sql.SQLStr(tostring(value or ""), true)
end

function DB.Query(query)
    local result = sql.Query(query)
    if result == false then
        local errorText = sql.LastError() or "unknown sql error"
        if CWRP_Bounty.DebugLog then
            CWRP_Bounty.DebugLog("SQL error: " .. errorText .. " | Query: " .. query)
        end
        return nil, errorText
    end

    return result
end

function DB.QueryValue(query)
    local result = sql.QueryValue(query)
    if result == false then
        local errorText = sql.LastError() or "unknown sql error"
        if CWRP_Bounty.DebugLog then
            CWRP_Bounty.DebugLog("SQL value error: " .. errorText .. " | Query: " .. query)
        end
        return nil, errorText
    end

    return result
end

function DB.LastInsertID()
    return tonumber(DB.QueryValue("SELECT last_insert_rowid();")) or 0
end

function DB.RunWrite(query)
    local _, errorText = DB.Query(query)
    if errorText then
        return false, 0, errorText
    end

    return true, tonumber(DB.QueryValue("SELECT changes();")) or 0
end

local schema = {
    [[
        CREATE TABLE IF NOT EXISTS cwrp_bounties (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            target_steamid64 TEXT NOT NULL,
            target_name TEXT NOT NULL,
            placer_steamid64 TEXT NOT NULL,
            placer_name TEXT NOT NULL,
            amount INTEGER NOT NULL,
            escrow_amount INTEGER NOT NULL,
            reason TEXT NOT NULL,
            contract_type TEXT NOT NULL,
            status INTEGER NOT NULL,
            accepted_by_steamid64 TEXT DEFAULT '',
            accepted_by_name TEXT DEFAULT '',
            created_at INTEGER NOT NULL,
            expires_at INTEGER NOT NULL,
            completed_at INTEGER DEFAULT 0,
            completion_note TEXT DEFAULT '',
            completion_requested INTEGER NOT NULL DEFAULT 0,
            completion_requested_by_steamid64 TEXT DEFAULT '',
            completion_requested_by_name TEXT DEFAULT '',
            completion_requested_at INTEGER DEFAULT 0,
            anonymous INTEGER NOT NULL DEFAULT 0,
            paid_out INTEGER NOT NULL DEFAULT 0,
            cancellation_reason TEXT DEFAULT '',
            refunded_amount INTEGER NOT NULL DEFAULT 0
        );
    ]],
    [[
        CREATE TABLE IF NOT EXISTS cwrp_bounty_accepts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            bounty_id INTEGER NOT NULL,
            hunter_steamid64 TEXT NOT NULL,
            hunter_name TEXT NOT NULL,
            accepted_at INTEGER NOT NULL
        );
    ]],
    [[
        CREATE TABLE IF NOT EXISTS cwrp_crime_records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            suspect_steamid64 TEXT DEFAULT '',
            suspect_name TEXT NOT NULL,
            officer_steamid64 TEXT NOT NULL,
            officer_name TEXT NOT NULL,
            charge TEXT NOT NULL,
            description TEXT NOT NULL,
            severity TEXT NOT NULL,
            fine_amount INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            status INTEGER NOT NULL DEFAULT 1,
            cleared_at INTEGER NOT NULL DEFAULT 0,
            cleared_by_steamid64 TEXT DEFAULT '',
            cleared_by_name TEXT DEFAULT ''
        );
    ]],
    [[
        CREATE TABLE IF NOT EXISTS cwrp_audit_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            actor_steamid64 TEXT NOT NULL,
            actor_name TEXT NOT NULL,
            action_type TEXT NOT NULL,
            target_steamid64 TEXT DEFAULT '',
            target_name TEXT DEFAULT '',
            details TEXT NOT NULL,
            created_at INTEGER NOT NULL
        );
    ]],
    "CREATE INDEX IF NOT EXISTS idx_cwrp_bounties_target ON cwrp_bounties(target_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_bounties_placer ON cwrp_bounties(placer_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_bounties_status ON cwrp_bounties(status);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_bounties_created ON cwrp_bounties(created_at);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_bounties_accepted_by ON cwrp_bounties(accepted_by_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_accepts_bounty ON cwrp_bounty_accepts(bounty_id);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_accepts_hunter ON cwrp_bounty_accepts(hunter_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_crime_suspect ON cwrp_crime_records(suspect_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_crime_officer ON cwrp_crime_records(officer_steamid64);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_crime_created ON cwrp_crime_records(created_at);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_crime_status ON cwrp_crime_records(status);",
    "CREATE INDEX IF NOT EXISTS idx_cwrp_audit_created ON cwrp_audit_logs(created_at);"
}

local function mapBountyRow(row)
    if not row then
        return nil
    end

    return {
        id = tonumber(row.id) or 0,
        targetSteamID64 = tostring(row.target_steamid64 or ""),
        targetName = tostring(row.target_name or ""),
        placerSteamID64 = tostring(row.placer_steamid64 or ""),
        placerName = tostring(row.placer_name or ""),
        amount = tonumber(row.amount) or 0,
        escrowAmount = tonumber(row.escrow_amount) or 0,
        reason = tostring(row.reason or ""),
        contractType = tostring(row.contract_type or ""),
        status = tonumber(row.status) or CWRP_Bounty.Status.Open,
        acceptedBySteamID64 = tostring(row.accepted_by_steamid64 or ""),
        acceptedByName = tostring(row.accepted_by_name or ""),
        createdTime = tonumber(row.created_at) or 0,
        expirationTime = tonumber(row.expires_at) or 0,
        completionTime = tonumber(row.completed_at) or 0,
        completionNote = tostring(row.completion_note or ""),
        completionRequested = tonumber(row.completion_requested) == 1,
        completionRequestedBySteamID64 = tostring(row.completion_requested_by_steamid64 or ""),
        completionRequestedByName = tostring(row.completion_requested_by_name or ""),
        completionRequestedAt = tonumber(row.completion_requested_at) or 0,
        anonymous = tonumber(row.anonymous) == 1,
        paidOut = tonumber(row.paid_out) == 1,
        cancellationReason = tostring(row.cancellation_reason or ""),
        refundedAmount = tonumber(row.refunded_amount) or 0
    }
end

function DB.MapBountyRow(row)
    return mapBountyRow(row)
end

local function columnExists(tableName, columnName)
    local rows = DB.Query("PRAGMA table_info(" .. tableName .. ");") or {}
    for _, row in ipairs(rows) do
        if tostring(row.name or "") == columnName then
            return true
        end
    end
    return false
end

local function ensureColumn(tableName, columnName, definition)
    if columnExists(tableName, columnName) then
        return
    end

    DB.Query("ALTER TABLE " .. tableName .. " ADD COLUMN " .. columnName .. " " .. definition .. ";")
end

function DB.Initialize()
    for _, query in ipairs(schema) do
        DB.Query(query)
    end

    ensureColumn("cwrp_bounties", "completion_requested", "INTEGER NOT NULL DEFAULT 0")
    ensureColumn("cwrp_bounties", "completion_requested_by_steamid64", "TEXT DEFAULT ''")
    ensureColumn("cwrp_bounties", "completion_requested_by_name", "TEXT DEFAULT ''")
    ensureColumn("cwrp_bounties", "completion_requested_at", "INTEGER DEFAULT 0")
end

function DB.LoadActiveBounties()
    local rows = DB.Query("SELECT * FROM cwrp_bounties WHERE status IN (" .. CWRP_Bounty.Status.Open .. "," .. CWRP_Bounty.Status.Accepted .. ");") or {}
    local mapped = {}

    for _, row in ipairs(rows) do
        mapped[#mapped + 1] = mapBountyRow(row)
    end

    return mapped
end
