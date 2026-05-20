CWRP_Bounty = CWRP_Bounty or {}
CWRP_Bounty.Client = CWRP_Bounty.Client or {}

local Client = CWRP_Bounty.Client

Client.State = Client.State or {
    permissions = {},
    credits = 0,
    modules = {
        bounties = false,
        crime = false
    }
}

function Client.HasPermission(permission)
    return Client.State.permissions[permission] == true
end

function Client.PlayUISound()
    if CWRP_Bounty.Config.EnableUISounds then
        surface.PlaySound("buttons/button14.wav")
    end
end

function Client.FormatCredits(amount)
    return string.Comma(tonumber(amount) or 0) .. " " .. (CWRP_Bounty.Config.CurrencyName or "credits")
end

function Client.FormatTimeLeft(timestamp)
    local remaining = math.max(0, (tonumber(timestamp) or 0) - os.time())
    local hours = math.floor(remaining / 3600)
    local minutes = math.floor((remaining % 3600) / 60)
    return string.format("%02dh %02dm", hours, minutes)
end

function Client.GetTheme()
    return CWRP_Bounty.Config.UI.Theme
end

net.Receive("CWRP_Bounty_OpenUI", function()
    Client.State.focusTab = net.ReadString()

    for _, permission in ipairs(CWRP_Bounty.PermissionList) do
        Client.State.permissions[permission] = net.ReadBool()
    end

    Client.State.credits = net.ReadInt(32)
    Client.State.modules.bounties = net.ReadBool()
    Client.State.modules.crime = net.ReadBool()

    if CWRP_Bounty.UI and CWRP_Bounty.UI.OpenMainFrame then
        CWRP_Bounty.UI.OpenMainFrame(Client.State.focusTab)
    end
end)

net.Receive("CWRP_Bounty_Notice", function()
    notification.AddLegacy(net.ReadString(), NOTIFY_HINT, 5)
    surface.PlaySound("buttons/lightswitch2.wav")
end)

concommand.Add("ifn_criminal_network_test_webhook", function()
    net.Start("CWRP_Admin_TestWebhook")
    net.SendToServer()
end)

concommand.Add("ifn_criminal_network_test_crime_webhook", function()
    net.Start("CWRP_Admin_TestCrimeWebhook")
    net.SendToServer()
end)
