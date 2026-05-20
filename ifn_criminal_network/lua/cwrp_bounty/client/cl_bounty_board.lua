CWRP_Bounty = CWRP_Bounty or {}

local UI = CWRP_Bounty.UI
local Client = CWRP_Bounty.Client

local BountyUI = {
    List = {},
    Mine = {}
}

local function buildHeader(parent, title, subtitle)
    local theme = Client.GetTheme()
    local panel = parent:Add("DPanel")
    panel:Dock(TOP)
    panel:SetTall(54)
    panel:DockMargin(0, 0, 0, 10)
    panel.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, theme.Panel)
        surface.SetDrawColor(theme.AccentSoft)
        surface.DrawRect(0, 0, w, 3)
        draw.SimpleText(title, "CWRP_Bounty_Body", 12, 8, theme.Text)
        draw.SimpleText(subtitle, "CWRP_Bounty_Label", 12, 30, theme.Muted)
    end
    return panel
end

local function createScrollCards(parent)
    local scroll = parent:Add("DScrollPanel")
    scroll:Dock(FILL)
    UI.StyleScrollPanel(scroll)
    return scroll
end

local function getSelectablePlayers()
    local entries = {}

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply ~= LocalPlayer() then
            local targetIdentifier = ply:IsBot() and ("bot:" .. tostring(ply:EntIndex())) or tostring(ply:SteamID64() or "")
            entries[#entries + 1] = {
                name = ply:Nick(),
                steamID64 = targetIdentifier,
                isBot = ply:IsBot()
            }
        end
    end

    table.sort(entries, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)

    return entries
end

local function addActionButton(container, text, callback, color)
    local button = UI.MakeButton(container, text, callback, color)
    button:Dock(TOP)
    button:DockMargin(0, 0, 0, 6)
    button:SetTall(28)
    return button
end

