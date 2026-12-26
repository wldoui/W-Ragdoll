if SERVER then AddCSLuaFile() end
WR = WR or {}

-- Фонарик: динамический (текстура, плавное догонание камеры) или стандартный.
-- В рагдоле обычный фонарь всегда гасится, светит этот.
local SET = {
	{name = "wr_fl_dynamic",    kind = "bool", def = "1",  label = "Динамический фонарик (выкл = стандартный)"},
	{name = "wr_fl_fov",        kind = "num",  def = "60", min = 10,  max = 170, dec = 0, label = "FOV фонарика"},
	{name = "wr_fl_lag",        kind = "num",  def = "16", min = 1,   max = 40,  dec = 0, label = "Динамический фонарик: скорость догона камеры (меньше = плавнее)"},
	{name = "wr_fl_brightness", kind = "num",  def = "2",  min = 0.2, max = 8,   dec = 1, label = "Яркость фонарика"},
}
local STD_TEX = "effects/flashlight001"

if SERVER then
	local function Engine(ply, on)
		ply.WRFL_Sup = true
		ply:Flashlight(on)
		ply.WRFL_Sup = nil
	end
	local function Custom(ply)
		return IsValid(ply.WR_Rag) or ply:GetInfoNum("wr_fl_dynamic", 1) == 1
	end

	hook.Add("PlayerSwitchFlashlight", "WRFL_Switch", function(ply)
		if ply.WRFL_Sup then return end
		if not ply:Alive() then return false end
		if Custom(ply) then
			ply:SetNWBool("WR_FL", not ply:GetNWBool("WR_FL"))
			ply:EmitSound("items/flashlight1.wav", 60)
			if ply:FlashlightIsOn() then Engine(ply, false) end
			return false
		end
		ply:SetNWBool("WR_FL", false)
	end)

	hook.Add("Think", "WRFL_Sync", function()
		for _, ply in ipairs(player.GetAll()) do
			if not ply:Alive() then
				if ply:GetNWBool("WR_FL") then ply:SetNWBool("WR_FL", false) end
			elseif Custom(ply) then
				-- обычный фонарь, оставшийся включённым, гасится и переходит в наш
				if ply:FlashlightIsOn() then
					Engine(ply, false)
					ply:SetNWBool("WR_FL", true)
				end
			elseif ply:GetNWBool("WR_FL") then
				ply:SetNWBool("WR_FL", false)
				if ply:CanUseFlashlight() then Engine(ply, true) end
			end
		end
	end)
	return
end

local cv = {}
for _, s in ipairs(SET) do cv[s.name] = GetConVar(s.name) or CreateClientConVar(s.name, s.def, true, true) end
cv.wr_fl_texture = GetConVar("wr_fl_texture") or CreateClientConVar("wr_fl_texture", STD_TEX, true, false)

local function Reg()
	if not (WR.Settings and WR.CV) then return false end
	local have = {}
	for _, st in ipairs(WR.Settings) do have[st.name] = true end
	for _, s in ipairs(SET) do
		if not have[s.name] then
			WR.CV[s.name] = cv[s.name]
			table.insert(WR.Settings, {name = s.name, label = s.label, kind = s.kind, min = s.min, max = s.max, dec = s.dec, def = s.def, client = true, server = false, group = "light"})
		end
	end
	return true
end
if not Reg() then
	hook.Add("Initialize", "WRFL_Reg", Reg)
	hook.Add("PopulateToolMenu", "WRFL_Reg", Reg)
end

local LIGHTS = {}
local function Kill(ply)
	local d = LIGHTS[ply]
	if d then
		if IsValid(d.pt) then d.pt:Remove() end
		LIGHTS[ply] = nil
	end
end

local function Source(ply)
	local rag = WR.GetRag and WR.GetRag(ply)
	if ply == LocalPlayer() then
		if rag then return WR.CamPos, WR.CamAng end
		return ply:EyePos(), ply:EyeAngles()
	end
	if rag then
		local p, a = WR.EyePos(rag)
		return p, a
	end
	return ply:EyePos(), ply:EyeAngles()
end

hook.Add("Think", "WRFL_Draw", function()
	local dyn = cv.wr_fl_dynamic:GetBool()
	for _, ply in ipairs(player.GetAll()) do
		if not (ply:Alive() and ply:GetNWBool("WR_FL")) then
			Kill(ply)
		else
			local pos, ang = Source(ply)
			if not (pos and ang) then
				Kill(ply)
			else
				local d = LIGHTS[ply]
				if not d or not IsValid(d.pt) then
					d = {pt = ProjectedTexture()}
					d.pt:SetNearZ(8)
					d.pt:SetFarZ(3500)
					d.pt:SetEnableShadows(true)
					LIGHTS[ply] = d
				end
				local tex = dyn and cv.wr_fl_texture:GetString() or STD_TEX
				if d.tex ~= tex then
					d.pt:SetTexture(tex)
					d.tex = tex
				end
				if dyn and d.pos then
					local a = 1 - math.exp(-FrameTime() * cv.wr_fl_lag:GetFloat())
					d.pos = LerpVector(a, d.pos, pos)
					d.ang = LerpAngle(a, d.ang, ang)
				else
					d.pos, d.ang = pos, ang
				end
				d.pt:SetPos(d.pos - d.ang:Forward() * 4)
				d.pt:SetAngles(d.ang)
				d.pt:SetFOV(math.Clamp(cv.wr_fl_fov:GetFloat(), 10, 170))
				d.pt:SetBrightness(cv.wr_fl_brightness:GetFloat())
				d.pt:Update()
			end
		end
	end
	for ply in pairs(LIGHTS) do
		if not IsValid(ply) then Kill(ply) end
	end
end)

hook.Add("ShutDown", "WRFL_Shutdown", function()
	for ply in pairs(LIGHTS) do Kill(ply) end
end)
