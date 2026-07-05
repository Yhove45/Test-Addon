AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    self:SetModel("models/monk.mdl") -- Cambia esto por el modelo de tu aldea (ej. un civil de Konoha)
    self:SetHullType(HULL_HUMAN)
    self:SetHullSizeNormal()
    self:SetNPCState(NPC_STATE_SCRIPT)
    self:SetSolid(SOLID_BBOX)
    self:CapabilitiesAdd(CAP_ANIMATEDFACE)
    self:CapabilitiesAdd(CAP_TURN_HEAD)
    self:SetUseType(SIMPLE_USE)
    self:DropToFloor()
end

-- NUEVO: ENT:Use es la forma estándar en la que el motor notifica que un jugador
-- presionó +use sobre la entidad. Se mantiene también AcceptInput por si el NPC
-- es activado vía I/O de Hammer (trigger, etc.), pero la interacción normal del
-- jugador debe pasar por aquí.
function ENT:Use(activator, caller)
    if IsValid(activator) and activator:IsPlayer() then
        Library.SendBooksToClient(activator)
    end
end

function ENT:AcceptInput(name, activator, caller)
    if name == "Use" and IsValid(caller) and caller:IsPlayer() then
        Library.SendBooksToClient(caller)
    end
end
