AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    -- 1. Cambiamos el modelo por el que solicitaste
    self:SetModel("models/shinobi_project/custom/body_upper/man_e_rareclothespnj.mdl") 
    self:SetHullType(HULL_HUMAN)
    self:SetHullSizeNormal()
    self:SetNPCState(NPC_STATE_SCRIPT)
    self:SetSolid(SOLID_BBOX)
    self:CapabilitiesAdd(CAP_ANIMATEDFACE)
    self:CapabilitiesAdd(CAP_TURN_HEAD)
    self:SetUseType(SIMPLE_USE)
    self:DropToFloor()

    -- 2. Buscamos y aplicamos la animación
    local seq = self:LookupSequence("customman_etc_emotion_pose_type02_loop")
    if seq > 0 then
        self:ResetSequence(seq)
    end
end

-- 3. Añadimos la función Think para asegurar que la animación se reproduzca fluidamente
function ENT:Think()
    self:NextThink(CurTime())
    return true
end

-- Interacción estándar de Gmod (+use)
function ENT:Use(activator, caller)
    if IsValid(activator) and activator:IsPlayer() then
        Library.SendBooksToClient(activator)
    end
end

-- Interacción vía I/O de Hammer
function ENT:AcceptInput(name, activator, caller)
    if name == "Use" and IsValid(caller) and caller:IsPlayer() then
        Library.SendBooksToClient(caller)
    end
end