CWRP_Bounty = CWRP_Bounty or {}
CWRP_Bounty.UI = CWRP_Bounty.UI or {}

local UI = CWRP_Bounty.UI
local Client = CWRP_Bounty.Client

UI.Tabs = UI.Tabs or {}

UI.Metrics = {
    FramePadding = 8,
    HeaderHeight = 30,
    HeaderInset = 14,
    HeaderGap = 2,
    TabContentGap = 10,
    CloseButtonSize = 16
}

surface.CreateFont("CWRP_Bounty_Title", {
    font = "Rajdhani",
    size = 24,
    weight = 700,
    extended = true
})

surface.CreateFont("CWRP_Bounty_Subtitle", {
    font = "Rajdhani",
    size = 14,
    weight = 500,
    extended = true
})

surface.CreateFont("CWRP_Bounty_Body", {
    font = "Rajdhani",
    size = 19,
    weight = 500,
    extended = true
})

surface.CreateFont("CWRP_Bounty_Label", {
    font = "Rajdhani",
    size = 17,
    weight = 600,
    extended = true
})

surface.CreateFont("CWRP_Bounty_Small", {
    font = "Rajdhani",
    size = 15,
    weight = 500,
    extended = true
})

function UI.RegisterTab(id, data)
    UI.Tabs[id] = data
end

local function paintFrame(self, width, height)
    local theme = Client.GetTheme()
    draw.RoundedBox(10, 0, 0, width, height, theme.Background)
    surface.SetDrawColor(theme.Border)
    surface.DrawOutlinedRect(0, 0, width, height, 1)
end

