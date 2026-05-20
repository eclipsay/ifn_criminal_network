if SERVER then
    AddCSLuaFile("cwrp_bounty/shared/sh_enums.lua")
    AddCSLuaFile("cwrp_bounty/shared/sh_config.lua")
    AddCSLuaFile("cwrp_bounty/shared/sh_permissions.lua")

    AddCSLuaFile("cwrp_bounty/client/cl_core.lua")
    AddCSLuaFile("cwrp_bounty/client/cl_ui.lua")
    AddCSLuaFile("cwrp_bounty/client/cl_bounty_board.lua")
    AddCSLuaFile("cwrp_bounty/client/cl_crime_records.lua")
    AddCSLuaFile("cwrp_bounty/client/cl_admin.lua")
end

include("cwrp_bounty/shared/sh_enums.lua")
include("cwrp_bounty/shared/sh_config.lua")
include("cwrp_bounty/shared/sh_permissions.lua")

if SERVER then
    include("cwrp_bounty/server/sv_database.lua")
    include("cwrp_bounty/server/sv_logging.lua")
    include("cwrp_bounty/server/sv_discord.lua")
    include("cwrp_bounty/server/sv_core.lua")
    include("cwrp_bounty/server/sv_bounties.lua")
    include("cwrp_bounty/server/sv_crimes.lua")
    include("cwrp_bounty/server/sv_networking.lua")
else
    include("cwrp_bounty/client/cl_core.lua")
    include("cwrp_bounty/client/cl_ui.lua")
    include("cwrp_bounty/client/cl_bounty_board.lua")
    include("cwrp_bounty/client/cl_crime_records.lua")
    include("cwrp_bounty/client/cl_admin.lua")
end
