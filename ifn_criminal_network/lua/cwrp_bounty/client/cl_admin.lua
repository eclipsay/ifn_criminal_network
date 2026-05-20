CWRP_Bounty = CWRP_Bounty or {}

local UI = CWRP_Bounty.UI
local Client = CWRP_Bounty.Client

local AdminUI = {
    Logs = {}
}

local function renderAuditCards(scroll, entries)
    scroll:Clear()
    local theme = Client.GetTheme()

    if not entries or #entries == 0 then
        local empty = scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(88)
        empty.Paint = function(self, w, h)
            UI.PaintInsetPanel(self, w, h)
            draw.SimpleText("No audit entries were returned.", "CWRP_Bounty_Body", 16, 18, theme.Text)
            draw.SimpleText("Refresh the admin relay after contracts, crime filings, or webhook tests.", "CWRP_Bounty_Label", 16, 46, theme.Muted)
        end
        return
    end

    for _, row in ipairs(entries) do
        local card = scroll:Add("DPanel")
        card:Dock(TOP)
        card:SetTall(112)
        card:DockMargin(0, 0, 0, 8)
        card.Paint = function(self, w, h)
            UI.PaintCard(self, w, h)
        end

        local title = card:Add("DLabel")
        title:Dock(TOP)
        title:DockMargin(14, 10, 14, 0)
        title:SetTall(22)
        title:SetFont("CWRP_Bounty_Body")
        title:SetTextColor(theme.Text)
        title:SetText("#" .. row.id .. "  |  " .. string.upper(row.actionType or "UNKNOWN"))

        local actor = card:Add("DLabel")
        actor:Dock(TOP)
        actor:DockMargin(14, 4, 14, 0)
        actor:SetTall(18)
        actor:SetFont("CWRP_Bounty_Small")
        actor:SetTextColor(theme.Muted)
        actor:SetText("Actor: " .. (row.actorName or "Unknown") .. " [" .. (row.actorSteamID64 or "") .. "]")

        local target = card:Add("DLabel")
        target:Dock(TOP)
        target:DockMargin(14, 2, 14, 0)
        target:SetTall(18)
        target:SetFont("CWRP_Bounty_Small")
        target:SetTextColor(theme.Muted)
        target:SetText("Target: " .. ((row.targetName and row.targetName ~= "") and row.targetName or "None") .. ((row.targetSteamID64 and row.targetSteamID64 ~= "") and (" [" .. row.targetSteamID64 .. "]") or ""))

        local details = card:Add("DLabel")
        details:Dock(FILL)
        details:DockMargin(14, 4, 14, 10)
        details:SetFont("CWRP_Bounty_Label")
        details:SetTextColor(theme.Text)
        details:SetWrap(true)
        details:SetAutoStretchVertical(true)
        details:SetText((row.details or "") .. "\n" .. os.date("%m/%d/%Y %I:%M %p", row.createdTime or 0))
    end
end

net.Receive("CWRP_Admin_SendLogs", function()
    local page = net.ReadUInt(16)
    local limit = net.ReadUInt(8)
    local total = net.ReadUInt(16)
    local count = net.ReadUInt(8)
    local entries = {}

    for i = 1, count do
        entries[i] = {
            id = net.ReadUInt(32),
            actorName = net.ReadString(),
            actorSteamID64 = net.ReadString(),
            actionType = net.ReadString(),
            targetName = net.ReadString(),
            targetSteamID64 = net.ReadString(),
            details = net.ReadString(),
            createdTime = net.ReadInt(32)
        }
    end

    if IsValid(AdminUI.Logs.Info) then
        AdminUI.Logs.Info:SetText("Page " .. page .. " | Displaying " .. count .. " of " .. total .. " audit entries")
    end

    renderAuditCards(AdminUI.Logs.Scroll, entries)
end)

UI.RegisterTab("admin", {
    title = "Admin",
    order = 5,
    visible = function()
        return Client.HasPermission("CanManageSystem") or Client.HasPermission("CanViewAuditLogs")
    end,
    build = function(panel)
        local theme = Client.GetTheme()

        local header = panel:Add("DPanel")
        header:Dock(TOP)
        header:SetTall(88)
        header:DockMargin(0, 0, 0, 12)
        header.Paint = function(self, w, h)
            UI.PaintCard(self, w, h)
            draw.SimpleText("Administrative Relay", "CWRP_Bounty_Title", 16, 10, theme.Text)
            draw.SimpleText("Audit activity, webhook diagnostics, and management tools for staff and future sAdmin-integrated permission nodes.", "CWRP_Bounty_Label", 16, 42, theme.Muted)
            draw.SimpleText("Diagnostics", "CWRP_Bounty_Small", 16, 66, theme.Accent)
        end

        local tools = panel:Add("DPanel")
        tools:Dock(TOP)
        tools:SetTall(94)
        tools:DockMargin(0, 0, 0, 12)
        tools.Paint = function(self, w, h)
            UI.PaintInsetPanel(self, w, h)
        end

        local toolsLabel = tools:Add("DLabel")
        toolsLabel:Dock(TOP)
        toolsLabel:DockMargin(12, 10, 12, 0)
        toolsLabel:SetTall(20)
        toolsLabel:SetFont("CWRP_Bounty_Body")
        toolsLabel:SetTextColor(theme.Text)
        toolsLabel:SetText("Webhook Tests")

        local buttonRow = tools:Add("DPanel")
        buttonRow:Dock(FILL)
        buttonRow:DockMargin(12, 8, 12, 12)
        buttonRow.Paint = nil

        if Client.HasPermission("CanManageSystem") then
            local adminTest = UI.MakeButton(buttonRow, "Test Admin Webhook", function()
                net.Start("CWRP_Admin_TestWebhook")
                net.SendToServer()
            end)
            adminTest:Dock(LEFT)
            adminTest:SetWide(170)
            adminTest:DockMargin(0, 0, 8, 0)

            local crimeTest = UI.MakeButton(buttonRow, "Test Crime Record", function()
                net.Start("CWRP_Admin_TestCrimeWebhook")
                net.SendToServer()
            end, theme.Success)
            crimeTest:Dock(LEFT)
            crimeTest:SetWide(160)
            crimeTest:DockMargin(0, 0, 8, 0)
        end

        local controls = panel:Add("DPanel")
        controls:Dock(TOP)
        controls:SetTall(36)
        controls:DockMargin(0, 0, 0, 10)
        controls.Paint = nil

        AdminUI.Logs.Info = controls:Add("DLabel")
        AdminUI.Logs.Info:Dock(FILL)
        AdminUI.Logs.Info:SetTextColor(theme.Muted)
        AdminUI.Logs.Info:SetFont("CWRP_Bounty_Label")
        AdminUI.Logs.Info:SetText("Manual sync only. Refresh audit logs when you need to inspect activity.")

        local refresh = UI.MakeButton(controls, "Refresh Logs", function()
            net.Start("CWRP_Admin_RequestLogs")
                net.WriteUInt(1, 16)
                net.WriteBool(true)
            net.SendToServer()
        end)
        refresh:Dock(RIGHT)
        refresh:SetWide(130)

        AdminUI.Logs.Scroll = panel:Add("DScrollPanel")
        AdminUI.Logs.Scroll:Dock(FILL)
        UI.StyleScrollPanel(AdminUI.Logs.Scroll)
        function panel:CWRP_OnActivated()
            if IsValid(refresh) and Client.HasPermission("CanViewAuditLogs") then
                net.Start("CWRP_Admin_RequestLogs")
                    net.WriteUInt(1, 16)
                    net.WriteBool(false)
                net.SendToServer()
            end
        end
    end
})