local function renderBountyCards(scroll, entries)
    scroll:Clear()
    local theme = Client.GetTheme()

    if not entries or #entries == 0 then
        local empty = scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(88)
        empty.Paint = function(self, w, h)
            UI.PaintInsetPanel(self, w, h)
            draw.SimpleText("No contracts matched the current view.", "CWRP_Bounty_Body", 16, 18, theme.Text)
            draw.SimpleText("Use Refresh after posting, accepting, or managing contracts to sync the relay.", "CWRP_Bounty_Label", 16, 46, theme.Muted)
        end
        return
    end

    for _, bounty in ipairs(entries or {}) do
        local isOwner = bounty.placerSteamID64 == LocalPlayer():SteamID64()
        local canEdit = isOwner or Client.HasPermission("CanEditAnyBounties") or Client.HasPermission("CanManageSystem")
        local canRemove = isOwner or Client.HasPermission("CanRemoveAnyBounties") or Client.HasPermission("CanManageSystem")
        local canCancel = (isOwner and Client.HasPermission("CanCancelOwnBounties")) or Client.HasPermission("CanCancelAnyBounties") or Client.HasPermission("CanManageSystem")
        local canApproveCompletion = isOwner or Client.HasPermission("CanManageSystem")
        local canRequestCompletion = Client.HasPermission("CanCompleteBounties")
        local actionCount = 0

        if Client.HasPermission("CanAcceptBounties") and bounty.status == CWRP_Bounty.Status.Open then
            actionCount = actionCount + 1
        end

        if canApproveCompletion and bounty.completionRequested and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            actionCount = actionCount + 1
        elseif canRequestCompletion and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            actionCount = actionCount + 1
        end

        if canEdit and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            actionCount = actionCount + 1
        end

        if canCancel then
            actionCount = actionCount + 1
        end

        if canRemove then
            actionCount = actionCount + 1
        end

        local buttonStackHeight = actionCount > 0 and ((actionCount * 28) + ((actionCount - 1) * 6)) or 0
        local cardHeight = math.max(166, buttonStackHeight + 40)

        local card = scroll:Add("DPanel")
        card:Dock(TOP)
        card:SetTall(cardHeight)
        card:DockMargin(0, 0, 0, 8)
        card.Paint = function(self, w, h)
            UI.PaintCard(self, w, h)
            UI.DrawStatusPill(w - 360, 12, 144, 24, string.upper(bounty.statusName or "OPEN"), UI.GetStatusColor("bounty", bounty.status))
        end

        local actions = card:Add("DPanel")
        actions:Dock(RIGHT)
        actions:SetWide(176)
        actions:DockMargin(0, 14, 14, 14)
        actions.Paint = nil

        local content = card:Add("DPanel")
        content:Dock(FILL)
        content:DockMargin(14, 10, 10, 10)
        content.Paint = nil

        local top = content:Add("DLabel")
        top:Dock(TOP)
        top:SetFont("CWRP_Bounty_Body")
        top:SetTextColor(theme.Text)
        top:SetText("CONTRACT #" .. bounty.id .. "  |  " .. string.upper(bounty.contractType or "UNKNOWN"))
        top:SetTall(24)

        local reward = content:Add("DLabel")
        reward:Dock(TOP)
        reward:SetFont("CWRP_Bounty_Label")
        reward:SetTextColor(theme.Accent)
        reward:SetText("Payout: " .. Client.FormatCredits(bounty.amount))
        reward:SetTall(20)

        local sub = content:Add("DLabel")
        sub:Dock(TOP)
        sub:SetFont("CWRP_Bounty_Label")
        sub:SetTextColor(theme.Muted)
        sub:SetText("Target Signature: " .. bounty.targetName .. " [" .. bounty.targetSteamID64 .. "]")
        sub:SetTall(20)

        local placerText = bounty.placerName ~= "" and bounty.placerName or "Restricted"
        local placer = content:Add("DLabel")
        placer:Dock(TOP)
        placer:SetFont("CWRP_Bounty_Label")
        placer:SetTextColor(theme.Muted)
        placer:SetText("Issuer: " .. placerText)
        placer:SetTall(20)

        local status = content:Add("DLabel")
        status:Dock(TOP)
        status:SetFont("CWRP_Bounty_Label")
        status:SetTextColor(theme.Muted)
        status:SetText("Expiry Window: " .. Client.FormatTimeLeft(bounty.expirationTime))
        status:SetTall(20)

        if bounty.completionRequested then
            local pending = content:Add("DLabel")
            pending:Dock(TOP)
            pending:SetFont("CWRP_Bounty_Label")
            pending:SetTextColor(theme.Warning)
            pending:SetText("Completion Pending: " .. (bounty.completionRequestedByName ~= "" and bounty.completionRequestedByName or "Unknown Hunter"))
            pending:SetTall(20)
        end

        local reason = content:Add("DLabel")
        reason:Dock(FILL)
        reason:SetTextColor(theme.Text)
        reason:SetFont("CWRP_Bounty_Label")
        reason:SetWrap(true)
        reason:SetAutoStretchVertical(true)
        reason:SetText("Briefing: " .. bounty.reason)

        if Client.HasPermission("CanAcceptBounties") and bounty.status == CWRP_Bounty.Status.Open then
            addActionButton(actions, "Accept", function()
                net.Start("CWRP_Bounty_Accept")
                    net.WriteUInt(bounty.id, 32)
                net.SendToServer()
            end)
        end

        if canApproveCompletion and bounty.completionRequested and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            addActionButton(actions, "Approve", function()
                Derma_StringRequest("Completion Note", "Enter evidence or outcome note for contract #" .. bounty.id, "", function(text)
                    net.Start("CWRP_Bounty_Complete")
                        net.WriteUInt(bounty.id, 32)
                        net.WriteString(text or "")
                    net.SendToServer()
                end)
            end, theme.Success)
        elseif canRequestCompletion and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            addActionButton(actions, bounty.completionRequested and "Pending" or "Request Complete", function()
                if bounty.completionRequested then
                    notification.AddLegacy("Completion is already waiting for issuer approval.", NOTIFY_HINT, 4)
                    return
                end

                Derma_StringRequest("Completion Request", "Enter evidence or outcome note for contract #" .. bounty.id, "", function(text)
                    net.Start("CWRP_Bounty_Complete")
                        net.WriteUInt(bounty.id, 32)
                        net.WriteString(text or "")
                    net.SendToServer()
                end)
            end, theme.Success)
        end

        if canEdit and (bounty.status == CWRP_Bounty.Status.Open or bounty.status == CWRP_Bounty.Status.Accepted) then
            addActionButton(actions, "Edit", function()
                local defaultValue = table.concat({
                    bounty.contractType or "",
                    bounty.reason or "",
                    bounty.anonymous and "yes" or "no"
                }, "|")

                Derma_StringRequest("Edit Contract", "Contract Type | Reason | Anonymous (yes/no)", defaultValue, function(value)
                    local parts = string.Explode("|", value or "")
                    if #parts < 3 then return end

                    net.Start("CWRP_Bounty_Edit")
                        net.WriteUInt(bounty.id, 32)
                        net.WriteString(string.Trim(parts[1] or ""))
                        net.WriteString(string.Trim(parts[2] or ""))
                        net.WriteBool(string.lower(string.Trim(parts[3] or "")) == "yes" or string.lower(string.Trim(parts[3] or "")) == "true" or string.Trim(parts[3] or "") == "1")
                    net.SendToServer()
                end)
            end)
        end

        if canCancel then
            addActionButton(actions, "Cancel", function()
                Derma_StringRequest("Cancel Contract", "Enter a cancellation reason for contract #" .. bounty.id, "", function(text)
                    net.Start("CWRP_Bounty_Cancel")
                        net.WriteUInt(bounty.id, 32)
                        net.WriteString(text or "")
                    net.SendToServer()
                end)
            end, theme.Danger)
        end

        if canRemove then
            addActionButton(actions, "Remove", function()
                Derma_StringRequest("Remove Contract", "Enter a reason for removing contract #" .. bounty.id, "", function(text)
                    net.Start("CWRP_Bounty_Remove")
                        net.WriteUInt(bounty.id, 32)
                        net.WriteString(text or "")
                    net.SendToServer()
                end)
            end, theme.Danger)
        end

        if bounty.acceptedByName and bounty.acceptedByName ~= "" then
            local accepted = content:Add("DLabel")
            accepted:Dock(BOTTOM)
            accepted:SetTall(20)
            accepted:SetFont("CWRP_Bounty_Label")
            accepted:SetTextColor(theme.Warning)
            accepted:SetText("Claimed By: " .. bounty.acceptedByName .. " [" .. (bounty.acceptedBySteamID64 or "") .. "]")
        end
    end
