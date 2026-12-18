if SERVER then AddCSLuaFile() end

WR = WR or {}
local WR = WR

local K = {
	HANDL = 1, HANDR = 2, GRABL = 4, GRABR = 8,
	ROLLL = 16, ROLLR = 32, PULL = 64, PUSH = 128,
	WEPL = 256, TENSE = 512, LEGS = 1024, USE = 2048, FLIP = 4096,
}
WR.K = K

WR.Binds = {
	{ id = "toggle", label = "Рэгдолл вкл/выкл", def = KEY_G },
	{ id = "tense", bit = K.TENSE, label = "Напрячь тело (торс следует за мышью)", def = KEY_E },
	{ id = "use", bit = K.USE, label = "Использовать объект (дверь, кнопка, оружие, машина)", def = KEY_X },
	{ id = "legs", bit = K.LEGS, label = "Ноги", def = KEY_LCONTROL },
	{ id = "flip", bit = K.FLIP, label = "Перевернуться (со спины на живот и обратно)", def = KEY_SPACE },
	{ id = "handl", bit = K.HANDL, label = "Левая рука: поднять", def = MOUSE_LEFT },
	{ id = "handr", bit = K.HANDR, label = "Правая рука: поднять", def = MOUSE_RIGHT },
	{ id = "grabl", bit = K.GRABL, label = "Левая рука: хват", def = KEY_LSHIFT },
	{ id = "grabr", bit = K.GRABR, label = "Правая рука: хват", def = KEY_LALT },
	{ id = "rolll", bit = K.ROLLL, label = "Крутиться влево", def = KEY_A },
	{ id = "rollr", bit = K.ROLLR, label = "Крутиться вправо", def = KEY_D },
	{ id = "pull", bit = K.PULL, label = "Тянуть к рукам", def = KEY_W },
	{ id = "push", bit = K.PUSH, label = "Отталкиваться от рук", def = KEY_S },
	{ id = "fire1", label = "Выстрел / удар (основной)", def = MOUSE_5, weapon = true },
	{ id = "fire2", label = "Альтернативный огонь / удар", def = MOUSE_4, weapon = true },
	{ id = "reload", label = "Перезарядка", def = KEY_R, weapon = true },
}

WR.Settings = {
	{ name = "wr_enabled", kind = "bool", def = "1", min = 0, max = 1, label = "Рагдол разрешён" },

	-- урон (из новой версии)
	{ name = "wr_fall_damage", kind = "bool", def = "1", min = 0, max = 1, label = "Урон от ударов о мир / падения в рагдоле" },
	{ name = "wr_fall_dmg_scale", kind = "num", def = "1", min = 0, max = 5, dec = 2, label = "Множитель урона от падения" },
	{ name = "wr_fall_dmg_minspeed", kind = "num", def = "580", min = 100, max = 1500, dec = 0, label = "Безопасная скорость удара" },
	{ name = "wr_fatal_speed", kind = "num", def = "1024", min = 600, max = 3000, dec = 0, label = "Смертельная скорость удара о твёрдое (стекло и мягкое не убивают)" },
	{ name = "wr_fatal_height", kind = "num", def = "1000", min = 0, max = 5000, dec = 0, label = "Смертельная высота падения на твёрдое, юнитов (0 = выкл)" },
	{ name = "wr_fall_debug", kind = "bool", def = "0", min = 0, max = 1, label = "Писать в консоль скорость, высоту и поверхность удара" },
	{ name = "wr_damage_mult", kind = "num", def = "1", min = 0, max = 5, dec = 2, label = "Множитель получаемого урона в рагдоле" },
	{ name = "wr_bone_damage", kind = "bool", def = "1", min = 0, max = 1, label = "Урон зависит от части тела (голова больнее ног)" },
	{ name = "wr_bone_head", kind = "num", def = "2.5", min = 0, max = 10, dec = 2, label = "Урон по голове (множитель)" },
	{ name = "wr_bone_arm", kind = "num", def = "0.6", min = 0, max = 10, dec = 2, label = "Урон по рукам (множитель)" },
	{ name = "wr_bone_leg", kind = "num", def = "0.5", min = 0, max = 10, dec = 2, label = "Урон по ногам (множитель)" },

	{ name = "wr_autofall", kind = "bool", def = "1", min = 0, max = 1, label = "Падая в воздухе, становиться рагдолом" },
	{ name = "wr_autofall_speed", kind = "num", def = "500", min = 200, max = 2000, dec = 0, label = "Скорость падения вниз для авто-рагдола" },
	{ name = "wr_autofall_dist", kind = "num", def = "100", min = 0, max = 2000, dec = 0, label = "Мин. высота падения для авто-рагдола (удар/толчок вниз не считается)" },
	{ name = "wr_auto_getup", kind = "num", def = "0", min = 0, max = 30, dec = 1, label = "Авто-вставание после авто-рагдола, сек (0 = вручную)" },
	{ name = "wr_hit_ragdoll", kind = "bool", def = "0", min = 0, max = 1, label = "Рагдол от сильного удара" },
	{ name = "wr_hit_ragdoll_dmg", kind = "num", def = "25", min = 1, max = 200, dec = 0, label = "Минимальный урон для рагдола от удара" },
	{ name = "wr_getup_maxspeed", kind = "num", def = "200", min = 0, max = 1000, dec = 0, label = "Макс. скорость тела для вставания" },

	{ name = "wr_allow_weapons", kind = "bool", def = "1", min = 0, max = 1, label = "Оружие в руках рагдола" },
	{ name = "wr_muzzle_aim", kind = "bool", def = "1", min = 0, max = 1, label = "Пули летят в точку прицела (иначе строго по стволу)" },

	-- руки / движение (из старой версии)
	{ name = "wr_arm_force", kind = "num", def = "100", min = 100, max = 5000, dec = 0, label = "Сила рук" },
	{ name = "wr_elbow_l", kind = "num", def = "-45", min = -180, max = 180, dec = 0, label = "Поворот левого локтя (градусы)" },
	{ name = "wr_elbow_r", kind = "num", def = "-110", min = -180, max = 180, dec = 0, label = "Поворот правого локтя (в эталоне -90, меньше = выше и правее)" },
	{ name = "wr_screen_hands", kind = "bool", def = "1", min = 0, max = 1, label = "Руки по сторонам экрана (на спине лево/право не путаются)" },
	{ name = "wr_roll_power", kind = "num", def = "1", min = 0, max = 5, dec = 2, label = "Сила разворота (A/D)" },
	{ name = "wr_grip_force", kind = "num", def = "100000", min = 0, max = 2000000, dec = 0, label = "Сила сжатия рук (0 = не разжимаются)" },
	{ name = "wr_grip_break", kind = "bool", def = "1", min = 0, max = 1, label = "Руки отцепляются при усилии извне (выкл = хват не срывается ни при каких толчках и взрывах)" },
	{ name = "wr_pull_force", kind = "num", def = "0.65", min = 0, max = 5, dec = 2, label = "Сила тяги к рукам (W)" },
	{ name = "wr_push_force", kind = "num", def = "0.65", min = 0, max = 5, dec = 2, label = "Сила отталкивания от рук (S)" },
	{ name = "wr_swim_power", kind = "num", def = "0", min = 0, max = 1, dec = 2, label = "Сила плавания в рагдоле" },

	{ name = "wr_hull_width", kind = "num", def = "16", min = 4, max = 20, dec = 0, label = "Ширина коллайдера игрока вне рагдола, по умолчанию: 16" },
	{ name = "wr_hull_height", kind = "num", def = "72", min = 16, max = 100, dec = 0, label = "Высота коллайдера игрока вне рагдола, по умолчанию: 72" },
	{ name = "wr_eye_down", kind = "num", def = "0", min = -5, max = 10, dec = 1, label = "Смещение камеры вниз (относительно глаз головы)" },
	{ name = "wr_flashlight_fov", kind = "num", def = "100", min = 10, max = 170, dec = 0, label = "FOV фонарика в рэгдолле (по умолчанию: 100)" },
	{ name = "wr_cam_fwd", kind = "num", def = "0", min = -5, max = 20, dec = 1, label = "Смещение камеры вперёд от глаз головы (0 = ровно в глазах)" },

	{ name = "wyldi_hands_autogive", kind = "bool", def = "1", min = 0, max = 1, group = "hands", label = "Выдавать руки при спавне" },
	{ name = "wyldi_hands_autoselect", kind = "bool", def = "1", min = 0, max = 1, group = "hands", label = "Автоматически брать руки в руки" },

	{ name = "wr_freecam", kind = "bool", def = "1", label = "Камера без ограничений по осям (в рагдоле)", client = true },
	{ name = "wr_wep_left", kind = "bool", def = "0", label = "Оружие в левой руке", client = true },
	{ name = "wr_hide_head", kind = "bool", def = "1", label = "Скрывать свою голову (только у тебя на экране)", client = true },
	{ name = "wr_death_pov", kind = "bool", def = "1", label = "Смерть от первого лица (камера остаётся в голове рагдола)", client = true },
	{ name = "wr_back_hint", kind = "bool", def = "1", label = "Показывать, лежишь ли ты на спине / животе", client = true },
	{ name = "wr_hud", kind = "bool", def = "1", label = "Кружки рук на экране", client = true, hud = true },
	{ name = "wr_hud_x", kind = "num", def = "0.5", min = 0, max = 1, dec = 3, client = true, hidden = true },
	{ name = "wr_hud_y", kind = "num", def = "0.58", min = 0, max = 1, dec = 3, client = true, hidden = true },
	{ name = "wr_hud_gap", kind = "num", def = "60", min = 20, max = 600, dec = 0, label = "Расстояние между кружками", client = true, hud = true },
	{ name = "wr_hud_size", kind = "num", def = "18", min = 8, max = 60, dec = 0, label = "Размер кружков", client = true, hud = true },
}

for _, s in ipairs(WR.Settings) do s.server = not s.client end

local CV = {}
WR.CV = CV

for _, s in ipairs(WR.Settings) do
	if s.server then
		CV[s.name] = CreateConVar(s.name, s.def, bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED))
	elseif CLIENT then
		CV[s.name] = CreateClientConVar(s.name, s.def, true, false)
	end
end

if CLIENT then
	for _, b in ipairs(WR.Binds) do
		CV["bind_" .. b.id] = CreateClientConVar("wr_bind_" .. b.id, tostring(b.def), true, false)
	end
	-- один раз переносим старое значение по умолчанию (средняя кнопка) на Mouse5
	if cookie.GetNumber("wr_fire_m5", 0) == 0 then
		if CV.bind_fire1:GetInt() == MOUSE_MIDDLE then CV.bind_fire1:SetString(tostring(MOUSE_5)) end
		cookie.Set("wr_fire_m5", "1")
	end
end

if SERVER then
	-- раньше ширина задавалась целиком (32), теперь это половина (16)
	if CV.wr_hull_width:GetFloat() > 20 then CV.wr_hull_width:SetString("16") end
end

-- свободный угол камеры (pitch за пределами 90) -> обычный угол движка
function WR.EngineAng(a)
	local p, y = math.NormalizeAngle(a.p), a.y
	if p > 90 then p, y = 180 - p, y + 180
	elseif p < -90 then p, y = -180 - p, y + 180 end
	return Angle(math.Clamp(p, -89, 89), math.NormalizeAngle(y), 0)
end

function WR.ViewAng(ply)
	local v = ply.WR_View
	if v then return Angle(v.p, v.y, v.r) end
	return ply:EyeAngles()
end

local BONES = {
	[0] = "ValveBiped.Bip01_Pelvis",
	[1] = "ValveBiped.Bip01_Spine2",
	[2] = "ValveBiped.Bip01_R_UpperArm",
	[3] = "ValveBiped.Bip01_L_UpperArm",
	[4] = "ValveBiped.Bip01_L_Forearm",
	[5] = "ValveBiped.Bip01_L_Hand",
	[6] = "ValveBiped.Bip01_R_Forearm",
	[7] = "ValveBiped.Bip01_R_Hand",
	[8] = "ValveBiped.Bip01_R_Thigh",
	[9] = "ValveBiped.Bip01_R_Calf",
	[10] = "ValveBiped.Bip01_Head1",
	[11] = "ValveBiped.Bip01_L_Thigh",
	[12] = "ValveBiped.Bip01_L_Calf",
	[13] = "ValveBiped.Bip01_L_Foot",
	[14] = "ValveBiped.Bip01_R_Foot",
}

