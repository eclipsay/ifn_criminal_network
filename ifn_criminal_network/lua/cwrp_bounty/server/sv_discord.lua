CWRP_Bounty = CWRP_Bounty or {}
CWRP_Bounty._discordFailUntil = CWRP_Bounty._discordFailUntil or {}

local webhookMap = {
    bounty = "BountyWebhookURL",
    crime = "CrimeWebhookURL",
    admin = "AdminLogWebhookURL"
}

function CWRP_Bounty.SendDiscordWebhookURL(url, throttleKey, title, description, fields, color)
    local config = CWRP_Bounty.Config.Discord or {}
    if not CWRP_Bounty.Config.Modules.Discord or not config.Enabled then
        return
    end

    if not isstring(url) or url == "" or url:find("YOUR_") == 1 then
        return
    end

    throttleKey = tostring(throttleKey or "default")
    local failUntil = CWRP_Bounty._discordFailUntil[throttleKey] or 0
    if failUntil > CurTime() then
        return
    end

    local payload = {
        embeds = {
            {
                title = tostring(title or "CWRP Event"),
                description = tostring(description or ""),
                color = tonumber(color) or tonumber(config.EmbedColor) or 16753920,
                fields = fields or {},
                footer = {
                    text = "CWRP Bounty Network"
                },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
            }
        }
    }

    if isstring(config.WebhookName) and string.Trim(config.WebhookName) ~= "" then
        payload.username = config.WebhookName
    end

    if isstring(config.WebhookAvatar) and string.Trim(config.WebhookAvatar) ~= "" then
        payload.avatar_url = config.WebhookAvatar
    end

    HTTP({
        url = url,
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        body = util.TableToJSON(payload, false),
        success = function()
            CWRP_Bounty._discordFailUntil[throttleKey] = 0
        end,
        failed = function(err)
            CWRP_Bounty._discordFailUntil[throttleKey] = CurTime() + 60
            CWRP_Bounty.DebugLog("Discord webhook failed for " .. throttleKey .. ": " .. tostring(err))
        end
    })
end

function CWRP_Bounty.SendDiscordWebhook(webhookType, title, description, fields, color)
    local config = CWRP_Bounty.Config.Discord or {}
    local urlKey = webhookMap[webhookType]
    if not urlKey then
        return
    end

    return CWRP_Bounty.SendDiscordWebhookURL(config[urlKey], webhookType, title, description, fields, color)
end
