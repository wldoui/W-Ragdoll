AddCSLuaFile()

SWEP.PrintName      = "Hands"
SWEP.Author         = "Wyldi"
SWEP.Purpose        = "ПКМ зажать - поднять кулаки, ЛКМ - бить. ЛКМ на предмете (кулаки опущены) - тащить."
SWEP.Instructions   = "ПКМ: кулаки. ЛКМ: удар / хват предмета."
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

-- Хват предметов
SWEP.DragRange = 150
local DRAG_SPEED   = 500   -- максимальная скорость подтягивания
local DRAG_REFMASS = 200   -- предметы тяжелее этого тащатся медленнее
local DRAG_SNAP    = 170   -- на каком расстоянии точка хвата от цели хват рвётся

-- Отдача
local PUNCH_SCALE = 0.35
local VM_PULLBACK = 4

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

-- ================== ВЫДАЧА РУК (настройки в меню W-Ragdoll) ==================
if SERVER then
	hook.Add("PlayerSpawn", "WyldiHands_GiveDefault", function(ply)
		timer.Simple(0, function()
			if not IsValid(ply) or not ply:Alive() then return end
			local give = GetConVar("wyldi_hands_autogive")
			local select = GetConVar("wyldi_hands_autoselect")

			if give and give:GetBool() and not ply:HasWeapon("weapon_hands") then
				ply:Give("weapon_hands")
			end
			if select and select:GetBool() and ply:HasWeapon("weapon_hands") then
				ply:SelectWeapon("weapon_hands")
			end
		end)
	end)

	-- предмет в руках (подбор на E): пока несёшь и сразу после броска кулаки не включаются
	hook.Add("OnPlayerPhysicsPickup", "WyldiHands_Carry", function(ply)
		ply:SetNWBool("WR_Carrying", true)
	end)
	hook.Add("OnPlayerPhysicsDrop", "WyldiHands_Carry", function(ply)
		ply:SetNWBool("WR_Carrying", false)
		ply:SetNWFloat("WR_DropT", CurTime())
	end)
	hook.Add("PlayerDeath", "WyldiHands_Carry", function(ply)
		ply:SetNWBool("WR_Carrying", false)
	end)
end

