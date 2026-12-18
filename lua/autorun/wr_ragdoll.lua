if SERVER then AddCSLuaFile() end
WR = WR or {}
local WR = WR
local K = {
	HANDL = 1, HANDR = 2, GRABL = 4, GRABR = 8, ROLLL = 16, ROLLR = 32, PULL = 64, PUSH = 128,
	WEPL = 256, TENSE = 512, LEGS = 1024, FLIP = 2048,
}
WR.K = K
WR.Binds = {
	{id = "toggle", label = "Рэгдолл вкл/выкл", def = KEY_G},
	{id = "tense", bit = K.TENSE, label = "Напрячь тело (торс следует за мышью)", def = KEY_E},
	{id = "legs", bit = K.LEGS, label = "Ноги", def = KEY_LCONTROL},
	{id = "flip", bit = K.FLIP, label = "Перевернуться (со спины на живот и обратно)", def = KEY_SPACE},
	{id = "handl", bit = K.HANDL, label = "Левая рука: поднять", def = MOUSE_LEFT},
	{id = "handr", bit = K.HANDR, label = "Правая рука: поднять", def = MOUSE_RIGHT},
	{id = "grabl", bit = K.GRABL, label = "Левая рука: хват", def = KEY_LSHIFT},
	{id = "grabr", bit = K.GRABR, label = "Правая рука: хват", def = KEY_LALT},
	{id = "rolll", bit = K.ROLLL, label = "Крутиться влево", def = KEY_A},
	{id = "rollr", bit = K.ROLLR, label = "Крутиться вправо", def = KEY_D},
	{id = "pull", bit = K.PULL, label = "Тянуть к рукам", def = KEY_W},
	{id = "push", bit = K.PUSH, label = "Отталкиваться от рук", def = KEY_S},
	{id = "fire1", label = "Выстрел / удар (основной)", def = MOUSE_5, weapon = true},
	{id = "fire2", label = "Альтернативный огонь / удар", def = MOUSE_4, weapon = true},
	{id = "reload", label = "Перезарядка", def = KEY_R, weapon = true},
}
WR.Settings = {
	{name = "wr_enabled",           kind = "bool", def = "1",   min = 0,   max = 1,    label = "Рагдол разрешён"},
	{name = "wr_fall_damage",       kind = "bool", def = "1",   min = 0,   max = 1,    label = "Урон от ударов о мир / падения в рагдоле"},
	{name = "wr_fall_dmg_scale",    kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Множитель урона от падения"},
	{name = "wr_fall_dmg_minspeed", kind = "num",  def = "580", min = 100, max = 1500, dec = 0, label = "Безопасная скорость удара"},
	{name = "wr_fatal_speed",       kind = "num",  def = "1024", min = 600, max = 3000, dec = 0, label = "Смертельная скорость удара о твёрдое (стекло и мягкое не убивают)"},
	{name = "wr_fatal_height",      kind = "num",  def = "1000", min = 0,  max = 5000, dec = 0, label = "Смертельная высота падения на твёрдое, юнитов (0 = выкл)"},
	{name = "wr_fall_debug",        kind = "bool", def = "0",   min = 0,   max = 1,    label = "Писать в консоль скорость, высоту и поверхность удара"},
	{name = "wr_damage_mult",       kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Множитель получаемого урона в рагдоле"},
	{name = "wr_bone_damage",       kind = "bool", def = "1",   min = 0,   max = 1,    label = "Урон зависит от части тела (голова больнее ног)"},
	{name = "wr_bone_head",         kind = "num",  def = "2.5", min = 0,   max = 10,   dec = 2, label = "Урон по голове (множитель)"},
	{name = "wr_bone_arm",          kind = "num",  def = "0.6", min = 0,   max = 10,   dec = 2, label = "Урон по рукам (множитель)"},
	{name = "wr_bone_leg",          kind = "num",  def = "0.5", min = 0,   max = 10,   dec = 2, label = "Урон по ногам (множитель)"},
	{name = "wr_autofall",          kind = "bool", def = "1",   min = 0,   max = 1,    label = "Падая в воздухе, становиться рагдолом"},
	{name = "wr_autofall_speed",    kind = "num",  def = "500", min = 200, max = 2000, dec = 0, label = "Скорость падения вниз для авто-рагдола"},
	{name = "wr_autofall_dist",     kind = "num",  def = "100", min = 0,   max = 2000, dec = 0, label = "Мин. высота падения для авто-рагдола (удар/толчок вниз не считается)"},
	{name = "wr_auto_getup",        kind = "num",  def = "0",   min = 0,   max = 30,   dec = 1, label = "Авто-вставание после авто-рагдола, сек (0 = вручную)"},
	{name = "wr_hit_ragdoll",       kind = "bool", def = "0",   min = 0,   max = 1,    label = "Рагдол от сильного удара"},
	{name = "wr_hit_ragdoll_dmg",   kind = "num",  def = "25",  min = 1,   max = 200,  dec = 0, label = "Минимальный урон для рагдола от удара"},
	{name = "wr_getup_maxspeed",    kind = "num",  def = "200", min = 0,   max = 1000, dec = 0, label = "Макс. скорость тела для вставания"},
	{name = "wr_allow_weapons",     kind = "bool", def = "1",   min = 0,   max = 1,    label = "Оружие в руках рагдола"},
	{name = "wr_muzzle_aim",        kind = "bool", def = "1",   min = 0,   max = 1,    label = "Пули летят в точку прицела (иначе строго по стволу)"},
	{name = "wr_arm_force",         kind = "num",  def = "500", min = 100, max = 5000, dec = 0, label = "Сила рук"},
	{name = "wr_screen_hands",      kind = "bool", def = "1",   min = 0,   max = 1,    label = "Руки по сторонам экрана (на спине лево/право не путаются)"},
	{name = "wr_roll_power",        kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Сила разворота (A / D)"},
	{name = "wr_grip_force",        kind = "num",  def = "250000", min = 0, max = 2000000, dec = 0, label = "Сила сжатия рук (0 = не разжимаются)"},
	{name = "wr_pull_force",        kind = "num",  def = "1",   min = 0.1, max = 5,    dec = 2, label = "Сила тяги к рукам (W)"},
	{name = "wr_push_force",        kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Сила отталкивания от рук (S)"},
	{name = "wr_hull_width",        kind = "num",  def = "16",  min = 4,   max = 20,   dec = 0, label = "Ширина коллайдера игрока вне рагдола, по умолчанию: 16"},
	{name = "wr_hull_height",       kind = "num",  def = "72",  min = 16,  max = 100,  dec = 0, label = "Высота коллайдера игрока вне рагдола, по умолчанию: 72"},
	{name = "wr_eye_down",          kind = "num",  def = "0",   min = -5,  max = 10,   dec = 1, label = "Смещение камеры вниз (относительно глаз головы)"},
	{name = "wr_flashlight_fov",    kind = "num",  def = "100", min = 10,  max = 170,  dec = 0, label = "FOV фонарика в рэгдолле (по умолчанию: 100)"},
	{name = "wr_cam_fwd",           kind = "num",  def = "0",   min = -5,  max = 20,   dec = 1, label = "Смещение камеры вперёд от глаз головы (0 = ровно в глазах)"},
	{name = "wyldi_hands_autogive",   kind = "bool", def = "1", min = 0, max = 1, group = "hands", label = "Выдавать руки при спавне"},
	{name = "wyldi_hands_autoselect", kind = "bool", def = "1", min = 0, max = 1, group = "hands", label = "Автоматически брать руки в руки"},
	{name = "wr_freecam",   kind = "bool", def = "1", label = "Камера без ограничений по осям (в рагдоле)", client = true},
	{name = "wr_wep_left",  kind = "bool", def = "0", label = "Оружие в левой руке", client = true},
	{name = "wr_hide_head", kind = "bool", def = "1", label = "Скрывать свою голову (только у тебя на экране)", client = true},
	{name = "wr_death_pov", kind = "bool", def = "1", label = "Смерть от первого лица (камера остаётся в голове рагдола)", client = true},
	{name = "wr_back_hint", kind = "bool", def = "1", label = "Показывать, лежишь ли ты на спине / животе", client = true},
	{name = "wr_hud",       kind = "bool", def = "1", label = "Кружки рук на экране", client = true, hud = true},
	{name = "wr_hud_x",     kind = "num", def = "0.5",  min = 0,  max = 1,   dec = 3, client = true, hidden = true},
	{name = "wr_hud_y",     kind = "num", def = "0.58", min = 0,  max = 1,   dec = 3, client = true, hidden = true},
	{name = "wr_hud_gap",   kind = "num", def = "60",   min = 20, max = 600, dec = 0, label = "Расстояние между кружками", client = true, hud = true},
	{name = "wr_hud_size",  kind = "num", def = "18",   min = 8,  max = 60,  dec = 0, label = "Размер кружков", client = true, hud = true},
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
end
if SERVER then
	-- раньше ширина задавалась целиком (32), теперь это половина (16)
	if CV.wr_hull_width:GetFloat() > 20 then CV.wr_hull_width:SetString("16") end
end
-- свободный угол камеры (pitch за пределами 90) -> обычный угол движка
function WR.EngineAng(a)
	local p, y = math.NormalizeAngle(a.p), a.y
	if p > 90 then
		p, y = 180 - p, y + 180
	elseif p < -90 then
		p, y = -180 - p, y + 180
	end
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
-- ось X кости = вдоль позвоночника к голове, ось Y кости = грудью вперёд (= -Right())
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
	-- любая другая смерть (суицид, NPC, другой гейммод): берём обычный труп игрока
	if CLIENT then
		r = ply:GetRagdollEntity()
		if IsValid(r) then return r end
	end
end
function WR.Key(ply, b)
	return bit.band(ply.WR_Keys or 0, b) ~= 0
end

-- ═════════════════════ КАМЕРА = ГОЛОВА ═════════════════════
-- Камера ВСЕГДА стоит в глазу головы рагдола. Никаких отодвиганий от стен,
-- никаких «нет позиции -> камера уезжает к игроку».
--  * позиция головы берётся из кости (на клиенте перед чтением вызывается SetupBones,
--    чтобы не было отставания на кадр);
--  * смещение глаза относительно головы запоминается один раз (в локальных осях головы),
--    поэтому его не портит ни уменьшение головы на клиенте, ни анимация;
--  * если глаз посчитать не удалось, возвращаем центр головы, а не nil.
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
-- единственная защита: если глаз смещён вперёд и там сразу стена, камера встаёт перед стеной
local function ClipEye(from, eye)
	if from:DistToSqr(eye) < 0.01 then return eye end
	local tr = util.TraceLine({start = from, endpos = eye, mask = MASK_SOLID_BRUSHONLY})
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
			-- у модели нет «глаз»: камера в центре головы
			rag.WR_ELP, rag.WR_ELA = Vector(0, 0, 0), Angle(0, 0, 0)
		else
			local att = rag:GetAttachment(ai)
			-- кости ещё не готовы (первый кадр): камера в голове, смещение запомним позже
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
			WR.Toggle(ent, true)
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
		if s.server and s.name == name then CV[name]:SetString(val) return end
	end
end)
local IDEAL_MASS = {
	["ValveBiped.Bip01_Pelvis"] = 12.8, ["ValveBiped.Bip01_Spine1"] = 24.4, ["ValveBiped.Bip01_Spine2"] = 24.4,
	["ValveBiped.Bip01_Head1"] = 2.2,
	["ValveBiped.Bip01_R_UpperArm"] = 3.5, ["ValveBiped.Bip01_L_UpperArm"] = 3.4,
	["ValveBiped.Bip01_R_Forearm"] = 1.8, ["ValveBiped.Bip01_L_Forearm"] = 1.8,
	["ValveBiped.Bip01_R_Hand"] = 1.0, ["ValveBiped.Bip01_L_Hand"] = 1.0,
	["ValveBiped.Bip01_R_Thigh"] = 10.2, ["ValveBiped.Bip01_L_Thigh"] = 10.2,
	["ValveBiped.Bip01_R_Calf"] = 5.0, ["ValveBiped.Bip01_L_Calf"] = 5.0,
	["ValveBiped.Bip01_R_Foot"] = 2.4, ["ValveBiped.Bip01_L_Foot"] = 2.4,
}
local CAMERA_WEPS = {weapon_physgun = true, gmod_tool = true, weapon_physcannon = true, gmod_camera = true}
local SKIP_USE = {prop_physics = true, prop_physics_multiplayer = true, prop_physics_override = true, prop_ragdoll = true, func_physbox = true}
local sp = {}
-- ───────────────── урон по частям тела ─────────────────
-- наш номер кости -> группа
local BONE_GROUP = {
	[2] = "arm", [3] = "arm", [4] = "arm", [5] = "arm", [6] = "arm", [7] = "arm",
	[8] = "leg", [9] = "leg", [11] = "leg", [12] = "leg", [13] = "leg", [14] = "leg",
	[10] = "head",
}
local gcache = {}
-- номер физ-объекта -> группа (у торса группы нет, множитель 1)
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
-- ближайший к точке физ-объект рагдола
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
-- урон, у которого есть конкретная точка попадания
local POINT_DMG = bit.bor(DMG_BULLET, DMG_BUCKSHOT, DMG_SLASH, DMG_CLUB, DMG_CRUSH, DMG_SNIPER)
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
		if f:LengthSqr() > 0.01 and u:LengthSqr() > 0.01 then ang = f:GetNormalized():AngleEx(u:GetNormalized()) end
	end
	local pos = hand:GetPos() + ang:Forward() * 4
	rag.WR_PPos, rag.WR_PAng = pos, ang
	prop:SetPos(pos)
	prop:SetAngles(ang)
end
-- Игрок на сервере ВСЕГДА стоит в глазу головы рагдола (мгновенно, без Lerp),
-- чтобы позиция игрока, его звук, PVS и выстрелы совпадали с камерой.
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
	L = {up = 3, fore = 4, hand = 5, roll = -45},
	R = {up = 2, fore = 6, hand = 7, roll = -90},
}
local function ArmGravity(rag, S, reaching)
	for _, n in ipairs({S.up, S.fore, S.hand}) do
		local p = rag:GetPhysicsObjectNum(PhysNum(rag, n))
		if IsValid(p) then p:EnableGravity(not reaching) end
	end
end
local function FindSurface(rag, ply, from, d1, d2)
	local best
	for _, d in ipairs({d1, d2, Vector(0, 0, -1)}) do
		local tr = util.TraceLine({start = from, endpos = from + d * 30, filter = {rag, ply, rag.WR_Prop}, mask = MASK_SOLID})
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
	local arm = CV.wr_arm_force:GetFloat()
	local armD = arm * 0.75
	local f1 = angles:Forward()
	local up0 = angles:Up()
	local u1 = RotVec(up0, f1, S.roll)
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
local function TorsoHead(rag, angles, tense, duck, rifle)
	if tense then
		local a = Angle(angles.p, angles.y, angles.r)
		if rifle then a:RotateAroundAxis(a:Up(), 30) end
		if duck then a:RotateAroundAxis(a:Right(), 30) end
		a:RotateAroundAxis(a:Forward(), 90)
		a:RotateAroundAxis(a:Up(), 90)
		a:RotateAroundAxis(a:Forward(), rifle and 120 or 180)
		Shadow(rag, 1, 0.1, a, 80, 20)
	end
	-- голова ВСЕГДА повёрнута туда же, куда смотрит камера (камера сидит в голове)
	local h = Angle(angles.p, angles.y, angles.r)
	if tense and duck then h:RotateAroundAxis(h:Right(), -90) end
	h:RotateAroundAxis(h:Forward(), 90)
	h:RotateAroundAxis(h:Up(), 90)
	Shadow(rag, 10, 0.1, h, 100, 60)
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
	for _, n in ipairs({2, 3, 4, 5, 6, 7, 8, 9, 11, 12}) do
		Shadow(rag, n, 0.001, AngleRand(-rnd, rnd), (n >= 4 and n <= 7) and spd * 2 or spd, damp)
	end
end
local RIFLE_HOLD = {ar2 = true, smg = true, shotgun = true, crossbow = true, rpg = true, physgun = true}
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
local DIRS = {Vector(1, 0, 0), Vector(-1, 0, 0), Vector(0, 1, 0), Vector(0, -1, 0), Vector(0, 0, 1), Vector(0, 0, -1)}
local USEHULL = Vector(6, 6, 6)
local function HandUse(ply, rag, hand)
	local tr = util.TraceHull({start = hand:GetPos(), endpos = hand:GetPos(), mins = -USEHULL, maxs = USEHULL,
		filter = {rag, ply, rag.WR_Prop, game.GetWorld()}, mask = MASK_SOLID})
	local ent = tr.Entity
	if not IsValid(ent) then return end
	if ent:IsVehicle() then
		WR.Release(ply, "up")
		timer.Simple(0.05, function()
			if IsValid(ply) and IsValid(ent) and ply:Alive() then ply:EnterVehicle(ent) end
		end)
		return true
	elseif ent:IsWeapon() then
		if not IsValid(ent:GetOwner()) and hook.Run("PlayerCanPickupWeapon", ply, ent) ~= false then ply:PickupWeapon(ent) end
	elseif not SKIP_USE[ent:GetClass()] then
		ent:Use(ply, ply, USE_TOGGLE, 1)
	end
end
-- left: какая это рука тела; want: нажата ли её кнопка хвата (с учётом "рук по сторонам экрана")
local function Grip(ply, rag, left, want)
	local field = left and "WR_ConsL" or "WR_ConsR"
	local cons = rag[field]
	local pressed = want and not rag[field .. "Was"]
	rag[field .. "Was"] = want
	if pressed then
		local h = rag:GetPhysicsObjectNum(PhysNum(rag, left and 5 or 7))
		if IsValid(h) and HandUse(ply, rag, h) then return true end
	end
	if not want then
		if IsValid(cons) then cons:Remove() end
		return
	end
	if IsValid(cons) or (rag[field .. "CD"] or 0) > CurTime() then return end
	local pn = PhysNum(rag, left and 5 or 7)
	local hand = rag:GetPhysicsObjectNum(pn)
	if not IsValid(hand) then return end
	local hp = hand:GetPos()
	local tr
	for _, d in ipairs(DIRS) do
		local t = util.TraceLine({start = hp, endpos = hp + d * 8, filter = {rag, ply, rag.WR_Prop}, mask = MASK_SOLID})
		if t.Hit and not t.HitSky then tr = t break end
	end
	if not tr then return end
	local ent = tr.Entity
	if not IsValid(ent) then ent = game.GetWorld() end
	local c = constraint.Weld(rag, ent, pn, ent:IsWorld() and 0 or tr.PhysicsBone, CV.wr_grip_force:GetFloat(), false, false)
	if not IsValid(c) then rag[field .. "CD"] = CurTime() + 0.3 return end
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
	if not (pull or push) then return end
	local a2 = Angle(angles.p, angles.y, angles.r)
	a2:RotateAroundAxis(a2:Right(), 30)
	local fwd = a2:Forward()
	local torso = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
	if not IsValid(torso) then return end
	local dt = FrameTime() / 0.015
	local mul = CV.wr_pull_force:GetFloat()
	for _, left in ipairs({true, false}) do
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
				hand:ApplyForceCenter(-force)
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
			list[#list + 1] = {p = p, m = m, c = c}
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
	-- позвоночник вертикален: вокруг него переворачивать нечего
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
local function Control(ply, rag)
	local ct = CurTime()
	local angles = WR.ViewAng(ply)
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
	if rag:GetVelocity():Length() > 150 then velAdd = rag:GetPhysicsObject():GetVelocity() / 224 end
	GripFingers(rag, hasWep and (wl and "L" or "R") or nil)
	TorsoHead(rag, angles, tense, duck, rifle)
	-- HandUse мог посадить в транспорт, тогда тела уже нет
	if Grip(ply, rag, true, WR.Key(ply, gL)) or Grip(ply, rag, false, WR.Key(ply, gR)) then return end
	ArmGravity(rag, ARMS.L, raiseL)
	ArmGravity(rag, ARMS.R, raiseR)
	if raiseL and not IsValid(rag.WR_ConsL) then Reach(ply, rag, ARMS.L, angles, hasWep and wl, duck, velAdd) end
	if raiseR and not IsValid(rag.WR_ConsR) then Reach(ply, rag, ARMS.R, angles, hasWep and not wl, duck, velAdd) end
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
	UpdateWeapon(ply, rag, wl and raiseL or (not wl and raiseR))
	PlacePlayer(ply, rag)
	local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
	if IsValid(pel) then
		ply.WR_LastPos = pel:GetPos()
		-- скорость тела до удара (нужна, чтобы одинокая конечность не считалась ударом)
		rag.WR_Spd = pel:GetVelocity():Length()
	end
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
	local filter = {ply, rag, rag and rag.WR_Prop}
	for i = 0, 40 do
		local o = i == 0 and vector_origin or Vector(math.Rand(-1, 1), math.Rand(-1, 1), 0) * (8 + i * 1.5)
		local f = util.TraceLine({start = base + o + vector_up * 10, endpos = base + o - vector_up * 70, filter = filter, mask = MASK_PLAYERSOLID})
		if f.Hit and not f.StartSolid then
			local p = f.HitPos + vector_up * 1
			local t = util.TraceHull({start = p, endpos = p, mins = mins, maxs = maxs, filter = filter, mask = MASK_PLAYERSOLID})
			if not t.StartSolid and not t.Hit then return p end
		end
	end
	return base + vector_up * 8
end
function WR.Release(ply, mode)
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
		ply:SetPos(FindStand(ply, rag, base))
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
-- удар рагдола о твёрдое: урон набирается за короткое окно, берётся самый сильный удар
-- (иначе первой касалась бы стопа, а настоящий удар торсом попадал в кулдаун)
local IMPACT_WINDOW = 0.1
local function ApplyImpact(e)
	local d = e.WR_ImpD or 0
	e.WR_ImpD, e.WR_ImpT = nil, nil
	local p = e.WR_Ply
	if d < 1 or not IsValid(p) or not p:Alive() then return end
	e.WR_NextHit = CurTime() + 0.4
	local di = DamageInfo()
	di:SetDamage(d)
	di:SetAttacker(game.GetWorld())
	di:SetInflictor(game.GetWorld())
	di:SetDamageType(DMG_FALL)
	p:TakeDamageInfo(di)
end
local function OnRagCollide(e, data)
	local p = e.WR_Ply
	if not IsValid(p) or not CV.wr_fall_damage:GetBool() then return end
	local ct = CurTime()
	if ct < (e.WR_Born or 0) + 0.2 or (e.WR_NextHit or 0) > ct then return end
	-- в хвате и сразу после него удары не считаются
	if IsValid(e.WR_ConsL) or IsValid(e.WR_ConsR) then return end
	if (e.WR_ConsLCD or 0) > ct or (e.WR_ConsRCD or 0) > ct then return end
	local safe = CV.wr_fall_dmg_minspeed:GetFloat()
	local he = data.HitEntity
	if IsValid(he) and (he == e.WR_GripEntL or he == e.WR_GripEntR) then return end
	-- считаем только мир и неподвижное (заморожённые пропы); подвижное бьёт обычным уроном
	if IsValid(he) and not he:IsWorld() then
		local ho = data.HitObject
		if not (IsValid(ho) and not ho:IsMotionEnabled()) then return end
	end
	-- скорость вдоль нормали: скольжение по полу урона не даёт
	local vn = math.abs(data.OurOldVelocity:Dot(data.HitNormal))
	if vn < safe then return end
	-- одинокая быстрая конечность при медленном теле — не удар
	if (e.WR_Spd or 0) < safe * 0.5 then return end
	local idx
	for i = 0, e:GetPhysicsObjectCount() - 1 do
		if e:GetPhysicsObjectNum(i) == data.PhysObject then idx = i break end
	end
	local d = (vn - safe) * 0.225 * CV.wr_fall_dmg_scale:GetFloat() * WR.BoneMult(e, idx)
	if d < 1 then return end
	if d > (e.WR_ImpD or 0) then e.WR_ImpD = d end
	if e.WR_ImpT then return end
	e.WR_ImpT = true
	-- урон применяем вне физического колбэка
	timer.Simple(IMPACT_WINDOW, function()
		if IsValid(e) then ApplyImpact(e) end
	end)
end
function WR.Create(ply, auto)
	if not CV.wr_enabled:GetBool() then return end
	-- в ноуклипе рагдолиться можно
	if not IsValid(ply) or not ply:Alive() or IsValid(ply.WR_Rag) or ply:InVehicle() then return end
	local rag = ents.Create("prop_ragdoll")
	if not IsValid(rag) then return end
	rag:SetModel(ply:GetModel())
	rag:SetPos(ply:GetPos())
	rag:SetAngles(Angle(0, ply:EyeAngles().y, 0))
	rag:Spawn()
	rag:Activate()
	if rag:GetPhysicsObjectCount() < 1 then rag:Remove() return end
	rag:SetSkin(ply:GetSkin())
	for _, bg in ipairs(ply:GetBodyGroups()) do
		rag:SetBodygroup(bg.id, ply:GetBodygroup(bg.id))
	end
	rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	-- цвет игрока: клиент отдаёт его материалам рагдола (WR_PC)
	rag:SetNWVector("WR_PC", ply:GetPlayerColor())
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
	-- вес задаётся заново каждой кости, поэтому комбайн весит столько же, сколько обычный человек
	for i = 0, rag:GetPhysicsObjectCount() - 1 do
		local ph = rag:GetPhysicsObjectNum(i)
		local bone = rag:TranslatePhysBoneToBone(i)
		local name = bone >= 0 and rag:GetBoneName(bone)
		if IsValid(ph) then ph:SetMass((IDEAL_MASS[name] or 8) / 2) end
	end
	ply.WR_Rag = rag
	ply.WR_View = nil
	ply:SetNWEntity("WR_DeathRag", NULL)
	rag.WR_Auto = auto
	rag.WR_Born = CurTime()
	rag.WR_Spd = vel:Length()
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
		local max = CV.wr_getup_maxspeed:GetFloat()
		if not force and IsValid(ph) and ph:GetVelocity():Length() > max then return end
		WR.Release(ply, "up")
	else
		WR.Create(ply)
	end
end
concommand.Add("wr_toggle", function(ply)
	if IsValid(ply) then WR.Toggle(ply) end
end)
-- Авто-рагдол только от настоящего падения: летим вниз быстрее порога И уже упали
-- с достаточной высоты. Взлёт вверх, толчок или быстрый горизонтальный бег не считаются.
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
			elseif not CV.wr_enabled:GetBool() or ShouldAutoGetUp(rag) then
				WR.Release(ply, "up")
			else
				local ok, err = pcall(Control, ply, rag)
				if not ok then ErrorNoHalt("[wr_ragdoll] " .. tostring(err) .. "\n") end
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
			filter = {ply, rag, rag.WR_Prop},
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
		WR.Release(ply, "noclip")
		return true
	end
end)
hook.Add("EntityTakeDamage", "WR_Dmg", function(ent, dmg)
	-- взрыв задевает и тело, и невидимого игрока: считаем только тело
	if ent:IsPlayer() then
		if IsValid(ent.WR_Rag) and not ent.WR_Fwd and dmg:IsDamageType(DMG_BLAST) then return true end
		return
	end
	local ply = ent.WR_Ply
	if not IsValid(ply) or ent:GetClass() ~= "prop_ragdoll" then return end
	if dmg:GetAttacker() == ply then return true end
	if dmg:IsDamageType(DMG_CRUSH) then
		-- удары о мир считает PhysicsCollide
		local att = dmg:GetAttacker()
		if not IsValid(att) or att:IsWorld() then return true end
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
else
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
			if pos then
				WR.UpdateFlash(ply, pos, ang)
			else
				KillFlash(ply)
			end
		end
	end
	for ply in pairs(FLASH) do
		if not IsValid(ply) then
			KillFlash(ply)
		end
	end
end)
-- ───────────────────────── голова (только на клиенте) ─────────────────────────
-- Голова своего рагдола уменьшается ТОЛЬКО при отрисовке (RenderOverride), чтобы не
-- загораживать камеру. Камера и сервер считают глаз по кости головы и по смещению,
-- запомненному заранее (WR_ELP), поэтому уменьшение на них никак не влияет.
-- На сервере и у остальных игроков голова обычная.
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
-- ───────────────────────── цвет игрока на рагдоле ─────────────────────────
-- PlayerColor-прокси материала берёт цвет у GetPlayerColor сущности.
-- OnEntityCreated на клиенте иногда ещё не знает класс, поэтому добираем сканом.
local WHITE = Vector(1, 1, 1)
local function SetPC(e)
	if not IsValid(e) or e.WR_PCSet or e:GetClass() ~= "prop_ragdoll" then return end
	e.WR_PCSet = true
	e.GetPlayerColor = function(s) return s:GetNWVector("WR_PC", WHITE) end
end
hook.Add("OnEntityCreated", "WR_PC", SetPC)
hook.Add("NetworkEntityCreated", "WR_PC", SetPC)
timer.Create("WR_PCSweep", 1, 0, function()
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
		-- крайний случай (у модели нет ни кости головы, ни физики головы): остаёмся у тела, а не у игрока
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
	return {origin = eye, angles = ang, fov = fov, znear = 1, drawviewer = false}
end)
-- ───────────────────────── мышь ─────────────────────────
-- Мышь вращает камеру вокруг её собственных осей: ни упора, ни переворотов.
local ROLL_HOLD   = 0.8      -- сколько секунд после A/D камера не выравнивается
local LEVEL_SPEED = 0.7      -- скорость выравнивания крена
local LEAN_DIV    = 1500     -- боковая скорость тела -> наклон камеры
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
	a:RotateAroundAxis(a:Up(),    -x * m_yaw:GetFloat())
	-- наклон от бокового движения (привязан ко времени: на 60 fps как раньше) + подкрут от поворота мыши у вертикали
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
local VIEW_SEND_DT = 0.015
local lastMask, lastToggle = 0, false
local lastView, lastFree, nextView = nil, nil, 0
hook.Add("Think", "WR_Input", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local rag = ply:Alive() and WR.GetRag(ply)
	local block = gui.IsGameUIVisible() or vgui.CursorVisible() or ply:IsTyping()
	-- опрос биндов -> WR.State и битовая маска для сервера
	local mask = 0
	for _, b in ipairs(WR.Binds) do
		local code = CV["bind_" .. b.id]:GetInt()
		local down = not block and code > 0 and input.IsButtonDown(code)
		WR.State[b.id] = down
		if down and b.bit then mask = bit.bor(mask, b.bit) end
	end
	if not rag then
		mask, lastView = 0, nil
	elseif CV.wr_wep_left:GetBool() then
		mask = bit.bor(mask, K.WEPL)
	end
	if mask ~= lastMask then
		lastMask = mask
		net.Start("WR_Keys")
		net.WriteUInt(mask, 16)
		net.SendToServer()
	end
	-- углы камеры на сервер (не чаще раза в VIEW_SEND_DT и только при изменении)
	if rag then
		local freecam = CV.wr_freecam:GetBool()
		local v = freecam and WR.View or ply:EyeAngles()
		if v and CurTime() >= nextView and (v ~= lastView or freecam ~= lastFree) then
			lastView, lastFree, nextView = Angle(v.p, v.y, v.r), freecam, CurTime() + VIEW_SEND_DT
			net.Start("WR_View", true)
			net.WriteFloat(math.NormalizeAngle(v.p))
			net.WriteFloat(math.NormalizeAngle(v.y))
			net.WriteFloat(math.NormalizeAngle(v.r))
			net.WriteBool(freecam)
			net.SendToServer()
		end
	end
	-- переключение рагдола по нажатию (не по удержанию)
	local t = WR.State.toggle == true
	if t and not lastToggle then RunConsoleCommand("wr_toggle") end
	lastToggle = t
end)
-- В рагдоле обычные ЛКМ/ПКМ/R/E/Space/Ctrl до оружия не доходят,
-- стреляют только отдельные бинды.
local BLOCKED_KEYS = bit.bor(IN_ATTACK, IN_ATTACK2, IN_RELOAD, IN_USE, IN_JUMP, IN_DUCK)
local FIRE_BINDS = {
	{"reload", IN_RELOAD},
	{"fire1",  IN_ATTACK},
	{"fire2",  IN_ATTACK2},
}
hook.Add("CreateMove", "WR_Attack", function(cmd)
	local ply = LocalPlayer()
	if not (IsValid(ply) and ply:Alive() and WR.GetRag(ply)) then return end
	local btn = bit.band(cmd:GetButtons(), bit.bnot(BLOCKED_KEYS))
	for _, f in ipairs(FIRE_BINDS) do
		if WR.State[f[1]] then btn = bit.bor(btn, f[2]) end
	end
	cmd:SetButtons(btn)
end)
-- ───────────────────────── на спине или нет ─────────────────────────
-- Подсказка по центру сверху: видно, лежишь ли ты грудью вверх, и какой кнопкой перевернуться.
local COL_BACK  = Color(255, 170, 60)
local COL_FRONT = Color(140, 220, 140)
hook.Add("HUDPaint", "WR_Posture", function()
	if not CV.wr_back_hint:GetBool() then return end
	local ply = LocalPlayer()
	local rag = IsValid(ply) and ply:Alive() and WR.GetRag(ply)
	if not rag then return end
	local chest = WR.TorsoDirs(rag)
	if not chest then return end
	local txt, col
	if chest.z > 0.5 then
		local code = CV.bind_flip:GetInt()
		txt = "НА СПИНЕ"
		if code > 0 then txt = txt .. "  [" .. string.upper(input.GetKeyName(code) or "?") .. "] перевернуться" end
		col = COL_BACK
	elseif chest.z < -0.5 then
		txt, col = "НА ЖИВОТЕ", COL_FRONT
	else
		return
	end
	draw.SimpleTextOutlined(txt, "Trebuchet24", ScrW() * 0.5, ScrH() * 0.08, col,
		TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))
end)
end
