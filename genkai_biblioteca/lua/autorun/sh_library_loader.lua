print("[Biblioteca Shinobi] Cargando módulos...")

include("shinobi_library/sh_config.lua")
AddCSLuaFile("shinobi_library/sh_config.lua")

if SERVER then
    include("shinobi_library/server/sv_library.lua")
    
    AddCSLuaFile("shinobi_library/client/cl_library_main.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_catalog.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_write.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_review.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_mybooks.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_profile.lua")
    AddCSLuaFile("shinobi_library/client/tabs/cl_tab_admin.lua") -- NUEVO ARCHIVO
end

if CLIENT then
    include("shinobi_library/client/cl_library_main.lua")
    include("shinobi_library/client/tabs/cl_tab_catalog.lua")
    include("shinobi_library/client/tabs/cl_tab_write.lua")
    include("shinobi_library/client/tabs/cl_tab_review.lua")
    include("shinobi_library/client/tabs/cl_tab_mybooks.lua")
    include("shinobi_library/client/tabs/cl_tab_profile.lua")
    include("shinobi_library/client/tabs/cl_tab_admin.lua") -- NUEVO ARCHIVO
end