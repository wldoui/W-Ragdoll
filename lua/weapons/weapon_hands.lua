AddCSLuaFile()

SWEP.PrintName = "Hands"
SWEP.Author = "Wyldi"
SWEP.Purpose = "ЛКМ - драться, ПКМ - схватить предмет, R - убрать кулаки."
SWEP.Instructions = "ЛКМ: достать кулаки и бить. ПКМ (держать): схватить и тащить. ЛКМ при захвате: бросить. R: пустые руки."
SWEP.Category = "Other"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true

-- ============================================================
--  НАСТРОЙКИ (ConVar'ы + автоматическое добавление в меню W-Ragdoll)
--  Группа "hands" -> раздел «Руки (кулаки)» в Utilities -> W-Ragdoll
-- ============================================================
local PREFIX = "wr_hands_"

local SETTINGS = {
    -- ---------- кулаки ----------
    { k = "dist",        def = 50,   min = 20,  max = 150,   dec = 0, label = "Кулаки: дальность удара" },
    { k = "dmg_min",     def = 8,    min = 0,   max = 100,   dec = 0, label = "Кулаки: урон (минимум)" },
    { k = "dmg_max",     def = 12,   min = 0,   max = 100,   dec = 0, label = "Кулаки: урон (максимум)" },
    { k = "mid_mult",    def = 1.6,  min = 1,   max = 5,     dec = 1, label = "Кулаки: множитель урона 3-го удара" },
    { k = "combo_reset", def = 0.5,  min = 0.1, max = 2,     dec = 2, label = "Кулаки: через сколько сек. сбрасывается комбо" },
    { k = "kick",        def = 0.35, min = 0,   max = 2,     dec = 2, label = "Кулаки: отдача камеры при ударе (0 = нет)" },
    { k = "push",        def = 0, min = 0,   max = 30000, dec = 0, label = "Кулаки: сила толчка предметов ударом (0 = нет)" },
    { k = "dust",        def = 10,   min = 0,   max = 40,    dec = 0, label = "Кулаки: количество пыли от удара" },
    { k = "volume",      def = 1,    min = 0,   max = 2,     dec = 2, label = "Кулаки: громкость ударов" },

    -- ---------- захват (ПКМ) ----------
    { k = "grab",         def = 1,   kind = "bool",                 label = "Захват на ПКМ (включить)" },
    { k = "grab_range",   def = 150, min = 50,  max = 400,  dec = 0, label = "Захват: дальность" },
    { k = "grab_force",   def = 10,  min = 2,   max = 30,   dec = 1, label = "Захват: жёсткость притяжения (больше = резче)" },
    { k = "grab_speed",   def = 600, min = 100, max = 2000, dec = 0, label = "Захват: макс. скорость предмета" },
    { k = "grab_angdamp", def = 3,   min = 0,   max = 10,   dec = 1, label = "Захват: гашение вращения (меньше = больше инерции и раскачки)" },
    { k = "grab_maxmass", def = 300, min = 10,  max = 2000, dec = 0, label = "Захват: масса, при которой сила подъёма падает вдвое (брать можно любое)" },
    { k = "grab_break",   def = 200, min = 60,  max = 600,  dec = 0, label = "Захват: на каком растяжении срывается" },
    { k = "grab_throw",   def = 700, min = 0,   max = 3000, dec = 0, label = "Захват: сила броска (клик ЛКМ = слабый, удержать ЛКМ = сильный)" },
    { k = "throw_charge", def = 0.8, min = 0.2, max = 3,    dec = 1, label = "Захват: сколько секунд держать ЛКМ для сильного броска" },

    -- ---------- клиентские (у каждого игрока свои) ----------
    { k = "grab_beam",  def = 1, kind = "bool", client = true,                label = "Показывать луч захвата" },
    { k = "grab_beamw", def = 2, min = 0.5, max = 8, dec = 1, client = true,  label = "Толщина луча захвата" },
}

local CVARS = {}
for _, s in ipairs(SETTINGS) do
    local name = PREFIX .. s.k
    if s.client then
        if CLIENT then
            CVARS[s.k] = GetConVar(name) or CreateClientConVar(name, tostring(s.def), true, false)
        end
    else
        CVARS[s.k] = GetConVar(name) or CreateConVar(name, tostring(s.def),
            bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED), s.label)
    end
