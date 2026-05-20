CWRP_Bounty = CWRP_Bounty or {}

local UI = CWRP_Bounty.UI
local Client = CWRP_Bounty.Client

local CrimeUI = {}

local function getSuspectLine(record)
    if record.suspectSteamID64 and record.suspectSteamID64 ~= "" then
        return record.suspectName .. " [" .. record.suspectSteamID64 .. "]"
    end

    return record.suspectName .. " [NO STEAMID RECORDED]"
end

local function renderCrimeCards(scroll, entries)
    scroll:Clear()
    local theme = Client.GetTheme()

    if not entries or #entries == 0 then
        local empty = scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(88)
        empty.Paint = function(self, w, h)
            UI.PaintInsetPanel(self, w, h)
            draw.SimpleText("No case files matched the current query.", "CWRP_Bounty_Body", 16, 18, theme.Text)
            draw.SimpleText("Try a suspect name, SteamID64, offence, officer, or incident summary keyword.", "CWRP_Bounty_Label", 16, 46, theme.Muted)
        end
        return
    end

    for _, record in ipairs(entries or {}) do
        local card = scroll:Add("DPanel")
        card:Dock(TOP)
        card:SetTall(176)
        card:DockMargin(0, 0, 0, 10)
        card.Paint = function(self, w, h)
            UI.PaintCard(self, w, h)
            UI.DrawStatusPill(w - 286, 12, 124, 24, string.upper(record.statusName or "ACTIVE"), UI.GetStatusColor("crime", record.status))
        end

        local actions = card:Add("DPanel")
        actions:Dock(RIGHT)
        actions:SetWide(132)
        actions:DockMargin(0, 14, 14, 14)
        actions.Paint = nil

        local content = card:Add("DPanel")
        content:Dock(FILL)
        content:DockMargin(14, 10, 10, 10)
        content.Paint = nil

        local title = content:Add("DLabel")
        title:Dock(TOP)
        title:SetFont("CWRP_Bounty_Body")
        title:SetTextColor(theme.Text)
        title:SetText("CASE #" .. record.id .. "  |  " .. string.upper(record.charge or "UNSPECIFIED OFFENCE"))
        title:SetTall(24)

        local severity = content:Add("DLabel")
        severity:Dock(TOP)
        severity:SetFont("CWRP_Bounty_Label")
        severity:SetTextColor(theme.Warning)
        severity:SetText("Severity: " .. (record.severity or "Minor") .. "  |  Fine: " .. Client.FormatCredits(record.fineAmount or 0))
        severity:SetTall(20)

        local suspect = content:Add("DLabel")
        suspect:Dock(TOP)
        suspect:SetFont("CWRP_Bounty_Label")
        suspect:SetTextColor(theme.Muted)
        suspect:SetText("Suspect: " .. getSuspectLine(record))
        suspect:SetTall(20)

        local officer = content:Add("DLabel")
        officer:Dock(TOP)
        officer:SetFont("CWRP_Bounty_Label")
        officer:SetTextColor(theme.Muted)
        officer:SetText("Filed By: " .. record.officerName .. " [" .. (record.officerSteamID64 or "") .. "]")
        officer:SetTall(20)

        local timestamps = content:Add("DLabel")
        timestamps:Dock(TOP)
        timestamps:SetFont("CWRP_Bounty_Small")
        timestamps:SetTextColor(theme.Muted)
        timestamps:SetText("Filed: " .. os.date("%m/%d/%Y %I:%M %p", record.createdTime or 0))
        timestamps:SetTall(18)

        if record.status ~= CWRP_Bounty.CrimeStatus.Active and (record.clearedTime or 0) > 0 then
            local cleared = content:Add("DLabel")
            cleared:Dock(TOP)
            cleared:SetFont("CWRP_Bounty_Small")
            cleared:SetTextColor(theme.Success)
            cleared:SetText("Closed: " .. os.date("%m/%d/%Y %I:%M %p", record.clearedTime) .. " by " .. (record.clearedByName ~= "" and record.clearedByName or "Unknown"))
            cleared:SetTall(18)
        end

        local desc = content:Add("DLabel")
        desc:Dock(FILL)
        desc:SetTextColor(theme.Text)
        desc:SetFont("CWRP_Bounty_Label")
        desc:SetWrap(true)
        desc:SetAutoStretchVertical(true)
        desc:SetText(record.description)

        local isCreator = record.officerSteamID64 == LocalPlayer():SteamID64()
        local canEdit = isCreator or Client.HasPermission("CanEditAnyCrimeRecords") or Client.HasPermission("CanManageSystem")
        local canRemove = isCreator or Client.HasPermission("CanRemoveAnyCrimeRecords") or Client.HasPermission("CanManageSystem")

        if canEdit then
            local edit = UI.MakeButton(actions, "Edit", function()
                local defaultValue = table.concat({
                    record.suspectSteamID64 or "",
                    record.suspectName or "",
                    record.charge or "",
                    record.severity or "",
                    tostring(record.fineAmount or 0),
                    record.description or ""
                }, "|")

                Derma_StringRequest("Edit Crime Record", "SteamID64(optional) | Name | Charge | Severity | Fine | Description", defaultValue, function(value)
                    local parts = string.Explode("|", value or "")
                    if #parts < 6 then return end

                    net.Start("CWRP_Crime_EditRecord")
                        net.WriteUInt(record.id, 32)
                        net.WriteString(string.Trim(parts[1] or ""))
                        net.WriteString(string.Trim(parts[2] or ""))
                        net.WriteString(string.Trim(parts[3] or ""))
                        net.WriteString(string.Trim(parts[6] or ""))
                        net.WriteString(string.Trim(parts[4] or ""))
                        net.WriteUInt(math.max(0, tonumber(parts[5]) or 0), 32)
                    net.SendToServer()
                end)
            end)
            edit:Dock(TOP)
            edit:SetTall(28)
            edit:DockMargin(0, 0, 0, 6)
        end

        if Client.HasPermission("CanClearCrimeRecord") and record.status == CWRP_Bounty.CrimeStatus.Active then
            local clear = UI.MakeButton(actions, "Clear", function()
                net.Start("CWRP_Crime_ClearRecord")
                    net.WriteUInt(record.id, 32)
                net.SendToServer()
            end, theme.Danger)
            clear:Dock(TOP)
            clear:SetTall(28)
            clear:DockMargin(0, 0, 0, 6)
        end

        if canRemove then
            local remove = UI.MakeButton(actions, "Remove", function()
                net.Start("CWRP_Crime_RemoveRecord")
                    net.WriteUInt(record.id, 32)
                net.SendToServer()
            end, theme.Danger)
            remove:Dock(TOP)
            remove:SetTall(28)
        end
    end
