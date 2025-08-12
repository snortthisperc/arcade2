AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    -- Set model with fallback
    local model = "models/props_lab/monitor01a.mdl"
    if ARCADE and ARCADE.Config and ARCADE.Config.Machine then
        model = ARCADE.Config.Machine.Model
    end
    
    self:SetModel(model)
    self:PhysicsInit(PHYS_TYPE_STATIC)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)
    self:SetIsActive(true)
    
    -- Ensure physics object is properly set up
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
    end
end

function ENT:Use(activator, caller)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    
    -- Use default distance if config isn't loaded
    local maxDist = 100
    if ARCADE and ARCADE.Config and ARCADE.Config.Machine then
        maxDist = ARCADE.Config.Machine.UseDistance
    end
    
    local dist = activator:GetPos():Distance(self:GetPos())
    if dist > maxDist then return end
    
    net.Start("ARCADE_OpenUI")
    net.Send(activator)
end
