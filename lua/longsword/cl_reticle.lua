longsword.reticle = longsword.reticle or {}

--- The reticle tint used when the held weapon sets no SWEP.ReticleColor.
longsword.reticle.defaultColor = Color(255, 90, 40)

--- Returns the reticle tint for the local player's held weapon as a 0-1 vector.
---@realm client
---@return Vector color
function longsword.reticle:GetColor()
    local client = LocalPlayer()
    local weapon = IsValid(client) and client:GetActiveWeapon()
    local color = IsValid(weapon) and weapon.ReticleColor or self.defaultColor

    return Vector(color.r / 255, color.g / 255, color.b / 255)
end

--- Feeds the reticle tint into materials that read it through the TFAReticuleColor proxy, such as the holographic sight glass on the HL2 SMG, which stays black without it.
matproxy.Add({
    name = "TFAReticuleColor",
    init = function(self, mat, values)
        self.ResultTo = values.resultvar
    end,
    bind = function(self, mat, ent)
        if ( !self.ResultTo ) then return end

        mat:SetVector(self.ResultTo, longsword.reticle:GetColor())
    end
})
