CWRP_Bounty = CWRP_Bounty or {}
CWRP_Bounty.Config = CWRP_Bounty.Config or {}

local Config = CWRP_Bounty.Config

Config.Debug = false
Config.CurrencyName = "credits"
Config.PageSize = 12
Config.RefreshCooldown = 4
Config.ExpirationCheckInterval = 60
Config.PermissionCacheSeconds = 10
Config.EnableUISounds = false
Config.OpenCommandCooldown = 1

Config.Modules = {
    Bounties = true,
    CrimeRecords = true,
    Discord = true
}

Config.Bounties = {
    Enabled = true,
    AllowMultipleAccepts = false,
    HidePlacerIdentityFromHunters = true,
    AllowAnonymousBounties = true,
    PreventStaffOnDutyTargets = true,
    PreventProtectedJobs = true,
    PlacementCooldown = 10,
    AcceptCooldown = 4,
    CompletionCooldown = 4,
    MinimumAmount = 500,
    MaximumAmount = 250000,
    PlacementFeePercent = 5,
    CancellationRefundPercent = 50,
    ExpirationRefundPercent = 25,
    MaxActivePerPlacer = 3,
    MaxActivePerTarget = 2,
    RequireTargetOnline = true,
    AllowOfflineTargets = false,
    ReasonMaxLength = 160,
    CompletionNoteMaxLength = 180,
    ExpirationMinutes = 180,
    ManualCompletionOnly = false,
    AllowKillCompletion = true,
    AllowCaptureCompletion = false,
    RequireAcceptedCompleter = true,
    NotifyTargetOnPlacement = false,
    NotifyEligibleViewersOnCreate = false
}

Config.CrimeRecords = {
    Enabled = true,
    SearchMaxLength = 48,
    NameMaxLength = 64,
    SteamIDMaxLength = 17,
    ChargeMaxLength = 64,
    DescriptionMaxLength = 220,
    FineMaxAmount = 50000,
    AllowFines = true,
    Charges = {
        "Illegal Arms Trade",
        "Republic Data Theft",
        "Smuggling",
        "Aiding Separatists",
        "Forgery",
        "Extortion",
        "Treason",
        "Public Disorder"
    },
    WebhookEnabled = true,
    WebhookURL = "",
    ChannelID = ""
}

Config.UI = {
    Theme = {
        Background = Color(9, 13, 22, 248),
        Panel = Color(15, 22, 34, 242),
        PanelAlt = Color(10, 18, 29, 240),
        Accent = Color(88, 192, 255),
        AccentSoft = Color(28, 93, 134),
        Warning = Color(230, 177, 76),
        Danger = Color(201, 74, 74),
        Success = Color(78, 183, 141),
        Text = Color(231, 238, 247),
        Muted = Color(136, 164, 191),
        Border = Color(42, 78, 109)
    }
}

Config.ProtectedJobs = {
    Commands = {
        "mayor",
        "chief"
    },
    Categories = {
        "Server Staff"
    }
}

