AddCSLuaFile()

SWEP.PrintName      = "Hands"
SWEP.Author         = "Wyldi"
SWEP.Purpose        = "ЛКМ - драться, R - убрать кулаки."
SWEP.Instructions   = "ЛКМ: достать кулаки и бить. R: пустые руки."
SWEP.Category       = "Other"
SWEP.Spawnable      = true
SWEP.AdminSpawnable = true

-- ================== НАСТРОЙКИ ==================
local RUNNER_MODEL = "models/runnerhands.mdl"

SWEP.HitDistance = 50
SWEP.DamageMin   = 8
SWEP.DamageMax   = 12
SWEP.MidMult     = 1.6
SWEP.ComboReset  = 0.5

-- Отдача вперёд
local PUNCH_SCALE = 0.35  -- множитель тряски камеры при ударе (1 = как раньше, 0 = без тряски)
local VM_PULLBACK = 4     -- на сколько юнитов оттягивать вьюмодель назад во время удара (0 = выкл)

local PUNCH_SEQ = {
	{"punch1", "punchright"},
	{"punch2", "punchleft"},
	{"punch3", "punchmid"},
}
local DRAW_SEQ = {"draw", "fists_draw", "deploy"}
local IDLE_SEQ = {"idle", "idle1", "fists_idle_01"}

local HIT_FRAC  = {0.30, 0.30, 0.40}
local NEXT_FRAC = {0.65, 0.65, 0.85}
local PUNCH_VP  = {Angle(2, 1, -2), Angle(2, -1, 2), Angle(3, 0, 0)}

-- Пыль: множитель размера по материалу (нет записи = без пыли)
local DUST = {
	[MAT_CONCRETE] = 1,   [MAT_DIRT] = 1,     [MAT_SAND] = 1.2,
	[MAT_TILE] = 0.7,     [MAT_PLASTER] = 0.9, [MAT_GRASS] = 0.7,
	[MAT_WOOD] = 0.4,     [MAT_METAL] = 0.25,  [MAT_VENT] = 0.25,
	[MAT_COMPUTER] = 0.2, [MAT_PLASTIC] = 0.2,
}
-- ===============================================

SWEP.Slot = 0
SWEP.SlotPos = 0
SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false

local useRunner = util.IsValidModel(RUNNER_MODEL)
SWEP.ViewModel    = useRunner and RUNNER_MODEL
SWEP.UseHands     = true
SWEP.ViewModelFOV = 70
SWEP.WorldModel   = ""
SWEP.HoldType     = "normal"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

if CLIENT then
	SWEP.WepSelectIcon = surface.GetTextureID("weapons/weapon_hands")
	function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
		surface.SetDrawColor(255, 255, 255, alpha)
		surface.SetTexture(self.WepSelectIcon)
		surface.DrawTexturedRect(x + 10, y + 10, wide - 20, (wide - 20) / 2)
	end

	concommand.Add("wh_dump", function()
		local vm = LocalPlayer():GetViewModel()
		if not IsValid(vm) then return print("нет вьюмодели") end
		print("VM model:", vm:GetModel(), "sequences:", vm:GetSequenceCount())
		for i = 0, vm:GetSequenceCount() - 1 do
			print(i, vm:GetSequenceName(i), vm:GetSequenceActivityName(i))
		end
	end)

	-- во время удара вьюмодель не летит вперёд, а чуть оттягивается назад
	function SWEP:CalcViewModelView(vm, oldPos, oldAng, pos, ang)
		local s, e = self.VMStart, self.VMEnd
		if VM_PULLBACK > 0 and s and e and e > s then
			local t = CurTime()
			if t < e then
				local k = math.sin(math.Clamp((t - s) / (e - s), 0, 1) * math.pi)
				pos = pos - ang:Forward() * VM_PULLBACK * k
			end
		end
		return pos, ang
	end
end

function SWEP:SetupDataTables()
	self:NetworkVar("Bool",  0, "Fists")
	self:NetworkVar("Float", 0, "NextIdle")
	self:NetworkVar("Float", 1, "PunchReset")
	self:NetworkVar("Float", 2, "PendingHit")
	self:NetworkVar("Int",   0, "Punch")
	self:NetworkVar("Int",   1, "PendingIdx")
end

function SWEP:Initialize()
	self:SetHoldType("normal")
	self:SetFists(false)
	self:SetPunch(1)
end

function SWEP:PlayVM(names, act)
	local owner = self:GetOwner()
	if not IsValid(owner) then return 0 end
	local vm = owner:GetViewModel()
	if not IsValid(vm) then return 0 end
	for _, n in ipairs(names) do
		local s = vm:LookupSequence(n)
		if s and s >= 0 then
			vm:SendViewModelMatchingSequence(s)
			return vm:SequenceDuration(s)
		end
	end
	if act then
		self:SendWeaponAnim(act)
		return vm:SequenceDuration()
	end
	return 0
end

function SWEP:ApplyMode()
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return end
	if self:GetFists() then
		self:SetHoldType("fist")
		if SERVER then owner:DrawViewModel(true) end
		local d = self:PlayVM(DRAW_SEQ, ACT_VM_DRAW)
		self:SetNextIdle(CurTime() + d)
	else
		self:SetHoldType("normal")
		self:SetNextIdle(0)
		self:SetPendingHit(0)
		if SERVER then owner:DrawViewModel(false) end
	end
