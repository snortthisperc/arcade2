ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Arcade Machine"
ENT.Category = "Arcade System"
ENT.Spawnable = true
ENT.AdminOnly = false

function ENT:SetupDataTables()
    self:NetworkVar("Bool", 0, "IsActive")
end
