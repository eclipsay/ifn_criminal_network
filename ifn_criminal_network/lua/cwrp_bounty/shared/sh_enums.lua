IFN_Criminal_Network = IFN_Criminal_Network or CWRP_Bounty or {}
CWRP_Bounty = IFN_Criminal_Network

CWRP_Bounty.Status = {
    Open = 1,
    Accepted = 2,
    Completed = 3,
    Cancelled = 4,
    Expired = 5
}

CWRP_Bounty.StatusNames = {
    [1] = "Open",
    [2] = "Accepted",
    [3] = "Completed",
    [4] = "Cancelled",
    [5] = "Expired"
}

CWRP_Bounty.ContractTypes = {
    "Capture",
    "Eliminate",
    "Track",
    "Interrogate",
    "Recover Item",
    "Intelligence"
}

CWRP_Bounty.CrimeSeverity = {
    "Minor",
    "Moderate",
    "Severe",
    "Treason"
}

CWRP_Bounty.CrimeStatus = {
    Active = 1,
    Cleared = 2,
    Expunged = 3
}

CWRP_Bounty.CrimeStatusNames = {
    [1] = "Active",
    [2] = "Cleared",
    [3] = "Expunged"
}

CWRP_Bounty.PermissionList = {
    "CanSeeBounties",
    "CanPlaceBounties",
    "CanAcceptBounties",
    "CanCompleteBounties",
    "CanCancelOwnBounties",
    "CanCancelAnyBounties",
    "CanEditAnyBounties",
    "CanRemoveAnyBounties",
    "CanSeeCrimeRecords",
    "CanAddCrimeRecord",
    "CanClearCrimeRecord",
    "CanEditAnyCrimeRecords",
    "CanRemoveAnyCrimeRecords",
    "CanManageSystem",
    "CanViewAuditLogs"
}

CWRP_Bounty.NetStrings = {
    "CWRP_Bounty_OpenUI",
    "CWRP_Bounty_RequestList",
    "CWRP_Bounty_SendList",
    "CWRP_Bounty_Create",
    "CWRP_Bounty_Edit",
    "CWRP_Bounty_Accept",
    "CWRP_Bounty_Complete",
    "CWRP_Bounty_Cancel",
    "CWRP_Bounty_Remove",
    "CWRP_Bounty_Notice",
    "CWRP_Crime_RequestRecords",
    "CWRP_Crime_SendRecords",
    "CWRP_Crime_AddRecord",
    "CWRP_Crime_EditRecord",
    "CWRP_Crime_ClearRecord",
    "CWRP_Crime_RemoveRecord",
    "CWRP_Admin_TestWebhook",
    "CWRP_Admin_TestCrimeWebhook",
    "CWRP_Admin_RequestLogs",
    "CWRP_Admin_SendLogs"
}