local pcache = {}
function WR.PhysNum(rag, i)
	local m = rag:GetModel()
	local c = pcache[m]
	if not c then c = {} pcache[m] = c end
	local v = c[i]
	if v == nil then
		local b = rag:LookupBone(BONES[i])
		v = b and rag:TranslateBoneToPhysBone(b) or 0
		if v < 0 then v = 0 end
		c[i] = v
	end
	return v
end
local PhysNum = WR.PhysNum

-- куда смотрит грудь и куда направлен позвоночник (голова) у торса рагдола
function WR.TorsoDirs(rag)
	local a
	if SERVER then
		local ph = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
		if IsValid(ph) then a = ph:GetAngles() end
	else
		local b = rag:LookupBone(BONES[1])
		local m = b and rag:GetBoneMatrix(b)
		if m then a = m:GetAngles() end
	end
	if a then return -a:Right(), a:Forward() end
end

function WR.RollRate()
	return CV.wr_roll_power:GetFloat() * 70
end

function WR.GetRag(ply)
	if not IsValid(ply) then return end
	local r = ply:GetNWEntity("WR_Rag")
	if IsValid(r) then return r end
end

-- рагдол, из глаз которого смотрим после смерти
function WR.GetDeathRag(ply)
	if not IsValid(ply) then return end
	local r = ply:GetNWEntity("WR_DeathRag")
	if IsValid(r) then return r end
	if CLIENT then
		r = ply:GetRagdollEntity()
		if IsValid(r) then return r end
	end
end

function WR.Key(ply, b)
	return bit.band(ply.WR_Keys or 0, b) ~= 0
end

-- ═════════════════ КАМЕРА = ГОЛОВА ═════════════════
local function HeadTransform(rag)
	local hb = rag:LookupBone(BONES[10])
	if CLIENT and hb and rag.WR_SBF ~= FrameNumber() then
		rag.WR_SBF = FrameNumber()
		rag:SetupBones()
	end
	local hp, ha
	if hb then hp, ha = rag:GetBonePosition(hb) end
	if not hp or not ha then
		local ph = rag:GetPhysicsObjectNum(PhysNum(rag, 10))
		if IsValid(ph) then hp, ha = ph:GetPos(), ph:GetAngles() end
	end
	return hp, ha
end

local function ClipEye(from, eye)
	if from:DistToSqr(eye) < 0.01 then return eye end
	local tr = util.TraceLine({ start = from, endpos = eye, mask = MASK_SOLID_BRUSHONLY })
	if tr.Hit and not tr.StartSolid then return tr.HitPos + tr.HitNormal * 0.5 end
	return eye
end

function WR.EyePos(rag)
	if not IsValid(rag) then return end
	local hp, ha = HeadTransform(rag)
	if not hp then return end
	if not rag.WR_ELP then
		local ai = rag:LookupAttachment("eyes")
		if ai <= 0 then
			rag.WR_ELP, rag.WR_ELA = Vector(0, 0, 0), Angle(0, 0, 0)
		else
			local att = rag:GetAttachment(ai)
			if not att or att.Pos:DistToSqr(hp) > 900 then return hp, ha end
			rag.WR_ELP, rag.WR_ELA = WorldToLocal(att.Pos, att.Ang, hp, ha)
		end
	end
	local ep, ea = LocalToWorld(rag.WR_ELP, rag.WR_ELA, hp, ha)
	local eye = ep + ea:Forward() * CV.wr_cam_fwd:GetFloat() - ea:Up() * CV.wr_eye_down:GetFloat()
	return ClipEye(hp, eye), ea
end

function WR.ApplyHull(ply)
	local w = math.Clamp(CV.wr_hull_width:GetFloat(), 4, 20)
	local h = math.Clamp(CV.wr_hull_height:GetFloat(), 16, 100)
	ply:SetHull(Vector(-w, -w, 0), Vector(w, w, h))
	ply:SetHullDuck(Vector(-w, -w, 0), Vector(w, w, h * 0.5))
	ply:SetViewOffset(Vector(0, 0, h - 8))
	ply:SetViewOffsetDucked(Vector(0, 0, h * 0.5 - 8))
	ply.WR_HK = CV.wr_hull_width:GetFloat() .. "_" .. CV.wr_hull_height:GetFloat()
end

hook.Add("Think", "WR_Hull", function()
	local key = CV.wr_hull_width:GetFloat() .. "_" .. CV.wr_hull_height:GetFloat()
	local custom = key ~= "16_72"
	for _, ply in ipairs(player.GetAll()) do
		if ply:Alive() and not WR.GetRag(ply) and ply.WR_HK ~= key then
			if custom or ply.WR_HK then WR.ApplyHull(ply) end
			ply.WR_HK = key
		end
	end
end)

hook.Add("Initialize", "WR_Props", function()
	if not (properties and properties.Add) then return end
	properties.Add("wr_toggle", {
		MenuLabel = "Рэгдолл вкл/выкл",
		Order = 1999,
		MenuIcon = "icon16/user_go.png",
		Filter = function(self, ent, ply)
			return IsValid(ent) and ent:IsPlayer() and ent:Alive() and (ent == ply or ply:IsAdmin())
		end,
		Action = function(self, ent)
			self:MsgStart()
			net.WriteEntity(ent)
			self:MsgEnd()
		end,
		Receive = function(self, len, ply)
			local ent = net.ReadEntity()
			if not IsValid(ent) or not ent:IsPlayer() then return end
			if ent ~= ply and not ply:IsAdmin() then return end
			WR.Toggle(ent, ent ~= ply)
		end,
	})
end)

if SERVER then

util.AddNetworkString("WR_Keys")
util.AddNetworkString("WR_Set")
util.AddNetworkString("WR_View")

net.Receive("WR_View", function(_, ply)
	local p, y, r = net.ReadFloat(), net.ReadFloat(), net.ReadFloat()
	local free = net.ReadBool()
	if not IsValid(ply.WR_Rag) then return end
	if not (p >= -180 and p <= 180 and y >= -180 and y <= 180 and r >= -180 and r <= 180) then return end
	ply.WR_View = Angle(p, y, r)
	ply.WR_Free = free
end)

net.Receive("WR_Keys", function(_, ply)
	ply.WR_Keys = net.ReadUInt(16)
end)

net.Receive("WR_Set", function(_, ply)
	if not ply:IsAdmin() then return end
	local name, val = net.ReadString(), net.ReadString()
	for _, s in ipairs(WR.Settings) do
		if s.server and s.name == name then
			CV[name]:SetString(val)
			return
		end
	end
end)

local IDEAL_MASS = {
	["ValveBiped.Bip01_Pelvis"] = 12.8,
	["ValveBiped.Bip01_Spine1"] = 24.4,
	["ValveBiped.Bip01_Spine2"] = 24.4,
	["ValveBiped.Bip01_Head1"] = 2.2,
	["ValveBiped.Bip01_R_UpperArm"] = 3.5,
	["ValveBiped.Bip01_L_UpperArm"] = 3.4,
	["ValveBiped.Bip01_R_Forearm"] = 1.8,
	["ValveBiped.Bip01_L_Forearm"] = 1.8,
	["ValveBiped.Bip01_R_Hand"] = 1.0,
	["ValveBiped.Bip01_L_Hand"] = 1.0,
	["ValveBiped.Bip01_R_Thigh"] = 10.2,
	["ValveBiped.Bip01_L_Thigh"] = 10.2,
	["ValveBiped.Bip01_R_Calf"] = 5.0,
	["ValveBiped.Bip01_L_Calf"] = 5.0,
	["ValveBiped.Bip01_R_Foot"] = 2.4,
	["ValveBiped.Bip01_L_Foot"] = 2.4,
}

local CAMERA_WEPS = { weapon_physgun = true, gmod_tool = true, weapon_physcannon = true, gmod_camera = true }

local SKIP_USE = {
	prop_physics = true, prop_physics_multiplayer = true, prop_physics_override = true,
	prop_ragdoll = true, func_physbox = true,
}

local sp = {}

-- ───────────────── урон по частям тела ─────────────────
local BONE_GROUP = {
	[2] = "arm", [3] = "arm", [4] = "arm", [5] = "arm", [6] = "arm", [7] = "arm",
	[8] = "leg", [9] = "leg", [11] = "leg", [12] = "leg", [13] = "leg", [14] = "leg",
	[10] = "head",
}

local gcache = {}
local function PhysGroups(rag)
	local m = rag:GetModel()
	local g = gcache[m]
	if g then return g end
	g = {}
	for n, grp in pairs(BONE_GROUP) do
		if rag:LookupBone(BONES[n]) then g[PhysNum(rag, n)] = grp end
	end
	g[PhysNum(rag, 0)] = nil
	g[PhysNum(rag, 1)] = nil
	gcache[m] = g
	return g
end

function WR.BoneMult(rag, idx)
	if not CV.wr_bone_damage:GetBool() or not idx then return 1 end
	local grp = PhysGroups(rag)[idx]
	if grp == "head" then return CV.wr_bone_head:GetFloat() end
	if grp == "arm" then return CV.wr_bone_arm:GetFloat() end
	if grp == "leg" then return CV.wr_bone_leg:GetFloat() end
	return 1
end

local function NearestPhys(rag, pos)
	local best, bd
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local ph = rag:GetPhysicsObjectNum(i)
		if IsValid(ph) then
			local d = ph:LocalToWorld(ph:GetMassCenter()):DistToSqr(pos)
			if not bd or d < bd then best, bd = i, d end
		end
	end
	return best
end

local POINT_DMG = bit.bor(DMG_BULLET, DMG_BUCKSHOT, DMG_SLASH, DMG_CLUB, DMG_CRUSH, DMG_SNIPER)

-- ───────────────── внешний вид рагдола: скин, бодигруппы, PlayerColor ─────────────────
local function PlayerCol(ply)
	local c = ply:GetPlayerColor()
	if not c or (c.x == 1 and c.y == 1 and c.z == 1) then
		local s = ply:GetInfo("cl_playercolor")
		if s and s ~= "" then
			local v = Vector(s)
			if v and (v.x ~= 0 or v.y ~= 0 or v.z ~= 0) then c = v end
		end
	end
	return c or Vector(1, 1, 1)
end