end

function BountyUI.RequestList(requestType, page, search, isManual)
    net.Start("CWRP_Bounty_RequestList")
        net.WriteString(requestType or "board")
        net.WriteUInt(page or 1, 16)
        net.WriteString(search or "")
        net.WriteBool(isManual == true)
    net.SendToServer()
end

net.Receive("CWRP_Bounty_SendList", function()
    local requestType = net.ReadString()
    local page = net.ReadUInt(16)
    local limit = net.ReadUInt(8)
    local total = net.ReadUInt(16)
    local count = net.ReadUInt(8)
    local entries = {}

    for i = 1, count do
        entries[i] = {
            id = net.ReadUInt(32),
            targetName = net.ReadString(),
            targetSteamID64 = net.ReadString(),
            placerName = net.ReadString(),
            placerSteamID64 = net.ReadString(),
            amount = net.ReadUInt(32),
            reason = net.ReadString(),
            contractType = net.ReadString(),
            status = net.ReadUInt(8),
            statusName = net.ReadString(),
            acceptedByName = net.ReadString(),
            acceptedBySteamID64 = net.ReadString(),
            createdTime = net.ReadInt(32),
            expirationTime = net.ReadInt(32),
            completionTime = net.ReadInt(32),
            completionNote = net.ReadString(),
            completionRequested = net.ReadBool(),
            completionRequestedBySteamID64 = net.ReadString(),
            completionRequestedByName = net.ReadString(),
            completionRequestedAt = net.ReadInt(32),
            anonymous = net.ReadBool()
        }
    end

    if requestType == "board" and IsValid(BountyUI.List.Info) then
        BountyUI.List.Info:SetText("Page " .. page .. " | Showing " .. count .. " of " .. total .. " contracts")
        renderBountyCards(BountyUI.List.Scroll, entries)
    end

    if requestType == "mine" and IsValid(BountyUI.Mine.Info) then
        BountyUI.Mine.Info:SetText("Page " .. page .. " | Showing " .. count .. " of " .. total .. " linked contracts")
        renderBountyCards(BountyUI.Mine.Scroll, entries)
    end
end)

UI.RegisterTab("bounties", {
    title = "Bounty Board",
    order = 1,
    visible = function()
        return Client.State.modules.bounties and (Client.HasPermission("CanSeeBounties") or Client.HasPermission("CanManageSystem"))
    end,
    build = function(panel)
        buildHeader(panel, "Holonet Contracts", "Live broker traffic, target signatures, and active hunter assignments.")
        local controls = panel:Add("DPanel")
        controls:Dock(TOP)
        controls:SetTall(34)
        controls:DockMargin(0, 0, 0, 8)
        controls.Paint = nil

        local refresh
        local search = UI.MakeTextEntry(controls, "Search target or issuer")
        search:Dock(LEFT)
        search:SetWide(280)
        search:DockMargin(0, 0, 8, 0)
        search.OnEnter = function()
            if IsValid(refresh) then
                refresh:DoClick()
            end
        end

        local info = controls:Add("DLabel")
        info:Dock(FILL)
        info:SetTextColor(Client.GetTheme().Muted)
        info:SetFont("CWRP_Bounty_Label")
        info:SetText("Manual sync keeps the relay stable on high-pop servers. Use Refresh to pull the latest contracts.")
        BountyUI.List.Info = info

        refresh = UI.MakeButton(controls, "Refresh", function()
            BountyUI.ActiveRequestType = "board"
            BountyUI.RequestList("board", 1, search:GetValue(), true)
        end)
        refresh:Dock(RIGHT)
        refresh:SetWide(120)

        BountyUI.List.Scroll = createScrollCards(panel)
        BountyUI.ActiveRequestType = "board"
        function panel:CWRP_OnActivated()
            if IsValid(refresh) then
                BountyUI.ActiveRequestType = "board"
                BountyUI.RequestList("board", 1, search:GetValue(), false)
            end
        end
    end
})

