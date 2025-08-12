include("shared.lua")

function ENT:Draw()
    self:DrawModel()
    
    -- Draw some UI hints
    local pos = self:GetPos() + self:GetUp() * 50
    local ang = self:GetAngles()
    ang:RotateAroundAxis(ang:Up(), 90)
    
    cam.Start3D2D(pos, ang, 0.1)
        draw.SimpleText("ARCADE", "DermaLarge", 0, 0, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Press E to play", "DermaDefault", 0, 30, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End3D2D()
end
