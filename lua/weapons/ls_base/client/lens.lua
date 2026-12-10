--[[
    Lens scopes: a magnified picture of the world shown on one of the view model's own
    materials, the way the HL2 pulse rifle's sight shows a zoomed view through its glass.

    SWEP.LensScope = {
        SubMaterial = 1,
        Zoom = 4,
        Reticle = "models/weapons/v_smg1_new/texture5",
        ReticleSize = 1
    }

    SubMaterial is the zero-based index of the lens material on the view model, Zoom divides the
    player's field of view, Reticle is an optional material drawn over the picture and ReticleSize
    is its share of the lens. The lens fades to black as the sights come down.

    The picture is the middle of the frame already drawn, copied just before the view model, rather
    than a second render of the world: a second view each frame makes glow sprites strobe, because
    their occlusion queries flip between the two views.
]]

local LENS_SIZE = 512

local lensTarget = GetRenderTarget("ls_lensscope", LENS_SIZE, LENS_SIZE)
local lensMaterial = CreateMaterial("ls_lensscope", "UnlitGeneric", {
    ["$basetexture"] = lensTarget:GetName(),
    ["$model"] = 1
})

local frameMaterial = CreateMaterial("ls_lensscope_frame", "UnlitGeneric", {
    ["$basetexture"] = "_rt_FullFrameFB",
    ["$ignorez"] = 1
})

local reticleMaterials = {}

--- Returns a cached reticle material for a path.
---@realm client
---@param path string Material path.
---@return IMaterial
local function GetReticleMaterial(path)
    local material = reticleMaterials[path]
    if ( !material ) then
        material = Material(path)
        reticleMaterials[path] = material
    end

    return material
end

--- Returns the share of the screen width a lens field of view covers inside the current view.
---@realm client
---@param lensFOV number Horizontal field of view of the lens, in degrees.
---@return number share Fraction of the screen width, from 0 to 1.
local function GetLensScreenShare(lensFOV)
    local viewFOV = render.GetViewSetup().fov

    return math.Clamp(math.tan(math.rad(lensFOV) * 0.5) / math.tan(math.rad(viewFOV) * 0.5), 0.01, 1)
end

--- Draws the magnified picture, the reticle and the fade into the lens render target, then puts it on the view model's lens material; the frame is only copied while the sights are at least partly raised.
---@realm client
---@param vm Entity The view model about to be drawn.
function SWEP:ApplyLensMaterial(vm)
    local lens = self.LensScope
    if ( !lens or !IsValid(vm) ) then return end

    self:RenderLensScope()
    vm:SetSubMaterial(lens.SubMaterial, "!" .. lensMaterial:GetName())
end

--- Restores the view model's own lens material.
---@realm client
---@param vm Entity The view model.
function SWEP:ClearLensMaterial(vm)
    local lens = self.LensScope
    if ( !lens or !IsValid(vm) ) then return end

    vm:SetSubMaterial(lens.SubMaterial, "")
    self.bLensDark = nil
end

--- Fills the lens render target from the frame drawn so far; must run before the view model is drawn so the weapon itself is not in the picture.
---@realm client
function SWEP:RenderLensScope()
    local lens = self.LensScope
    if ( !lens ) then return end

    local client = LocalPlayer()
    if ( self:GetOwner() != client or client:ShouldDrawLocalPlayer() ) then return end

    local frac = math.Clamp(self.IronsightsFrac or 0, 0, 1)
    if ( frac <= 0 and self.bLensDark ) then return end

    if ( frac > 0 ) then
        render.UpdateScreenEffectTexture()
    end

    render.PushRenderTarget(lensTarget)
    render.Clear(0, 0, 0, 255, true, true)

    cam.Start2D()
        if ( frac > 0 ) then
            local shareX = GetLensScreenShare(client:GetFOV() / (lens.Zoom or 4))
            local shareY = math.min(shareX * ScrW() / ScrH(), 1)

            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(frameMaterial)
            surface.DrawTexturedRectUV(0, 0, LENS_SIZE, LENS_SIZE, 0.5 - shareX * 0.5, 0.5 - shareY * 0.5, 0.5 + shareX * 0.5, 0.5 + shareY * 0.5)
        end

        if ( lens.Reticle ) then
            local size = LENS_SIZE * (lens.ReticleSize or 1)
            local offset = (LENS_SIZE - size) * 0.5

            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(GetReticleMaterial(lens.Reticle))
            surface.DrawTexturedRect(offset, offset, size, size)
        end

        if ( frac < 1 ) then
            surface.SetDrawColor(0, 0, 0, (1 - frac) * 255)
            surface.DrawRect(0, 0, LENS_SIZE, LENS_SIZE)
        end
    cam.End2D()

    render.PopRenderTarget()

    self.bLensDark = frac <= 0
end