UI.RegisterTab("mine", {
    title = "My Contracts",
    order = 2,
    visible = function()
        return Client.State.modules.bounties and (Client.HasPermission("CanSeeBounties") or Client.HasPermission("CanPlaceBounties") or Client.HasPermission("CanAcceptBounties"))
    end,
    build = function(panel)
        buildHeader(panel, "Linked Contracts", "Your issued, accepted, and flagged contracts across the relay.")
        local controls = panel:Add("DPanel")
        controls:Dock(TOP)
        controls:SetTall(34)
        controls:DockMargin(0, 0, 0, 8)
        controls.Paint = nil

        local refresh
        local search = UI.MakeTextEntry(controls, "Search my contract list")
        search:Dock(LEFT)
        search:SetWide(280)
        search:DockMargin(0, 0, 8, 0)
        search.OnEnter = function()
            if IsValid(refresh) then
                refresh:DoClick()
            end
        end

        local info = controls:Add("DLabel")
        info:Dock(FILL)
        info:SetTextColor(Client.GetTheme().Muted)
        info:SetFont("CWRP_Bounty_Label")
        info:SetText("Manual sync only. Refresh your linked contracts when you actually need them.")
        BountyUI.Mine.Info = info

        refresh = UI.MakeButton(controls, "Refresh", function()
            BountyUI.ActiveRequestType = "mine"
            BountyUI.RequestList("mine", 1, search:GetValue(), true)
        end)
        refresh:Dock(RIGHT)
        refresh:SetWide(120)

        BountyUI.Mine.Scroll = createScrollCards(panel)
        function panel:CWRP_OnActivated()
            if IsValid(refresh) then
                BountyUI.ActiveRequestType = "mine"
                BountyUI.RequestList("mine", 1, search:GetValue(), false)
            end
        end
    end
})