end

function SWEP:Deploy()
	self:ApplyMode()
	return true
end

function SWEP:Holster()
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then owner:DrawViewModel(true) end
	self:SetPendingHit(0)
	return true
end

function SWEP:OnRemove()
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then owner:DrawViewModel(true) end
end

function SWEP:OnDrop() self:Remove() end
function SWEP:ShouldDropOnDie() return false end

function SWEP:Reload()
	if self:GetFists() and (self.NextToggle or 0) < CurTime() then
		self.NextToggle = CurTime() + 0.5
		self:SetFists(false)
		self:ApplyMode()
	end
end

function SWEP:SecondaryAttack() end

function SWEP:PrimaryAttack()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	-- несём предмет на E или только что его бросили: кулаки не включаем
	if owner:GetNWBool("WR_Carrying") or CurTime() - owner:GetNWFloat("WR_DropT", -10) < 0.6 then
		self:SetNextPrimaryFire(CurTime() + 0.1)
		return
	end

	if not self:GetFists() then
		self:SetFists(true)
		self:ApplyMode()
		self:SetNextPrimaryFire(CurTime() + 0.5)
		return
	end

	local now = CurTime()
	if now > self:GetPunchReset() then self:SetPunch(1) end
	local p = math.Clamp(self:GetPunch(), 1, 3)

	local dur = self:PlayVM(PUNCH_SEQ[p], ACT_VM_HITCENTER)
	if dur <= 0 then dur = 0.6 end

	owner:SetAnimation(PLAYER_ATTACK1)
	owner:ViewPunch(PUNCH_VP[p] * PUNCH_SCALE)

	self.VMStart, self.VMEnd = now, now + dur * 0.8

	local nextAt = now + dur * NEXT_FRAC[p]
	self:SetPendingIdx(p)
	self:SetPendingHit(now + dur * HIT_FRAC[p])
	self:SetNextPrimaryFire(nextAt)
	self:SetNextSecondaryFire(nextAt)
	self:SetNextIdle(now + dur)
	self:SetPunchReset(now + dur + self.ComboReset)
	self:SetPunch(p % 3 + 1)
end

-- звук по материалу поверхности + пыль
local function HitFX(tr, mult)
	local sd = util.GetSurfaceData(tr.SurfaceProps)
	local snd = sd and ((sd.impactHardSound ~= "" and sd.impactHardSound) or (sd.impactSoftSound ~= "" and sd.impactSoftSound))
	snd = snd or "physics/concrete/concrete_impact_hard1.wav"
	sound.Play(snd, tr.HitPos, 70, math.random(95, 110) / mult ^ 0.5, 1)

	local scale = DUST[tr.MatType]
	if scale then
		local ed = EffectData()
		ed:SetOrigin(tr.HitPos + tr.HitNormal * 2)
		ed:SetNormal(tr.HitNormal)
		ed:SetScale(scale * mult)
		util.Effect("WheelDust", ed)
	end
end

function SWEP:DoHit(idx)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	owner:LagCompensation(true)
	local start = owner:GetShootPos()
	local dir = owner:GetAimVector()
	local tr = util.TraceLine({start = start, endpos = start + dir * self.HitDistance, filter = owner, mask = MASK_SHOT_HULL})
	if not IsValid(tr.Entity) then
		tr = util.TraceHull({
			start = start, endpos = start + dir * self.HitDistance, filter = owner,
			mins = Vector(-10, -10, -8), maxs = Vector(10, 10, 8), mask = MASK_SHOT_HULL,
		})
	end
	owner:LagCompensation(false)

	if not tr.Hit or CLIENT then return end

	local mult = idx == 3 and self.MidMult or 1
	HitFX(tr, mult)

	local ent = tr.Entity
	if IsValid(ent) then
		local dmg = DamageInfo()
		dmg:SetDamage(math.random(self.DamageMin, self.DamageMax) * mult)
		dmg:SetDamageType(DMG_CLUB)
		dmg:SetAttacker(owner)
		dmg:SetInflictor(self)
		dmg:SetDamageForce(dir * 8000 * mult)
		dmg:SetDamagePosition(tr.HitPos)
		ent:DispatchTraceAttack(dmg, tr, dir)

		local phys = ent:GetPhysicsObject()
		if IsValid(phys) and not ent:IsPlayer() and not ent:IsNPC() then
			phys:ApplyForceOffset(dir * 12000 * mult, tr.HitPos)
		end
	end
end

function SWEP:Think()
	local owner = self:GetOwner()
	if not IsValid(owner) or not self:GetFists() then return end
	local now = CurTime()

	local hit = self:GetPendingHit()
	if hit > 0 and now >= hit then
		self:SetPendingHit(0)
		self:DoHit(self:GetPendingIdx())
	end

	local idle = self:GetNextIdle()
	if idle > 0 and now >= idle then
		self:PlayVM(IDLE_SEQ, ACT_VM_IDLE)
		self:SetNextIdle(0)
	end
end