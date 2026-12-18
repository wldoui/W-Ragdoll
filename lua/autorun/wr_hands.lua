if SERVER then AddCSLuaFile() end

local HANDS_CLASS = "weapon_hands"
local FLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY)

WyldiHands = WyldiHands or {}
WyldiHands.CVarGive = CreateConVar("wyldi_hands_autogive", "1", FLAGS, "Выдавать руки при спавне (1/0)", 0, 1)
WyldiHands.CVarSelect = CreateConVar("wyldi_hands_autoselect", "1", FLAGS, "Брать руки в руки при спавне (1/0)", 0, 1)

if not SERVER then return end

util.AddNetworkString("WyldiHands_SetConVar")

local ALLOWED = {wyldi_hands_autogive = true, wyldi_hands_autoselect = true}

net.Receive("WyldiHands_SetConVar", function(_, ply)
	if not ply:IsSuperAdmin() then return end
	local name, value = net.ReadString(), net.ReadBool()
	if ALLOWED[name] then RunConsoleCommand(name, value and "1" or "0") end
end)

hook.Add("PlayerSpawn", "WyldiHands_GiveDefault", function(ply)
	timer.Simple(0, function()
		if not IsValid(ply) or not ply:Alive() then return end

		if WyldiHands.CVarGive:GetBool() and not ply:HasWeapon(HANDS_CLASS) then
			ply:Give(HANDS_CLASS)
		end

		if WyldiHands.CVarSelect:GetBool() and ply:HasWeapon(HANDS_CLASS) then
			ply:SelectWeapon(HANDS_CLASS)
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
hook.Add("PlayerDeath", "WyldiHands_Carry", function(ply) ply:SetNWBool("WR_Carrying", false) end)