end

local function WHFilter(owner)
    local r = owner:GetNWEntity("WR_Rag")
    return IsValid(r) and { owner, r } or owner
end

local function GV(k)
    local cv = CVARS[k]
    return cv and cv:GetFloat() or 0
end

-- Регистрация настроек в меню W-Ragdoll (WR.Settings / WR.CV)
local function RegisterWR()
    if not WR or not istable(WR.Settings) or not istable(WR.CV) then return false end

    local have = {}
    for _, st in ipairs(WR.Settings) do have[st.name] = true end

    for _, s in ipairs(SETTINGS) do
        if CVARS[s.k] then
            local name = PREFIX .. s.k
            WR.CV[name] = WR.CV[name] or CVARS[s.k]
            if not have[name] then
                table.insert(WR.Settings, {
                    name   = name,
                    label  = s.label,
                    kind   = s.kind or "num",
                    min    = s.min,
                    max    = s.max,
                    dec    = s.dec,
                    def    = tostring(s.def),
                    server = not s.client,
                    group  = "hands",
                })
            end
        end
    end
    return true
end

if not RegisterWR() then
    hook.Add("InitPostEntity", "WH_RegisterWR", RegisterWR)
    hook.Add("Initialize", "WH_RegisterWR", RegisterWR)
    if CLIENT then hook.Add("PopulateToolMenu", "WH_RegisterWR", RegisterWR) end
end

-- ============================================================
--  АНИМАЦИИ И ЗВУКИ
-- ============================================================
local RUNNER_MODEL = "models/runnerhands.mdl"

-- Названия анимаций (пробуются по порядку). punch1..3 из runnerhands.mdl
local PUNCH_SEQ = {
    { "punch1", "punchright" },
    { "punch2", "punchleft" },
    { "punch3", "punchmid" },
}
local DRAW_SEQ = { "draw", "fists_draw", "deploy" }
local IDLE_SEQ = { "idle", "idle1", "fists_idle_01" }

-- В какой доле анимации происходит попадание
local HIT_FRAC = { 0.30, 0.30, 0.40 }
-- Какую часть анимации ждать до следующего удара
local NEXT_FRAC = { 0.65, 0.65, 0.85 }
-- Отдача камеры (умножается на настройку «kick»)
local PUNCH_VP = {
    Angle(1.5, 1, -2),
    Angle(1.5, -1, 2),
    Angle(2, 0, 0),
}