end

net.Receive("CWRP_Crime_SendRecords", function()
    local page = net.ReadUInt(16)
    local limit = net.ReadUInt(8)
    local total = net.ReadUInt(16)
    local count = net.ReadUInt(8)
    local entries = {}

    for i = 1, count do
        entries[i] = {
            id = net.ReadUInt(32),
            suspectName = net.ReadString(),
            suspectSteamID64 = net.ReadString(),
            officerName = net.ReadString(),
            officerSteamID64 = net.ReadString(),
            charge = net.ReadString(),
            description = net.ReadString(),
            severity = net.ReadString(),
            fineAmount = net.ReadUInt(32),
            createdTime = net.ReadInt(32),
            status = net.ReadUInt(8),
            statusName = net.ReadString(),
            clearedTime = net.ReadInt(32),
            clearedByName = net.ReadString()
        }
    end

    if IsValid(CrimeUI.Info) then
        CrimeUI.Info:SetText("Page " .. page .. " | Displaying " .. count .. " of " .. total .. " filed records")
    end

    renderCrimeCards(CrimeUI.Scroll, entries)
end)

UI.RegisterTab("crime", {
    title = "Criminal Database",
    order = 4,
    visible = function()
        return Client.State.modules.crime and Client.HasPermission("CanSeeCrimeRecords")
    end,
    build = function(panel)
        local theme = Client.GetTheme()
        local function addFieldLabel(parent, text)
            local label = parent:Add("DLabel")
            label:Dock(TOP)
            label:SetFont("CWRP_Bounty_Label")
            label:SetTextColor(theme.Muted)
            label:SetText(text)
            label:SetTall(18)
            label:DockMargin(0, 0, 0, 4)
            return label
        end

        local header = panel:Add("DPanel")
        header:Dock(TOP)
        header:SetTall(90)
        header:DockMargin(0, 0, 0, 12)
        header.Paint = function(self, w, h)
            UI.PaintCard(self, w, h)
            surface.SetDrawColor(theme.Accent.r, theme.Accent.g, theme.Accent.b, 16)
            surface.DrawRect(0, 0, w, h)
            draw.SimpleText("Republic Criminal Database", "CWRP_Bounty_Title", 16, 10, theme.Text)
            draw.SimpleText("Use this terminal to file suspects by name, attach a SteamID64 when available, and keep offence reports searchable by authorized job categories.", "CWRP_Bounty_Label", 16, 42, theme.Muted)
            draw.SimpleText("Archive View", "CWRP_Bounty_Small", 16, 68, theme.Accent)
            draw.SimpleText("Search by name, SteamID64, offence, officer, or notes", "CWRP_Bounty_Small", w - 16, 68, theme.Muted, TEXT_ALIGN_RIGHT)
        end

        local body = panel:Add("DPanel")
        body:Dock(FILL)
        body.Paint = nil

        local sidebar = body:Add("DPanel")
        sidebar:Dock(LEFT)
        sidebar:SetWide(320)
        sidebar:DockMargin(0, 0, 12, 0)
        sidebar.Paint = function(self, w, h)
            UI.PaintInsetPanel(self, w, h)
        end

        local sideScroll = sidebar:Add("DScrollPanel")
        sideScroll:Dock(FILL)
        sideScroll:DockMargin(10, 10, 14, 10)
        UI.StyleScrollPanel(sideScroll, {
            barWide = 14,
            barMarginLeft = 0,
            barMarginRight = -2
        })

        local intakeTitle = sideScroll:Add("DLabel")
        intakeTitle:Dock(TOP)
        intakeTitle:SetFont("CWRP_Bounty_Body")
        intakeTitle:SetTextColor(theme.Text)
        intakeTitle:SetText("Case Intake")
        intakeTitle:SetTall(26)

        local intakeHint = sideScroll:Add("DLabel")
        intakeHint:Dock(TOP)
        intakeHint:SetFont("CWRP_Bounty_Small")
        intakeHint:SetTextColor(theme.Muted)
        intakeHint:SetWrap(true)
        intakeHint:SetAutoStretchVertical(true)
        intakeHint:SetText("Authorized officers can log records using the suspect's name alone, then append a SteamID64 whenever positive identification is available.")
        intakeHint:DockMargin(0, 0, 0, 10)

        addFieldLabel(sideScroll, "Suspect Name")
        local suspectName = UI.MakeTextEntry(sideScroll, "Enter the suspect's full character name")
        suspectName:Dock(TOP)
        suspectName:SetTall(34)
        suspectName:DockMargin(0, 0, 0, 8)

        addFieldLabel(sideScroll, "SteamID64")
        local steamID = UI.MakeTextEntry(sideScroll, "Optional positive ID if known")
        steamID:Dock(TOP)
        steamID:SetTall(34)
        steamID:DockMargin(0, 0, 0, 8)

        addFieldLabel(sideScroll, "Offence")
        local offence = UI.MakeComboBox(sideScroll, "Choose the recorded offence")
        offence:Dock(TOP)
        offence:SetTall(34)
        offence:DockMargin(0, 0, 0, 8)
        for _, charge in ipairs(CWRP_Bounty.Config.CrimeRecords.Charges or {}) do
            offence:AddChoice(charge)
        end

        addFieldLabel(sideScroll, "Severity")
        local severity = UI.MakeComboBox(sideScroll, "Choose the case severity")
        severity:Dock(TOP)
        severity:SetTall(34)
        severity:DockMargin(0, 0, 0, 8)
        for _, level in ipairs(CWRP_Bounty.CrimeSeverity or {}) do
            severity:AddChoice(level)
        end
        severity:SetDisplayText("Moderate")
        severity.DataValue = "Moderate"

        addFieldLabel(sideScroll, "Fine Amount")
        local fine = UI.MakeTextEntry(sideScroll, "Enter the fine in credits")
        fine:Dock(TOP)
        fine:SetTall(34)
        fine:DockMargin(0, 0, 0, 8)
        fine:SetNumeric(true)

        addFieldLabel(sideScroll, "Incident Summary")
        local summary = UI.MakeMultilineEntry(sideScroll, "Describe what happened, what was witnessed, and any supporting notes")
        summary:Dock(TOP)
        summary:SetTall(118)
        summary:DockMargin(0, 0, 0, 10)

        if Client.HasPermission("CanAddCrimeRecord") then
            local submit = UI.MakeButton(sideScroll, "File Record", function()
                local selectedOffence = offence:GetValue() or ""
                local selectedSeverity = severity:GetValue() or ""
                local suspectNameValue = string.Trim(suspectName:GetValue() or "")
                local steamIDValue = string.Trim(steamID:GetValue() or "")
                local summaryValue = string.Trim(summary:GetValue() or "")

                if suspectNameValue == "" or selectedOffence == "" or selectedSeverity == "" or summaryValue == "" then
                    notification.AddLegacy("Name, offence, severity, and summary are required.", NOTIFY_ERROR, 5)
                    surface.PlaySound("buttons/button10.wav")
                    return
                end

                net.Start("CWRP_Crime_AddRecord")
                    net.WriteString(steamIDValue)
                    net.WriteString(suspectNameValue)
                    net.WriteString(selectedOffence)
                    net.WriteString(summaryValue)
                    net.WriteString(selectedSeverity)
                    net.WriteUInt(math.max(0, tonumber(fine:GetValue()) or 0), 32)
                net.SendToServer()
            end, theme.Success)
            submit:Dock(TOP)
            submit:SetTall(34)
            submit:DockMargin(0, 0, 0, 6)

            local clearForm = UI.MakeButton(sideScroll, "Reset Form", function()
                suspectName:SetValue("")
                steamID:SetValue("")
                fine:SetValue("")
                summary:SetValue("")
                offence.DataValue = nil
                offence:SetDisplayText("Choose the recorded offence")
                severity.DataValue = "Moderate"
                severity:SetDisplayText("Moderate")
            end)
            clearForm:Dock(TOP)
            clearForm:SetTall(32)
        else
            local locked = sideScroll:Add("DLabel")
            locked:Dock(TOP)
            locked:SetFont("CWRP_Bounty_Label")
            locked:SetTextColor(theme.Warning)
            locked:SetWrap(true)
            locked:SetAutoStretchVertical(true)
            locked:SetText("You can browse and search the database, but only filing-authorised categories may create records.")
        end

        local content = body:Add("DPanel")
        content:Dock(FILL)
        content.Paint = nil

        local controls = content:Add("DPanel")
        controls:Dock(TOP)
        controls:SetTall(38)
        controls:DockMargin(0, 0, 0, 10)
        controls.Paint = nil

        local search = UI.MakeTextEntry(controls, "Search name, SteamID64, offence, officer, or summary")
        search:Dock(LEFT)
        search:SetWide(360)
        search:DockMargin(0, 0, 8, 0)
        search.OnEnter = function()
            if IsValid(CrimeUI.RefreshButton) then
                CrimeUI.RefreshButton:DoClick()
            end
        end

        CrimeUI.Info = controls:Add("DLabel")
        CrimeUI.Info:Dock(FILL)
        CrimeUI.Info:SetTextColor(theme.Muted)
        CrimeUI.Info:SetFont("CWRP_Bounty_Label")
        CrimeUI.Info:SetText("Manual sync only. Refresh the criminal database when you need the latest archived reports.")

        local refresh = UI.MakeButton(controls, "Refresh", function()
            net.Start("CWRP_Crime_RequestRecords")
                net.WriteUInt(1, 16)
                net.WriteString(search:GetValue() or "")
                net.WriteBool(true)
            net.SendToServer()
        end)
        CrimeUI.RefreshButton = refresh
        refresh:Dock(RIGHT)
        refresh:SetWide(120)

        CrimeUI.Scroll = content:Add("DScrollPanel")
        CrimeUI.Scroll:Dock(FILL)
        UI.StyleScrollPanel(CrimeUI.Scroll)
        function panel:CWRP_OnActivated()
            if IsValid(refresh) then
                net.Start("CWRP_Crime_RequestRecords")
                    net.WriteUInt(1, 16)
                    net.WriteString(search:GetValue() or "")
                    net.WriteBool(false)
                net.SendToServer()
            end
        end
    end
})