local function paintHeader(self, width, height)
    local theme = Client.GetTheme()
    draw.RoundedBoxEx(10, 0, 0, width, height, Color(theme.PanelAlt.r, theme.PanelAlt.g, theme.PanelAlt.b, 252), true, true, false, false)
    surface.SetDrawColor(theme.AccentSoft.r, theme.AccentSoft.g, theme.AccentSoft.b, 28)
    surface.DrawRect(0, 0, width, height)
    surface.SetDrawColor(theme.AccentSoft)
    surface.DrawRect(0, height - 2, width, 2)

    local creditRight = width - UI.Metrics.HeaderInset - UI.Metrics.CloseButtonSize - 12
    draw.SimpleText("IFN Criminal Network", "CWRP_Bounty_Title", UI.Metrics.HeaderInset, height * 0.5, theme.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(Client.FormatCredits(Client.State.credits), "CWRP_Bounty_Body", creditRight, height * 0.5, theme.Accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function UI.ApplyTerminalButtonPaint(button, label, palette)
    if button.SetText then
        button:SetText("")
    end
    if button.SetDrawBackground then
        button:SetDrawBackground(false)
    end
    if button.SetDrawBorder then
        button:SetDrawBorder(false)
    end
    if button.SetContentAlignment then
        button:SetContentAlignment(5)
    end
    if button.SetConsoleCommand then
        button:SetConsoleCommand("")
    end
    if button.SetKeyboardInputEnabled then
        button:SetKeyboardInputEnabled(false)
    end

    button:SetMouseInputEnabled(true)
    button:SetCursor("hand")
    button.ButtonDown = false
    button.PaintOver = function() end
    button.UpdateColours = function() end
    button.OnMousePressed = function(self, mouseCode)
        if mouseCode ~= MOUSE_LEFT then
            return
        end

        self.ButtonDown = true
        self:MouseCapture(true)
    end
    button.OnMouseReleased = function(self, mouseCode)
        if mouseCode ~= MOUSE_LEFT then
            return
        end

        local shouldClick = self.ButtonDown and self:IsHovered()
        self.ButtonDown = false
        self:MouseCapture(false)

        if shouldClick and isfunction(self.DoClick) then
            self:DoClick()
        end
    end
    button.OnCursorExited = function(self)
        if not input.IsMouseDown(MOUSE_LEFT) then
            self.ButtonDown = false
        end
    end
    button.Paint = function(self, w, h)
        local theme = Client.GetTheme()
        local hovered = self:IsHovered()
        local pressed = self.ButtonDown == true
        local bg = hovered and palette.hoverBg or palette.bg
        local border = hovered and palette.hoverBorder or palette.border
        local textColor = hovered and palette.hoverText or palette.text

        if pressed then
            bg = Color(
                math.max(bg.r - 12, 0),
                math.max(bg.g - 12, 0),
                math.max(bg.b - 12, 0),
                bg.a
            )
        end

        draw.RoundedBox(6, 0, 0, w, h, bg)
        surface.SetDrawColor(border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(label, "CWRP_Bounty_Label", w * 0.5, h * 0.5, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function UI.CreateCloseButton(parent)
    local theme = Client.GetTheme()
    local size = UI.Metrics.CloseButtonSize
    local button = parent:Add("DPanel")
    button:SetSize(size, size)
    button:SetToolTip("Close Terminal")

    UI.ApplyTerminalButtonPaint(button, "X", {
        bg = Color(theme.Panel.r, theme.Panel.g, theme.Panel.b, 235),
        border = Color(theme.Border.r, theme.Border.g, theme.Border.b, 220),
        text = theme.Text,
        hoverBg = Color(52, 18, 18, 245),
        hoverBorder = Color(theme.Danger.r, theme.Danger.g, theme.Danger.b, 255),
        hoverText = Color(255, 228, 228)
    })

    button.DoClick = function()
        Client.PlayUISound()
        local frame = IsValid(parent) and parent:GetParent() and parent:GetParent():GetParent() or nil
        if IsValid(frame) then
            frame:Close()
        end
    end

    return button
end

function UI.CreateHeader(parent)
    local header = parent:Add("DPanel")
    header:Dock(TOP)
    header:SetTall(UI.Metrics.HeaderHeight)
    header:DockMargin(0, 0, 0, 0)
    header.Paint = paintHeader

    local close = UI.CreateCloseButton(header)
    header.PerformLayout = function(self, w, h)
        close:SetPos(w - UI.Metrics.CloseButtonSize - UI.Metrics.HeaderInset, 6)
    end

    return header
end

function UI.MakeButton(parent, text, callback, color)
    local theme = Client.GetTheme()
    local button = parent:Add("DPanel")
    button:SetWide(120)
    local baseColor = color or theme.AccentSoft
    local hoverBg = color and Color(
        math.min(baseColor.r + 18, 255),
        math.min(baseColor.g + 18, 255),
        math.min(baseColor.b + 18, 255),
        baseColor.a
    ) or theme.Accent

    UI.ApplyTerminalButtonPaint(button, text, {
        bg = baseColor,
        border = theme.Border,
        text = theme.Text,
        hoverBg = hoverBg,
        hoverBorder = color or theme.Accent,
        hoverText = theme.Text
    })

    button.DoClick = function()
        Client.PlayUISound()
        callback(button)
    end
    return button
end

function UI.MakeTextEntry(parent, placeholder)
    local theme = Client.GetTheme()
    local entry = parent:Add("DTextEntry")
    entry:SetPlaceholderText(placeholder or "")
    entry:SetTextColor(theme.Text)
    entry:SetHighlightColor(theme.Accent)
    entry:SetPaintBackground(false)
    entry.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, theme.Panel)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        surface.SetDrawColor(theme.AccentSoft)
        surface.DrawRect(0, h - 2, w, 2)
        self:DrawTextEntryText(theme.Text, theme.Accent, theme.Text)
    end
    return entry
end

function UI.MakeMultilineEntry(parent, placeholder)
    local entry = UI.MakeTextEntry(parent, placeholder)
    entry:SetMultiline(true)
    entry:SetFont("CWRP_Bounty_Label")
    return entry
end

function UI.MakeComboBox(parent, placeholder)
    local theme = Client.GetTheme()
    local combo = parent:Add("DComboBox")
    combo.Placeholder = placeholder or ""
    combo.DisplayText = combo.Placeholder
    combo:SetText("")
    combo:SetTextColor(theme.Text)
    combo:SetFont("CWRP_Bounty_Label")
    if IsValid(combo.DropButton) then
        combo.DropButton:SetVisible(false)
        combo.DropButton:SetWide(0)
        combo.DropButton.Paint = function() end
    end
    combo.Paint = function(self, w, h)
        local displayText = self:GetDisplayText()
        local hasSelection = self.DataValue ~= nil and self.DataValue ~= ""
        local textColor = hasSelection and theme.Text or Color(
            math.min(theme.Text.r + 10, 255),
            math.min(theme.Text.g + 10, 255),
            math.min(theme.Text.b + 10, 255),
            235
        )

        draw.RoundedBox(6, 0, 0, w, h, theme.Panel)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        surface.SetDrawColor(theme.AccentSoft)
        surface.DrawRect(0, h - 2, w, 2)
        draw.SimpleText(displayText, "CWRP_Bounty_Label", 10, h * 0.5, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("v", "CWRP_Bounty_Label", w - 14, h * 0.5, theme.Accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function combo:SetDisplayText(text)
        self.DisplayText = text or self.Placeholder or ""
    end

    function combo:GetDisplayText()
        return self.DisplayText or self.Placeholder or ""
    end

    function combo:GetValue()
        return self.DataValue ~= nil and self.DataValue or ""
    end

    function combo:ChooseOption(value, data)
        self.DataValue = data ~= nil and data or value
        self:SetDisplayText(value)
        local optionIndex = 0
        for index, choice in ipairs(self.Choices or {}) do
            if choice == value then
                optionIndex = index
                break
            end
        end

        self:OnSelect(optionIndex, value, data)
        self:CloseMenu()
    end

    function combo:Clear()
        self:SetText("")
        self.Choices = {}
        self.Data = {}

        if IsValid(self.Menu) then
            self.Menu:Remove()
            self.Menu = nil
        end

        self.DataValue = nil
        self:SetDisplayText(self.Placeholder)
    end

    function combo:OpenMenu(extra)
        if self.Menu then
            self.Menu:Remove()
            self.Menu = nil
        end

        self.Menu = DermaMenu(false, self)
        if extra then
            extra(self.Menu)
        end

        for index, choice in ipairs(self.Choices) do
            local option = self.Menu:AddOption(choice, function()
                self:ChooseOption(choice, self.Data[index])
            end)
            option:SetFont("CWRP_Bounty_Label")
        end

        self.Menu.Paint = function(menu, w, h)
            draw.RoundedBox(6, 0, 0, w, h, theme.PanelAlt)
            surface.SetDrawColor(theme.Border)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end

        self.Menu:SetMinimumWidth(self:GetWide())
        local menuX, menuY = self:LocalToScreen(0, self:GetTall())
        self.Menu:Open(menuX, menuY, false, self)
    end

    return combo
end

function UI.MakeCheckBoxLabel(parent, text)
    local theme = Client.GetTheme()
    local checkbox = parent:Add("DCheckBoxLabel")
    checkbox:SetText(text or "")
    checkbox:SetTextColor(theme.Text)
    checkbox:SetFont("CWRP_Bounty_Label")
    checkbox.Button.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, theme.Panel)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        if self:GetChecked() then
            draw.RoundedBox(2, 4, 4, w - 8, h - 8, theme.Accent)
        end
    end
    return checkbox
end

function UI.GetStatusColor(kind, value)
    local theme = Client.GetTheme()

    if kind == "bounty" then
        if value == CWRP_Bounty.Status.Open then return theme.Accent end
        if value == CWRP_Bounty.Status.Accepted then return theme.Warning end
        if value == CWRP_Bounty.Status.Completed then return theme.Success end
        if value == CWRP_Bounty.Status.Cancelled then return theme.Danger end
        if value == CWRP_Bounty.Status.Expired then return theme.Muted end
    end

    if kind == "crime" then
        if value == CWRP_Bounty.CrimeStatus.Active then return theme.Warning end
        if value == CWRP_Bounty.CrimeStatus.Cleared then return theme.Success end
        if value == CWRP_Bounty.CrimeStatus.Expunged then return theme.Muted end
    end

    return theme.Accent
end

function UI.DrawStatusPill(x, y, w, h, text, color)
    local theme = Client.GetTheme()
    draw.RoundedBox(6, x, y, w, h, Color(color.r, color.g, color.b, 36))
    surface.SetDrawColor(color)
    surface.DrawOutlinedRect(x, y, w, h, 1)
    draw.SimpleText(text, "CWRP_Bounty_Label", x + (w * 0.5), y + (h * 0.5), color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(theme.Text.r, theme.Text.g, theme.Text.b, 18)
    surface.DrawRect(x + 1, y + 1, w - 2, 1)
end

function UI.PaintCard(self, width, height)
    local theme = Client.GetTheme()
    draw.RoundedBox(8, 0, 0, width, height, theme.Panel)
    surface.SetDrawColor(theme.AccentSoft)
    surface.DrawRect(0, 0, width, 3)
    surface.SetDrawColor(theme.Border)
    surface.DrawOutlinedRect(0, 0, width, height, 1)
end

function UI.PaintInsetPanel(self, width, height)
    local theme = Client.GetTheme()
    draw.RoundedBox(8, 0, 0, width, height, theme.Panel)
    surface.SetDrawColor(theme.Border)
    surface.DrawOutlinedRect(0, 0, width, height, 1)
    surface.SetDrawColor(theme.Accent.r, theme.Accent.g, theme.Accent.b, 12)
    surface.DrawRect(1, 1, width - 2, height - 2)
end

function UI.StyleScrollPanel(scroll, options)
    if not IsValid(scroll) then
        return scroll
    end

    local theme = Client.GetTheme()
    local settings = options or {}
    local bar = scroll:GetVBar()
    if not IsValid(bar) then
        return scroll
    end

    bar:SetWide(settings.barWide or 10)
    bar:DockMargin(settings.barMarginLeft or 6, settings.barMarginTop or 2, settings.barMarginRight or 0, settings.barMarginBottom or 2)
    bar.Paint = function(self, w, h)
        local trackWidth = math.max(4, w - 4)
        local trackX = math.floor((w - trackWidth) * 0.5)
        draw.RoundedBox(4, trackX, 0, trackWidth, h, Color(theme.PanelAlt.r, theme.PanelAlt.g, theme.PanelAlt.b, 220))
    end

    bar.btnUp.Paint = function(self, w, h)
        local boxWidth = math.max(6, w - 2)
        local boxX = math.floor((w - boxWidth) * 0.5)
        draw.RoundedBox(4, boxX, 0, boxWidth, h, theme.Panel)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(boxX, 0, boxWidth, h, 1)
        draw.SimpleText("˄", "CWRP_Bounty_Small", w * 0.5, h * 0.5, theme.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    bar.btnDown.Paint = function(self, w, h)
        local boxWidth = math.max(6, w - 2)
        local boxX = math.floor((w - boxWidth) * 0.5)
        draw.RoundedBox(4, boxX, 0, boxWidth, h, theme.Panel)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(boxX, 0, boxWidth, h, 1)
        draw.SimpleText("˅", "CWRP_Bounty_Small", w * 0.5, h * 0.5, theme.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    bar.btnGrip.Paint = function(self, w, h)
        local gripWidth = math.max(6, w - 2)
        local gripX = math.floor((w - gripWidth) * 0.5)
        draw.RoundedBox(4, gripX, 0, gripWidth, h, theme.AccentSoft)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(gripX, 0, gripWidth, h, 1)
        if self:IsHovered() then
            surface.SetDrawColor(theme.Accent)
            surface.DrawOutlinedRect(gripX, 0, gripWidth, h, 1)
        end
    end

    return scroll
end

function UI.OpenMainFrame(focusTab)
    if IsValid(UI.Frame) then
        UI.Frame:Remove()
    end

    local theme = Client.GetTheme()
    local frame = vgui.Create("DFrame")
    UI.Frame = frame
    frame:SetTitle("")
    frame:SetSize(math.min(ScrW() - 160, 1180), math.min(ScrH() - 140, 760))
    frame:Center()
    frame:MakePopup()
    frame:ShowCloseButton(false)
    frame:SetSizable(true)
    frame:SetMinWidth(980)
    frame:SetMinHeight(680)
    frame.Paint = paintFrame
    frame.PerformLayout = function(self, width, height)
        if IsValid(self.btnClose) then
            self.btnClose:SetVisible(false)
            self.btnClose:SetSize(0, 0)
        end

        if IsValid(self.btnMaxim) then
            self.btnMaxim:SetVisible(false)
            self.btnMaxim:SetSize(0, 0)
        end

        if IsValid(self.btnMinim) then
            self.btnMinim:SetVisible(false)
            self.btnMinim:SetSize(0, 0)
        end

        self:SetDraggable(true)
        self:SetScreenLock(true)
    end

    local content = frame:Add("DPanel")
    content:Dock(FILL)
    content:DockMargin(UI.Metrics.FramePadding, 0, UI.Metrics.FramePadding, UI.Metrics.FramePadding)
    content.Paint = function() end

    UI.CreateHeader(content)

    local sheet = content:Add("DPropertySheet")
    sheet:Dock(FILL)
    sheet:DockMargin(0, UI.Metrics.HeaderGap, 0, 0)
    sheet.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 24, w, h - 24, theme.PanelAlt)
        surface.SetDrawColor(theme.Border)
        surface.DrawOutlinedRect(0, 24, w, h - 24, 1)
    end

    for id, tab in SortedPairsByMemberValue(UI.Tabs, "order", true) do
        if tab.visible and not tab.visible() then
            continue
        end

        local panel = vgui.Create("DPanel", sheet)
        panel:Dock(FILL)
        panel:DockPadding(12, 12, 12, 12)
        panel.Paint = function() end

        if tab.build then
            tab.build(panel)
        end

        local sheetItem = sheet:AddSheet(tab.title, panel, tab.icon or "icon16/application_view_tile.png")
        if sheetItem then
            sheetItem.Panel = panel
            if IsValid(sheetItem.Tab) then
                sheetItem.Tab.Panel = panel
            end
        end
    end

    for _, item in ipairs(sheet.Items or {}) do
        if IsValid(item.Tab) then
            item.Tab:SetFont("CWRP_Bounty_Label")
            item.Tab:SetTextColor(theme.Text)
            item.Tab:DockMargin(0, 0, 4, 0)
            item.Tab.Paint = function(self, w, h)
                local active = sheet:GetActiveTab() == self
                local bg = active and theme.Panel or theme.PanelAlt
                draw.RoundedBoxEx(4, 0, 0, w, h, bg, true, true, false, false)
                surface.SetDrawColor(active and theme.Accent or theme.Border)
                surface.DrawRect(0, h - 3, w, 3)
                surface.SetDrawColor(theme.Border)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                if active then
                    surface.SetDrawColor(theme.Accent.r, theme.Accent.g, theme.Accent.b, 24)
                    surface.DrawRect(1, 1, w - 2, h - 4)
                end
            end
        end
    end

    if focusTab then
        for _, item in ipairs(sheet.Items or {}) do
            if item.Name and string.lower(item.Name) == string.lower((UI.Tabs[focusTab] and UI.Tabs[focusTab].title) or focusTab) then
                sheet:SetActiveTab(item.Tab)
                break
            end
        end
    end

    function sheet:OnActiveTabChanged(oldTab, newTab)
        local panel = IsValid(newTab) and newTab.Panel or nil
        if IsValid(panel) and isfunction(panel.CWRP_OnActivated) then
            panel:CWRP_OnActivated()
        end
    end

    timer.Simple(0, function()
        if not IsValid(sheet) then
            return
        end

        local activeTab = sheet:GetActiveTab()
        local panel = IsValid(activeTab) and activeTab.Panel or nil
        if IsValid(panel) and isfunction(panel.CWRP_OnActivated) then
            panel:CWRP_OnActivated()
        end
    end)
end
