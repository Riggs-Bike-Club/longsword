--[[
    Lens scopes: a magnified picture of the world rendered onto one of the view model's own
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
]]

local LENS_SIZE = 512

if ( !ConVarExists("longsword_lensscope") ) then
    CreateClientConVar("longsword_lensscope", "1", true, false, "If lens scopes should render a magnified view. Off shows only the reticle.", 0, 1)
end

local lensTarget = GetRenderTarget("ls_lensscope", LENS_SIZE, LENS_SIZE)
local lensMaterial = CreateMaterial("ls_lensscope", "UnlitGeneric", {
    ["$basetexture"] = lensTarget:GetName(),
    ["$model"] = 1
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

--- Puts the lens render target onto the view model's lens material.
---@realm client
---@param vm Entity The view model about to be drawn.
function SWEP:ApplyLensMaterial(vm)
    local lens = self.LensScope
    if ( !lens or !IsValid(vm) ) then return end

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

--- Renders the magnified view, the reticle and the fade into the lens render target; the world is only rendered while the sights are at least partly raised.
---@realm client
function SWEP:RenderLensScope()
    local lens = self.LensScope
    if ( !lens ) then return end

    local client = LocalPlayer()
    if ( self:GetOwner() != client or client:ShouldDrawLocalPlayer() ) then return end

    local frac = math.Clamp(self.IronsightsFrac or 0, 0, 1)
    if ( frac <= 0 and self.bLensDark ) then return end

    local bRenderWorld = frac > 0 and GetConVar("longsword_lensscope"):GetBool()

    render.PushRenderTarget(lensTarget)
    render.Clear(0, 0, 0, 255, true, true)

    if ( bRenderWorld ) then
        render.RenderView({
            origin = EyePos(),
            angles = EyeAngles(),
            fov = client:GetFOV() / (lens.Zoom or 4),
            x = 0,
            y = 0,
            w = LENS_SIZE,
            h = LENS_SIZE,
            aspect = 1,
            drawviewmodel = false,
            drawhud = false,
            dopostprocess = false
        })
    end

    cam.Start2D()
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
