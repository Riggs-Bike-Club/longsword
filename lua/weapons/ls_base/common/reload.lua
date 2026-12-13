-- Returns a random inspect animation, preferring the InspectAnimations list and falling back to the single InspectAnimation field.
function SWEP:GetInspectAnim()
    return self:GetAnimation("inspect")
end

--- Starts one interruptible inspect per reload press without locking firing for the animation duration.
function SWEP:Inspect()
    if ( !self.InspectArmed or !self:CanInspect() ) then return end
    if ( ( self.NextInspectAllowed or 0 ) > CurTime() ) then return end

    self.InspectArmed = false

    local duration = self:DoInspect() or 0
    self.NextInspectAllowed = CurTime() + duration + ( self.InspectCooldown or 0 )
end

--- Returns the reload speed multiplier; override this to scale it per owner, for example by skill.
function SWEP:GetReloadSpeed()
    local speed = self.ReloadSpeed or 1
    return speed > 0 and speed or 1
end

function SWEP:Reload()
    if ( self.BottomlessClip ) then return end

	if self:UsesProjectileAttack() then return end
	if self:UsesMeleeAttack() then return end

	if self:Clip1() >= self:GetMaxClip1() then
		return self:Inspect()
	end

	if not self:CanReload() then return end

	-- self:EmitWeaponSound("LS_Generic.Reload")

    if self:UsesShotgunReload() then
        return self:ReloadShotgun()
    end

    self:PlayReloadGesture()

    local bEmptyReload = self:IsClipEmpty() and ( self.DoEmptyReloadAnim or self:GetAnimationDefinition("reloadEmpty") != nil )
    local anim = self:GetAnimation(bEmptyReload and "reloadEmpty" or "reload")

	local speed = self:GetReloadSpeed()
	local duration = self:PlayAnim(anim, nil, nil, speed)
	self:QueueIdle()

	if self.ReloadSound then 
		self:EmitSound(self.ReloadSound) 
	elseif self.OnReload then
		self.OnReload(self)
	end

	self:SetReloading( true )
	self:SetReloadTime( CurTime() + ( duration or self:GetOwner():GetViewModel():SequenceDuration() / speed ) )

	hook.Run("LongswordWeaponReload", self:GetOwner(), self)
end

function SWEP:FinishReload()
	self:SetReloading( false )

	local amount = math.min( self:GetMaxClip1() - self:Clip1(), self:Ammo1() )

	self:SetClip1( self:Clip1() + amount )
	self:GetOwner():RemoveAmmo( amount, self:GetPrimaryAmmoType() )
end