-- Звуки ударов по материалам
local HIT_SOUNDS = {
    flesh = {
        "physics/body/body_medium_impact_hard1.wav",
        "physics/body/body_medium_impact_hard2.wav",
        "physics/body/body_medium_impact_hard3.wav",
        "physics/body/body_medium_impact_hard4.wav",
        "physics/body/body_medium_impact_hard5.wav",
        "physics/body/body_medium_impact_hard6.wav",
    },
    concrete = {
        "physics/concrete/concrete_impact_hard1.wav",
        "physics/concrete/concrete_impact_hard2.wav",
        "physics/concrete/concrete_impact_hard3.wav",
    },
    wood = {
        "physics/wood/wood_solid_impact_hard1.wav",
        "physics/wood/wood_solid_impact_hard2.wav",
        "physics/wood/wood_solid_impact_hard3.wav",
        "physics/wood/wood_solid_impact_hard4.wav",
        "physics/wood/wood_solid_impact_hard5.wav",
    },
    metal = {
        "physics/metal/metal_solid_impact_hard1.wav",
        "physics/metal/metal_solid_impact_hard2.wav",
        "physics/metal/metal_solid_impact_hard3.wav",
        "physics/metal/metal_solid_impact_hard4.wav",
        "physics/metal/metal_solid_impact_hard5.wav",
    },
    glass = {
        "physics/glass/glass_impact_hard1.wav",
        "physics/glass/glass_impact_hard2.wav",
        "physics/glass/glass_impact_hard3.wav",
    },
    plastic = {
        "physics/plastic/plastic_box_impact_hard1.wav",
        "physics/plastic/plastic_box_impact_hard2.wav",
        "physics/plastic/plastic_box_impact_hard3.wav",
        "physics/plastic/plastic_box_impact_hard4.wav",
    },
    cardboard = {
        "physics/cardboard/cardboard_box_impact_hard1.wav",
        "physics/cardboard/cardboard_box_impact_hard2.wav",
        "physics/cardboard/cardboard_box_impact_hard3.wav",
        "physics/cardboard/cardboard_box_impact_hard4.wav",
    },
    dirt = {
        "physics/surfaces/sand_impact_bullet1.wav",
        "physics/surfaces/sand_impact_bullet2.wav",
        "physics/surfaces/sand_impact_bullet3.wav",
        "physics/surfaces/sand_impact_bullet4.wav",
    },
}

-- Тип материала (tr.MatType) -> набор звуков
local MAT_TO_SOUND = {
    [MAT_FLESH]       = "flesh",
    [MAT_ALIENFLESH]  = "flesh",
    [MAT_ANTLION]     = "flesh",
    [MAT_BLOODYFLESH] = "flesh",
    [MAT_CONCRETE]    = "concrete",
    [MAT_TILE]        = "concrete",
    [MAT_WOOD]        = "wood",
    [MAT_METAL]       = "metal",
    [MAT_COMPUTER]    = "metal",
    [MAT_VENT]        = "metal",
    [MAT_GRATE]       = "metal",
    [MAT_GLASS]       = "glass",
    [MAT_PLASTIC]     = "plastic",
    [MAT_FOLIAGE]     = "dirt",
    [MAT_DIRT]        = "dirt",
    [MAT_SAND]        = "dirt",
    [MAT_GRASS]       = "dirt",
    [MAT_SNOW]        = "dirt",
    [MAT_SLOSH]       = "dirt",
}

local SOUND_LEVEL = 70
local GRAB_MIN_DIST = 35

SWEP.Slot = 0
SWEP.SlotPos = 0
SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false

SWEP.ViewModel = RUNNER_MODEL
SWEP.UseHands = true
SWEP.ViewModelFOV = 70
SWEP.WorldModel = ""
SWEP.HoldType = "normal"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

if SERVER then
    util.AddNetworkString("WH_Dust")
end

