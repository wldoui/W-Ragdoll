WR = WR or {}

local DEFAULT_BONES = {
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

WR.A = {
	LHAND = 1, RHAND = 2, TENSE = 4, LEGS = 8, GRABL = 16, GRABR = 32, FWD = 64, BACK = 128,
	FIRE = 256, ALT = 512, RELOAD = 1024, ROLLL = 2048, ROLLR = 4096,
	HANDL = 8192,
}
local K = WR.A

------------------------------------------------------------------ server settings (shared, replicated)
WR.SvVars = {
	{name = "wr_enabled",           kind = "bool", def = "1",   min = 0,   max = 1,    label = "Рагдол разрешён"},
	{name = "wr_fall_damage",       kind = "bool", def = "1",   min = 0,   max = 1,    label = "Урон от ударов о мир / падения в рагдоле"},
	{name = "wr_fall_dmg_scale",    kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Множитель урона от падения"},
	{name = "wr_fall_dmg_minspeed", kind = "num",  def = "580", min = 100, max = 1500, dec = 0, label = "Безопасная скорость удара"},
	{name = "wr_damage_mult",       kind = "num",  def = "1",   min = 0,   max = 5,    dec = 2, label = "Множитель получаемого урона в рагдоле"},
	{name = "wr_autofall",          kind = "bool", def = "1",   min = 0,   max = 1,    label = "Падая в воздухе, становиться рагдолом"},
	{name = "wr_autofall_speed",    kind = "num",  def = "500", min = 200, max = 2000, dec = 0, label = "Скорость падения для авто-рагдола"},
	{name = "wr_auto_getup",        kind = "num",  def = "0",   min = 0,   max = 30,   dec = 1, label = "Авто-вставание после авто-рагдола, сек (0 = вручную)"},
	{name = "wr_hit_ragdoll",       kind = "bool", def = "0",   min = 0,   max = 1,    label = "Рагдол от сильного удара"},
	{name = "wr_hit_ragdoll_dmg",   kind = "num",  def = "25",  min = 1,   max = 200,  dec = 0, label = "Минимальный урон для рагдола от удара"},
	{name = "wr_getup_maxspeed",    kind = "num",  def = "200", min = 0,   max = 1000, dec = 0, label = "Макс. скорость тела для вставания"},
	{name = "wr_allow_weapons",     kind = "bool", def = "1",   min = 0,   max = 1,    label = "Оружие в руках рагдола"},
	{name = "wr_muzzle_aim",        kind = "bool", def = "1",   min = 0,   max = 1,    label = "Пули летят в точку прицела (иначе строго по стволу)"},
	{name = "wr_arm_force",         kind = "num",  def = "500", min = 100, max = 5000, dec = 0, label = "Сила рук"},
	{name = "wr_roll_power",        kind = "num",  def = "1",   min = 0,   max = 3,    dec = 2, label = "Сила кувырков (A / D)"},
	{name = "wr_grip_force",        kind = "num",  def = "250000", min = 0, max = 2000000, dec = 0, label = "Сила сжатия рук (0 = не разжимаются)"},
	{name = "wr_pull_force",        kind = "num",  def = "1",   min = 0.1, max = 5,    dec = 2, label = "Сила тяги рук (W / S)"},
	{name = "wr_hull_width",        kind = "num",  def = "16",  min = 4,   max = 20,   dec = 0, label = "Ширина коллайдера игрока вне рагдола, Поумолчанию: 16"},
	{name = "wr_hull_height",       kind = "num",  def = "72",  min = 16,  max = 100,   dec = 0, label = "Высота коллайдера игрока вне рагдола, Поумолчанию: 72"},
	{name = "wr_eye_down",          kind = "num",  def = "0",   min = -5,  max = 20,   dec = 1, label = "Камера и фонарик ниже глаз (юниты)"},
}

local CV = {}
do
	local FL = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED)
	for _, v in ipairs(WR.SvVars) do
		CV[v.name] = GetConVar(v.name) or CreateConVar(v.name, v.def, FL, v.label, v.min, v.max)
	end
end
WR.CV = CV

------------------------------------------------------------------ weapon model helpers (shared)
WR.LEFT_ROLL = Angle(0, 0, 180)
WR.FALLBACK_OFFSET = Vector(3, 0, 0)
WR.WepInfo = {}

function WR.WepModel(wep)
	local m
	if wep.GetWeaponWorldModel then m = wep:GetWeaponWorldModel() end
	if not m or m == "" then m = wep.WorldModel end
	if not m or m == "" then m = wep:GetModel() end
	if not isstring(m) or m == "" then return end
	return m
end

local function BuildInfo(e)
	local info = {}
	if CLIENT then e:SetupBones() end

	local handM
	local b = e:LookupBone("ValveBiped.Bip01_R_Hand")
	if b and b >= 0 then
		handM = e:GetBoneMatrix(b)
		if not handM then
			local p, a = e:GetBonePosition(b)
			if p then
				handM = Matrix()
				handM:SetTranslation(p)
				handM:SetAngles(a)
			end
		end
		if handM then info.inv = handM:GetInverseTR() end
	end

	local id = e:LookupAttachment("muzzle")
	if id <= 0 then id = e:LookupAttachment("muzzle_flash") end
	local at = id > 0 and e:GetAttachment(id)
	local mat = Matrix()
	if at then
		mat:SetTranslation(at.Pos)
		mat:SetAngles(at.Ang)
	else
		local mins, maxs = e:GetModelBounds()
		local fwd = handM and handM:GetForward() or Vector(1, 0, 0)
		local size = maxs - mins
		local ext = (math.abs(fwd.x) * size.x + math.abs(fwd.y) * size.y + math.abs(fwd.z) * size.z) * 0.5
		mat:SetTranslation((mins + maxs) * 0.5 + fwd * ext)
		mat:SetAngles(fwd:Angle())
	end
	info.mat = mat
	return info
end

function WR.GetWepInfo(model)
	local info = WR.WepInfo[model]
	if info ~= nil then return info end
	if not util.IsValidModel(model) then
		WR.WepInfo[model] = false
		return false
	end

	local e
	if SERVER then
		e = ents.Create("prop_dynamic")
		if not IsValid(e) then return false end
		e:SetModel(model)
		e:SetPos(vector_origin)
		e:SetAngles(angle_zero)
		e:Spawn()
	else
		e = ClientsideModel(model)
		if not IsValid(e) then return false end
		e:SetNoDraw(true)
		e:SetPos(vector_origin)
		e:SetAngles(angle_zero)
	end
	info = BuildInfo(e)
	e:Remove()
	WR.WepInfo[model] = info
	return info
end

function WR.WepWorldMatrix(info, hpos, hang, left)
	local H = Matrix()
	H:SetTranslation(hpos)
	H:SetAngles(hang)
	if left then H:Rotate(WR.LEFT_ROLL) end
	if info and info.inv then return H * info.inv end
	H:Translate(WR.FALLBACK_OFFSET)
	return H
end

------------------------------------------------------------------ shared hooks
local BLOCKED_KEYS = bit.bor(IN_ATTACK, IN_ATTACK2, IN_USE, IN_JUMP, IN_DUCK, IN_SPEED, IN_WALK, IN_RELOAD)

local function GetRag(ply)
	return ply:GetNWEntity("WR_Rag")
end

function WR.Key(ply, flag)
	return bit.band(ply.WR_Keys or 0, flag) ~= 0
end

local function HasInput(ply)
	return bit.band(ply.WR_Keys or 0, bit.bnot(K.HANDL)) ~= 0
end

local function ApplyHull(ply)
	local w, h = CV.wr_hull_width:GetFloat(), CV.wr_hull_height:GetFloat()
	local custom = w ~= 16 or h ~= 72
	if not custom and not ply.WR_HullOn then return end
	ply.WR_HullOn = custom
	local _, mx = ply:GetHull()
	if mx.x == w and mx.z == h then return end
	local hd = math.min(36, h)
	ply:SetHull(Vector(-w, -w, 0), Vector(w, w, h))
	ply:SetHullDuck(Vector(-w, -w, 0), Vector(w, w, hd))
	ply:SetViewOffset(Vector(0, 0, h - 8))
	ply:SetViewOffsetDucked(Vector(0, 0, hd - 8))
end

function WR.RollRate()
	return CV.wr_roll_power:GetFloat() * 70
end

hook.Add("StartCommand", "WR_Keys", function(ply, cmd)
	if CLIENT then
		if ply ~= LocalPlayer() then return end
		ply.WR_Keys = IsValid(GetRag(ply)) and WR.ComputeMask() or 0
	end
	if not IsValid(GetRag(ply)) then
		if SERVER or ply:Alive() then ApplyHull(ply) end
		return
	end

	local mask = ply.WR_Keys or 0
	local b = bit.band(cmd:GetButtons(), bit.bnot(BLOCKED_KEYS))
	if CV.wr_allow_weapons:GetBool() then
		if bit.band(mask, K.FIRE) ~= 0 then b = bit.bor(b, IN_ATTACK) end
		if bit.band(mask, K.ALT) ~= 0 then b = bit.bor(b, IN_ATTACK2) end
		if bit.band(mask, K.RELOAD) ~= 0 then b = bit.bor(b, IN_RELOAD) end
	end
	cmd:SetButtons(b)

	if SERVER and bit.band(mask, K.FIRE + K.ALT) ~= 0 then
		local rag = ply.WR_Rag
		if IsValid(rag) and WR.PlacePlayer then
			rag.WR_FireUntil = CurTime() + 0.35
			WR.PlacePlayer(ply, rag)
		end
	end
end)

hook.Add("Move", "WR_NoMove", function(ply)
	if IsValid(GetRag(ply)) then return true end
end)

hook.Add("PlayerFootstep", "WR_Footstep", function(ply)
	if IsValid(GetRag(ply)) then return true end
end)

local PLAYER = FindMetaTable("Player")
WR.OrigGetRagdollEntity = WR.OrigGetRagdollEntity or PLAYER.GetRagdollEntity
function PLAYER:GetRagdollEntity()
	local ent = self:GetNWEntity("WR_Death")
	return IsValid(ent) and ent or WR.OrigGetRagdollEntity(self)
end

hook.Add("Initialize", "WR_Property", function()
	if not properties then return end
	local function Target(ent)
		if not IsValid(ent) then return end
		if ent:IsPlayer() then return ent end
		local p = ent:GetNWEntity("WR_Ply")
		return IsValid(p) and p or nil
	end
	properties.Add("wr_ragdoll", {
		MenuLabel = "Рагдол вкл / выкл",
		Order = 1500,
		MenuIcon = "icon16/user_delete.png",
		Filter = function(self, ent, ply)
			return IsValid(ply) and ply:IsAdmin() and Target(ent) ~= nil
		end,
		Action = function(self, ent)
			self:MsgStart()
			net.WriteEntity(ent)
			self:MsgEnd()
		end,
		Receive = function(self, len, ply)
			local target = Target(net.ReadEntity())
			if not IsValid(ply) or not ply:IsAdmin() or not IsValid(target) or not target:Alive() then return end
			if IsValid(target.WR_Rag) then WR.FakeUp(target, true) else WR.Fake(target) end
		end,
	})
end)

if SERVER then
	AddCSLuaFile()

	util.AddNetworkString("WR_Mask")
	util.AddNetworkString("WR_SetCvar")
	util.AddNetworkString("WR_Preset")

	net.Receive("WR_Mask", function(_, ply)
		ply.WR_Keys = net.ReadUInt(16)
	end)

	local SvWhitelist = {}
	for _, v in ipairs(WR.SvVars) do SvWhitelist[v.name] = v end

	net.Receive("WR_SetCvar", function(_, ply)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end
		local name, val = net.ReadString(), tonumber(net.ReadString())
		local v = SvWhitelist[name]
		if not v or not val then return end
		val = math.Clamp(val, v.min, v.max)
		local cv = GetConVar(name)
		if cv then cv:SetString(tostring(val)) end
	end)

	net.Receive("WR_Preset", function(_, ply)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end
		local t = net.ReadTable()
		for _, v in ipairs(WR.SvVars) do
			local val = tonumber(t[v.name])
			local cv = GetConVar(v.name)
			if val and cv then cv:SetString(tostring(math.Clamp(val, v.min, v.max))) end
		end
	end)

	local IdealMass = {
		["ValveBiped.Bip01_Pelvis"] = 12.775918006897,
		["ValveBiped.Bip01_Spine1"] = 24.36336517334,
		["ValveBiped.Bip01_Spine2"] = 24.36336517334,
		["ValveBiped.Bip01_R_UpperArm"] = 3.4941370487213,
		["ValveBiped.Bip01_L_UpperArm"] = 3.441034078598,
		["ValveBiped.Bip01_L_Forearm"] = 1.7655730247498,
		["ValveBiped.Bip01_L_Hand"] = 1.0214320421219,
		["ValveBiped.Bip01_R_Forearm"] = 1.7655730247498,
		["ValveBiped.Bip01_R_Hand"] = 1.0214320421219,
		["ValveBiped.Bip01_R_Thigh"] = 10.212161064148,
		["ValveBiped.Bip01_R_Calf"] = 4.9580898284912,
		["ValveBiped.Bip01_Head1"] = 2.169750213623,
		["ValveBiped.Bip01_L_Thigh"] = 10.213202476501,
		["ValveBiped.Bip01_L_Calf"] = 4.9809679985046,
		["ValveBiped.Bip01_L_Foot"] = 2.3848159313202,
		["ValveBiped.Bip01_R_Foot"] = 2.3848159313202,
	}

	WR.Active = WR.Active or {}
	local cached = {}
	local vecZero = Vector(0, 0, 0)
	local mp_flashlight = GetConVar("mp_flashlight")

	local function CacheModel(rag)
		local model = rag:GetModel()
		if cached[model] then return end
		cached[model] = {}
		for i = 0, rag:GetPhysicsObjectCount() - 1 do
			cached[model][rag:GetBoneName(rag:TranslatePhysBoneToBone(i))] = i
		end
	end

	local function PhysNum(rag, n)
		local model = rag:GetModel()
		if not cached[model] then CacheModel(rag) end
		return cached[model] and cached[model][DEFAULT_BONES[n]] or 0
	end

	local sp = {}
	local function Shadow(rag, n, ss, ang, maxang, maxangdamp, pos, maxspeed, maxspeeddamp)
		local phys = rag:GetPhysicsObjectNum(PhysNum(rag, n))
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

	------------------------------------------------------------------ weapon in hand
	function WR.GetMuzzle(rag)
		local left = rag.WR_WepLeft
		local hand = rag:GetPhysicsObjectNum(PhysNum(rag, left and 5 or 7))
		local info = rag.WR_Info
		if IsValid(hand) and info and info.mat then
			local E = WR.WepWorldMatrix(info, hand:GetPos(), hand:GetAngles(), left)
			local m = E * info.mat
			return m:GetTranslation(), m:GetAngles():Forward()
		end
		if IsValid(hand) then
			local f = hand:GetAngles():Forward()
			return hand:GetPos() + f * 8, f
		end
		return rag:GetPos(), rag:GetForward()
	end

	local CAMERA_WEPS = {weapon_physgun = true, gmod_tool = true, weapon_physcannon = true, gmod_camera = true}
	local RIFLE_HOLD = {ar2 = true, smg = true, shotgun = true, crossbow = true, rpg = true, physgun = true}

	function WR.PlacePlayer(ply, rag)
		local vo = ply:GetViewOffset()
		local pos
		local wep = rag.WR_WepSrc
		if (rag.WR_FireUntil or 0) > CurTime() and rag.WR_Info and IsValid(wep) and not CAMERA_WEPS[wep:GetClass()] then
			pos = WR.GetMuzzle(rag)
			if pos then pos = pos - vo end
		end
		if not pos then
			local att = rag:GetAttachment(rag:LookupAttachment("eyes"))
			if att then
				local eye = att.Pos + att.Ang:Forward() - att.Ang:Up() * CV.wr_eye_down:GetFloat()
				local sp = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
				if IsValid(sp) then
					local tr = util.TraceHull({
						start = sp:GetPos(), endpos = eye,
						mins = Vector(-2, -2, -2), maxs = Vector(2, 2, 2),
						mask = MASK_SOLID_BRUSHONLY,
					})
					if tr.Hit then eye = tr.HitPos end
				end
				pos = eye - vo
			else
				local hp = rag:GetPhysicsObjectNum(PhysNum(rag, 10))
				if IsValid(hp) then pos = hp:GetPos() - vo end
			end
		end
		if not pos then return end

		local dt = rag.dtime or engine.TickInterval()
		local factor = math.Clamp(dt * 20, 0, 1)
		if rag.WR_JustPlaced then
			ply:SetPos(pos)
			rag.WR_JustPlaced = nil
		else
			ply:SetPos(LerpVector(factor, ply:GetPos(), pos))
		end
	end

	local function SyncWeapon(ply, rag)
		local left = WR.Key(ply, K.HANDL)
		if rag.WR_WepLeft ~= left then
			rag.WR_WepLeft = left
			ply:SetNWBool("WR_WepLeft", left)
		end

		local wep = ply:GetActiveWeapon()
		local want = (IsValid(wep) and CV.wr_allow_weapons:GetBool()) and wep or nil
		if want == rag.WR_WepSrc then return end

		rag.WR_WepSrc = want
		rag.WR_Info = nil
		if not want then return end
		local model = WR.WepModel(want)
		if model then rag.WR_Info = WR.GetWepInfo(model) or nil end
	end

	hook.Add("EntityFireBullets", "WR_Muzzle", function(ent, data)
     	local ply = ent
     	if IsValid(ent) and ent:IsWeapon() then ply = ent:GetOwner() end
     	if not (IsValid(ply) and ply:IsPlayer()) then return end
     	if ply.WR_InBullet then return end
     	local rag = ply.WR_Rag
     	if not IsValid(rag) or not rag.WR_Info then return end
     
     	local pos, dir = WR.GetMuzzle(rag)
     	if CV.wr_muzzle_aim:GetBool() then
     		local hp = rag:GetPhysicsObjectNum(PhysNum(rag, 10))
     		local from = IsValid(hp) and hp:GetPos() or pos
     		local tr = util.TraceLine({
     			start = from, endpos = from + ply:EyeAngles():Forward() * 32768,
     			filter = {ply, rag}, mask = MASK_SHOT,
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

	hook.Add("PlayerUse", "WR_NoUse", function(ply)
		if IsValid(GetRag(ply)) then return false end
	end)

	------------------------------------------------------------------ create / release
	local function CreateRagdoll(ply)
		local rag = ents.Create("prop_ragdoll")
		if not IsValid(rag) then return end
		rag:SetModel(ply:GetModel())
		rag:SetPos(ply:GetPos())
		rag:SetAngles(ply:GetAngles())
		rag:SetSkin(ply:GetSkin())
		rag:SetColor(ply:GetColor())
		rag:SetMaterial(ply:GetMaterial())
		for _, bg in ipairs(ply:GetBodyGroups()) do
			rag:SetBodygroup(bg.id, ply:GetBodygroup(bg.id))
		end
		rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		rag:Spawn()
		rag:Activate()
		rag:AddEFlags(EFL_NO_DAMAGE_FORCES + EFL_DONTBLOCKLOS)

		CacheModel(rag)

		local velocity = ply:GetVelocity()
		local pelvis = ply:GetBoneMatrix(0)
		local offset = pelvis and (ply:GetPos() - pelvis:GetTranslation() + vector_up * 36) or vecZero

		local originalTotal = 0
		for physNum = 0, rag:GetPhysicsObjectCount() - 1 do
			originalTotal = originalTotal + rag:GetPhysicsObjectNum(physNum):GetMass()
		end

		for physNum = 0, rag:GetPhysicsObjectCount() - 1 do
			local phys = rag:GetPhysicsObjectNum(physNum)
			local bone = rag:TranslatePhysBoneToBone(physNum)
			if bone < 0 then continue end
			local matrix = ply:GetBoneMatrix(bone)

			phys:SetMass((IdealMass[rag:GetBoneName(bone)] / 2) or 4)
			phys:SetVelocity(velocity)
			if matrix then
				phys:SetPos(matrix:GetTranslation() + offset)
				phys:SetAngles(matrix:GetAngles())
				if rag:GetBoneName(bone) == "ValveBiped.Bip01_Head1" then
					local _, ang = LocalToWorld(vecZero, Angle(-80, 0, 90), vecZero, ply:EyeAngles())
					phys:SetAngles(ang)
				end
			end
			phys:Wake()
		end

		rag.WR_MassK = math.Clamp(originalTotal / 114, 1, 40)

		rag:SetNWVector("WR_Color", ply:GetPlayerColor())
		rag:SetNWBool("WR", true)
		rag:SetNWEntity("WR_Ply", ply)
		rag.WR_Ply = ply


        

		local BONE_MULT = {
			[10] = 2.0, -- голова
			[0]  = 1.0, -- таз
			[1]  = 1.0, -- торс
			[8]  = 0.8, [11] = 0.8, -- бёдра
			[9]  = 0.6, [12] = 0.6, -- голени
			[13] = 0.4, [14] = 0.4, -- стопы
			[2]  = 0.6, [3]  = 0.6, -- плечи
			[6]  = 0.5, [4]  = 0.5, -- предплечья
			[7]  = 0.3, [5]  = 0.3, -- кисти
		}
		local MAX_HIT = 60

		local NameToN = {["ValveBiped.Bip01_Spine1"] = 1}
		for n, name in pairs(DEFAULT_BONES) do NameToN[name] = n end

		local physToN = {}
		local function BoneMult(rag, idx)
			local model = rag:GetModel()
			local t = physToN[model]
			if not t then
				t = {}
				for i = 0, rag:GetPhysicsObjectCount() - 1 do
					local b = rag:TranslatePhysBoneToBone(i)
					local n = b and b >= 0 and NameToN[rag:GetBoneName(b)]
					if n then t[i] = n end
				end
				physToN[model] = t
			end
			local n = idx and t[idx]
			return n and BONE_MULT[n] or 1
		end

		local DMG_MULT_BY_BONE = {
			["ValveBiped.Bip01_Head1"] = 2.0,
			["ValveBiped.Bip01_Pelvis"] = 1.0,
			["ValveBiped.Bip01_Spine1"] = 1.0,
			["ValveBiped.Bip01_Spine2"] = 1.0,
			["ValveBiped.Bip01_R_Thigh"] = 0.8, ["ValveBiped.Bip01_L_Thigh"] = 0.8,
			["ValveBiped.Bip01_R_Calf"] = 0.6, ["ValveBiped.Bip01_L_Calf"] = 0.6,
			["ValveBiped.Bip01_R_Foot"] = 0.4, ["ValveBiped.Bip01_L_Foot"] = 0.4,
			["ValveBiped.Bip01_R_UpperArm"] = 0.6, ["ValveBiped.Bip01_L_UpperArm"] = 0.6,
			["ValveBiped.Bip01_R_Forearm"] = 0.5, ["ValveBiped.Bip01_L_Forearm"] = 0.5,
			["ValveBiped.Bip01_R_Hand"] = 0.3, ["ValveBiped.Bip01_L_Hand"] = 0.3,
		}

		local function PhysIndex(rag, phys)
			if not IsValid(phys) then return end
			for i = 0, rag:GetPhysicsObjectCount() - 1 do
				if rag:GetPhysicsObjectNum(i) == phys then return i end
			end
		end

		local function ClosestPhys(rag, pos)
			local best, bd
			for i = 0, rag:GetPhysicsObjectCount() - 1 do
				local p = rag:GetPhysicsObjectNum(i)
				if IsValid(p) then
					local d = p:GetPos():DistToSqr(pos)
					if not bd or d < bd then best, bd = i, d end
				end
			end
			return best
		end

		local function InSolid(pos)
			return bit.band(util.PointContents(pos), CONTENTS_SOLID) ~= 0
		end

		local function Embedded(rag, idx)
			local p = idx and rag:GetPhysicsObjectNum(idx)
			if IsValid(p) and InSolid(p:GetPos()) then return true end
			local pel = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
			if IsValid(pel) and InSolid(pel:GetPos()) then return true end
			local sp = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
			if IsValid(sp) and InSolid(sp:GetPos()) then return true end
			return false
		end

		local function Sustained(rag, now)
			local m = 0
			for _, e in ipairs(rag.WR_Hist or {}) do
				if e[1] <= now - 0.05 and e[2] > m then m = e[2] end
			end
			return m
		end

		rag:AddCallback("PhysicsCollide", function(ent, data)
            if not data.HitEntity:IsWorld() then return end
        
            local phys = data.PhysObject
            local idx = IsValid(phys) and phys:GetIndex() or -1
            local bone = idx >= 0 and ent:TranslatePhysBoneToBone(idx)
            local boneName = bone and bone >= 0 and ent:GetBoneName(bone)
            local climbing = IsValid(ent.ConsLH) or IsValid(ent.ConsRH)
        
            if boneName and not climbing and CV.wr_fall_damage:GetBool() then
               local speed = math.abs(data.OurOldVelocity:Dot(data.HitNormal))
               -- защита от "застрял = урон": учитываем скорость всего тела, а не одной кости,
               -- и игнорируем кости, увязшие в геометрии (там физика даёт ложные импульсы)
               local pel = ent:GetPhysicsObjectNum(PhysNum(ent, 0))
               if IsValid(pel) then
                  speed = math.min(speed, math.abs(pel:GetVelocity():Dot(data.HitNormal)))
               end
               if Embedded(ent, idx) then speed = 0 end
               local minspeed = CV.wr_fall_dmg_minspeed:GetFloat()
               local now = CurTime()
               if speed > minspeed and (ent.WR_NextFall or 0) < now then
                  local owner = ent.WR_Ply
                  if IsValid(owner) and owner.WR_Rag == ent then
                     ent.WR_NextFall = now + 0.25
                     local mult = DMG_MULT_BY_BONE[boneName] or 0.5
                     local amount = (speed - minspeed) * 0.225 * CV.wr_fall_dmg_scale:GetFloat() * mult * BoneMult(ent, idx)
                     amount = math.min(amount, MAX_HIT)
                     if amount >= 1 then
                        timer.Simple(0, function()
                           if not IsValid(owner) or not owner:Alive() then return end
                           local d = DamageInfo()
                           d:SetDamage(amount)
                           d:SetDamageType(DMG_FALL)
                           d:SetAttacker(game.GetWorld())
                           d:SetInflictor(game.GetWorld())
                           owner:TakeDamageInfo(d)
                        end)
                     end
                  end
               end
            end
        
            if data.OurOldVelocity:LengthSqr() < 165000 or (ent.NextSND or 0) > CurTime() then return end
            ent.NextSND = CurTime() + 1
            ent:EmitSound("physics/body/body_medium_impact_hard" .. math.random(1, 6) .. ".wav", 60, math.random(95, 115))
        end)
        
		return rag
	end

	local function SetFingers(rag, prefix, ang)
		for i = 1, 4 do
			local b = rag:LookupBone("ValveBiped.Bip01_" .. prefix .. "_Finger" .. i .. "1")
			if b then rag:ManipulateBoneAngles(b, ang) end
		end
	end

	local function ReleaseHands(rag)
		if not IsValid(rag) then return end
		if IsValid(rag.ConsLH) then rag.ConsLH:Remove() end
		if IsValid(rag.ConsRH) then rag.ConsRH:Remove() end
		rag.ConsLH, rag.ConsRH = nil, nil
		SetFingers(rag, "L", angle_zero)
		SetFingers(rag, "R", angle_zero)
	end

    local function ClearState(ply, rag)
        ReleaseHands(rag)
        if IsValid(rag) then
            rag.WR_Info, rag.WR_WepSrc, rag.WR_GripSide = nil, nil, nil
            rag:SetNWEntity("WR_Ply", NULL)
            for i = 0, rag:GetPhysicsObjectCount() - 1 do
                local p = rag:GetPhysicsObjectNum(i)
                if IsValid(p) then p:EnableGravity(true) end
            end
            ply.WR_Rag = nil
            WR.Active[ply] = nil
            ply:SetNWEntity("WR_Rag", NULL)
            ply:SetNWBool("WR_GripL", false)
            ply:SetNWBool("WR_GripR", false)
        end
    end

	local function RestorePlayer(ply)
		local s = ply.WR_Saved
		ply.WR_Saved = nil
		ply:SetRenderMode(RENDERMODE_NORMAL)
		ply:DrawShadow(true)
		ply:DrawWorldModel(true)
		ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
		if not s then return end
		ply:SetHull(s.hull[1], s.hull[2])
		ply:SetHullDuck(s.hullduck[1], s.hullduck[2])
		ply:SetViewOffset(s.vo)
		ply:SetViewOffsetDucked(s.vod)
		if ply:Alive() then ply:SetMoveType(MOVETYPE_WALK) end
		if s.flashlight_forced then ply:AllowFlashlight(false) end
	end

	local function GetUpPos(ply, rag, from, tries)
    	local filter = {ply, rag}
    	local saved = ply.WR_Saved
    	local mins = saved and saved.hull[1] or Vector(-16, -16, 0)
    	local maxs = saved and saved.hull[2] or Vector(16, 16, 72)
    	local candidates = {}
    	local STEPS = {1, 6, 12, 18}
    
    	for i = 1, tries do
    		local test = i == 1 and from or (from + Vector(math.Rand(-40, 40), math.Rand(-40, 40), 0))
    
    		local down = util.TraceHull({
    			start = test + Vector(0, 0, 40), endpos = test - Vector(0, 0, 80),
    			mins = Vector(-8, -8, 0), maxs = Vector(8, 8, 4),
    			filter = filter, mask = MASK_PLAYERSOLID,
    		})
    
    		if not down.StartSolid and down.Hit and down.HitNormal.z >= 0.5 then
    			local base = down.HitPos
    			for _, h in ipairs(STEPS) do
    				local p = base + Vector(0, 0, h)
    				local chk = util.TraceHull({
    					start = p, endpos = p, mins = mins, maxs = maxs,
    					filter = filter, mask = MASK_PLAYERSOLID,
    				})
    				if not chk.StartSolid and not chk.Hit and util.IsInWorld(p) then

    					local v = util.TraceLine({
    						start = p + Vector(0, 0, maxs.z), endpos = p - Vector(0, 0, 24),
    						filter = filter, mask = MASK_PLAYERSOLID,
    					})

    					local los = util.TraceLine({
    						start = from, endpos = p + Vector(0, 0, 36),
    						filter = filter, mask = MASK_SOLID_BRUSHONLY,
    					})
    					if not v.StartSolid and v.Hit and v.HitPos.z <= p.z + 2 and (los.StartSolid or not los.Hit) then
    						candidates[#candidates + 1] = {p, (p - from):LengthSqr()}
    						break
    					end
    				end
    			end
    		end
    	end
    
    	if #candidates == 0 then return nil end
    	table.sort(candidates, function(a, b) return a[2] < b[2] end)
    	return candidates[1][1]
    end

	function WR.Fake(ply, auto)
		if not CV.wr_enabled:GetBool() then return end
		if not IsValid(ply) or not ply:Alive() or IsValid(ply.WR_Rag) or ply:InVehicle() then return end
		if ply:GetMoveType() == MOVETYPE_NONE then return end
		local rag = CreateRagdoll(ply)
		ply:SetMoveType(MOVETYPE_NOCLIP)
		rag.WR_JustPlaced = true
		if not IsValid(rag) then return end

		ply.fakecd = CurTime() + 1
		ply.WR_Rag = rag
		WR.Active[ply] = rag
		ply:SetNWEntity("WR_Rag", rag)

		if auto then
			local d = CV.wr_auto_getup:GetFloat()
			if d > 0 then rag.WR_AutoUp = CurTime() + d end
		end

		local hull, hullduck = {ply:GetHull()}, {ply:GetHullDuck()}
		ply.WR_Saved = {
			hull = hull, hullduck = hullduck,
			vo = ply:GetViewOffset(), vod = ply:GetViewOffsetDucked(),
		}

		ply:SetMoveType(MOVETYPE_NOCLIP)
		local h1, h2 = Vector(1, 1, 1), Vector(1, 1, 0)
		ply:SetHull(-h2, h1)
		ply:SetHullDuck(-h2, h1)
		ply:SetViewOffset(ply.WR_Saved.vo)
		ply:SetViewOffsetDucked(ply.WR_Saved.vod)

		ply:DrawWorldModel(false)
		ply:DrawShadow(false)
		ply:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
		ply:SetRenderMode(RENDERMODE_NONE)

		if mp_flashlight and mp_flashlight:GetBool() and not ply:CanUseFlashlight() then
			ply:AllowFlashlight(true)
			ply.WR_Saved.flashlight_forced = true
		end

		rag:CallOnRemove("WR_Remove", function()
			if IsValid(ply) and ply.WR_Rag == rag then
				ply.WR_Rag = nil
				WR.Active[ply] = nil
				ply:SetNWEntity("WR_Rag", NULL)
				ply:SetNWBool("WR_GripL", false)
				ply:SetNWBool("WR_GripR", false)
				RestorePlayer(ply)
			end
		end)
	end

	function WR.FakeUp(ply, forced)
		local rag = ply.WR_Rag
		if not IsValid(rag) then return false end
		local phys = rag:GetPhysicsObject()
		local vel = IsValid(phys) and phys:GetVelocity() or vecZero
		if not forced then
			if not ply:Alive() then return false end
			if vel:Length() > CV.wr_getup_maxspeed:GetFloat() then return false end
			if bit.band(rag:GetFlags(), FL_DISSOLVING) == FL_DISSOLVING then return false end
		end
        local pelvis = rag:GetPhysicsObjectNum(PhysNum(rag, 0))
        local from = IsValid(pelvis) and pelvis:GetPos() or rag:GetPos()
        local pos = GetUpPos(ply, rag, from, 80)
    
        if not pos then
            if not forced then
                return false
            end
            pos = GetUpPos(ply, rag, from, 200) or (from + Vector(0, 0, 8))
        end

		ply.fakecd = CurTime() + 2
		local ang = ply:EyeAngles()

		ClearState(ply, rag)
		RestorePlayer(ply)

		ply:SetPos(pos)
		ply:SetEyeAngles(Angle(math.Clamp(ang.p, -89, 89), ang.y, 0))
		ply:SetVelocity(-ply:GetVelocity() + vel)
		ply:ConCommand("+duck")
		timer.Simple(0.5, function() if IsValid(ply) then ply:ConCommand("-duck") end end)

		rag:Remove()
		return true
	end

	------------------------------------------------------------------ commands
	local function Toggle(ply)
		if not IsValid(ply) or not ply:Alive() then return end
		if ply.fakecd and ply.fakecd > CurTime() then return end
		if ply:IsFlagSet(FL_FROZEN) then return end
		if not IsValid(ply.WR_Rag) then
			WR.Fake(ply)
		elseif not WR.FakeUp(ply) then
			ply:ChatPrint("Нельзя встать — рядом нет места.")
		end
	end

	concommand.Add("wr_fake", Toggle)
	if not concommand.GetTable().fake then concommand.Add("fake", Toggle) end

	concommand.Add("wr_force_fake", function(ply, _, args)
		if IsValid(ply) and not ply:IsAdmin() then return end
		local target = Player(tonumber(args[1]) or 0)
		if not IsValid(target) then return end
		if not IsValid(target.WR_Rag) then WR.Fake(target) else WR.FakeUp(target, true) end
	end)

	------------------------------------------------------------------ hands / body control
	local USEHULL = Vector(6, 6, 6)
	local trf = {filter = {}}
	local SIDES = {
		L = {key = K.GRABL, num = 5, cons = "ConsLH", cd = "cooldownLH", finger = "L"},
		R = {key = K.GRABR, num = 7, cons = "ConsRH", cd = "cooldownRH", finger = "R"},
	}

	local function GrabThink(ply, rag, S, choking, chokehead, now)
		local down = WR.Key(ply, S.key)
		if not down then
			if IsValid(rag[S.cons]) then
				rag[S.cons]:Remove()
				rag[S.cons] = nil
				SetFingers(rag, S.finger, angle_zero)
			end
			return
		end
		if (rag[S.cd] or 0) >= now or IsValid(rag[S.cons]) then return end

		local phys = rag:GetPhysicsObjectNum(PhysNum(rag, S.num))
		if not IsValid(phys) then return end

		local ut = util.TraceHull({
			start = phys:GetPos(), endpos = phys:GetPos(),
			maxs = USEHULL, mins = -USEHULL,
			filter = {rag, game.GetWorld()}, mask = MASK_SOLID,
		})
		local useent = IsValid(ut.Entity) and ut.Entity or false
		if useent and useent:IsVehicle() then
			WR.FakeUp(ply, true)
			timer.Simple(0.1, function()
				if IsValid(ply) and IsValid(useent) then useent:Use(ply, ply) end
			end)
			return
		end
		if useent and not useent:IsVehicle() and hook.Run("PlayerUse", ply, useent) then useent:Use(ply) end
		if useent and useent:IsWeapon() and not IsValid(useent:GetOwner()) and hook.Run("PlayerCanPickupWeapon", ply, useent) then
			ply:PickupWeapon(useent)
		end

		local trace
		for i = 1, 3 do
			if trace and trace.Hit and not trace.HitSky then continue end
			trf.start = phys:GetPos()
			trf.endpos = phys:GetPos() + phys:GetAngles():Right() * 6 + phys:GetAngles():Up() * (i - 2) * 3
			trf.filter = rag
			trf.mask = MASK_SOLID
			trace = util.TraceLine(trf)
		end

		if IsValid(choking) or (trace.Hit and not trace.HitSky) then
			local ent = IsValid(choking) and choking or trace.Entity
			if IsValid(choking) and chokehead then phys:SetPos(chokehead:GetPos(), true) end

			local cons = constraint.Weld(rag, ent, PhysNum(rag, S.num), IsValid(choking) and PhysNum(choking, 10) or trace.PhysicsBone, CV.wr_grip_force:GetFloat(), false, false)
			if IsValid(cons) then
				rag[S.cd] = now + 0.5
				rag[S.cons] = cons
				cons.WR_Bone = PhysNum(rag, S.num)
				cons.choking = choking
				cons:CallOnRemove("WR_fingers", function()
					if IsValid(rag) then SetFingers(rag, S.finger, angle_zero) end
				end)
				rag:EmitSound("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", 50, math.random(95, 105))
				SetFingers(rag, S.finger, Angle(0, -45, 0))
			end
		end
	end

	local function PullWithHand(rag, cons, angles2, forward, dt)
		if not IsValid(cons) then return end
		local hand = rag:GetPhysicsObjectNum(cons.WR_Bone or 0)
		local torso = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
		if not IsValid(hand) or not IsValid(torso) then return end
		local dir = angles2:Forward()
		dir:Normalize()
		dt = dt * CV.wr_pull_force:GetFloat() * (rag.WR_MassK or 1)
		local force
		if forward then
			force = dir * 2000 * math.max((hand:GetPos() - torso:GetPos()):GetNormalized():Dot(angles2:Forward()) + 0.1, 0) * dt / 0.015
			force = force * 1 / math.max(torso:GetVelocity():Dot(angles2:Forward()) / 25, 1)
		else
			force = -dir * 1200 * math.min(10 / math.max((hand:GetPos() - torso:GetPos()):Length(), 0.001), 1) * dt / 0.015
		end
		hand:ApplyForceCenter(-force)
		torso:ApplyForceCenter(force)
	end

	local function RollBody(ply, rag, dir)
		local power = CV.wr_roll_power:GetFloat()
		if power <= 0 then return end
		local eye = ply:EyeAngles()
		local axis = eye:Forward()

		local list, totalMass, com = {}, 0, Vector(0, 0, 0)
		for i = 0, rag:GetPhysicsObjectCount() - 1 do
			local p = rag:GetPhysicsObjectNum(i)
			if IsValid(p) then
				local m = p:GetMass()
				local c = p:LocalToWorld(p:GetMassCenter())
				list[#list + 1] = {p = p, m = m, c = c}
				totalMass = totalMass + m
				com = com + c * m
			end
		end
		if totalMass <= 0 then return end
		com = com / totalMass

		local L, I = 0, 0
		for _, o in ipairs(list) do
			o.t = axis:Cross(o.c - com)
			L = L + o.m * o.t:Dot(o.p:GetVelocity())
			I = I + o.m * o.t:LengthSqr()
		end
		local omega = I > 0 and L / I or 0

		local target = dir * math.rad(WR.RollRate())
		local att = rag:GetAttachment(rag:LookupAttachment("eyes"))
		if att then
			local hu, cu = att.Ang:Up(), eye:Up()
			hu = hu - axis * hu:Dot(axis)
			cu = cu - axis * cu:Dot(axis)
			if hu:LengthSqr() > 0.05 and cu:LengthSqr() > 0.05 then
				hu:Normalize()
				cu:Normalize()
				local err = math.atan2(axis:Dot(hu:Cross(cu)), hu:Dot(cu))
				target = target + err * 6
			end
		end
		target = math.Clamp(target, -12, 12)

		local maxdv = 40 * power * engine.TickInterval()
		local dv = math.Clamp(target - omega, -maxdv, maxdv)
		for _, o in ipairs(list) do
			o.p:Wake()
			o.p:AddVelocity(o.t * dv)
		end
	end

	local ang2 = Angle()

    local ARM = {
    	L = {up = 3, fore = 4, hand = 5, roll = -45, nums = {3, 4, 5}},
    	R = {up = 2, fore = 6, hand = 7, roll = -90, nums = {2, 6, 7}},
    }
    
    local function ArmGravity(rag, S, reaching)
    	for _, n in ipairs(S.nums) do
    		local p = rag:GetPhysicsObjectNum(PhysNum(rag, n))
    		if IsValid(p) then p:EnableGravity(not reaching) end
    	end
    end
    
    -- поворот вектора вокруг произвольной оси (формула Родрига) — без Euler, без gimbal lock,
    -- именно это чинит выворачивание кисти, когда игрок висит вверх ногами / смотрит вертикально
    local function RotVec(v, axis, deg)
    	local rad = math.rad(deg)
    	local c, s = math.cos(rad), math.sin(rad)
    	return v * c + axis:Cross(v) * s + axis * (axis:Dot(v) * (1 - c))
    end
    
    local palmDirs = {Vector(), Vector(), Vector(0, 0, -1)}
    local function FindSurface(rag, ply, from, d1, d2)
    	palmDirs[1]:Set(d1)
    	palmDirs[2]:Set(d2)
    	local filter = {rag, ply}
    	local best
    	for i = 1, 3 do
    		local tr = util.TraceLine({start = from, endpos = from + palmDirs[i] * 30, filter = filter, mask = MASK_SOLID})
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
    
    local function Reach(ply, rag, S, hand, angles, holding, duck, velAdd, hspeed, fArm, fArmD, fHand, fHandD)
    	local fwd0 = angles:Forward()
    	local up0 = angles:Up()
    
    	local f1 = fwd0
    	local u1 = RotVec(up0, f1, S.roll)
    	local armAng = f1:AngleEx(u1)
    	Shadow(rag, S.up, 0.002, armAng, fArm * 1.5, fArmD * 1.5)
    	Shadow(rag, S.fore, 0.002, armAng, fArm * 1.5, fArmD * 1.5)
    
    	local f2 = f1
    	local u2 = RotVec(u1, f1, 135)
    
    	if not holding then
    		f2 = RotVec(f2, u2, 20)
    	end
    	if duck then
    		local r2 = f2:Cross(u2)
    		f2 = RotVec(f2, r2, 35)
    		u2 = RotVec(u2, r2, 35)
    	end
    
    	local handAng = f2:AngleEx(u2)
    
    	local hpos = hand:GetPos()
    	local reachDir = fwd0
    	-- цель привязана к плечу и взгляду (а не к текущей позиции кисти),
    	-- поэтому руки тянутся одинаково при любом наклоне камеры: вверх, вниз, вбок
    	local sh = rag:GetPhysicsObjectNum(PhysNum(rag, S.up))
    	local target
    	if IsValid(sh) then
    		target = sh:GetPos() + reachDir * 24 + velAdd
    	else
    		target = hpos + f2 * 15 + velAdd
    	end

    	if not holding then
    		local tr = FindSurface(rag, ply, hpos, f2, reachDir)
    		if tr then handAng = PalmAngle(tr.HitNormal, f2, up0) end
    	end
    
    	Shadow(rag, S.hand, 0.001, handAng, fHand, fHandD, target, hspeed, 50)
    	if ply:WaterLevel() == 1 then Shadow(rag, 1, 0.001, nil, nil, nil, hpos, 5, 0) end
    end

	local function Control(ply, rag)
		local now = CurTime()
		rag.dtime = (SysTime() - (rag.lastCallTime or SysTime())) * game.GetTimeScale()
		rag.lastCallTime = SysTime()
		local dt = rag.dtime

		if rag.WR_AutoUp then
			if HasInput(ply) then
				rag.WR_AutoUp = nil
			elseif now >= rag.WR_AutoUp then
				if WR.FakeUp(ply) then return end
			end
		end

		SyncWeapon(ply, rag)
		WR.PlacePlayer(ply, rag)

		local FORCE_ARM = CV.wr_arm_force:GetFloat() * (rag.WR_MassK or 1)
		local FORCE_ARM_DUMP = FORCE_ARM * 0.75
		local HSPEED = math.min(500, 6 / engine.TickInterval())

		local angles = ply:EyeAngles()
		local vellen = rag:GetVelocity():Length()
		local use, atk, atk2, duck = WR.Key(ply, K.TENSE), WR.Key(ply, K.LHAND), WR.Key(ply, K.RHAND), WR.Key(ply, K.LEGS)
		local forward, back = WR.Key(ply, K.FWD), WR.Key(ply, K.BACK)

		local held = IsValid(rag.WR_WepSrc) and rag.WR_Info ~= nil
		local wepLeft = rag.WR_WepLeft
		local rifle = held and RIFLE_HOLD[rag.WR_WepSrc:GetHoldType()] or false
		local gripSide = held and (wepLeft and "L" or "R") or nil
		if rag.WR_GripSide ~= gripSide then
			if rag.WR_GripSide then SetFingers(rag, rag.WR_GripSide, angle_zero) end
			rag.WR_GripSide = gripSide
			if gripSide then
				for i = 2, 4 do
					local b = rag:LookupBone("ValveBiped.Bip01_" .. gripSide .. "_Finger" .. i .. "1")
					if b then rag:ManipulateBoneAngles(b, Angle(0, -90, 0)) end
				end
			end
		end
		local shooting = held and (WR.Key(ply, K.FIRE) or WR.Key(ply, K.ALT))
		local reachL = atk or (shooting and wepLeft)
		local reachR = atk2 or (shooting and not wepLeft)

		local att = rag:GetAttachment(rag:LookupAttachment("eyes")) or {Pos = rag:GetPos(), Ang = rag:GetAngles()}
		local lookat = angles:Forward() * 10000
		local _, localAng = WorldToLocal(lookat, angles, att.Pos, att.Ang)
		localAng.p = math.Clamp(localAng.p, -30, 30)
		localAng.y = math.Clamp(localAng.y, -30, 30)
		rag:SetEyeTarget(localAng:Forward() * 10000)

		if use then
			local angl = Angle(angles.p, angles.y, angles.r)
			if rifle then angl:RotateAroundAxis(angl:Up(), 30) end
			if duck then angl:RotateAroundAxis(angl:Right(), 30) end
			angl:RotateAroundAxis(angl:Forward(), 90)
			angl:RotateAroundAxis(angl:Up(), 90)
			angl:RotateAroundAxis(angl:Forward(), rifle and 120 or 180)
			Shadow(rag, 1, 0.1, angl, 80, 20)

			local angh = Angle(angles.p, angles.y, angles.r)
			if duck then angh:RotateAroundAxis(angh:Right(), -90) end
			angh:RotateAroundAxis(angh:Forward(), 90)
			angh:RotateAroundAxis(angh:Up(), 90)
			Shadow(rag, 10, 0.1, angh, 100, 60)
			
		end

		local spine = rag:GetPhysicsObjectNum(PhysNum(rag, 1))
		local rhand = rag:GetPhysicsObjectNum(PhysNum(rag, 7))
		local lhand = rag:GetPhysicsObjectNum(PhysNum(rag, 5))
		if not (IsValid(spine) and IsValid(rhand) and IsValid(lhand)) then return end

		local angles2 = Angle(angles.p, angles.y, angles.r)
		angles2:RotateAroundAxis(angles2:Right(), 30)
		local velAdd = (vellen > 150 and rag:GetPhysicsObject():GetVelocity() / 224) or vecZero

		-- left arm reaches in the view direction
		if reachL and not IsValid(rag.ConsLH) then
			ang2:Set(angles)
			ang2:RotateAroundAxis(angles:Right(), 0)
			ang2:RotateAroundAxis(angles:Up(), 10)
			ang2:RotateAroundAxis(angles:Forward(), -45)
			Shadow(rag, 3, 0.002, ang2, FORCE_ARM, FORCE_ARM_DUMP)
			Shadow(rag, 4, 0.002, ang2, FORCE_ARM, FORCE_ARM_DUMP)
			ang2:RotateAroundAxis(ang2:Forward(), 135)
			if not (held and wepLeft) then ang2:RotateAroundAxis(ang2:Up(), 20) end -- with a weapon the hand stays straight
			Shadow(rag, 5, 0.001, ang2, FORCE_ARM * 2, FORCE_ARM_DUMP, lhand:GetPos() + ang2:Forward() * 15 + velAdd, HSPEED, 50)
			if ply:WaterLevel() == 1 then Shadow(rag, 1, 0.001, nil, nil, nil, lhand:GetPos(), 5, 0) end
		end

		-- right arm reaches in the view direction
		if reachR and not IsValid(rag.ConsRH) then
			ang2:Set(angles)
			ang2:RotateAroundAxis(angles:Up(), 0)
			ang2:RotateAroundAxis(angles:Right(), 0)
			ang2:RotateAroundAxis(angles:Forward(), -90)
			Shadow(rag, 2, 0.001, ang2, FORCE_ARM, FORCE_ARM_DUMP)
			Shadow(rag, 6, 0.001, ang2, FORCE_ARM, FORCE_ARM_DUMP)
			ang2:RotateAroundAxis(ang2:Forward(), 135)
			if not (held and not wepLeft) then ang2:RotateAroundAxis(ang2:Up(), 20) end
			Shadow(rag, 7, 0.001, ang2, FORCE_ARM * 2, FORCE_ARM_DUMP, rhand:GetPos() + ang2:Forward() * 15 + velAdd, HSPEED, 50)
			if ply:WaterLevel() == 1 then Shadow(rag, 1, 0.001, nil, nil, nil, rhand:GetPos(), 5, 0) end
		end
		
		if forward or back then
			PullWithHand(rag, rag.ConsRH, angles2, forward, dt)
			PullWithHand(rag, rag.ConsLH, angles2, forward, dt)
		end

		local choking = (IsValid(rag.ConsRH) and IsValid(rag.ConsRH.choking) and rag.ConsRH.choking) or (IsValid(rag.ConsLH) and IsValid(rag.ConsLH.choking) and rag.ConsLH.choking)
		local chokehead = false
		if WR.Key(ply, K.GRABL) and WR.Key(ply, K.GRABR) then
			trf.start = lhand:GetPos() + lhand:GetAngles():Forward() * 5
			trf.endpos = rhand:GetPos() + lhand:GetAngles():Forward() * 5
			trf.filter = rag
			trf.mask = MASK_SOLID
			local trace = util.TraceLine(trf)
			local ent = trace.Entity
			if IsValid(ent) and ent:IsRagdoll() and trace.PhysicsBone == PhysNum(ent, 10) then
				choking = ent
				local head = ent:GetPhysicsObjectNum(PhysNum(ent, 10))
				chokehead = head
				if IsValid(rag.ConsRH) and not IsValid(rag.ConsRH.choking) then
					rhand:SetPos(head:GetPos())
					rag.cooldownRH = nil
					rag.ConsRH:Remove()
					rag.ConsRH = nil
				end
				if IsValid(rag.ConsLH) and not IsValid(rag.ConsLH.choking) then
					lhand:SetPos(head:GetPos())
					rag.cooldownLH = nil
					rag.ConsLH:Remove()
					rag.ConsLH = nil
				end
			end
		end

		GrabThink(ply, rag, SIDES.L, choking, chokehead, now)
		GrabThink(ply, rag, SIDES.R, choking, chokehead, now)

		ply:SetNWBool("WR_GripL", IsValid(rag.ConsLH))
		ply:SetNWBool("WR_GripR", IsValid(rag.ConsRH))

		if IsValid(rag.ConsLH) and IsValid(rag.ConsRH) and IsValid(rag.ConsLH.choking) and rag.ConsLH.choking == rag.ConsRH.choking then
			if not rag.chokingSound then
				rag:EmitSound("physics/flesh/flesh_impact_hard" .. math.random(3, 6) .. ".wav", 65, math.random(95, 105), 0.7)
				rag.chokingSound = true
			end
		else
			rag.chokingSound = false
		end

		if duck then
			local la, ra = atk and not held, atk2 and not held
			local angle = Angle(angles2.p, angles2.y, angles2.r)
			angle:RotateAroundAxis(angle:Forward(), -90)
			if ra then angle:RotateAroundAxis(angle:Up(), 30) end
			angle:RotateAroundAxis(angle:Right(), -15)
			Shadow(rag, 8, 0.001, angle, 120, 30)
			if ra then angle:RotateAroundAxis(angle:Up(), -30) end
			if la then angle:RotateAroundAxis(angle:Up(), 30) end
			angle:RotateAroundAxis(angle:Right(), 30)
			Shadow(rag, 11, 0.001, angle, 120, 30)
			if la then angle:RotateAroundAxis(angle:Up(), -30) end
			if not ra then angle:RotateAroundAxis(angle:Up(), 90) end
			Shadow(rag, 9, 0.001, angle, 120, 30)
			if not ra then angle:RotateAroundAxis(angle:Up(), -90) end
			if not la then angle:RotateAroundAxis(angle:Up(), 90) end
			Shadow(rag, 12, 0.001, angle, 120, 30)
		end

		local rl, rr = WR.Key(ply, K.ROLLL), WR.Key(ply, K.ROLLR)
		local rdir = (rr and 1 or 0) - (rl and 1 or 0)
		if rdir ~= 0 then rag.WR_RollUntil = now + 0.8 end
		if now < (rag.WR_RollUntil or 0) then RollBody(ply, rag, rdir) end

		local vlen = rag:GetVelocity():Length()
		if vlen > 350 then
			local mul = (vlen - 350) / 750
			local maxangdamp = 500 * mul
			local maxangspeed = 950 * mul
			local rand = 360 * mul
			Shadow(rag, 2, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
			Shadow(rag, 3, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
			Shadow(rag, 4, 0.001, AngleRand(-rand, rand), maxangspeed * 2, maxangdamp)
			Shadow(rag, 5, 0.001, AngleRand(-rand, rand), maxangspeed * 2, maxangdamp)
			Shadow(rag, 6, 0.001, AngleRand(-rand, rand), maxangspeed * 2, maxangdamp)
			Shadow(rag, 7, 0.001, AngleRand(-rand, rand), maxangspeed * 2, maxangdamp)
			Shadow(rag, 8, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
			Shadow(rag, 9, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
			Shadow(rag, 10, 0.001, AngleRand(-rand, rand), maxangspeed / 4, maxangdamp)
			Shadow(rag, 11, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
			Shadow(rag, 12, 0.001, AngleRand(-rand, rand), maxangspeed, maxangdamp)
		end
	end

	hook.Add("Think", "WR_Control", function()
		for ply, rag in pairs(WR.Active) do
			if not IsValid(ply) or not IsValid(rag) then
				WR.Active[ply] = nil
				if IsValid(rag) then rag:Remove() end
			elseif ply:Alive() and ply.WR_Rag == rag then
				Control(ply, rag)
			end
		end
	end)

	hook.Add("Think", "WR_AutoFall", function()
		if not CV.wr_autofall:GetBool() then return end
		local speed = CV.wr_autofall_speed:GetFloat()
		local now = CurTime()
		for _, ply in player.Iterator() do
			if ply:Alive() and not IsValid(ply.WR_Rag) and (ply.fakecd or 0) < now
				and ply:GetMoveType() == MOVETYPE_WALK and not ply:IsOnGround()
				and ply:WaterLevel() < 2 and not ply:InVehicle()
				and ply:GetVelocity().z < -speed then
				WR.Fake(ply, true)
			end
		end
	end)

	------------------------------------------------------------------ player events
	local function BlockCrush(dmg)
		if not dmg:IsDamageType(DMG_CRUSH) then return false end
		local inf = dmg:GetInflictor()
		return not (IsValid(inf) and (inf:IsVehicle() or inf:IsNPC() or inf:IsPlayer()))
	end

	hook.Add("EntityTakeDamage", "WR_Damage", function(ent, dmg)
		if ent:IsPlayer() then
			if IsValid(ent.WR_Rag) then
				if BlockCrush(dmg) then return true end
				local m = CV.wr_damage_mult:GetFloat()
				if m ~= 1 then dmg:ScaleDamage(m) end
			elseif CV.wr_hit_ragdoll:GetBool() and ent:Alive() and (ent.fakecd or 0) < CurTime()
				and dmg:GetDamage() >= CV.wr_hit_ragdoll_dmg:GetFloat()
				and not dmg:IsDamageType(DMG_DROWN) and not dmg:IsDamageType(DMG_POISON) and not dmg:IsDamageType(DMG_RADIATION) then
				timer.Simple(0, function()
					if IsValid(ent) and ent:Alive() then WR.Fake(ent, true) end
				end)
			end
			return
		end

		local ply = ent.WR_Ply
		if not IsValid(ply) or ply.WR_Rag ~= ent then return end
		if BlockCrush(dmg) or ply:HasGodMode() then return true end
		ply:TakeDamageInfo(dmg)
		return true
	end)

	hook.Add("PlayerNoClip", "WR_NoClip", function(ply)
		if not IsValid(ply.WR_Rag) then return end
		WR.FakeUp(ply, true)
		timer.Simple(0, function()
			if IsValid(ply) and ply:Alive() then ply:SetMoveType(MOVETYPE_NOCLIP) end
		end)
		return false
	end)

	hook.Add("AllowPlayerPickup", "WR_NoPickup", function(ply)
		if IsValid(ply.WR_Rag) then return false end
	end)

	hook.Add("PhysgunPickup", "WR_OwnBody", function(ply, ent)
		if ent == ply.WR_Rag then return false end
	end)

	hook.Add("DoPlayerDeath", "WR_Death", function(ply)
		local rag = ply.WR_Rag
		if not IsValid(rag) then return end
		ClearState(ply, rag)
		ply:SetNWEntity("WR_Death", rag)
		RestorePlayer(ply)
	end)

	hook.Add("PostPlayerDeath", "WR_Death", function(ply)
		local corpse = ply:GetNWEntity("WR_Death")
		if not IsValid(corpse) then return end
		local default = WR.OrigGetRagdollEntity(ply)
		if IsValid(default) and default ~= corpse then default:Remove() end
	end)

	hook.Add("PlayerSpawn", "WR_Spawn", function(ply)
		ply:SetNWEntity("WR_Death", NULL)
		local rag = ply.WR_Rag
		if IsValid(rag) then
			ClearState(ply, rag)
			rag:Remove()
			RestorePlayer(ply)
		end
	end)

	hook.Add("PlayerDisconnected", "WR_Disconnect", function(ply)
		WR.Active[ply] = nil
		if IsValid(ply.WR_Rag) then ply.WR_Rag:Remove() end
	end)

	hook.Add("PreCleanupMap", "WR_Cleanup", function()
		for _, ply in player.Iterator() do
			if IsValid(ply.WR_Rag) then WR.FakeUp(ply, true) end
		end
	end)

	hook.Add("SetupPlayerVisibility", "WR_PVS", function(ply)
		local ent = ply:GetNWEntity("WR_Rag")
		if not IsValid(ent) then return end
		AddOriginToPVS(ent:GetPos())
		local hp = ent:GetPhysicsObjectNum(PhysNum(ent, 10))
		if IsValid(hp) then AddOriginToPVS(hp:GetPos()) end
		local sp = ent:GetPhysicsObjectNum(PhysNum(ent, 1))
		if IsValid(sp) then AddOriginToPVS(sp:GetPos()) end
	end)
end

if CLIENT then
	local cv_third = CreateClientConVar("wr_thirdperson", "0", true, false, "Third person camera while in ragdoll", 0, 1)
	local cv_hud = CreateClientConVar("wr_hud", "1", true, false, "Show hand indicators while in ragdoll", 0, 1)
	local cv_hand = CreateClientConVar("wr_weapon_hand", "0", true, false, "Weapon in the left hand (1) or right hand (0)", 0, 1)
	local cv_key = CreateClientConVar("wr_key", tostring(KEY_G), true, false, "Key that toggles ragdoll (0 = disabled; the 'fake' / 'wr_fake' command always works)", 0, 512)

	local vecSmall = Vector(0.01, 0.01, 0.01)
	local HULL_MIN, HULL_MAX = Vector(-2, -2, -2), Vector(2, 2, 2)

	local function LP() return LocalPlayer() end

	local function lerpft(l)
		local ft = FrameTime()
		return math.Clamp(l * math.Clamp(1 - math.exp(-0.5 * ft * game.GetTimeScale()), 0, 0.02) * 150, 0, 1)
	end

	------------------------------------------------------------------ binds
	local ACTIONS = {
		{bit = K.LHAND,  def = MOUSE_LEFT,    cv = CreateClientConVar("wr_bind_lhand",  tostring(MOUSE_LEFT),    true, false), label = "Левая рука тянется вперёд"},
		{bit = K.RHAND,  def = MOUSE_RIGHT,   cv = CreateClientConVar("wr_bind_rhand",  tostring(MOUSE_RIGHT),   true, false), label = "Правая рука тянется вперёд"},
		{bit = K.GRABL,  def = KEY_LSHIFT,    cv = CreateClientConVar("wr_bind_grabl",  tostring(KEY_LSHIFT),    true, false), label = "Левая рука хватает"},
		{bit = K.GRABR,  def = KEY_LALT,      cv = CreateClientConVar("wr_bind_grabr",  tostring(KEY_LALT),      true, false), label = "Правая рука хватает"},
		{bit = K.TENSE,  def = KEY_E,         cv = CreateClientConVar("wr_bind_tense",  tostring(KEY_E),         true, false), label = "Напрячь тело (голова/спина следуют за мышью)"},
		{bit = K.LEGS,   def = KEY_LCONTROL,  cv = CreateClientConVar("wr_bind_legs",   tostring(KEY_LCONTROL),  true, false), label = "Ноги"},
		{bit = K.FWD,    def = KEY_W,         cv = CreateClientConVar("wr_bind_fwd",    tostring(KEY_W),         true, false), label = "Подтянуться к схваченному"},
		{bit = K.BACK,   def = KEY_S,         cv = CreateClientConVar("wr_bind_back",   tostring(KEY_S),         true, false), label = "Оттолкнуться от схваченного"},
		{bit = K.ROLLL,  def = KEY_A,         cv = CreateClientConVar("wr_bind_rolll",  tostring(KEY_A),         true, false), label = "Кувырок / вращение влево"},
		{bit = K.ROLLR,  def = KEY_D,         cv = CreateClientConVar("wr_bind_rollr",  tostring(KEY_D),         true, false), label = "Кувырок / вращение вправо"},
		{bit = K.FIRE,   def = MOUSE_4,    cv = CreateClientConVar("wr_bind_fire",   tostring(MOUSE_4),    true, false), label = "Оружие: огонь / удар"},
		{bit = K.ALT,    def = MOUSE_5,  cv = CreateClientConVar("wr_bind_alt",    tostring(MOUSE_5),  true, false), label = "Оружие: альт-огонь"},
		{bit = K.RELOAD, def = KEY_R,         cv = CreateClientConVar("wr_bind_reload", tostring(KEY_R),         true, false), label = "Оружие: перезарядка"},
	}
	local BYBIT = {}
	for _, a in ipairs(ACTIONS) do BYBIT[a.bit] = a end

	local KEYALIAS = {[KEY_LSHIFT] = KEY_RSHIFT, [KEY_LCONTROL] = KEY_RCONTROL, [KEY_LALT] = KEY_RALT}

	local function Down(k)
		if k <= 0 then return false end
		if input.IsButtonDown(k) then return true end
		local alt = KEYALIAS[k]
		return alt and input.IsButtonDown(alt) or false
	end

	function WR.ComputeMask()
		local mask = cv_hand:GetBool() and K.HANDL or 0
		if gui.IsGameUIVisible() or vgui.CursorVisible() or LP():IsTyping() then return mask end
		for _, a in ipairs(ACTIONS) do
			if Down(a.cv:GetInt()) then mask = bit.bor(mask, a.bit) end
		end
		return mask
	end

	local lastSent = 0
	hook.Add("Think", "WR_SendMask", function()
		local ply = LP()
		if not IsValid(ply) then return end
		local mask = ply.WR_Keys or 0
		if mask == lastSent then return end
		lastSent = mask
		net.Start("WR_Mask")
		net.WriteUInt(mask, 16)
		net.SendToServer()
	end)

	hook.Add("PlayerButtonDown", "WR_Toggle", function(ply, button)
		if ply ~= LP() or not IsFirstTimePredicted() then return end
		local k = cv_key:GetInt()
		if k <= 0 or button ~= k then return end
		if vgui.GetKeyboardFocus() or gui.IsGameUIVisible() or ply:IsTyping() or vgui.CursorVisible() then return end
		RunConsoleCommand("wr_fake")
	end)

	local function ApplyColor(ent, tries)
		if not IsValid(ent) then return end
		if ent:GetNWBool("WR") then
			ent.GetPlayerColor = function(self) return self:GetNWVector("WR_Color", vector_origin) end
		elseif tries > 0 then
			timer.Simple(0.25, function() ApplyColor(ent, tries - 1) end)
		end
	end
	hook.Add("NetworkEntityCreated", "WR_Color", function(ent)
		if ent:GetClass() == "prop_ragdoll" then ApplyColor(ent, 8) end
	end)

	------------------------------------------------------------------ weapon world model in the hand
	local wmodels = {}

	local function RemoveWModel(ply)
		local d = wmodels[ply]
		if d and IsValid(d.cs) then d.cs:Remove() end
		wmodels[ply] = nil
	end

	hook.Add("PostDrawOpaqueRenderables", "WR_Weapons", function(depth, skybox, sky3d)
		if depth or skybox or sky3d then return end

		for ply in pairs(wmodels) do
			if not IsValid(ply) then RemoveWModel(ply) end
		end

		local allow = CV.wr_allow_weapons:GetBool()
		for _, ply in player.Iterator() do
			local rag = ply:GetNWEntity("WR_Rag")
			local wep = (allow and IsValid(rag) and not rag:IsDormant() and ply:Alive()) and ply:GetActiveWeapon() or nil
			local model = IsValid(wep) and WR.WepModel(wep) or nil

			if not model then
				if wmodels[ply] then RemoveWModel(ply) end
				continue
			end

			local d = wmodels[ply]
			if not d or d.model ~= model or not IsValid(d.cs) then
				RemoveWModel(ply)
				local info = WR.GetWepInfo(model)
				if info == false then continue end
				local cs = ClientsideModel(model, RENDERGROUP_OPAQUE)
				if not IsValid(cs) then continue end
				cs:SetNoDraw(true)
				d = {cs = cs, model = model, info = info}
				wmodels[ply] = d
			end

			local left = ply:GetNWBool("WR_WepLeft")
			local hb = rag:LookupBone(left and "ValveBiped.Bip01_L_Hand" or "ValveBiped.Bip01_R_Hand")
			local hm = hb and rag:GetBoneMatrix(hb)
			if hm then
				local E = WR.WepWorldMatrix(d.info, hm:GetTranslation(), hm:GetAngles(), left)
				local cs = d.cs
				cs:SetPos(E:GetTranslation())
				cs:SetAngles(E:GetAngles())
				cs:SetSkin(wep:GetSkin())
				cs:SetupBones()
				cs:DrawModel()
			end
		end
	end)

	------------------------------------------------------------------ HUD
	local YELLOW = Color(255, 0, 0)

	local function DrawDisc(x, y, r, seg)
		local t = {}
		for i = 0, seg - 1 do
			local a = i / seg * math.pi * 2
			t[#t + 1] = {x = x + math.cos(a) * r, y = y + math.sin(a) * r}
		end
		draw.NoTexture()
		surface.DrawPoly(t)
	end

	local function DrawRing(x, y, r, thick, seg)
		draw.NoTexture()
		local ri = r - thick
		local px, py, pix, piy
		for i = 0, seg do
			local a = i / seg * math.pi * 2
			local c, s = math.cos(a), math.sin(a)
			local cx, cy, cix, ciy = x + c * r, y + s * r, x + c * ri, y + s * ri
			if px then
				surface.DrawPoly({{x = px, y = py}, {x = cx, y = cy}, {x = cix, y = ciy}, {x = pix, y = piy}})
			end
			px, py, pix, piy = cx, cy, cix, ciy
		end
	end

	local function DrawHalfDisc(x, y, r, seg)
		local t = {{x = x, y = y}}
		for i = 0, seg do
			local a = math.pi + i / seg * math.pi
			t[#t + 1] = {x = x + math.cos(a) * r, y = y + math.sin(a) * r}
		end
		draw.NoTexture()
		surface.DrawPoly(t)
	end

	local function DrawHand(x, y, r, state, letter)
		surface.SetDrawColor(YELLOW.r, YELLOW.g, YELLOW.b, 255)
		if state == 3 then
			DrawDisc(x, y, r, 40)
		elseif state == 2 then
			DrawHalfDisc(x, y, r, 40)
			DrawRing(x, y, r, math.max(2, r * 0.18), 40)
		elseif state == 1 then
			DrawRing(x, y, r, r * 0.4, 40)
		else
			DrawRing(x, y, r, math.max(2, r * 0.18), 40)
		end
		draw.SimpleTextOutlined(letter, "DermaDefaultBold", x, y + r + 6, YELLOW, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black)
	end

	local function HandState(ply, raiseBit, grabBit, gripped)
		if gripped then return 3 end
		if WR.Key(ply, grabBit) then return 2 end
		if WR.Key(ply, raiseBit) then return 1 end
		return 0
	end

	hook.Add("HUDPaint", "WR_HUD", function()
		local ply = LP()
		if not cv_hud:GetBool() or not ply:Alive() or not IsValid(GetRag(ply)) then return end
		local s = ScrH() / 1080
		local r = 16 * s
		local y = ScrH() - 150 * s
		local x = 56 * s

		local lState = HandState(ply, K.LHAND, K.GRABL, ply:GetNWBool("WR_GripL"))
		local rState = HandState(ply, K.RHAND, K.GRABR, ply:GetNWBool("WR_GripR"))
		DrawHand(x, y, r, lState, "L")
		DrawHand(x + 52 * s, y, r, rState, "R")
	end)

	------------------------------------------------------------------ mouse
	local wasRagdoll = false
	hook.Add("InputMouseApply", "WR_Mouse", function(cmd, x, y, angle)
		local ply = LP()
		local follow = GetRag(ply)
		if not IsValid(follow) then
			if wasRagdoll then
				wasRagdoll = false
				angle.roll = 0
				angle.pitch = math.Clamp(angle.pitch, -89, 89)
				cmd:SetViewAngles(angle)
				return true
			end
			return
		end
		wasRagdoll = true

		local huy = follow:GetVelocity():Dot(angle:Right()) / 1500
		angle.roll = math.NormalizeAngle(angle.roll)

		local rdir = (WR.Key(ply, K.ROLLR) and 1 or 0) - (WR.Key(ply, K.ROLLL) and 1 or 0)
		if rdir ~= 0 then ply.WR_RollUntil = CurTime() + 0.8 end
		local rolling = CurTime() < (ply.WR_RollUntil or 0)

		if not rolling and math.abs(math.AngleDifference(0, angle.roll)) < 60 then
			angle = LerpAngle(lerpft(0.01), angle, Angle(angle.pitch, angle.yaw, 0))
		end

		local a = Angle(angle.pitch, angle.yaw, angle.roll)
		a:RotateAroundAxis(a:Right(), -y / 50)
		a:RotateAroundAxis(a:Up(), -x / 50)
		a:RotateAroundAxis(a:Forward(), huy + x / 50 * math.abs(angle.pitch / 90))
		a:Normalize()

		local att = follow:GetAttachment(follow:LookupAttachment("eyes"))
		if att then
			local LIMIT = 100
			local hf, af = att.Ang:Forward(), a:Forward()
			local ang = math.deg(math.acos(math.Clamp(hf:Dot(af), -1, 1)))
			if ang > LIMIT then
				local axis = hf:Cross(af)
				if axis:LengthSqr() < 0.0001 then axis = att.Ang:Up() end
				axis:Normalize()
				a:RotateAroundAxis(axis, LIMIT - ang)
				a:Normalize()
			end
		end

		if rdir ~= 0 then
			a:RotateAroundAxis(a:Forward(), rdir * WR.RollRate() * FrameTime())
			a:Normalize()
		end

		ply.WR_Roll = a.roll
		cmd:SetViewAngles(a)
		return true
	end)

	------------------------------------------------------------------ camera
	local lastFollow = false
	local gettingup, lastAngles, lastOrigin
	local viewTbl = {}

	local function HeadScale(ent, small)
		if not small then
			if ent.WR_HeadHook then
				ent.RenderOverride = nil
				ent.WR_HeadHook = nil
			end
			return
		end
		if ent.WR_HeadHook then return end
		ent.WR_HeadHook = true
		ent.RenderOverride = function(self)
			if GetRag(LP()) ~= self or cv_third:GetBool() then
				self.RenderOverride = nil
				self.WR_HeadHook = nil
				self:SetupBones()
				self:DrawModel()
				return
			end
			local hb = self:LookupBone("ValveBiped.Bip01_Head1")
			if hb then
				self:SetupBones()
				local m = self:GetBoneMatrix(hb)
				if m then
					m:SetScale(vecSmall)
					self:SetBoneMatrix(hb, m)
				end
			end
			self:DrawModel()
		end
	end

	hook.Add("CalcView", "WR_CalcView", function(ply, origin, angles, fov, znear, zfar)
		if ply ~= LP() or GetViewEntity() ~= ply then return end
		local follow = GetRag(ply)

		if not IsValid(follow) then
			if lastFollow then
				lastFollow = false
				gettingup = CurTime()
			end

			if not ply:Alive() then
				local corpse = ply:GetNWEntity("WR_Death")
				local b = IsValid(corpse) and corpse:LookupBone("ValveBiped.Bip01_Head1")
				local m = b and corpse:GetBoneMatrix(b)
				if m then
					local p = m:GetTranslation()
					local tr = util.TraceLine({start = p, endpos = p - angles:Forward() * 80, filter = corpse, mask = MASK_SOLID})
					return {origin = tr.HitPos + angles:Forward() * 5, angles = angles, fov = fov, znear = 1, drawviewer = true}
				end
				return
			end

			if gettingup and lastAngles and lastOrigin then
				local t = (CurTime() - gettingup) / 0.45
				if t < 1 then
					local k2 = t * t * (3 - 2 * t)
					return {origin = LerpVector(k2, lastOrigin, origin), angles = LerpAngle(k2, lastAngles, angles), fov = fov, znear = znear, zfar = zfar}
				end
				gettingup, lastAngles, lastOrigin = nil, nil, nil
			end
			return
		end
		lastFollow = true

		local head = follow:LookupBone("ValveBiped.Bip01_Head1")
		if not head then return end
		local att = follow:GetAttachment(follow:LookupAttachment("eyes"))
		if not att or not istable(att) then return end

		local attAng = Angle(att.Ang.p, att.Ang.y, att.Ang.r)
		attAng:Normalize()

		local viewAng = Angle(angles.p, angles.y, angles.r)

		local pos = att.Pos + attAng:Forward() - attAng:Up() * CV.wr_eye_down:GetFloat()

		local sb = follow:LookupBone("ValveBiped.Bip01_Spine2")
		local sm = sb and follow:GetBoneMatrix(sb)
		local anchor = sm and sm:GetTranslation() or follow:GetPos()

		local ctr = util.TraceHull({start = anchor, endpos = pos, mins = HULL_MIN, maxs = HULL_MAX, mask = MASK_SOLID_BRUSHONLY})
		if ctr.Hit then pos = ctr.HitPos end

		if bit.band(util.PointContents(pos), CONTENTS_SOLID) ~= 0 then
			for i = 1, 8 do
				pos = LerpVector(0.25, pos, anchor)
				if bit.band(util.PointContents(pos), CONTENTS_SOLID) == 0 then break end
			end
		end

		local third = cv_third:GetBool()
		HeadScale(follow, not third)

		if third then
			local eang = ply:EyeAngles()
			local tr = util.TraceLine({start = pos, endpos = pos - eang:Forward() * 60 + eang:Right() * 15, filter = {ply, follow}, mask = MASK_SOLID})
			viewTbl.origin = tr.HitPos + (tr.endpos - tr.start):GetNormalized() * -5
			viewAng = eang
		else
			viewTbl.origin = pos
		end

		viewAng = viewAng + ply:GetViewPunchAngles()
		lastAngles = Angle(viewAng.p, viewAng.y, viewAng.r)
		lastOrigin = Vector(viewTbl.origin.x, viewTbl.origin.y, viewTbl.origin.z)

		viewTbl.angles = viewAng
		viewTbl.fov = fov
		viewTbl.znear = 1
		viewTbl.zfar = zfar
		viewTbl.drawviewer = false
		return viewTbl
	end)

	hook.Add("PreDrawViewModel", "WR_HideVM", function(vm, ply)
		if ply == LP() and IsValid(GetRag(ply)) then return true end
	end)

	------------------------------------------------------------------ settings menu
	local CL_CVARS = {"wr_key", "wr_thirdperson", "wr_hud", "wr_weapon_hand"}
	for _, a in ipairs(ACTIONS) do CL_CVARS[#CL_CVARS + 1] = a.cv:GetName() end

	local function ReadPresets(path)
		local t = util.JSONToTable(file.Read(path, "DATA") or "")
		return istable(t) and t or {}
	end

	local function PresetUI(panel, path, collect, apply, rebuild)
		local list = ReadPresets(path)
		panel:Help("Мои пресеты:")
		local te = panel:TextEntry("Имя пресета")
		panel:Button("Сохранить текущие настройки как пресет").DoClick = function()
			local n = string.Trim(te:GetValue())
			if n == "" then return end
			list[n] = collect()
			file.Write(path, util.TableToJSON(list))
			rebuild()
		end
		for n, data in SortedPairs(list) do
			local row = vgui.Create("DPanel")
			row:SetTall(24)
			row.Paint = nil
			local d = vgui.Create("DButton", row)
			d:Dock(RIGHT)
			d:SetWide(26)
			d:SetText("X")
			d:SetTooltip("Удалить пресет")
			d.DoClick = function()
				list[n] = nil
				file.Write(path, util.TableToJSON(list))
				rebuild()
			end
			local b = vgui.Create("DButton", row)
			b:Dock(FILL)
			b:SetText(n)
			b.DoClick = function() apply(data) end
			panel:AddItem(row)
		end
	end

	local function AddBinder(panel, label, cv)
		panel:Help(label)
		local row = vgui.Create("DPanel")
		row:SetTall(26)
		row.Paint = nil
		local b = vgui.Create("DBinder", row)
		b:Dock(FILL)
		b:SetValue(cv:GetInt())
		b.OnChange = function(_, num) cv:SetInt(num) end
		local c = vgui.Create("DButton", row)
		c:Dock(RIGHT)
		c:SetWide(26)
		c:SetText("X")
		c:SetTooltip("Очистить бинд")
		c.DoClick = function()
			cv:SetInt(0)
			b:SetValue(0)
		end
		panel:AddItem(row)
	end

	local BuildClient
	function BuildClient(panel)
		panel:ClearControls()
		panel:Help("WRagdoll - Wyldi Ragdoll / W-City Ragdoll")

		local function rebuild() timer.Simple(0.1, function() if IsValid(panel) then BuildClient(panel) end end) end
		local function setAll(t)
			for _, name in ipairs(CL_CVARS) do
				if t[name] ~= nil then RunConsoleCommand(name, tostring(t[name])) end
			end
			rebuild()
		end
		PresetUI(panel, "wr_presets_client.txt", function()
			local t = {}
			for _, name in ipairs(CL_CVARS) do t[name] = GetConVar(name):GetString() end
			return t
		end, setAll, function() BuildClient(panel) end)
		panel:Button("Сбросить всё (бинды и настройки)").DoClick = function()
			local t = {}
			for _, name in ipairs(CL_CVARS) do t[name] = GetConVar(name):GetDefault() end
			setAll(t)
		end

		panel:NumSlider("Камера ниже (юниты от глаз)", "wr_cam_down", -5, 10, 1)

		panel:Help(" ")
		panel:CheckBox("Вид от третьего лица в рагдоле", "wr_thirdperson")
		panel:CheckBox("Подсказка рук (кружки над здоровьем)", "wr_hud")
		panel:CheckBox("Оружие в левой руке (иначе в правой)", "wr_weapon_hand")

		panel:Help("Бинды. Нажми на поле и нажми клавишу/кнопку мыши. «X» очищает бинд.")
		AddBinder(panel, "Включить / выключить рагдол", cv_key)
		for _, a in ipairs(ACTIONS) do AddBinder(panel, a.label, a.cv) end
	end

	local function SendCvar(name, val)
		net.Start("WR_SetCvar")
		net.WriteString(name)
		net.WriteString(tostring(val))
		net.SendToServer()
	end

	local BuildServer
	function BuildServer(panel)
		panel:ClearControls()
		panel:Help("Серверные настройки. Менять может только суперадмин.")

		local function rebuild() timer.Simple(0.6, function() if IsValid(panel) then BuildServer(panel) end end) end
		local function sendAll(t)
			net.Start("WR_Preset")
			net.WriteTable(t)
			net.SendToServer()
			rebuild()
		end
		PresetUI(panel, "wr_presets_server.txt", function()
			local t = {}
			for _, v in ipairs(WR.SvVars) do t[v.name] = GetConVar(v.name):GetFloat() end
			return t
		end, sendAll, function() BuildServer(panel) end)
		panel:Button("Сбросить серверные настройки").DoClick = function()
			local t = {}
			for _, v in ipairs(WR.SvVars) do t[v.name] = tonumber(v.def) end
			sendAll(t)
		end

		panel:Help(" ")
		for _, v in ipairs(WR.SvVars) do
			local cv = GetConVar(v.name)
			if not cv then continue end
			if v.kind == "bool" then
				local cb = panel:CheckBox(v.label)
				cb:SetChecked(cv:GetBool())
				cb.OnChange = function(_, val) SendCvar(v.name, val and 1 or 0) end
			else
				local sl = panel:NumSlider(v.label, nil, v.min, v.max, v.dec or 0)
				sl:SetValue(cv:GetFloat())
				sl.OnValueChanged = function(_, val)
					timer.Create("WR_cv_" .. v.name, 0.3, 1, function() SendCvar(v.name, val) end)
				end
			end
		end
	end

	hook.Add("PopulateToolMenu", "WR_Menu", function()
		spawnmenu.AddToolMenuOption("Options", "WRagdoll", "WR_Client", "Клиент / Бинды", "", "", BuildClient)
		spawnmenu.AddToolMenuOption("Options", "WRagdoll", "WR_Server", "Сервер (админ)", "", "", BuildServer)
	end)
end