local function CopyLook(ply, rag)
	if not (IsValid(ply) and IsValid(rag)) then return end
	local skin = ply:GetSkin()
	rag:SetSkin(skin)
	local bg = {}
	for _, g in ipairs(ply:GetBodyGroups()) do
		local v = ply:GetBodygroup(g.id)
		rag:SetBodygroup(g.id, v)
		bg[#bg + 1] = g.id .. ":" .. v
	end
	-- клиент перепроверяет эти значения сам (на случай, если сетевое состояние не дошло)
	rag:SetNWInt("WR_SK", skin)
	rag:SetNWString("WR_BG", table.concat(bg, ";"))
	rag:SetNWVector("WR_PC", PlayerCol(ply))

	local m = ply:GetMaterial()
	if m and m ~= "" then rag:SetMaterial(m) end
	for i = 0, 31 do
		local sm = ply:GetSubMaterial(i)
		if sm and sm ~= "" then rag:SetSubMaterial(i, sm) end
	end
end

local function Shadow(rag, idx, ss, ang, maxang, maxangdamp, pos, maxspeed, maxspeeddamp)
	local phys = rag:GetPhysicsObjectNum(PhysNum(rag, idx))
	if not IsValid(phys) then return end
	sp.secondstoarrive = ss
	sp.angle = ang
	sp.maxangular = maxang
	sp.maxangulardamp = maxangdamp
	sp.pos = pos
	sp.maxspeed = maxspeed
	sp.maxspeeddamp = maxspeeddamp
	sp.dampfactor = 0.9
	phys:Wake()
	phys:ComputeShadowControl(sp)
end

local function Fingers(rag, left, curl)
	local p = left and "L" or "R"
	for i = 1, 4 do
		local b = rag:LookupBone("ValveBiped.Bip01_" .. p .. "_Finger" .. i .. "1")
		if b then rag:ManipulateBoneAngles(b, Angle(0, curl and -45 or 0, 0)) end
	end
end

local function DropGrips(rag)
	if IsValid(rag.WR_ConsL) then rag.WR_ConsL:Remove() end
	if IsValid(rag.WR_ConsR) then rag.WR_ConsR:Remove() end
end

local function WepModel(wep)
	local m = wep.GetWeaponWorldModel and wep:GetWeaponWorldModel() or ""
	if m == "" then m = wep.WorldModel or "" end
	if m == "" then m = wep:GetModel() or "" end
	if m ~= "" and util.IsValidModel(m) then return m end
end

WR.WepInfo = WR.WepInfo or {}
local function GetWepInfo(model)
	local i = WR.WepInfo[model]
	if i then return i end
	local e = ents.Create("prop_dynamic")
	if not IsValid(e) then return end
	e:SetModel(model)
	e:SetPos(vector_origin)
	e:SetAngles(angle_zero)
	e:Spawn()
	local id = e:LookupAttachment("muzzle")
	if id <= 0 then id = e:LookupAttachment("muzzle_flash") end
	if id <= 0 then id = e:LookupAttachment("1") end
	local att = id > 0 and e:GetAttachment(id)
	i = {}
	if att then
		i.mpos, i.mang = att.Pos, att.Ang
	else
		local mins, maxs = e:GetModelBounds()
		i.mpos, i.mang = Vector(maxs.x, 0, (mins.z + maxs.z) * 0.5), Angle(0, 0, 0)
	end
	e:Remove()
	WR.WepInfo[model] = i
	return i
end

function WR.GetMuzzle(rag)
	local info, pp, pa = rag.WR_Info, rag.WR_PPos, rag.WR_PAng
	if info and pp then
		local p, a = LocalToWorld(info.mpos, info.mang, pp, pa)
		return p, a:Forward()
	end
	local hand = rag:GetPhysicsObjectNum(PhysNum(rag, rag.WR_WepLeft and 5 or 7))
	if IsValid(hand) then
		local f = hand:GetAngles():Forward()
		return hand:GetPos() + f * 8, f
	end
	return rag:GetPos(), rag:GetForward()
end

local function SyncWeapon(ply, rag)
	rag.WR_WepLeft = WR.Key(ply, K.WEPL)
	local wep = ply:GetActiveWeapon()
	local want = (IsValid(wep) and wep:GetClass() ~= "weapon_hands" and CV.wr_allow_weapons:GetBool()) and wep or nil
	if want == rag.WR_WepSrc then return end
	rag.WR_WepSrc = want
	rag.WR_Info = nil
	if IsValid(rag.WR_Prop) then rag.WR_Prop:Remove() end
	rag.WR_Prop = nil
	if not want then return end
	local model = WepModel(want)
	if not model then return end
	rag.WR_Info = GetWepInfo(model)
	if not rag.WR_Info then return end
	local p = ents.Create("prop_dynamic")
	if not IsValid(p) then return end
	p:SetModel(model)
	p:SetPos(rag:GetPos())
	p:Spawn()
	p:SetSolid(SOLID_NONE)
	p:DrawShadow(false)
	rag.WR_Prop = p
end

local function UpdateWeapon(ply, rag, aiming)
	local prop = rag.WR_Prop
	if not IsValid(prop) then return end
	local hand = rag:GetPhysicsObjectNum(PhysNum(rag, rag.WR_WepLeft and 5 or 7))
	if not IsValid(hand) then return end
	local ang = aiming and WR.ViewAng(ply) or hand:GetAngles():Forward():Angle()
	if rag.WR_PAng then
		-- через векторы, чтобы ствол не крутило при взгляде за вертикаль
		local t = math.min(FrameTime() * 15, 1)
		local f = LerpVector(t, rag.WR_PAng:Forward(), ang:Forward())
		local u = LerpVector(t, rag.WR_PAng:Up(), ang:Up())
		if f:LengthSqr() > 0.01 and u:LengthSqr() > 0.01 then
			ang = f:GetNormalized():AngleEx(u:GetNormalized())
		end
	end
	local pos = hand:GetPos() + ang:Forward() * 4
	rag.WR_PPos, rag.WR_PAng = pos, ang
	prop:SetPos(pos)
	prop:SetAngles(ang)
end

-- Игрок на сервере ВСЕГДА стоит в глазу головы рагдола (мгновенно),
-- чтобы позиция, звук, PVS и выстрелы совпадали с камерой.
local function PlacePlayer(ply, rag)
	local vo = ply:GetViewOffset()
	local pos
	local wep = rag.WR_WepSrc
	if (rag.WR_FireUntil or 0) > CurTime() and rag.WR_Info and IsValid(wep) and not CAMERA_WEPS[wep:GetClass()] then
		local m = WR.GetMuzzle(rag)
		if m then pos = m - vo end
	end
	if not pos then
		local eye = WR.EyePos(rag)
		if eye then pos = eye - vo end
	end
	if not pos then return end
	rag.WR_JustPlaced = nil
	ply:SetPos(pos)
end
WR.PlacePlayer = PlacePlayer

-- поворот вектора вокруг оси без эйлеровых углов, чтобы кисти не выворачивало
local function RotVec(v, axis, deg)
	local rad = math.rad(deg)
	local c, sn = math.cos(rad), math.sin(rad)
	return v * c + axis:Cross(v) * sn + axis * (axis:Dot(v) * (1 - c))
end

local ARMS = {
	L = { up = 3, fore = 4, hand = 5, cv = "wr_elbow_l" },
	R = { up = 2, fore = 6, hand = 7, cv = "wr_elbow_r" },
}

local function ArmGravity(rag, S, reaching)
	for _, n in ipairs({ S.up, S.fore, S.hand }) do
		local p = rag:GetPhysicsObjectNum(PhysNum(rag, n))
		if IsValid(p) then p:EnableGravity(not reaching) end
	end
end

local function FindSurface(rag, ply, from, d1, d2)
	local best
	for _, d in ipairs({ d1, d2, Vector(0, 0, -1) }) do
		local tr = util.TraceLine({ start = from, endpos = from + d * 30, filter = { rag, ply, rag.WR_Prop }, mask = MASK_SOLID })
		if tr.Hit and not tr.HitSky and (not best or tr.Fraction < best.Fraction) then best = tr end
	end
	return best
end

local function PalmAngle(normal, fwd, up)
	local right = -normal
	local f = fwd - right * fwd:Dot(right)
	if f:LengthSqr() < 0.05 then f = up - right * up:Dot(right) end
	f:Normalize()
	return f:AngleEx(right:Cross(f))
end

local function Reach(ply, rag, S, angles, holding, duck, velAdd)
	local hand = rag:GetPhysicsObjectNum(PhysNum(rag, S.hand))
	if not IsValid(hand) then return end
	local arm = CV.wr_arm_force:GetFloat() * 5 * (rag.WR_MassK or 1)
	local armD = arm * 0.75
	local f1 = angles:Forward()
	local up0 = angles:Up()
	local u1 = RotVec(up0, f1, CV[S.cv]:GetFloat())
	local armAng = f1:AngleEx(u1)
	Shadow(rag, S.up, 0.002, armAng, arm * 1.5, armD * 1.5)
	Shadow(rag, S.fore, 0.002, armAng, arm * 1.5, armD * 1.5)
	local f2 = f1
	local u2 = RotVec(u1, f1, 135)
	if not holding then f2 = RotVec(f2, u2, 20) end
	if duck then
		local r2 = f2:Cross(u2)
		f2 = RotVec(f2, r2, 35)
		u2 = RotVec(u2, r2, 35)
	end
	local handAng = f2:AngleEx(u2)
	local hpos = hand:GetPos()
	local target = hpos + f2 * 15 + velAdd
	local sh = rag:GetPhysicsObjectNum(PhysNum(rag, S.up))
	if IsValid(sh) and (hpos - sh:GetPos()):Dot(f1) < 6 then
		target = sh:GetPos() + f1 * 22 + velAdd
	end
	if not holding then
		local tr = FindSurface(rag, ply, hpos, f2, f1)
		if tr then handAng = PalmAngle(tr.HitNormal, f2, up0) end
	end
	Shadow(rag, S.hand, 0.001, handAng, arm * 3, arm * 3.6, target, math.min(500, 6 / engine.TickInterval()), 50)
end

-- E: торс и голова за камерой. Без E за камерой идёт только голова
local function TorsoHead(rag, angles, tense, duck, rifle, soft)
	-- в узком месте мышцы слабеют, иначе голова упирается в стену и клинит всё тело
	local k = soft and 0.5 or 1
	local mk = rag.WR_MassK or 1
	if tense then
		local a = Angle(angles.p, angles.y, angles.r)
		if rifle then a:RotateAroundAxis(a:Up(), 30) end
		if duck then a:RotateAroundAxis(a:Right(), 30) end
		a:RotateAroundAxis(a:Forward(), 90)
		a:RotateAroundAxis(a:Up(), 90)
		a:RotateAroundAxis(a:Forward(), rifle and 120 or 180)
		Shadow(rag, 1, 0.1, a, 80 * k * mk, 20 * k * mk)
	end
	local h = Angle(angles.p, angles.y, angles.r)
	if tense and duck then h:RotateAroundAxis(h:Right(), -90) end
	h:RotateAroundAxis(h:Forward(), 90)
	h:RotateAroundAxis(h:Up(), 90)
	Shadow(rag, 10, 0.1, h, 100 * k * mk, 60 * k * mk)
end

local HEADBOX = Vector(4, 4, 4)
local function IsTight(ply, rag)
	local p = rag:GetPhysicsObjectNum(PhysNum(rag, 10))
	if not IsValid(p) then return false end
	local pos = p:GetPos()
	local t = util.TraceHull({
		start = pos, endpos = pos, mins = -HEADBOX, maxs = HEADBOX,
		filter = { rag, ply, rag.WR_Prop }, mask = MASK_SOLID_BRUSHONLY,
	})
	return t.StartSolid
end

local function Legs(rag, angles2, la, ra)
	local a = Angle(angles2.p, angles2.y, angles2.r)
	a:RotateAroundAxis(a:Forward(), -90)
	if ra then a:RotateAroundAxis(a:Up(), 30) end
	a:RotateAroundAxis(a:Right(), -15)
	Shadow(rag, 8, 0.001, a, 120, 30)
	if ra then a:RotateAroundAxis(a:Up(), -30) end
	if la then a:RotateAroundAxis(a:Up(), 30) end
	a:RotateAroundAxis(a:Right(), 30)
	Shadow(rag, 11, 0.001, a, 120, 30)
	if la then a:RotateAroundAxis(a:Up(), -30) end
	if not ra then a:RotateAroundAxis(a:Up(), 90) end
	Shadow(rag, 9, 0.001, a, 120, 30)
	if not ra then a:RotateAroundAxis(a:Up(), -90) end
	if not la then a:RotateAroundAxis(a:Up(), 90) end
	Shadow(rag, 12, 0.001, a, 120, 30)
end

-- беспорядочные движения конечностей в быстром полёте
local function Flail(rag)
	local v = rag:GetVelocity():Length()
	if v <= 350 then return end
	local mul = (v - 350) / 750
	local damp, spd, rnd = 500 * mul, 950 * mul, 360 * mul
	for _, n in ipairs({ 2, 3, 4, 5, 6, 7, 8, 9, 11, 12 }) do
		Shadow(rag, n, 0.001, AngleRand(-rnd, rnd), (n >= 4 and n <= 7) and spd * 2 or spd, damp)
	end
end

local RIFLE_HOLD = { ar2 = true, smg = true, shotgun = true, crossbow = true, rpg = true, physgun = true }

local function GripFingers(rag, side)
	if rag.WR_GripSide == side then return end
	local function set(p, ang)
		for i = 2, 4 do
			local b = rag:LookupBone("ValveBiped.Bip01_" .. p .. "_Finger" .. i .. "1")
			if b then rag:ManipulateBoneAngles(b, ang) end
		end
	end
	if rag.WR_GripSide then set(rag.WR_GripSide, angle_zero) end
	rag.WR_GripSide = side
	if side then set(side, Angle(0, -90, 0)) end
end

local USEHULL = Vector(6, 6, 6)

local function UseEnt(ply, ent)
	if not IsValid(ent) then return end
	if ent:IsVehicle() then
		WR.Release(ply, "up")
		timer.Simple(0.05, function()
			if IsValid(ply) and IsValid(ent) and ply:Alive() then ply:EnterVehicle(ent) end
		end)
		return true
	elseif ent:IsWeapon() then
		if not IsValid(ent:GetOwner()) and hook.Run("PlayerCanPickupWeapon", ply, ent) ~= false then
			ply:PickupWeapon(ent)
		end
	elseif not SKIP_USE[ent:GetClass()] then
		ent:Use(ply, ply, USE_TOGGLE, 1)
	end
	return false
end

-- X: сначала то, что под кистью, иначе то, на что смотрит камера
local function UseKey(ply, rag)
	local down = WR.Key(ply, K.USE)
	local pressed = down and not rag.WR_UseWas
	rag.WR_UseWas = down
	if not pressed then return end
	for _, n in ipairs({ 7, 5 }) do
		local h = rag:GetPhysicsObjectNum(PhysNum(rag, n))
		if IsValid(h) then
			local tr = util.TraceHull({
				start = h:GetPos(), endpos = h:GetPos(), mins = -USEHULL, maxs = USEHULL,
				filter = { rag, ply, rag.WR_Prop, game.GetWorld() }, mask = MASK_SOLID,
			})
			if IsValid(tr.Entity) then return UseEnt(ply, tr.Entity) end
		end
	end
	local from = WR.EyePos(rag) or ply:GetShootPos()
	local tr = util.TraceLine({
		start = from, endpos = from + WR.ViewAng(ply):Forward() * 90,
		filter = { ply, rag, rag.WR_Prop }, mask = MASK_SOLID,
	})
	return UseEnt(ply, tr.Entity)
end

-- left: какая это рука тела; want: нажата ли её кнопка хвата (с учётом "рук по сторонам экрана")
local function Grip(ply, rag, left, want)
	local field = left and "WR_ConsL" or "WR_ConsR"
	local cons = rag[field]
	if not want then
		if IsValid(cons) then cons:Remove() end
		return
	end
	if IsValid(cons) or (rag[field .. "CD"] or 0) > CurTime() then return end
	local pn = PhysNum(rag, left and 5 or 7)
	local hand = rag:GetPhysicsObjectNum(pn)
	if not IsValid(hand) then return end
	local hp = hand:GetPos()
	local ha = hand:GetAngles()
	local tr
	for i = 1, 3 do
		if not (tr and tr.Hit and not tr.HitSky) then
			tr = util.TraceLine({
				start = hp, endpos = hp + ha:Right() * 6 + ha:Up() * (i - 2) * 3,
				filter = { rag, ply, rag.WR_Prop }, mask = MASK_SOLID,
			})
		end
	end
	if not (tr.Hit and not tr.HitSky) then tr = nil end
	if not tr then return end
	local ent = tr.Entity
	if not IsValid(ent) then ent = game.GetWorld() end
	-- если срыв хвата выключен, forcelimit = 0 (хват не рвётся никогда)
	local force = CV.wr_grip_break:GetBool() and CV.wr_grip_force:GetFloat() or 0
	local c = constraint.Weld(rag, ent, pn, ent:IsWorld() and 0 or tr.PhysicsBone, force, false, false)
	if not IsValid(c) then
		rag[field .. "CD"] = CurTime() + 0.3
		return
	end
	rag[field] = c
	rag[left and "WR_GripEntL" or "WR_GripEntR"] = ent
	Fingers(rag, left, true)
	ply:SetNWBool(left and "WR_GL" or "WR_GR", true)
	rag:EmitSound("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", 55, math.random(95, 105))
	c:CallOnRemove("WR_Grip", function()
		if IsValid(rag) then
			Fingers(rag, left, false)
			rag[field .. "CD"] = CurTime() + 0.4
		end
		if IsValid(ply) then ply:SetNWBool(left and "WR_GL" or "WR_GR", false) end
	end)
end

local function Pull(rag, angles)
	local pull, push = rag.WR_Pull, rag.WR_Push
	local active = pull or push
	-- клавиша набирает силу плавно и так же плавно отпускает
	rag.WR_Ramp = math.Approach(rag.WR_Ramp or 0, active and 1 or 0, math.min(FrameTime(), 0.05) * (active and 4 or 8))
	if active then rag.WR_PullMode = pull and 1 or -1 end
	local ramp = rag.WR_Ramp
	if ramp <= 0.01 then return end
	pull = rag.WR_PullMode == 1
	local a2 = Angle(angles.p, angles.y, angles.r)
	a2:RotateAroundAxis(a2:Right(), 12)
	local fwd = a2:Forward()
	local torso = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
	if not IsValid(torso) then return end
	local dt = math.min(FrameTime(), 0.05) / 0.015
	local base = pull and CV.wr_pull_force:GetFloat() or CV.wr_push_force:GetFloat()
	local mul = base * ramp * (rag.WR_MassK or 1)
	-- на весу сила слабее и гаснет по мере разгона, иначе на качелях улетаешь
	local spd = torso:GetVelocity():Length()
	if rag.WR_Touch == false then
		mul = mul * 0.35 * math.Clamp(1 - (spd - 120) / 180, 0, 1)
	end
	for _, left in ipairs({ true, false }) do
		local cons = left and rag.WR_ConsL or rag.WR_ConsR
		if IsValid(cons) then
			local hand = rag:GetPhysicsObjectNum(PhysNum(rag, left and 5 or 7))
			if IsValid(hand) then
				local diff = hand:GetPos() - torso:GetPos()
				local force
				if pull then
					force = fwd * 2000 * math.max(diff:GetNormalized():Dot(fwd) + 0.1, 0) * dt * mul
					force = force / math.max(torso:GetVelocity():Dot(fwd) / 25, 1)
				else
					force = -fwd * 1200 * math.min(10 / math.max(diff:Length(), 1), 1) * dt * mul
				end
				torso:ApplyForceCenter(force)
			end
		end
	end
end

-- вращает всё тело как твёрдое вокруг оси через центр масс до угловой скорости target (рад/с)
local function SpinBody(rag, axis, target, power)
	local list, total, com = {}, 0, Vector(0, 0, 0)
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local p = rag:GetPhysicsObjectNum(i)
		if IsValid(p) then
			local m = p:GetMass()
			local c = p:LocalToWorld(p:GetMassCenter())
			list[#list + 1] = { p = p, m = m, c = c }
			total = total + m
			com = com + c * m
		end
	end
	if total <= 0 then return end
	com = com / total
	local L, I = 0, 0
	for _, o in ipairs(list) do
		o.t = axis:Cross(o.c - com)
		L = L + o.m * o.t:Dot(o.p:GetVelocity())
		I = I + o.m * o.t:LengthSqr()
	end
	local omega = I > 0 and L / I or 0
	local maxdv = 40 * power * engine.TickInterval()
	local dv = math.Clamp(target - omega, -maxdv, maxdv)
	for _, o in ipairs(list) do
		o.p:Wake()
		o.p:AddVelocity(o.t * dv)
	end
end

local function RollBody(ply, rag, dir)
	local power = CV.wr_roll_power:GetFloat()
	if power <= 0 then return end
	local eye = WR.ViewAng(ply)
	local axis = eye:Forward()
	local target = dir * math.rad(WR.RollRate())
	-- при свободной камере тело подстраивается под её наклон
	local head = rag:GetPhysicsObjectNum(PhysNum(rag, 10))
	local att = rag:GetAttachment(rag:LookupAttachment("eyes"))
	if ply.WR_Free and att and IsValid(head) then
		local hu, cu = att.Ang:Up(), eye:Up()
		hu = hu - axis * hu:Dot(axis)
		cu = cu - axis * cu:Dot(axis)
		if hu:LengthSqr() > 0.05 and cu:LengthSqr() > 0.05 then
			hu:Normalize()
			cu:Normalize()
			target = target + math.atan2(axis:Dot(hu:Cross(cu)), hu:Dot(cu)) * 6
		end
	end
	target = math.Clamp(target, -12, 12)
	SpinBody(rag, axis, target, power)
end

-- переворот вокруг позвоночника: s = -1 грудью вниз (на живот), s = 1 грудью вверх (на спину)
local function FlipBody(rag, s)
	local chest, spine = WR.TorsoDirs(rag)
	if not chest then return end
	local want = Vector(0, 0, s)
	local c = chest - spine * chest:Dot(spine)
	local w = want - spine * want:Dot(spine)
	if c:LengthSqr() < 0.05 or w:LengthSqr() < 0.05 then return end
	c:Normalize()
	w:Normalize()
	local ang = math.atan2(spine:Dot(c:Cross(w)), c:Dot(w))
	if math.abs(ang) < 0.2 then return end
	SpinBody(rag, spine, math.Clamp(ang * 5, -9, 9), 1.5)
end

-- какая рука тела сейчас слева на экране: если левое плечо правее правого, кнопки меняем местами
local function ScreenSwap(rag, angles)
	local sl = rag:GetPhysicsObjectNum(PhysNum(rag, 3))
	local sr = rag:GetPhysicsObjectNum(PhysNum(rag, 2))
	if not (IsValid(sl) and IsValid(sr)) then return rag.WR_Swap or false end
	local d = (sl:GetPos() - sr:GetPos()):Dot(angles:Right())
	-- запас 3 юнита, чтобы кнопки не прыгали, когда тело боком к камере
	if d > 3 then rag.WR_Swap = true elseif d < -3 then rag.WR_Swap = false end
	return rag.WR_Swap or false
end

local function InWater(pos)
	return bit.band(util.PointContents(pos), CONTENTS_WATER) ~= 0
end

local function Bones(rag)
	local t = {}
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local p = rag:GetPhysicsObjectNum(i)
		if IsValid(p) then t[#t + 1] = p end
	end
	return t
end

local function CenterVelocity(bones)
	local v, total = Vector(0, 0, 0), 0
	for _, p in ipairs(bones) do
		local m = p:GetMass()
		v = v + p:GetVelocity() * m
		total = total + m
	end
	if total <= 0 then return v end
	return v / total
end

local TOUCH = Vector(9, 9, 9)
local function Touching(ply, rag, bones)
	for _, p in ipairs(bones) do
		local pos = p:GetPos()
		local tr = util.TraceHull({
			start = pos, endpos = pos, mins = -TOUCH, maxs = TOUCH,
			filter = { rag, ply, rag.WR_Prop }, mask = MASK_SOLID,
		})
		if tr.Hit or tr.StartSolid then
			local e = tr.Entity
			return true, IsValid(e) and e:GetVelocity():Length() > 10
		end
	end
	return false, false
end

-- Мышцы не могут разогнать тело из ничего: без опоры центр масс летит только по инерции
-- и гравитации. Скорость не ограничивается, убирается лишь то, что добавили сами руки и ноги
local function KeepMomentum(ply, rag, bones, cur, prev, dt)
	local ct = CurTime()
	local touch = rag.WR_Touch
	if touch or (rag.WR_ContactT or 0) >= ct - 0.25 then return cur end
	local excess = cur - (prev + Vector(0, 0, -GetConVar("sv_gravity"):GetFloat() * dt))
	local len = excess:Length()
	-- большие скачки - это внешняя сила (батут, телепорт), их не трогаем
	if len < 0.5 or len > 400 then return cur end
	for _, p in ipairs(bones) do p:AddVelocity(-excess) end
	return cur - excess
end

local function Swim(ply, rag, bones, cur, angles, dt)
	local sign = 0
	if WR.Key(ply, K.PULL) or WR.Key(ply, K.HANDL) or WR.Key(ply, K.HANDR) then sign = 1 end
	if WR.Key(ply, K.PUSH) then sign = -1 end
	local power = CV.wr_swim_power:GetFloat()
	if sign == 0 or power <= 0 then return end
	local dir = angles:Forward() * sign
	if cur:Dot(dir) >= 220 * power then return end
	for _, p in ipairs(bones) do
		p:Wake()
		p:AddVelocity(dir * (650 * power * dt))
	end
end

-- ноги, реально ушедшие внутрь стены, возвращаются наружу. Руки не трогаем: ими лезут через уступы
local LIMBS = { 9, 12, 13, 14 }
local function Unstick(rag)
	local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
	if not IsValid(pel) then return end
	for _, n in ipairs(LIMBS) do
		local p = rag:GetPhysicsObjectNum(PhysNum(rag, n))
		if IsValid(p) and bit.band(util.PointContents(p:GetPos()), CONTENTS_SOLID) ~= 0 then
			local tr = util.TraceLine({ start = pel:GetPos(), endpos = p:GetPos(), mask = MASK_SOLID_BRUSHONLY })
			if tr.Hit and not tr.StartSolid then
				p:SetPos(tr.HitPos + tr.HitNormal * 3, true)
				p:SetVelocityInstantaneous(Vector(0, 0, 0))
			end
		end
	end
end

-- пока тело под управлением (руки, хват, E), оно не скользит по инерции после отпускания клавиш.
-- Тяга при хвате не гасится, быстрые падения и удары тоже
local function Damp(ply, rag, bones, cur, gripped)
	if not rag.WR_Ctl or rag.WR_Reaching or cur:Length() > 350 then return end
	if gripped and (rag.WR_Pull or rag.WR_Push) then return end
	if not gripped and not rag.WR_Touch then return end
	for _, p in ipairs(bones) do
		local v = p:GetVelocity()
		if gripped then
			p:AddVelocity(-v * 0.1)
		else
			p:AddVelocity(Vector(-v.x * 0.12, -v.y * 0.12, 0))
		end
	end
end

local function Physics(ply, rag)
	local ct = CurTime()
	local bones = Bones(rag)
	local cur = CenterVelocity(bones)
	local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
	if not IsValid(pel) then return end
	local gripped = IsValid(rag.WR_ConsL) or IsValid(rag.WR_ConsR)
	rag.WR_GripSince = gripped and (rag.WR_GripSince or ct) or nil
	local water = InWater(pel:GetPos())
	rag.WR_Touch = Touching(ply, rag, bones) and true or false

	-- высота падения: считается от последней опоры (земля, хват, вода)
	local z = pel:GetPos().z
	if rag.WR_Touch or gripped or water or not rag.WR_FallTop then
		rag.WR_FallTop = z
	else
		rag.WR_FallTop = math.max(rag.WR_FallTop, z)
	end

	local dt = ct - (rag.WR_LastT or ct)
	rag.WR_LastT = ct
	local prev = rag.WR_PrevV
	local outside = rag.WR_Held or (rag.WR_Ext or 0) > ct
	if prev and dt > 0 and dt < 0.1 then
		if water then
			Swim(ply, rag, bones, cur, WR.ViewAng(ply), dt)
		elseif not gripped and not outside then
			cur = KeepMomentum(ply, rag, bones, cur, prev, dt)
		end
		if not water and not outside then
			Damp(ply, rag, bones, cur, gripped)
		end
	end
	if cur:Length() > 3500 then cur = cur:GetNormalized() * 3500 end
	rag.WR_PrevV = cur
	rag.WR_Speed = cur:Length()
	if gripped then rag.WR_LastGrip = ct end
	Unstick(rag)
end

local function Control(ply, rag)
	local ct = CurTime()
	local angles = WR.ViewAng(ply)
	Physics(ply, rag)
	if ply.WR_Rag ~= rag then return end

	SyncWeapon(ply, rag)
	local hasWep = rag.WR_Info ~= nil
	local wl = rag.WR_WepLeft
	if ply:KeyDown(IN_ATTACK) or ply:KeyDown(IN_ATTACK2) then rag.WR_FireUntil = ct + 0.2 end
	local fire = hasWep and (rag.WR_FireUntil or 0) > ct

	-- кнопки рук: по умолчанию левая кнопка = левая рука тела, но на спине руки по экрану меняются местами
	local kL, kR, gL, gR = K.HANDL, K.HANDR, K.GRABL, K.GRABR
	if CV.wr_screen_hands:GetBool() and ScreenSwap(rag, angles) then
		kL, kR, gL, gR = kR, kL, gR, gL
	end

	local raiseL = WR.Key(ply, kL) or (fire and wl)
	local raiseR = WR.Key(ply, kR) or (fire and not wl)
	rag.WR_Pull = WR.Key(ply, K.PULL)
	rag.WR_Push = WR.Key(ply, K.PUSH)
	local tense, duck = WR.Key(ply, K.TENSE), WR.Key(ply, K.LEGS)
	local rifle = hasWep and IsValid(rag.WR_WepSrc) and RIFLE_HOLD[rag.WR_WepSrc:GetHoldType()] or false
	local velAdd = vector_origin
	if rag:GetVelocity():Length() > 150 then
		velAdd = rag:GetPhysicsObject():GetVelocity() / 224
	end

	GripFingers(rag, hasWep and (wl and "L" or "R") or nil)
	TorsoHead(rag, angles, tense, duck, rifle, IsTight(ply, rag))

	-- Use мог посадить в транспорт, тогда тела уже нет
	if UseKey(ply, rag) then return end

	Grip(ply, rag, true, WR.Key(ply, gL))
	Grip(ply, rag, false, WR.Key(ply, gR))

	ArmGravity(rag, ARMS.L, raiseL)
	ArmGravity(rag, ARMS.R, raiseR)
	if raiseL and not IsValid(rag.WR_ConsL) then
		Reach(ply, rag, ARMS.L, angles, hasWep and wl, duck, velAdd)
	end
	if raiseR and not IsValid(rag.WR_ConsR) then
		Reach(ply, rag, ARMS.R, angles, hasWep and not wl, duck, velAdd)
	end
	Pull(rag, angles)
	if duck then
		local a2 = Angle(angles.p, angles.y, angles.r)
		a2:RotateAroundAxis(a2:Right(), 30)
		Legs(rag, a2, raiseL and not hasWep, raiseR and not hasWep)
	end

	local rdir = (WR.Key(ply, K.ROLLR) and 1 or 0) - (WR.Key(ply, K.ROLLL) and 1 or 0)
	if rdir ~= 0 then rag.WR_RollUntil = ct + 0.8 end
	if ct < (rag.WR_RollUntil or 0) then RollBody(ply, rag, rdir) end

	-- переворот: цель выбирается в момент нажатия (со спины -> на живот, иначе -> на спину)
	local flip = WR.Key(ply, K.FLIP)
	if flip and not rag.WR_FlipWas then
		local chest = WR.TorsoDirs(rag)
		rag.WR_FlipTo = (chest and chest.z > 0) and -1 or 1
	end
	rag.WR_FlipWas = flip
	if flip and rag.WR_FlipTo then FlipBody(rag, rag.WR_FlipTo) end

	Flail(rag)

	rag.WR_Reaching = raiseL or raiseR
	rag.WR_Ctl = raiseL or raiseR or tense or duck or flip
		or WR.Key(ply, K.GRABL) or WR.Key(ply, K.GRABR) or rag.WR_Pull or rag.WR_Push

	UpdateWeapon(ply, rag, wl and raiseL or (not wl and raiseR))
	PlacePlayer(ply, rag)

	local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
	if IsValid(pel) then ply.WR_LastPos = pel:GetPos() end
end

local function Restore(ply)
	ply:SetMoveType(MOVETYPE_WALK)
	ply:SetNotSolid(false)
	ply:SetNoDraw(false)
	ply:DrawShadow(true)
	ply:DrawWorldModel(true)
	ply:AllowFlashlight(ply.WR_OldFl ~= false)
	WR.ApplyHull(ply)
end

local function FindStand(ply, rag, base)
	local w = math.Clamp(CV.wr_hull_width:GetFloat(), 4, 20)
	local h = math.Clamp(CV.wr_hull_height:GetFloat(), 16, 100)
	local mins, maxs = Vector(-w, -w, 0), Vector(w, w, h)
	local filter = { ply, rag, rag and rag.WR_Prop }
	for i = 0, 40 do
		local o = i == 0 and vector_origin or Vector(math.Rand(-1, 1), math.Rand(-1, 1), 0) * (8 + i * 1.5)
		local f = util.TraceLine({ start = base + o + vector_up * 10, endpos = base + o - vector_up * 70, filter = filter, mask = MASK_PLAYERSOLID })
		if f.Hit and not f.StartSolid then
			local p = f.HitPos + vector_up * 1
			local t = util.TraceHull({ start = p, endpos = p, mins = mins, maxs = maxs, filter = filter, mask = MASK_PLAYERSOLID })
			if not t.StartSolid and not t.Hit then return p end
		end
	end
	return base + vector_up * 8
end

-- место, где тело может встать: под тазом есть опора (или вода) и над ней помещается весь коллайдер
local OFFSETS = {
	Vector(0, 0, 0), Vector(14, 0, 0), Vector(-14, 0, 0), Vector(0, 14, 0), Vector(0, -14, 0),
	Vector(14, 14, 0), Vector(14, -14, 0), Vector(-14, 14, 0), Vector(-14, -14, 0),
}

function WR.StandPos(ply, rag)
	local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
	if not IsValid(pel) then return end
	local from = pel:GetPos()
	local w = math.Clamp(CV.wr_hull_width:GetFloat(), 4, 20)
	local h = math.Clamp(CV.wr_hull_height:GetFloat(), 16, 100)
	local mins, maxs = Vector(-w, -w, 0), Vector(w, w, h)
	local filter = { ply, rag, rag.WR_Prop }
	local water = bit.band(util.PointContents(from), CONTENTS_WATER) ~= 0
	for _, off in ipairs(OFFSETS) do
		local mid = from + off
		if not util.TraceLine({ start = from, endpos = mid, filter = filter, mask = MASK_PLAYERSOLID }).Hit then
			local down = util.TraceHull({
				start = mid + vector_up * 8, endpos = mid - vector_up * 45,
				mins = Vector(-4, -4, 0), maxs = Vector(4, 4, 1), filter = filter, mask = MASK_PLAYERSOLID,
			})
			local ground
			if not down.StartSolid and down.Hit and down.HitNormal.z >= 0.7 then
				ground = down.HitPos
			elseif water then
				ground = mid - vector_up * 36
			end
			if ground then
				for lift = 1, 19, 6 do
					local p = ground + vector_up * lift
					local t = util.TraceHull({ start = p, endpos = p, mins = mins, maxs = maxs, filter = filter, mask = MASK_PLAYERSOLID })
					if not t.StartSolid and not t.Hit and util.IsInWorld(p) then return p end
				end
			end
		end
	end
end

function WR.Release(ply, mode, stand)
	if not IsValid(ply) then return end
	local rag = ply.WR_Rag
	ply.WR_Rag = nil
	ply.WR_AirTop, ply.WR_AirZ = nil, nil
	ply:SetNWEntity("WR_Rag", NULL)
	ply:SetNWBool("WR_GL", false)
	ply:SetNWBool("WR_GR", false)
	-- после смерти камера остаётся в голове рагдола (клиент решает по wr_death_pov)
	ply:SetNWEntity("WR_DeathRag", (mode == "death" and IsValid(rag)) and rag or NULL)

	local base = ply.WR_LastPos
	local vel = vector_origin
	if IsValid(rag) then
		rag.WR_Ply = nil
		rag:SetNWEntity("WR_Ply", NULL)
		DropGrips(rag)
		for i = 0, rag:GetPhysicsObjectCount() - 1 do
			local ph = rag:GetPhysicsObjectNum(i)
			if IsValid(ph) then ph:EnableGravity(true) end
		end
		if IsValid(rag.WR_Prop) then rag.WR_Prop:Remove() end
		rag.WR_Prop = nil
		local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
		if IsValid(pel) then
			if mode == "up" then base = pel:GetPos() end
			vel = pel:GetVelocity()
		end
	end

	local eye = WR.EngineAng(WR.ViewAng(ply))
	ply.WR_View = nil
	ply.WR_NoAuto = CurTime() + 1
	Restore(ply)

	if ply:GetNWBool("WR_FL") then
		ply:SetNWBool("WR_FL", false)
		if (mode == "up" or mode == "noclip") and ply:Alive() then ply:Flashlight(true) end
	end

	if mode == "up" and base then
		ply:SetPos(stand or FindStand(ply, rag, base))
		ply:SetVelocity(-ply:GetVelocity() + vel * 0.3)
		ply:SetEyeAngles(Angle(eye.p, eye.y, 0))
	elseif mode == "removed" and base then
		ply:SetPos(FindStand(ply, rag, base))
		ply:SetEyeAngles(Angle(eye.p, eye.y, 0))
	elseif mode == "noclip" then
		ply:SetEyeAngles(Angle(eye.p, eye.y, 0))
	end

	if IsValid(rag) then
		if mode == "death" then
			SafeRemoveEntityDelayed(rag, 120)
		else
			rag:Remove()
		end
	end
end

-- ───────────────── удары рагдола о твёрдое ─────────────────
-- Урон набирается за короткое окно, берётся самый сильный удар
-- (иначе первой касалась бы стопа, а настоящий удар торсом попадал в кулдаун)
local IMPACT_WINDOW = 0.1

local SOFT_SURF = {
	"glass", "flesh", "blood", "alienflesh", "antlion", "zombie", "water", "slime", "mud", "snow", "sand",
	"grass", "foliage", "leaves", "carpet", "cloth", "fabric", "cardboard", "paper", "rubber", "tire",
	"sponge", "foam", "cushion", "mattress", "ragdoll", "player",
}

local function IsSoftSurface(name)
	name = string.lower(name or "")
	for _, s in ipairs(SOFT_SURF) do
		if string.find(name, s, 1, true) then return true end
	end
	return false
end

local function ApplyImpact(e)
	local d = e.WR_ImpD or 0
	local fatal = e.WR_ImpFatal
	e.WR_ImpD, e.WR_ImpT, e.WR_ImpFatal = nil, nil, nil
	local p = e.WR_Ply
	if (d < 1 and not fatal) or not IsValid(p) or not p:Alive() then return end
	e.WR_NextHit = CurTime() + 0.4
	if fatal then d = math.max(d, p:Health() + p:Armor() + 100) end
	local di = DamageInfo()
	di:SetDamage(d)
	di:SetAttacker(game.GetWorld())
	di:SetInflictor(game.GetWorld())
	di:SetDamageType(DMG_FALL)
	p:TakeDamageInfo(di)
end

local function ImpactDamage(e, data, ct)
	local p = e.WR_Ply
	if not CV.wr_fall_damage:GetBool() then return end
	if ct < (e.WR_Born or 0) + 0.2 or (e.WR_NextHit or 0) > ct then return end
	-- в хвате и сразу после него удары не считаются
	if IsValid(e.WR_ConsL) or IsValid(e.WR_ConsR) then return end
	if (e.WR_ConsLCD or 0) > ct or (e.WR_ConsRCD or 0) > ct then return end
	if ct - (e.WR_LastGrip or -10) < 0.4 then return end

	local he = data.HitEntity
	if IsValid(he) and (he == e.WR_GripEntL or he == e.WR_GripEntR) then return end
	-- считаем только мир и неподвижное (замороженные пропы); подвижное бьёт обычным уроном
	if IsValid(he) and not he:IsWorld() then
		local ho = data.HitObject
		if not (IsValid(ho) and not ho:IsMotionEnabled()) then return end
	end

	local safe = CV.wr_fall_dmg_minspeed:GetFloat()
	local fsp = CV.wr_fatal_speed:GetFloat()
	-- скорость вдоль нормали: скольжение по полу урона не даёт
	local vn = math.abs(data.OurOldVelocity:Dot(data.HitNormal))

	local surf = util.GetSurfacePropName(data.TheirSurfaceProps) or "?"
	local hard = not IsSoftSurface(surf)
	local pel = e:GetPhysicsObjectNum(PhysNum(e, 0))
	local z = IsValid(pel) and pel:GetPos().z or e:GetPos().z
	local height = math.max((e.WR_FallTop or z) - z, 0)

	if CV.wr_fall_debug:GetBool() and vn >= 100 then
		local msg = string.format("[WR] удар: %.0f | высота падения: %.0f | поверхность: %s (%s) | скорость тела: %.0f\n",
			vn, height, surf, hard and "твёрдая" or "мягкая/стекло", e.WR_Speed or 0)
		timer.Simple(0, function()
			if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE, msg) end
		end)
	end

	local fatalSpeed = hard and fsp > 0 and vn >= fsp
	if vn < safe and not fatalSpeed then return end
	-- одинокая быстрая конечность при медленном теле - не удар
	if (e.WR_Speed or 0) < safe * 0.5 then return end

	local idx
	for i = 0, e:GetPhysicsObjectCount() - 1 do
		if e:GetPhysicsObjectNum(i) == data.PhysObject then idx = i break end
	end

	local fatal = fatalSpeed
	local fh = CV.wr_fatal_height:GetFloat()
	if hard and fh > 0 and height >= fh and vn >= safe then fatal = true end

	local d = (vn - safe) * 0.225 * CV.wr_fall_dmg_scale:GetFloat() * WR.BoneMult(e, idx)
	if d < 1 and not fatal then return end
	if fatal then e.WR_ImpFatal = true end
	if d > (e.WR_ImpD or 0) then e.WR_ImpD = d end
	if e.WR_ImpT then return end
	e.WR_ImpT = true
	-- урон применяем вне физического колбэка
	timer.Simple(IMPACT_WINDOW, function()
		if IsValid(e) then ApplyImpact(e) end
	end)
end

local function OnRagCollide(e, data)
	if not IsValid(e.WR_Ply) then return end
	local ct = CurTime()
	e.WR_ContactT = ct
	local speed = data.Speed

	ImpactDamage(e, data, ct)

	if speed < 120 then return end
	for _, n in ipairs({ 5, 7 }) do
		if data.PhysObject == e:GetPhysicsObjectNum(PhysNum(e, n)) and (e["WR_Dust" .. n] or 0) < ct then
			e["WR_Dust" .. n] = ct + 0.25
			local pos = Vector(data.HitPos.x, data.HitPos.y, data.HitPos.z)
			timer.Simple(0, function()
				local fx = EffectData()
				fx:SetOrigin(pos)
				fx:SetScale(0.4)
				util.Effect("WheelDust", fx, true, true)
				sound.Play("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", pos, 60, math.random(95, 110))
			end)
		end
	end
	if speed > 450 and (e.WR_NextSnd or 0) < ct then
		e.WR_NextSnd = ct + 0.8
		timer.Simple(0, function()
			if IsValid(e) then e:EmitSound("physics/body/body_medium_impact_hard" .. math.random(1, 6) .. ".wav", 60, math.random(95, 115)) end
		end)
	end
end

function WR.Create(ply, auto)
	if not CV.wr_enabled:GetBool() then return end
	if not IsValid(ply) or not ply:Alive() or IsValid(ply.WR_Rag) or ply:InVehicle() then return end

	local rag = ents.Create("prop_ragdoll")
	if not IsValid(rag) then return end
	rag:SetModel(ply:GetModel())
	rag:SetPos(ply:GetPos())
	rag:SetAngles(Angle(0, ply:EyeAngles().y, 0))
	rag:Spawn()
	rag:Activate()
	if rag:GetPhysicsObjectCount() < 1 then
		rag:Remove()
		return
	end

	-- скин, бодигруппы, PlayerColor и материалы игрока
	CopyLook(ply, rag)
	timer.Simple(0, function() CopyLook(ply, rag) end)
	timer.Simple(0.3, function() CopyLook(ply, rag) end)

	rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)

	local pb = ply:LookupBone(BONES[0])
	local pm = pb and ply:GetBoneMatrix(pb)
	local copy = pm and pm:GetTranslation():DistToSqr(ply:GetPos()) < 10000
	local vel = ply:GetVelocity()
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local ph = rag:GetPhysicsObjectNum(i)
		if copy then
			local m = ply:GetBoneMatrix(rag:TranslatePhysBoneToBone(i))
			if m then
				ph:SetPos(m:GetTranslation())
				ph:SetAngles(m:GetAngles())
			end
		end
		ph:SetVelocity(vel)
		ph:Wake()
	end

	local origTotal = 0
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local ph0 = rag:GetPhysicsObjectNum(i)
		if IsValid(ph0) then origTotal = origTotal + ph0:GetMass() end
	end
	rag.WR_MassK = math.Clamp(origTotal / 114, 1, 40)

	-- вес задаётся заново каждой кости, поэтому комбайн весит столько же, сколько обычный человек
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local ph = rag:GetPhysicsObjectNum(i)
		local bone = rag:TranslatePhysBoneToBone(i)
		local name = bone >= 0 and rag:GetBoneName(bone)
		if IsValid(ph) then
			ph:SetMass((IDEAL_MASS[name] or 8) / 2)
		end
	end

	ply.WR_Rag = rag
	ply.WR_View = nil
	ply:SetNWEntity("WR_DeathRag", NULL)
	rag.WR_Auto = auto
	rag.WR_Born = CurTime()
	rag.WR_Spd = vel:Length()
	rag.WR_FallTop = (ply.WR_AirTop or ply:GetPos().z) + 36
	ply.WR_Keys = ply.WR_Keys or 0
	ply.WR_OldFl = ply:CanUseFlashlight()
	ply.WR_LastPos = ply:GetPos() + vector_up * 36
	rag.WR_Ply = ply
	rag.WR_JustPlaced = true
	ply:SetNWEntity("WR_Rag", rag)
	rag:SetNWEntity("WR_Ply", ply)

	ply:SetMoveType(MOVETYPE_NONE)
	ply:SetNotSolid(true)
	ply:SetNoDraw(true)
	ply:DrawShadow(false)
	ply:DrawWorldModel(false)
	ply:SetViewOffset(vector_up)
	ply:SetViewOffsetDucked(vector_up)
	ply:AllowFlashlight(true)

	-- фонарик в рагдоле светит из головы (рисует клиент)
	if ply:FlashlightIsOn() then
		ply:Flashlight(false)
		ply:SetNWBool("WR_FL", true)
	end

	-- сразу ставим игрока в голову рагдола
	local eye = WR.EyePos(rag)
	if eye then ply:SetPos(eye - ply:GetViewOffset()) end

	rag:CallOnRemove("WR_Rel", function(e)
		local p = e.WR_Ply
		if IsValid(p) and p.WR_Rag == e then WR.Release(p, "removed") end
	end)

	rag:AddCallback("PhysicsCollide", OnRagCollide)
end

function WR.Toggle(ply, force)
	if not IsValid(ply) or not ply:Alive() then return end
	if (ply.WR_CD or 0) > CurTime() then return end
	ply.WR_CD = CurTime() + 0.5
	local rag = ply.WR_Rag
	if IsValid(rag) then
		local ph = rag:GetPhysicsObject()
		local stand
		if not force then
			local max = CV.wr_getup_maxspeed:GetFloat()
			if IsValid(ph) and ph:GetVelocity():Length() > max then return end
			stand = WR.StandPos(ply, rag)
			if not stand then
				ply:ChatPrint("Здесь не встать: нет опоры под ногами или что-то над головой.")
				return
			end
		end
		WR.Release(ply, "up", stand)
	else
		WR.Create(ply)
	end
end

concommand.Add("wr_toggle", function(ply)
	if IsValid(ply) then WR.Toggle(ply) end
end)

-- Авто-рагдол только от настоящего падения: летим вниз быстрее порога И уже упали с достаточной высоты.
-- Взлёт вверх, толчок или быстрый горизонтальный бег не считаются.
local function TrackAir(ply)
	if ply:OnGround() or ply:WaterLevel() >= 2 or ply:GetMoveType() ~= MOVETYPE_WALK or ply:InVehicle() then
		ply.WR_AirTop, ply.WR_AirZ = nil, nil
		return
	end
	local z = ply:GetPos().z
	-- телепорт в воздухе: считаем падение заново
	if not ply.WR_AirTop or z > ply.WR_AirTop or math.abs(z - (ply.WR_AirZ or z)) > 300 then
		ply.WR_AirTop = z
	end
	ply.WR_AirZ = z
end

local function ShouldAutoFall(ply)
	if not (CV.wr_autofall:GetBool() and CV.wr_enabled:GetBool() and ply:Alive()) then return false end
	if ply:GetMoveType() ~= MOVETYPE_WALK or ply:InVehicle() or ply:OnGround() or ply:WaterLevel() >= 2 then return false end
	if (ply.WR_NoAuto or 0) > CurTime() then return false end
	if ply:GetVelocity().z >= -CV.wr_autofall_speed:GetFloat() then return false end
	local top = ply.WR_AirTop
	return top ~= nil and top - ply:GetPos().z >= CV.wr_autofall_dist:GetFloat()
end

local function ShouldAutoGetUp(rag)
	local t = CV.wr_auto_getup:GetFloat()
	if not rag.WR_Auto or t <= 0 or CurTime() < rag.WR_Born + t then return false end
	if IsValid(rag.WR_ConsL) or IsValid(rag.WR_ConsR) then return false end
	local ph = rag:GetPhysicsObject()
	return IsValid(ph) and ph:GetVelocity():Length() <= CV.wr_getup_maxspeed:GetFloat()
end

hook.Add("Think", "WR_Think", function()
	for _, ply in ipairs(player.GetAll()) do
		local rag = ply.WR_Rag
		if rag then
			if not IsValid(rag) then
				WR.Release(ply, "removed")
			elseif not ply:Alive() then
				WR.Release(ply, "death")
			elseif not CV.wr_enabled:GetBool() then
				WR.Release(ply, "up")
			else
				local stand = ShouldAutoGetUp(rag) and WR.StandPos(ply, rag)
				if stand then
					WR.Release(ply, "up", stand)
				else
					local ok, err = pcall(Control, ply, rag)
					if not ok then ErrorNoHalt("[wr_ragdoll] " .. tostring(err) .. "\n") end
				end
			end
		else
			TrackAir(ply)
			if ShouldAutoFall(ply) then WR.Create(ply, true) end
		end
	end
end)

hook.Add("PostEntityTakeDamage", "WR_HitRagdoll", function(ply, dmg, took)
	if not took or not ply:IsPlayer() or IsValid(ply.WR_Rag) then return end
	if not CV.wr_hit_ragdoll:GetBool() or dmg:IsDamageType(DMG_FALL) then return end
	if dmg:GetDamage() < CV.wr_hit_ragdoll_dmg:GetFloat() then return end
	local force = dmg:GetDamageForce()
	timer.Simple(0, function()
		if not IsValid(ply) or not ply:Alive() then return end
		WR.Create(ply, true)
		local rag = ply.WR_Rag
		if not IsValid(rag) then return end
		local ph = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
		if IsValid(ph) then ph:ApplyForceCenter(force) end
	end)
end)

hook.Add("EntityFireBullets", "WR_Muzzle", function(ent, data)
	local ply = ent
	if IsValid(ent) and ent:IsWeapon() then ply = ent:GetOwner() end
	if not (IsValid(ply) and ply:IsPlayer()) or ply.WR_InBullet then return end
	local rag = ply.WR_Rag
	if not IsValid(rag) or not rag.WR_Info then return end
	local wep = rag.WR_WepSrc
	if not IsValid(wep) or CAMERA_WEPS[wep:GetClass()] then return end

	local pos, dir = WR.GetMuzzle(rag)
	if CV.wr_muzzle_aim:GetBool() then
		local from = WR.EyePos(rag) or ply:GetShootPos()
		local tr = util.TraceLine({
			start = from,
			endpos = from + WR.ViewAng(ply):Forward() * 32768,
			filter = { ply, rag, rag.WR_Prop },
			mask = MASK_SHOT,
		})
		dir = (tr.HitPos - pos):GetNormalized()
	end
	data.Src = pos
	data.Dir = dir
	data.IgnoreEntity = rag

	local cb = data.Callback
	data.Callback = function(...)
		ply.WR_InBullet = true
		local ok, ret = pcall(cb or function() end, ...)
		ply.WR_InBullet = false
		if not ok then ErrorNoHalt(ret) end
		return ret
	end
	return true
end)

hook.Add("KeyPress", "WR_Keys", function(ply, key)
	local rag = ply.WR_Rag
	if not IsValid(rag) then return end
	if key == IN_ATTACK or key == IN_ATTACK2 then
		rag.WR_FireUntil = CurTime() + 0.2
		PlacePlayer(ply, rag)
		return
	end
end)

hook.Add("PlayerUse", "WR_NoUse", function(ply)
	if IsValid(ply.WR_Rag) then return false end
end)

hook.Add("PlayerSwitchFlashlight", "WR_Fl", function(ply)
	if not IsValid(ply.WR_Rag) then return end
	ply:SetNWBool("WR_FL", not ply:GetNWBool("WR_FL"))
	ply:EmitSound("items/flashlight1.wav", 60)
	return false
end)

hook.Add("PlayerNoClip", "WR_Noclip", function(ply, on)
	if on and IsValid(ply.WR_Rag) then
		if not (game.SinglePlayer() or ply:IsAdmin() or GetConVar("sbox_noclip"):GetBool()) then return false end
		WR.Release(ply, "noclip")
		return true
	end
end)

-- взрыв может прийти и на тело, и на скрытого игрока: толкаем и считаем урон один раз
local function Blast(rag, dmg)
	local ct = CurTime()
	local inf = dmg:GetInflictor()
	if rag.WR_BlastT == ct and rag.WR_BlastInf == inf then return false end
	rag.WR_BlastT, rag.WR_BlastInf = ct, inf
	local src = dmg:GetDamagePosition()
	if src:IsZero() then src = IsValid(inf) and inf:GetPos() or rag:GetPos() end
	-- срыв хвата от взрыва зависит от настройки wr_grip_break
	if dmg:GetDamage() > 20 and CV.wr_grip_break:GetBool() then DropGrips(rag) end
	local power = math.min(dmg:GetDamage() * 9, 1200)
	for _, p in ipairs(Bones(rag)) do
		local dir = (p:GetPos() - src + Vector(0, 0, 24)):GetNormalized()
		p:Wake()
		p:AddVelocity(dir * power)
	end
	rag.WR_Ext = ct + 0.2
	rag.WR_PrevV = nil
	return true
end

-- давить могут только транспорт, NPC, игроки и брошенные пропы. Двери, func_ и чужие трупы не в счёт
local function RealCrush(dmg)
	local inf = dmg:GetInflictor()
	if not IsValid(inf) or inf:IsWorld() then return false end
	local speed = inf:GetVelocity():Length()
	if inf:IsVehicle() or inf:IsNPC() or inf:IsPlayer() then return speed > 100 end
	return string.StartWith(inf:GetClass(), "prop_physics") and speed > 300
end

hook.Add("EntityTakeDamage", "WR_Dmg", function(ent, dmg)
	if ent:IsPlayer() then
		local rag = ent.WR_Rag
		if not IsValid(rag) or ent.WR_Fwd then return end
		-- взрыв и давление приходят на тело, а не на невидимого игрока
		if dmg:IsDamageType(DMG_CRUSH) or dmg:IsDamageType(DMG_BLAST) then return true end
		return
	end

	local ply = ent.WR_Ply
	if not IsValid(ply) or ent:GetClass() ~= "prop_ragdoll" then return end

	if dmg:IsDamageType(DMG_BLAST) then
		if not Blast(ent, dmg) then return true end
	elseif dmg:GetAttacker() == ply then
		return true
	elseif dmg:IsDamageType(DMG_CRUSH) then
		-- обычные удары о мир считает PhysicsCollide
		if not RealCrush(dmg) then return true end
		dmg:SetDamage(math.min(dmg:GetDamage() * 0.1, 12))
	end

	-- попадание в голову больнее, чем в ногу (взрывы и огонь без точки попадания не считаем)
	if CV.wr_bone_damage:GetBool() and bit.band(dmg:GetDamageType(), POINT_DMG) ~= 0 then
		local idx = NearestPhys(ent, dmg:GetDamagePosition())
		if idx then dmg:ScaleDamage(WR.BoneMult(ent, idx)) end
	end

	dmg:ScaleDamage(CV.wr_damage_mult:GetFloat())
	if dmg:GetDamage() > 0 and ply:Alive() then
		ply.WR_Fwd = true
		ply:TakeDamageInfo(dmg)
		ply.WR_Fwd = nil
	end
	dmg:SetDamage(0)
	return true
end)

-- пока тело держат физганом или гравипушкой, инерцию не трогаем
local function Held(ent, on)
	if not IsValid(ent) or not IsValid(ent.WR_Ply) then return end
	ent.WR_Held = on
	ent.WR_PrevV = nil
end
hook.Add("OnPhysgunPickup", "WR_Held", function(_, ent) Held(ent, true) end)
hook.Add("PhysgunDrop", "WR_Held", function(_, ent) Held(ent, false) end)
hook.Add("GravGunOnPickedUp", "WR_Held", function(_, ent) Held(ent, true) end)
hook.Add("GravGunOnDropped", "WR_Held", function(_, ent) Held(ent, false) end)
hook.Add("GravGunPunt", "WR_Held", function(_, ent)
	if IsValid(ent) and IsValid(ent.WR_Ply) then ent.WR_Ext = CurTime() + 0.5 end
end)

-- свой рагдол нельзя удалить инструментом, чтобы так не вставать где угодно
hook.Add("CanTool", "WR_NoRemove", function(ply, tr, tool)
	if tool == "remover" and IsValid(tr.Entity) and tr.Entity.WR_Ply == ply then return false end
end)

hook.Add("DoPlayerDeath", "WR_Death", function(ply)
	if not IsValid(ply.WR_Rag) then return end
	WR.Release(ply, "death")
	ply:AddDeaths(1)
	return true
end)

hook.Add("PlayerSilentDeath", "WR_Silent", function(ply)
	if ply.WR_Rag then WR.Release(ply, "removed") end
end)

hook.Add("PlayerSpawn", "WR_Spawn", function(ply)
	if ply.WR_Rag then WR.Release(ply, "removed") end
	ply:SetNWEntity("WR_DeathRag", NULL)
	ply.WR_AirTop, ply.WR_AirZ = nil, nil
	ply.WR_HK = nil
end)

hook.Add("PlayerDisconnected", "WR_Disc", function(ply)
	if ply.WR_Rag then WR.Release(ply, "removed") end
end)

hook.Add("PreCleanupMap", "WR_Clean", function()
	for _, ply in ipairs(player.GetAll()) do
		if ply.WR_Rag then WR.Release(ply, "removed") end
	end
end)

hook.Add("SetupPlayerVisibility", "WR_PVS", function(ply)
	local r = ply.WR_Rag
	if IsValid(r) then AddOriginToPVS(r:GetPos()) end
	-- после смерти смотрим из головы рагдола, он должен оставаться в PVS
	local d = ply:GetNWEntity("WR_DeathRag")
	if IsValid(d) then AddOriginToPVS(d:GetPos()) end
end)

else -- ════════════════════════ CLIENT ════════════════════════

-- ───────────────────────── фонарик ─────────────────────────
local FLASH = {}

local function KillFlash(ply)
	local pt = FLASH[ply]
	if pt then
		if IsValid(pt) then pt:Remove() end
		FLASH[ply] = nil
	end
end

function WR.UpdateFlash(ply, pos, ang)
	local pt = FLASH[ply]
	if not IsValid(pt) then
		pt = ProjectedTexture()
		pt:SetTexture("effects/flashlight001")
		pt:SetNearZ(6)
		pt:SetFarZ(1000)
		pt:SetEnableShadows(true)
		FLASH[ply] = pt
	end
	pt:SetFOV(math.Clamp(CV.wr_flashlight_fov:GetFloat(), 10, 170))
	pt:SetPos(pos)
	pt:SetAngles(ang)
	pt:Update()
end

hook.Add("Think", "WR_Flash", function()
	local me = LocalPlayer()
	for _, ply in ipairs(player.GetAll()) do
		local rag = ply:Alive() and ply:GetNWBool("WR_FL") and WR.GetRag(ply)
		if not rag then
			KillFlash(ply)
		elseif ply ~= me then
			local pos, ang = WR.EyePos(rag)
			if pos then WR.UpdateFlash(ply, pos, ang) else KillFlash(ply) end
		end
	end
	for ply in pairs(FLASH) do
		if not IsValid(ply) then KillFlash(ply) end
	end
end)

-- ───────────────────────── голова (только на клиенте) ─────────────────────────
-- Голова своего рагдола уменьшается ТОЛЬКО при отрисовке (RenderOverride), чтобы не
-- загораживать камеру. Камера и сервер считают глаз по кости головы и по смещению,
-- запомненному заранее (WR_ELP), поэтому уменьшение на них никак не влияет.
local HEAD_SCALE = 0.01

local function HeadOverride(self)
	local b = self.WR_HB
	if b == nil then
		b = self:LookupBone("ValveBiped.Bip01_Head1") or false
		self.WR_HB = b
	end
	if b then
		-- прячем только когда смещение глаза уже запомнено (иначе глаз посчитался бы по уменьшенной голове)
		local s = (self.WR_HideHead and self.WR_ELP) and HEAD_SCALE or 1
		local cur = self:GetManipulateBoneScale(b)
		if math.abs(cur.x - s) > 0.0001 then
			self:ManipulateBoneScale(b, Vector(s, s, s))
		end
		self:SetupBones()
	end
	self:DrawModel()
end

local function ReleaseHead(e)
	if not IsValid(e) then return end
	e.WR_HideHead = false
	e.RenderOverride = nil
	local b = e.WR_HB
	if b then e:ManipulateBoneScale(b, Vector(1, 1, 1)) end
end

local lastHead
local function UpdateHead()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local rag
	if CV.wr_hide_head:GetBool() then
		if ply:Alive() then
			rag = WR.GetRag(ply)
		elseif CV.wr_death_pov:GetBool() then
			-- камера смерти сидит в голове, её тоже прячем
			rag = WR.GetDeathRag(ply)
		end
	end
	if lastHead ~= rag then
		ReleaseHead(lastHead)
		lastHead = rag
	end
	if IsValid(rag) and rag.RenderOverride ~= HeadOverride then
		rag.WR_HideHead = true
		rag.RenderOverride = HeadOverride
	end
end
hook.Add("Think", "WR_Head", UpdateHead)
hook.Add("PreRender", "WR_Head", UpdateHead)

-- ───────────────── внешний вид рагдола: PlayerColor, скин, бодигруппы ─────────────────
-- PlayerColor-прокси материала берёт цвет у GetPlayerColor сущности.
-- Цвет приходит по NW-переменной, а скин и бодигруппы клиент ещё и перепроверяет сам.
local WHITE = Vector(1, 1, 1)

local function RagColor(s)
	return s:GetNWVector("WR_PC", WHITE)
end

local function SyncLook(e)
	local sk = e:GetNWInt("WR_SK", -1)
	if sk >= 0 and e:GetSkin() ~= sk then e:SetSkin(sk) end
	local bg = e:GetNWString("WR_BG", "")
	if bg ~= "" and e.WR_BGApplied ~= bg then
		local ok = true
		for id, val in string.gmatch(bg, "(%d+):(%d+)") do
			id, val = tonumber(id), tonumber(val)
			if e:GetBodygroup(id) ~= val then
				e:SetBodygroup(id, val)
				if e:GetBodygroup(id) ~= val then ok = false end
			end
		end
		if ok then e.WR_BGApplied = bg end
	end
end

local function SetPC(e)
	if not IsValid(e) or e:GetClass() ~= "prop_ragdoll" then return end
	if e:GetNWVector("WR_PC", nil) == nil then return end
	if e.GetPlayerColor ~= RagColor then e.GetPlayerColor = RagColor end
	SyncLook(e)
end

local function SetPCLater(e)
	SetPC(e)
	timer.Simple(0, function() SetPC(e) end)
	timer.Simple(0.5, function() SetPC(e) end)
end

hook.Add("OnEntityCreated", "WR_PC", SetPCLater)
hook.Add("NetworkEntityCreated", "WR_PC", SetPCLater)
hook.Add("NotifyShouldTransmit", "WR_PC", function(e, should) if should then SetPCLater(e) end end)
hook.Add("EntityNetworkedVarChanged", "WR_PC", function(e, name)
	if name == "WR_PC" or name == "WR_BG" or name == "WR_SK" then SetPC(e) end
end)
timer.Create("WR_PCSweep", 0.25, 0, function()
	for _, e in ipairs(ents.FindByClass("prop_ragdoll")) do SetPC(e) end
end)

hook.Add("PreDrawViewModel", "WR_VM", function(vm, ply)
	if WR.GetRag(ply) then return true end
end)

-- ───────────────────────── камера ─────────────────────────
-- Камера = глаз головы рагдола, всегда. Позиция берётся строго из головы,
-- от игрока (ply:GetPos / origin) она не зависит.
hook.Add("CalcView", "WR_Cam", function(ply, origin, angles, fov)
	if GetViewEntity() ~= ply then return end
	local alive = ply:Alive()
	local rag = alive and WR.GetRag(ply)
	local dead = false

	-- смерть от первого лица: остаёмся в голове рагдола, пока не возродимся
	if not rag and not alive and CV.wr_death_pov:GetBool() then
		rag = WR.GetDeathRag(ply)
		dead = rag and true or false
	end

	local ct = CurTime()
	if not rag then
		WR.DeathAng = nil
		if WR.WasRag then
			WR.WasRag = nil
			WR.UpEnd = ct + 0.4
		end
		if WR.UpEnd and ct < WR.UpEnd and WR.CamPos then
			local f = 1 - (WR.UpEnd - ct) / 0.4
			f = f * f * (3 - 2 * f)
			return {
				origin = LerpVector(f, WR.CamPos, origin),
				angles = Angle(angles.p, angles.y, Lerp(f, WR.Roll or 0, 0)),
				fov = fov,
			}
		end
		WR.Roll = 0
		return
	end

	local eye, ea = WR.EyePos(rag)
	if not eye then
		-- крайний случай (у модели нет ни кости головы, ни физики головы): остаёмся у тела
		eye = rag:GetPos()
		ea = rag:GetAngles()
	end

	local ang
	if dead then
		-- смотрим туда же, куда смотрит голова рагдола (плавно, чтобы не трясло)
		local target = Angle(ea.p, ea.y, ea.r)
		WR.DeathAng = WR.DeathAng and LerpAngle(math.min(FrameTime() * 10, 1), WR.DeathAng, target) or target
		ang = Angle(WR.DeathAng.p, WR.DeathAng.y, WR.DeathAng.r)
		WR.Roll = ang.r
	else
		WR.DeathAng = nil
		local free = CV.wr_freecam:GetBool() and WR.View
		if free then
			ang = Angle(free.p, free.y, free.r) + ply:GetViewPunchAngles()
			WR.Roll = free.r
		else
			ang = Angle(angles.p, angles.y, 0)
			-- крен плавно подтягивается к «верху» головы рагдола
			local fwd = ang:Forward()
			local up = ea:Up()
			up = up - fwd * up:Dot(fwd)
			if up:LengthSqr() > 0.01 then
				up:Normalize()
				local target = math.deg(math.atan2(up:Dot(ang:Right()), up:Dot(ang:Up())))
				local r = WR.Roll or 0
				WR.Roll = r + math.AngleDifference(target, r) * math.min(FrameTime() * 8, 1)
			end
			ang.r = WR.Roll or 0
		end
	end

	WR.WasRag = true
	WR.CamPos = eye

	if not dead and ply:GetNWBool("WR_FL") then
		WR.UpdateFlash(ply, eye, ang)
	end

	return { origin = eye, angles = ang, fov = fov, znear = 1, drawviewer = false }
end)

-- ───────────────────────── мышь ─────────────────────────
-- Мышь вращает камеру вокруг её собственных осей: ни упора, ни переворотов.
local ROLL_HOLD = 0.8   -- сколько секунд после A/D камера не выравнивается
local LEVEL_SPEED = 0.7 -- скорость выравнивания крена
local LEAN_DIV = 1500   -- боковая скорость тела -> наклон камеры
local m_pitch, m_yaw = GetConVar("m_pitch"), GetConVar("m_yaw")
local rollUntil = 0

WR.State = {}

hook.Add("InputMouseApply", "WR_FreeLook", function(cmd, x, y, ang)
	local ply = LocalPlayer()
	local rag = IsValid(ply) and ply:Alive() and WR.GetRag(ply)
	if not (rag and CV.wr_freecam:GetBool()) then
		WR.View = nil
		return
	end
	local dt = FrameTime()
	local v = WR.View or Angle(ang.p, ang.y, 0)

	local rdir = (WR.State.rollr and 1 or 0) - (WR.State.rolll and 1 or 0)
	if rdir ~= 0 then rollUntil = CurTime() + ROLL_HOLD end

	-- пока не крутимся, камера плавно выравнивается (кроме почти вертикальных положений)
	if CurTime() >= rollUntil and math.abs(v.r) < 60 and math.abs(v.p) < 75 then
		v = LerpAngle(math.min(dt * LEVEL_SPEED, 1), v, Angle(v.p, v.y, 0))
	end

	local a = Angle(v.p, v.y, v.r)
	a:RotateAroundAxis(a:Right(), -y * m_pitch:GetFloat())
	a:RotateAroundAxis(a:Up(), -x * m_yaw:GetFloat())

	-- наклон от бокового движения (привязан ко времени) + подкрут от поворота мыши у вертикали
	local lean = rag:GetVelocity():Dot(a:Right()) / LEAN_DIV * dt * 60
	a:RotateAroundAxis(a:Forward(), lean + x * 0.02 * math.abs(a.p / 90))
	if rdir ~= 0 then
		a:RotateAroundAxis(a:Forward(), rdir * WR.RollRate() * dt)
	end
	a:Normalize()

	WR.View = a
	cmd:SetViewAngles(WR.EngineAng(a))
	return true
end)

-- ───────────────────────── ввод ─────────────────────────
local lastMask, lastToggle = 0, false
local lastView, nextView = nil, 0

hook.Add("Think", "WR_Input", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local rag = ply:Alive() and WR.GetRag(ply)
	local block = gui.IsGameUIVisible() or vgui.CursorVisible() or ply:IsTyping()

	local mask = 0
	for _, b in ipairs(WR.Binds) do
		local code = CV["bind_" .. b.id]:GetInt()
		local down = (not block) and code > 0 and input.IsButtonDown(code) or false
		WR.State[b.id] = down
		if down and b.bit then mask = bit.bor(mask, b.bit) end
	end
	if CV.wr_wep_left:GetBool() then mask = bit.bor(mask, K.WEPL) end
	if not rag then
		mask = 0
		lastView = nil
	end

	if mask ~= lastMask then
		lastMask = mask
		net.Start("WR_Keys")
		net.WriteUInt(mask, 16)
		net.SendToServer()
	end

	local v = rag and (CV.wr_freecam:GetBool() and WR.View or ply:EyeAngles())
	if v and v ~= lastView and CurTime() >= nextView then
		lastView, nextView = v, CurTime() + 0.015
		net.Start("WR_View", true)
		net.WriteFloat(math.NormalizeAngle(v.p))
		net.WriteFloat(math.NormalizeAngle(v.y))
		net.WriteFloat(math.NormalizeAngle(v.r))
		net.WriteBool(CV.wr_freecam:GetBool())
		net.SendToServer()
	end

	local t = WR.State.toggle
	if t and not lastToggle then RunConsoleCommand("wr_toggle") end
	lastToggle = t
end)

-- в рагдоле обычные ЛКМ/ПКМ не доходят до оружия, стреляют только отдельные бинды
hook.Add("CreateMove", "WR_Attack", function(cmd)
	local ply = LocalPlayer()
	if not (IsValid(ply) and ply:Alive() and WR.GetRag(ply)) then return end
	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
	cmd:RemoveKey(IN_RELOAD)
	cmd:RemoveKey(IN_USE)
	cmd:RemoveKey(IN_JUMP)
	cmd:RemoveKey(IN_DUCK)
	if WR.State.reload then cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_RELOAD)) end
	if WR.State.fire1 then cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_ATTACK)) end
	if WR.State.fire2 then cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_ATTACK2)) end
end)

-- подсказка: лежишь на спине или на животе
hook.Add("HUDPaint", "WR_BackHint", function()
	if not CV.wr_back_hint:GetBool() then return end
	local ply = LocalPlayer()
	if not (IsValid(ply) and ply:Alive()) then return end
	local rag = WR.GetRag(ply)
	if not rag then return end
	local chest = WR.TorsoDirs(rag)
	if not chest then return end
	local txt, col
	if chest.z > 0.35 then
		txt, col = "Лежишь на спине", Color(120, 200, 255)
	elseif chest.z < -0.35 then
		txt, col = "Лежишь на животе", Color(255, 200, 120)
	end
	if not txt then return end
	draw.SimpleTextOutlined(
		txt, "DermaDefaultBold",
		ScrW() * CV.wr_hud_x:GetFloat(),
		ScrH() * CV.wr_hud_y:GetFloat() + CV.wr_hud_size:GetFloat() + 14,
		col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black
	)
end)

end