-- ============================================================
--  КЛИЕНТ: иконка, пыль, луч захвата, прицел
-- ============================================================
if CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("weapons/weapon_hands")

    function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
        surface.SetDrawColor(255, 255, 255, alpha)
        surface.SetTexture(self.WepSelectIcon)
        surface.DrawTexturedRect(x + 10, y + 10, wide - 20, (wide - 20) / 2)
    end

    -- wh_dump: список анимаций текущей вьюмодели
    concommand.Add("wh_dump", function()
        local vm = LocalPlayer():GetViewModel()
        if not IsValid(vm) then return print("нет вьюмодели") end
        print("VM model:", vm:GetModel(), "sequences:", vm:GetSequenceCount())
        for i = 0, vm:GetSequenceCount() - 1 do
            print(i, vm:GetSequenceName(i), vm:GetSequenceActivityName(i))
        end
    end)

    -- Пыль от удара (всегда, независимо от материала)
    net.Receive("WH_Dust", function()
        local pos = net.ReadVector()
        local nrm = net.ReadVector()
        local amount = net.ReadUInt(8)

        local em = ParticleEmitter(pos, false)
        if not em then return end

        for i = 1, amount do
            local p = em:Add("particle/particle_smokegrenade", pos + nrm * 2)
            if p then
                p:SetVelocity(nrm * math.Rand(30, 80) + VectorRand() * 30)
                p:SetDieTime(math.Rand(0.6, 1.2))
                p:SetStartAlpha(math.Rand(90, 140))
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(2, 4))
                p:SetEndSize(math.Rand(10, 20))
                p:SetRoll(math.Rand(0, 360))
                p:SetRollDelta(math.Rand(-1, 1))
                local c = math.random(150, 185)
                p:SetColor(c, c - 8, c - 18)
                p:SetAirResistance(150)
                p:SetGravity(Vector(0, 0, -8))
                p:SetCollide(false)
            end
        end

        em:Finish()
    end)

    -- Луч захвата: от точки захвата на предмете до центра экрана
    local matBeam = Material("effects/laser1")
    local matGlow = Material("sprites/light_glow02_add")

    hook.Add("PostDrawTranslucentRenderables", "WH_GrabBeam", function(depth, sky)
        if sky or depth then return end
        if not CVARS.grab_beam or not CVARS.grab_beam:GetBool() then return end

        local width = GV("grab_beamw")
        local breakDist = math.max(GV("grab_break"), 1)

        for _, ply in ipairs(player.GetAll()) do
            if ply:Alive() then
                local wep = ply:GetActiveWeapon()
                if IsValid(wep) and wep:GetClass() == "weapon_hands" and wep.GetGrabEnt then
                    local ent = wep:GetGrabEnt()
                    if IsValid(ent) then
                        local phys = ent:GetPhysicsObjectNum(wep:GetGrabBone())
                        local a
                        if IsValid(phys) then
                            a = phys:LocalToWorld(wep:GetGrabLocal())
                        else
                            a = ent:LocalToWorld(wep:GetGrabLocal())
                        end

                        local b = ply:GetShootPos() + ply:GetAimVector() * wep:GetGrabDist()
                        local len = a:Distance(b)
                        local tension = math.Clamp(len / breakDist, 0, 1)
                        local col = Color(255, 40, 40, 150 + 100 * tension)

                        local t = CurTime() * 0.6
                        render.SetMaterial(matBeam)
                        render.DrawBeam(a, b, width, t, t + len / 64, col)

                        render.SetMaterial(matGlow)
                        render.DrawSprite(a, 12, 12, col)
                        render.DrawSprite(b, 6, 6, col)
                    end
                end
            end
        end
    end)

    -- Маленький прицел: белый - можно схватить, жёлтый - держим
    function SWEP:DrawHUD()
        if not self.GetGrabEnt then return end
        local owner = self:GetOwner()
        if not IsValid(owner) or GV("grab") <= 0 then return end

        local cx, cy = ScrW() / 2, ScrH() / 2

        if IsValid(self:GetGrabEnt()) then
            surface.DrawCircle(cx, cy, 7, 255, 40, 40, 240)
            surface.DrawCircle(cx, cy, 2, 255, 40, 40, 240)
            return
        end

        local start = owner:GetShootPos()
        local tr = util.TraceLine({
            start = start,
            endpos = start + owner:GetAimVector() * GV("grab_range"),
            filter = WHFilter(owner),
            mask = MASK_SHOT,
        })

        if self:CanGrab(tr.Entity) then
            surface.DrawCircle(cx, cy, 5, 255, 255, 255, 170)
        end
    end
end