Config.Permissions = {
    UseSAdmin = false,
    SAdminPermissions = {
        CanManageSystem = "cwrp.manage",
        CanViewAuditLogs = "cwrp.audit",
        CanClearCrimeRecord = "cwrp.crime.clear",
        CanEditAnyBounties = "cwrp.bounty.edit",
        CanRemoveAnyBounties = "cwrp.bounty.remove",
        CanEditAnyCrimeRecords = "cwrp.crime.edit",
        CanRemoveAnyCrimeRecords = "cwrp.crime.remove"
    },
    Categories = {
        CanSeeBounties = {
            "Bounty Hunters",
            "Republic Intelligence",
            "Separatist Spies"
        },
        CanPlaceBounties = {
            "Senators",
            "Civilians",
            "Republic Intelligence"
        },
        CanAcceptBounties = {
            "Bounty Hunters",
            "Separatist Spies"
        },
        CanCompleteBounties = {
            "Bounty Hunters",
            "Republic Intelligence",
            "Shock / Coruscant Guard"
        },
        CanCancelOwnBounties = {
            "Senators",
            "Republic Intelligence",
            "Civilians"
        },
        CanEditAnyBounties = {},
        CanRemoveAnyBounties = {},
        CanSeeCrimeRecords = {
            "Republic Intelligence",
            "Shock / Coruscant Guard",
            "Senators"
        },
        CanAddCrimeRecord = {
            "Shock / Coruscant Guard",
            "Republic Intelligence"
        },
        CanClearCrimeRecord = {
            "Republic Intelligence"
        },
        CanEditAnyCrimeRecords = {},
        CanRemoveAnyCrimeRecords = {},
    },
    Jobs = {
        CanSeeBounties = {
            "bountyhunter",
            "guildhunter",
            "intelagent",
            "sep_spy"
        },
        CanPlaceBounties = {
            "senator",
            "civilian",
            "intelagent"
        },
        CanAcceptBounties = {
            "bountyhunter",
            "guildhunter",
            "sep_spy"
        },
        CanCompleteBounties = {
            "bountyhunter",
            "guildhunter",
            "shocktrooper",
            "cg",
            "intelagent"
        },
        CanCancelOwnBounties = {
            "senator",
            "civilian",
            "intelagent"
        },
        CanCancelAnyBounties = {},
        CanEditAnyBounties = {},
        CanRemoveAnyBounties = {},
        CanSeeCrimeRecords = {
            "intelagent",
            "shocktrooper",
            "cg",
            "senator"
        },
        CanAddCrimeRecord = {
            "shocktrooper",
            "cg",
            "intelagent"
        },
        CanClearCrimeRecord = {
            "intelagent"
        },
        CanEditAnyCrimeRecords = {},
        CanRemoveAnyCrimeRecords = {},
        CanManageSystem = {},
        CanViewAuditLogs = {}
    },
    UserGroups = {
        CanCancelAnyBounties = {
            "admin",
            "superadmin"
        },
        CanManageSystem = {
            "admin",
            "superadmin"
        },
        CanViewAuditLogs = {
            "admin",
            "superadmin"
        },
        CanClearCrimeRecord = {
            "admin",
            "superadmin"
        },
        CanEditAnyBounties = {
            "admin",
            "superadmin"
        },
        CanRemoveAnyBounties = {
            "admin",
            "superadmin"
        },
        CanEditAnyCrimeRecords = {
            "admin",
            "superadmin"
        },
        CanRemoveAnyCrimeRecords = {
            "admin",
            "superadmin"
        }
    }
}

Config.Discord = Config.Discord or {
    Enabled = true,
    SendNewBountyAlerts = true,
    SendBountyAcceptedAlerts = true,
    SendBountyCompletedAlerts = true,
    SendBountyCancelledAlerts = true,
    SendBountyExpiredAlerts = true,
    SendCrimeRecordAlerts = true,
    HidePlacerOnAnonymousBounties = true,
    WebhookName = "",
    WebhookAvatar = "",
    EmbedColor = 16753920
}

if SERVER then
    Config.Discord.BountyWebhookURL = Config.Discord.BountyWebhookURL or "https://discord.com/api/webhooks/1505679020489183445/4ZqLDmLhEq3M8UVRmDlJBrO-hlPtdFpWl6NeUCUP0LFYSS3BIjj4eFdUi4yaWMEX550o"
    Config.Discord.CrimeWebhookURL = Config.Discord.CrimeWebhookURL or "https://discord.com/api/webhooks/1505679020489183445/4ZqLDmLhEq3M8UVRmDlJBrO-hlPtdFpWl6NeUCUP0LFYSS3BIjj4eFdUi4yaWMEX550o"
    Config.Discord.AdminLogWebhookURL = Config.Discord.AdminLogWebhookURL or "https://discord.com/api/webhooks/1505679020489183445/4ZqLDmLhEq3M8UVRmDlJBrO-hlPtdFpWl6NeUCUP0LFYSS3BIjj4eFdUi4yaWMEX550o"

    Config.CrimeRecords.WebhookURL = Config.CrimeRecords.WebhookURL ~= "https://discord.com/api/webhooks/1505679020489183445/4ZqLDmLhEq3M8UVRmDlJBrO-hlPtdFpWl6NeUCUP0LFYSS3BIjj4eFdUi4yaWMEX550o" and Config.CrimeRecords.WebhookURL or Config.Discord.CrimeWebhookURL
end