-- ================== ХВАТ ПРЕДМЕТОВ ==================
local function DragTrace(owner, range)
	local pos, aim = owner:GetShootPos(), owner:GetAimVector()
	local filter = player.GetAll()
	local rag = owner:GetNWEntity("WR_Rag")
	if IsValid(rag) then filter[#filter + 1] = rag end
	return util.TraceLine({start = pos, endpos = pos + aim * range, filter = filter}), pos, aim
end

local function CanDrag(ent)
	return IsValid(ent) and ent:GetMoveType() == MOVETYPE_VPHYSICS
		and not ent:IsVehicle()
		and not ent:GetNWBool("NoDrag", false)
		and not ent.BlockDrag
		and not IsValid(ent:GetParent())
end

function SWEP:DropGrab()
	self.Drag = nil
	self:SetNextPrimaryFire(CurTime() + 0.3)
end

-- true, если сейчас тащим предмет (или начали тащить)
function SWEP:DragProp()
	local owner = self:GetOwner()
	local tr, pos, aim = DragTrace(owner, self.DragRange)

	if not self.Drag then
		local ent = tr.Entity
		if not CanDrag(ent) then return false end
		self.Drag = {
			Entity = ent,
			OffPos = ent:WorldToLocal(tr.HitPos),
			Fraction = math.max(tr.Fraction, 0.25),
		}
		if SERVER then
			ent:EmitSound("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", 55, math.random(95, 105))
		end
	end

	local ent = self.Drag.Entity
	if not IsValid(ent) then return false end

	local target = pos + aim * self.DragRange * self.Drag.Fraction
	local offPos = ent:LocalToWorld(self.Drag.OffPos)
	local dif = target - offPos

	-- трос порвался: точка хвата слишком далеко от руки
	if dif:Length() > DRAG_SNAP then
		self:DropGrab()
		return false
	end

	if SERVER then
		local phys = ent:GetPhysicsObject()
		if IsValid(phys) then
			local mass = phys:GetMass()
			local speed = DRAG_SPEED * math.Clamp(DRAG_REFMASS / math.max(mass, 1), 0.2, 1)
			-- пружина к цели в точке хвата: предмет поворачивается и болтается
			local want = dif:GetNormalized() * math.min(1, dif:Length() / 100) * speed
			phys:Wake()
			phys:ApplyForceOffset((want - phys:GetVelocity()) * mass, offPos)
			phys:AddAngleVelocity(-phys:GetAngleVelocity() / 4)
		end
	end
	return true
end

-- ================== КЛИЕНТ ==================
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

	-- во время удара вьюмодель чуть оттягивается назад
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

	function SWEP:DrawHUD()
		local owner = self:GetOwner()
		if not IsValid(owner) or self:GetFists() or self.Drag or owner:InVehicle() then return end

		local tr = DragTrace(owner, self.DragRange)
		self.HintAlpha = math.Approach(self.HintAlpha or 0, CanDrag(tr.Entity) and 1 or 0, FrameTime() * 2)

		if self.HintAlpha > 0 then
			draw.SimpleText("Взять", "DermaLarge", ScrW() / 2, ScrH() / 2 + 20,
				Color(255, 255, 255, 255 * self.HintAlpha), TEXT_ALIGN_CENTER)
		end
	end

	-- луч из центра экрана до точки, за которую взялись
	local BEAM = Material("cable/physbeam")
	local GLOW = Material("sprites/light_glow02_add")
	local SEG = 18

	hook.Add("PostDrawTranslucentRenderables", "WyldiHands_Beam", function(depth, sky)
		if sky then return end
		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:Alive() then return end
		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or wep:GetClass() ~= "weapon_hands" then return end
		local d = wep.Drag
		if not d or not IsValid(d.Entity) then return end

		local ang = EyeAngles()
		local start = EyePos() + ang:Forward() * 14 - ang:Up() * 7
		local grab = d.Entity:LocalToWorld(d.OffPos)
		-- луч вылетает вперёд и плавно загибается к предмету
		local ctrl = start + ang:Forward() * (start:Distance(grab) * 0.55)

		local t = CurTime()
		render.SetMaterial(BEAM)
		render.StartBeam(SEG + 1)
		for i = 0, SEG do
			local f = i / SEG
			local p = (1 - f) ^ 2 * start + 2 * (1 - f) * f * ctrl + f ^ 2 * grab
			local w = 1.2 + 1.8 * f
			render.AddBeam(p, w, f * 3 - t * 2, Color(255, 255, 255, 190))
		end
		render.EndBeam()

		render.SetMaterial(GLOW)
		render.DrawSprite(grab, 12, 12, Color(255, 255, 255, 200))
	end)
end

-- ================== ОРУЖИЕ ==================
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
		self:SetNextPrimaryFire(CurTime() + math.min(d, 0.4))
	else
		self:SetHoldType("normal")
		self:SetNextIdle(0)
		self:SetPendingHit(0)
		if SERVER then owner:DrawViewModel(false) end
	end
end

function SWEP:Deploy()
	self:SetFists(false)
	self:ApplyMode()
	return true
end

function SWEP:Holster()
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then owner:DrawViewModel(true) end
	self:SetFists(false)
	self:SetPendingHit(0)
	self.Drag = nil
	return true
end

function SWEP:OnRemove()
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then owner:DrawViewModel(true) end
end

function SWEP:OnDrop() self:Remove() end
function SWEP:ShouldDropOnDie() return false end

function SWEP:Reload() end
function SWEP:SecondaryAttack() end

function SWEP:PrimaryAttack()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	-- несём предмет на E или только что его бросили
	if owner:GetNWBool("WR_Carrying") or CurTime() - owner:GetNWFloat("WR_DropT", -10) < 0.6 then
		self:SetNextPrimaryFire(CurTime() + 0.1)
		return
	end

	-- кулаки опущены: ЛКМ только хватает предметы
	if not self:GetFists() then
		self:DragProp()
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

-- звук по материалу поверхности + пыль при любом попадании
local function HitFX(tr, mult)
	local sd = util.GetSurfaceData(tr.SurfaceProps)
	local snd = sd and ((sd.impactHardSound ~= "" and sd.impactHardSound) or (sd.impactSoftSound ~= "" and sd.impactSoftSound))
	snd = snd or "physics/concrete/concrete_impact_hard1.wav"
	sound.Play(snd, tr.HitPos, 70, math.random(95, 110) / (mult ^ 0.5), 1)

	local ed = EffectData()
	ed:SetOrigin(tr.HitPos + tr.HitNormal * 2)
	ed:SetNormal(tr.HitNormal)
	ed:SetScale(mult)
	util.Effect("WheelDust", ed)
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
	if not IsValid(owner) then return end
	local now = CurTime()

	-- отпустили ЛКМ или предмет пропал: бросаем
	if self.Drag and (not owner:KeyDown(IN_ATTACK) or not IsValid(self.Drag.Entity)) then
		self:DropGrab()
	end

	-- ПКМ зажат: кулаки подняты
	if SERVER then
		local blocked = self.Drag ~= nil
			or owner:GetNWBool("WR_Carrying")
			or now - owner:GetNWFloat("WR_DropT", -10) < 0.6
		local want = owner:KeyDown(IN_ATTACK2) and not blocked
		if want ~= self:GetFists() then
			self:SetFists(want)
			self:ApplyMode()
		end
	end

	if not self:GetFists() then return end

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