-- ============================================================
--  ОБЩЕЕ
-- ============================================================
function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "Fists")
    self:NetworkVar("Float", 0, "NextIdle")
    self:NetworkVar("Float", 1, "PunchReset")
    self:NetworkVar("Float", 2, "PendingHit")
    self:NetworkVar("Int", 0, "Punch")
    self:NetworkVar("Int", 1, "PendingIdx")

    -- захват
    self:NetworkVar("Entity", 0, "GrabEnt")
    self:NetworkVar("Vector", 0, "GrabLocal")
    self:NetworkVar("Float", 3, "GrabDist")
    self:NetworkVar("Int", 2, "GrabBone")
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
    if SERVER then
        self:ReleaseGrab(false)
        self.GWasDown = true
        if IsValid(owner) and owner:IsPlayer() then
            owner:DrawViewModel(true)
        end
    end
    self:SetPendingHit(0)
    return true
end

function SWEP:OnRemove()
    local owner = self:GetOwner()
    if SERVER then
        self:ReleaseGrab(false)
        if IsValid(owner) and owner:IsPlayer() then
            owner:DrawViewModel(true)
        end
    end
end

function SWEP:OnDrop()
    self:Remove()
end

function SWEP:ShouldDropOnDie()
    return false
end

function SWEP:Reload()
    if self:GetFists() and (self.NextToggle or 0) < CurTime() then
        self.NextToggle = CurTime() + 0.5
        self:SetFists(false)
        self:ApplyMode()
    end
end

-- ПКМ обрабатывается в GrabThink (удержание), сам по себе ничего не делает
function SWEP:SecondaryAttack()
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    -- ЛКМ во время захвата: бросок в GrabThink при отпускании (клик = слабый, удержание = сильный)
    if self.GetGrabEnt and IsValid(self:GetGrabEnt()) then
        self:SetNextPrimaryFire(CurTime() + 0.05)
        return
    end

    if not self:GetFists() then
        self:SetFists(true)
        self:ApplyMode()
        self:SetNextPrimaryFire(CurTime() + 0.5)
        return
    end

    local now = CurTime()
    if now > self:GetPunchReset() then
        self:SetPunch(1)
    end

    local p = math.Clamp(self:GetPunch(), 1, 3)
    local dur = self:PlayVM(PUNCH_SEQ[p], ACT_VM_HITCENTER)
    if dur <= 0 then dur = 0.6 end

    owner:SetAnimation(PLAYER_ATTACK1)
    owner:ViewPunch(PUNCH_VP[p] * GV("kick"))

    if SERVER then
        owner:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 60, math.random(115, 130), 0.5)
    end

    local nextAt = now + dur * NEXT_FRAC[p]
    self:SetPendingIdx(p)
    self:SetPendingHit(now + dur * HIT_FRAC[p])
    self:SetNextPrimaryFire(nextAt)
    self:SetNextSecondaryFire(nextAt)
    self:SetNextIdle(now + dur)
    self:SetPunchReset(now + dur + GV("combo_reset"))
    self:SetPunch(p % 3 + 1)
end