UI.RegisterTab("place", {
    title = "Place Contract",
    order = 3,
    visible = function()
        return Client.State.modules.bounties and Client.HasPermission("CanPlaceBounties")
    end,
    build = function(panel)
        buildHeader(panel, "Post Contract", "Use credits as escrow. The reward is withdrawn immediately.")

        local form = panel:Add("DPanel")
        form:Dock(FILL)
        form.Paint = UI.PaintCard
        form:DockPadding(12, 12, 12, 12)

        local fields

        local function labeledEntry(labelText, tall)
            local label = fields:Add("DLabel")
            label:Dock(TOP)
            label:SetTextColor(Client.GetTheme().Muted)
            label:SetFont("CWRP_Bounty_Label")
            label:SetText(labelText)
            label:DockMargin(0, 0, 0, 4)

            local entry = UI.MakeTextEntry(fields, "")
            entry:Dock(TOP)
            entry:SetTall(tall or 28)
            entry:DockMargin(0, 0, 0, 10)
            return entry
        end

        local actionBar = form:Add("DPanel")
        actionBar:Dock(BOTTOM)
        actionBar:SetTall(72)
        actionBar:DockMargin(0, 10, 0, 0)
        actionBar.Paint = function(self, w, h)
            draw.RoundedBox(6, 0, 0, w, h, Client.GetTheme().PanelAlt)
            surface.SetDrawColor(Client.GetTheme().Border)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end

        local scroll = form:Add("DScrollPanel")
        scroll:Dock(FILL)
        UI.StyleScrollPanel(scroll)

        fields = scroll:Add("DPanel")
        fields:Dock(TOP)
        fields:SetTall(360)
        fields.Paint = nil

        local selectedTargetSteamID64 = ""
        local selectedTargetName = ""

        local selectorLabel = fields:Add("DLabel")
        selectorLabel:Dock(TOP)
        selectorLabel:SetTextColor(Client.GetTheme().Muted)
        selectorLabel:SetFont("CWRP_Bounty_Label")
        selectorLabel:SetText("Present Target")
        selectorLabel:DockMargin(0, 0, 0, 4)

        local targetSelector = UI.MakeComboBox(fields, "Select a present player from the server")
        targetSelector:Dock(TOP)
        targetSelector:SetTall(32)
        targetSelector:DockMargin(0, 0, 0, 10)

        local targetPreview = fields:Add("DLabel")
        targetPreview:Dock(TOP)
        targetPreview:SetTall(18)
        targetPreview:SetTextColor(Client.GetTheme().Muted)
        targetPreview:SetFont("CWRP_Bounty_Label")
        targetPreview:SetText("No target selected")
        targetPreview:DockMargin(0, 0, 0, 10)

        local amount = labeledEntry("Reward (" .. CWRP_Bounty.Config.CurrencyName .. ")")

        local function populateTargetSelector()
            targetSelector:Clear()
            for _, entry in ipairs(getSelectablePlayers()) do
            local label = string.format("%s [%s]%s", entry.name, entry.steamID64, entry.isBot and " BOT" or "")
            targetSelector:AddChoice(label, entry)
        end
    end

        targetSelector.OnSelect = function(_, _, _, data)
            if not data then
                return
            end

            selectedTargetSteamID64 = data.steamID64 or ""
            selectedTargetName = data.name or ""
            targetPreview:SetText("Selected: " .. selectedTargetName .. " [" .. selectedTargetSteamID64 .. "]")
        end

        populateTargetSelector()

        local contractTypeLabel = fields:Add("DLabel")
        contractTypeLabel:Dock(TOP)
        contractTypeLabel:SetTextColor(Client.GetTheme().Muted)
        contractTypeLabel:SetFont("CWRP_Bounty_Label")
        contractTypeLabel:SetText("Contract Type")
        contractTypeLabel:DockMargin(0, 0, 0, 4)

        local contractType = UI.MakeComboBox(fields, "Choose the contract type to issue")
        contractType:Dock(TOP)
        contractType:SetTall(32)
        contractType:DockMargin(0, 0, 0, 10)
        for _, entry in ipairs(CWRP_Bounty.ContractTypes) do
            contractType:AddChoice(entry)
        end

        local reason = labeledEntry("Reason / Brief", 58)
        reason:SetMultiline(true)

        local anonymous = UI.MakeCheckBoxLabel(fields, "Submit through anonymous broker")
        anonymous:Dock(TOP)
        anonymous:SetValue(0)
        anonymous:DockMargin(0, 0, 0, 12)

        local actionText = actionBar:Add("DLabel")
        actionText:Dock(LEFT)
        actionText:SetWide(480)
        actionText:DockMargin(12, 12, 0, 12)
        actionText:SetFont("CWRP_Bounty_Label")
        actionText:SetTextColor(Client.GetTheme().Muted)
        actionText:SetText("Minimum Contract is 500 credits. Verify your target, payout, and brief before sending.")

        local submit = UI.MakeButton(actionBar, "Transmit Contract", function()
            if selectedTargetSteamID64 == "" then
                notification.AddLegacy("Select a present player before posting a contract.", NOTIFY_ERROR, 4)
                surface.PlaySound("buttons/button10.wav")
                return
            end

            local reward = math.max(0, tonumber(amount:GetValue()) or 0)
            local contractValue = contractType:GetValue() or ""
            local brief = string.Trim(reason:GetValue() or "")

            if reward <= 0 then
                notification.AddLegacy("Enter a valid reward before transmitting the contract.", NOTIFY_ERROR, 4)
                surface.PlaySound("buttons/button10.wav")
                return
            end

            if not table.HasValue(CWRP_Bounty.ContractTypes, contractValue) then
                notification.AddLegacy("Select a valid contract type before transmitting.", NOTIFY_ERROR, 4)
                surface.PlaySound("buttons/button10.wav")
                return
            end

            if brief == "" then
                notification.AddLegacy("Add a contract brief before transmitting.", NOTIFY_ERROR, 4)
                surface.PlaySound("buttons/button10.wav")
                return
            end

            net.Start("CWRP_Bounty_Create")
                net.WriteString(selectedTargetSteamID64)
                net.WriteString(selectedTargetName)
                net.WriteUInt(reward, 32)
                net.WriteString(contractValue)
                net.WriteString(brief)
                net.WriteBool(anonymous:GetChecked())
            net.SendToServer()
        end, Client.GetTheme().Success)
        submit:Dock(RIGHT)
        submit:SetWide(210)
        submit:SetTall(38)
        submit:DockMargin(0, 17, 12, 17)
    end
})