-- ============================================================
--  УДАР: звук по материалу, пыль всегда
-- ============================================================
function SWEP:PlayHitSound(tr)
    local key = MAT_TO_SOUND[tr.MatType]

    -- попадание по живому существу всегда звучит как плоть
    local ent = tr.Entity
    if IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) then
        key = "flesh"
    end

    local list = HIT_SOUNDS[key or "concrete"] or HIT_SOUNDS.concrete
    sound.Play(list[math.random(#list)], tr.HitPos, SOUND_LEVEL, math.random(95, 108), math.Clamp(GV("volume"), 0, 1))
end

function SWEP:SpawnDust(tr)
    local amount = math.Clamp(math.floor(GV("dust")), 0, 255)
    if amount <= 0 then return end

    net.Start("WH_Dust")
    net.WriteVector(tr.HitPos)
    net.WriteVector(tr.HitNormal)
    net.WriteUInt(amount, 8)
    net.Broadcast()
end

function SWEP:DoHit(idx)
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    local dist = GV("dist")

    owner:LagCompensation(true)

    local start = owner:GetShootPos()
    local dir = owner:GetAimVector()

    local tr = util.TraceLine({
        start = start,
        endpos = start + dir * dist,
        filter = WHFilter(owner),
        mask = MASK_SHOT_HULL,
    })

    if not IsValid(tr.Entity) then
        tr = util.TraceHull({
            start = start,
            endpos = start + dir * dist,
            filter = WHFilter(owner),
            mins = Vector(-10, -10, -8),
            maxs = Vector(10, 10, 8),
            mask = MASK_SHOT_HULL,
        })
    end

    owner:LagCompensation(false)

    if not tr.Hit or CLIENT then return end

    local mult = (idx == 3) and GV("mid_mult") or 1
    local ent = tr.Entity

    -- звук (зависит от материала) и пыль (всегда)
    self:PlayHitSound(tr)
    self:SpawnDust(tr)

    if IsValid(ent) then
        local dmin = math.floor(GV("dmg_min"))
        local dmax = math.floor(GV("dmg_max"))
        if dmin > dmax then dmin, dmax = dmax, dmin end

        local push = GV("push")

        local dmg = DamageInfo()
        dmg:SetDamage(math.random(dmin, dmax) * mult)
        dmg:SetDamageType(DMG_CLUB)
        dmg:SetAttacker(owner)
        dmg:SetInflictor(self)
        dmg:SetDamageForce(dir * push * 0.66 * mult)
        dmg:SetDamagePosition(tr.HitPos)
        ent:DispatchTraceAttack(dmg, tr, dir)

        local phys = ent:GetPhysicsObject()
        if IsValid(phys) and not ent:IsPlayer() and not ent:IsNPC() then
            phys:ApplyForceOffset(dir * push * mult, tr.HitPos)
        end
    end
end

-- ============================================================
--  ЗАХВАТ (ПКМ): инерционный, как в Teardown
--  Точка захвата на предмете тянется к точке перед глазами
--  (центр экрана) пружинным контроллером скорости. Предмет
--  раскачивается, вращается вокруг точки захвата, тяжёлые
--  предметы тянутся медленнее.
-- ============================================================
function SWEP:CanGrab(ent)
    if not IsValid(ent) or ent:IsWorld() then return false end
    if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() or ent:IsVehicle() then return false end
    local me = self:GetOwner()
    if IsValid(me) and (ent:GetNWEntity("WR_Ply") == me or ent == me:GetNWEntity("WR_Rag")) then return false end
    if ent:GetMoveType() ~= MOVETYPE_VPHYSICS then return false end
    if ent:GetNWBool("NoDrag", false) or ent.BlockDrag then return false end
    if IsValid(ent:GetParent()) then return false end

    local phys = ent:GetPhysicsObject()
    if not IsValid(phys) or not phys:IsMotionEnabled() then return false end

    return true
end

function SWEP:TryGrab(owner)
    local start = owner:GetShootPos()
    local aim = owner:GetAimVector()
    local range = GV("grab_range")

    local tr = util.TraceLine({
        start = start,
        endpos = start + aim * range,
        filter = WHFilter(owner),
        mask = MASK_SHOT,
    })

    if not self:CanGrab(tr.Entity) then
        tr = util.TraceHull({
            start = start,
            endpos = start + aim * range,
            filter = WHFilter(owner),
            mins = Vector(-4, -4, -4),
            maxs = Vector(4, 4, 4),
            mask = MASK_SHOT,
        })
        if not self:CanGrab(tr.Entity) then return end
    end

    local ent = tr.Entity
    local bone = tr.PhysicsBone or 0
    local phys = ent:GetPhysicsObjectNum(bone)
    if not IsValid(phys) then
        bone = 0
        phys = ent:GetPhysicsObject()
    end
    if not IsValid(phys) then return end

    self.GPhys = phys
    self.GGrav = phys:IsGravityEnabled()

    self:SetGrabEnt(ent)
    self:SetGrabBone(bone)
    self:SetGrabLocal(phys:WorldToLocal(tr.HitPos))
    self:SetGrabDist(math.max(tr.HitPos:Distance(start), GRAB_MIN_DIST))

    self.GOldCG = ent:GetCollisionGroup()
    ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    ent.WH_Held = true
    phys:Wake()
    ent:SetPhysicsAttacker(owner, 10)

    owner:EmitSound("physics/cardboard/cardboard_box_impact_soft1.wav", 55, 120, 0.5)
end

function SWEP:ReleaseGrab(throw, charge)
    if CLIENT or not self.GetGrabEnt then return end

    local held = self:GetGrabEnt()
    if IsValid(held) then
        held:SetCollisionGroup(self.GOldCG or COLLISION_GROUP_NONE)
        held.WH_Held = nil
    end

    local phys = self.GPhys
    if IsValid(phys) then

        local owner = self:GetOwner()
        if throw and IsValid(owner) then
            local mul = math.Clamp(1 / (1 + phys:GetMass() / math.max(GV("grab_maxmass"), 1)), 0.05, 1)
            phys:AddVelocity(owner:GetAimVector() * GV("grab_throw") * Lerp(math.Clamp(charge or 0, 0, 1), 0.45, 2) * mul)
        end
        phys:Wake()
    end

    self.GPhys = nil
    self.GGrav = nil

    if IsValid(self:GetGrabEnt()) then
        self:SetGrabEnt(NULL)
    end
end

function SWEP:UpdateGrab(owner)
    local ent = self:GetGrabEnt()
    local phys = self.GPhys

    if not IsValid(ent) or not IsValid(phys) or not phys:IsMotionEnabled() then
        return self:ReleaseGrab(false)
    end

    local dt = engine.TickInterval()
    local eye = owner:GetShootPos()
    local target = eye + owner:GetAimVector() * self:GetGrabDist()
    local cur = phys:LocalToWorld(self:GetGrabLocal())
    local err = target - cur

    -- сорвалось: слишком сильно растянули
    if err:Length() > GV("grab_break") then
        return self:ReleaseGrab(false)
    end

    local mass = phys:GetMass()
    local maxMass = math.max(GV("grab_maxmass"), 1)
    local massMul = math.Clamp(1 / (1 + mass / maxMass), 0.02, 1)

    local force = GV("grab_force")
    local speed = GV("grab_speed")

    -- желаемая скорость точки захвата
    local desired = err * force
    if desired:LengthSqr() > speed * speed then
        desired:Normalize()
        desired = desired * speed
    end

    -- плавно подтягиваем скорость к желаемой (инерция)
    local alpha = 1 - math.exp(-force * massMul * dt)
    local vel = phys:GetVelocityAtPoint(cur)
    local impulse = (desired - vel) * alpha * mass

    phys:ApplyForceOffset(impulse, cur)

    -- гашение вращения
    local damp = math.min(1, GV("grab_angdamp") * dt)
    if damp > 0 and CurTime() > (self.GRotUntil or 0) then
        phys:AddAngleVelocity(-phys:GetAngleVelocity() * damp)
    end

    phys:Wake()
end

function SWEP:GrabThink(owner)
    local down = owner:KeyDown(IN_ATTACK2) and owner:Alive() and GV("grab") > 0
    if IsValid(owner:GetNWEntity("WR_Rag")) then down = false end

    local atk = owner:KeyDown(IN_ATTACK)
    if IsValid(self:GetGrabEnt()) and down then
        if atk and not self.GAtkWas then self.GCharge = CurTime() end
        if not atk and self.GCharge then
            local c = (CurTime() - self.GCharge) / math.max(GV("throw_charge"), 0.1)
            self.GCharge = nil
            self.GAtkWas = atk
            self:ReleaseGrab(true, c)
            self.GWasDown = down
            return
        end
    else
        self.GCharge = nil
    end
    self.GAtkWas = atk

    if IsValid(self.GPhys) or IsValid(self:GetGrabEnt()) then
        if not down then
            self:ReleaseGrab(false)
        else
            self:UpdateGrab(owner)
        end
    elseif down and not self.GWasDown then
        self:TryGrab(owner)
    end

    self.GWasDown = down
end

-- ============================================================
--  THINK
-- ============================================================
function SWEP:Think()
    -- защита от старых экземпляров оружия (созданных до обновления файла)
    if not self.GetGrabEnt then
        self:InstallDataTable()
        self:SetupDataTables()
        if not self.GetGrabEnt then return end
    end

    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    if SERVER then
        self:GrabThink(owner)
    end

    if not self:GetFists() then return end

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

local function HeldWep(ply)
    local w = ply:GetActiveWeapon()
    if IsValid(w) and w:GetClass() == "weapon_hands" and w.GetGrabEnt and IsValid(w:GetGrabEnt()) then return w end
end

hook.Add("StartCommand", "WH_GrabWheel", function(ply, cmd)
    local w = HeldWep(ply)
    if not w then return end
    local wh = cmd:GetMouseWheel()
    if wh ~= 0 and SERVER then
        w:SetGrabDist(math.Clamp(w:GetGrabDist() + wh * 15, GRAB_MIN_DIST, GV("grab_range") * 1.5))
    end
    cmd:SetMouseWheel(0)
    cmd:RemoveKey(IN_USE)
end)

if SERVER then
    util.AddNetworkString("WH_Rot")
    net.Receive("WH_Rot", function(_, ply)
        local dx, dy = net.ReadFloat(), net.ReadFloat()
        local w = HeldWep(ply)
        if not (w and IsValid(w.GPhys)) then return end
        local phys = w.GPhys
        local ang = ply:EyeAngles()
        local k = 0.6 * math.Clamp(1 / (1 + phys:GetMass() / math.max(GV("grab_maxmass"), 1)) * 2, 0.2, 1)
        local world = ang:Up() * (-dx * k) + ang:Right() * (dy * k)
        phys:AddAngleVelocity(phys:WorldToLocalVector(world))
        phys:Wake()
        w.GRotUntil = CurTime() + 0.25
    end)
end

if CLIENT then
    -- зажатый E: мышь вращает предмет, а не взгляд
    local sx, sy, nextSend = 0, 0, 0
    hook.Add("InputMouseApply", "WH_GrabRotate", function(cmd, x, y, ang)
        local ply = LocalPlayer()
        local useDown = ply:KeyDown(IN_USE)
        if not useDown then
            local b = input.LookupBinding("+use")
            local code = b and input.GetKeyCode(b)
            useDown = code and code > 0 and input.IsButtonDown(code)
        end
        if not (IsValid(ply) and useDown and HeldWep(ply)) then sx, sy = 0, 0 return end
        sx, sy = sx + x, sy + y
        if CurTime() >= nextSend and (sx ~= 0 or sy ~= 0) then
            nextSend = CurTime() + 0.03
            net.Start("WH_Rot", true)
            net.WriteFloat(sx)
            net.WriteFloat(sy)
            net.SendToServer()
            sx, sy = 0, 0
        end
        cmd:SetViewAngles(ang)
        return true
    end)
end

hook.Add("PlayerUse", "WH_NoUseHeld", function(ply, ent)
    if IsValid(ent) and ent.WH_Held then return false end
end)

if CLIENT then
    hook.Add("PlayerBindPress", "WH_GrabWheel", function(ply, bind)
        if bind ~= "invprev" and bind ~= "invnext" then return end
        local w = ply:GetActiveWeapon()
        if IsValid(w) and w:GetClass() == "weapon_hands" and w.GetGrabEnt and IsValid(w:GetGrabEnt()) then return true end
    end)
end
