local CV = WR.CV

-- ================== КРУЖКИ РУК ==================
local function Arc(x, y, r, th, a0, a1, col)
	surface.SetDrawColor(col)
	draw.NoTexture()
	local seg = math.max(6, math.floor(math.abs(a1 - a0) / 10))
	local step = (a1 - a0) / seg
	local ri = math.max(r - th, 0)
	for i = 0, seg - 1 do
		local s1, c1 = math.sin(math.rad(a0 + i * step)), math.cos(math.rad(a0 + i * step))
		local s2, c2 = math.sin(math.rad(a0 + (i + 1) * step)), math.cos(math.rad(a0 + (i + 1) * step))
		surface.DrawPoly({
			{x = x + c1 * r, y = y + s1 * r},
			{x = x + c2 * r, y = y + s2 * r},
			{x = x + c2 * ri, y = y + s2 * ri},
			{x = x + c1 * ri, y = y + s1 * ri},
		})
	end
end

local colRing, colGrab = Color(255, 255, 255, 170), Color(255, 210, 40, 240)

local function HudLayout()
	return ScrW() * CV.wr_hud_x:GetFloat(), ScrH() * CV.wr_hud_y:GetFloat(),
		CV.wr_hud_gap:GetFloat(), CV.wr_hud_size:GetFloat()
end

hook.Add("HUDPaint", "WR_HUD", function()
	if not CV.wr_hud:GetBool() or IsValid(WR.HudEditor) then return end
	local ply = LocalPlayer()
	if not ply:Alive() or not WR.GetRag(ply) then return end
	local cx, cy, gap, r = HudLayout()
	for _, side in ipairs({"l", "r"}) do
		local x = cx + (side == "l" and -gap or gap)
		local raised = WR.State["hand" .. side]
		local grab = WR.State["grab" .. side]
		local gripped = ply:GetNWBool(side == "l" and "WR_GL" or "WR_GR")
		Arc(x, cy, r, raised and 6 or 2, 0, 360, colRing)
		if gripped then
			Arc(x, cy, r, r, 0, 360, colGrab)
		elseif grab then
			Arc(x, cy, r, raised and 6 or 3, -90, 90, colGrab)
		end
	end
end)

-- режим перетаскивания кружков мышью
local function OpenHudEditor()
	if IsValid(WR.HudEditor) then WR.HudEditor:Remove() end
	if IsValid(g_SpawnMenu) then g_SpawnMenu:Close(true) end

	local p = vgui.Create("EditablePanel")
	WR.HudEditor = p
	p:SetSize(ScrW(), ScrH())
	p:MakePopup()
	p:SetCursor("sizeall")

	function p:Paint(w, h)
		surface.SetDrawColor(0, 0, 0, 140)
		surface.DrawRect(0, 0, w, h)
		local cx, cy, gap, r = HudLayout()
		Arc(cx - gap, cy, r, 4, 0, 360, colGrab)
		Arc(cx + gap, cy, r, 4, 0, 360, colGrab)
		draw.SimpleText("Тащи мышкой куда нужно. Колесо: размер. ПКМ или «Готово»: выйти.",
			"DermaLarge", w * 0.5, 60, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	function p:OnMousePressed(code)
		if code == MOUSE_RIGHT then self:Remove() return end
		if code ~= MOUSE_LEFT then return end
		local mx, my = gui.MousePos()
		local cx, cy, gap, r = HudLayout()
		local near = math.abs(my - cy) <= r + 10 and math.abs(mx - cx) <= gap + r + 10
		-- схватили за кружки: тащим без рывка; клик мимо: кружки прыгают под курсор
		self.ox, self.oy = near and cx - mx or 0, near and cy - my or 0
		self.drag = true
		self:MouseCapture(true)
	end

	function p:OnMouseReleased()
		self.drag = false
		self:MouseCapture(false)
	end

	function p:OnMouseWheeled(d)
		CV.wr_hud_size:SetFloat(math.Clamp(CV.wr_hud_size:GetFloat() + d * 2, 8, 60))
	end

	function p:Think()
		if not self.drag then return end
		local mx, my = gui.MousePos()
		CV.wr_hud_x:SetFloat(math.Clamp((mx + self.ox) / ScrW(), 0, 1))
		CV.wr_hud_y:SetFloat(math.Clamp((my + self.oy) / ScrH(), 0, 1))
	end

	local function btn(text, x, fn)
		local b = vgui.Create("DButton", p)
		b:SetSize(160, 36)
		b:SetPos(ScrW() * 0.5 + x, 90)
		b:SetText(text)
		b.DoClick = fn
	end
	btn("Готово", -170, function() p:Remove() end)
	btn("Сбросить", 10, function()
		for _, s in ipairs(WR.Settings) do
			if s.hud or s.hidden then
				if s.name ~= "wr_hud" then CV[s.name]:SetString(s.def) end
			end
		end
	end)
end
concommand.Add("wr_hud_edit", OpenHudEditor)

-- ================== ПРЕСЕТЫ ==================
local PFILE = "wr_presets.json"
local function LoadPresets()
	return util.JSONToTable(file.Read(PFILE, "DATA") or "{}") or {}
end
local function SavePresets(t)
	file.Write(PFILE, util.TableToJSON(t, true))
end
local function Snapshot()
	local t = {}
	for _, b in ipairs(WR.Binds) do t["wr_bind_" .. b.id] = CV["bind_" .. b.id]:GetString() end
	for _, s in ipairs(WR.Settings) do t[s.name] = CV[s.name]:GetString() end
	return t
end
local function SendServer(name, val)
	net.Start("WR_Set")
	net.WriteString(name)
	net.WriteString(tostring(val))
	net.SendToServer()
end
local function ApplyPreset(t)
	local admin = LocalPlayer():IsAdmin()
	for k, v in pairs(t) do
		local srv
		for _, s in ipairs(WR.Settings) do
			if s.name == k and s.server then srv = true end
		end
		if srv then
			if admin then SendServer(k, v) end
		elseif GetConVar(k) then
			RunConsoleCommand(k, tostring(v))
		end
	end
end

-- ================== МЕНЮ (Utilities -> W-Ragdoll) ==================
local function Section(panel, name)
	local f = vgui.Create("DForm")
	f:SetName(name)
	panel:AddItem(f)
	return f
end

local function Text(form, text)
	local l = form:Help(text)
	l:DockMargin(0, 0, 0, 0)
	return l
end

local function CheckRow(form, label, value, enabled, onChange)
	local row = vgui.Create("DPanel")
	row.Paint = nil
	local cb = vgui.Create("DCheckBox", row)
	cb:SetChecked(value)
	cb:SetEnabled(enabled)
	cb.OnChange = function(_, v) onChange(v) end
	local lb = vgui.Create("DLabel", row)
	lb:SetDark(true)
	lb:SetText(label)
	lb:SetWrap(true)
	lb:SetAutoStretchVertical(true)
	function row:PerformLayout(w)
		cb:SetPos(0, 1)
		lb:SetPos(22, 1)
		lb:SetWide(w - 22)
		local h = math.max(18, lb:GetTall() + 2)
		if self:GetTall() ~= h then self:SetTall(h) end
	end
	form:AddItem(row)
	return cb
end

local function AddSetting(form, s, admin)
	if not CV[s.name] then CV[s.name] = GetConVar(s.name) end
	if not CV[s.name] then return end
	local lock = s.server and not admin
	local function push(v)
		if s.server then
			timer.Create("WR_Set_" .. s.name, 0.2, 1, function() SendServer(s.name, v) end)
		else
			RunConsoleCommand(s.name, tostring(v))
		end
	end
	if s.kind == "bool" then
		CheckRow(form, s.label, CV[s.name]:GetBool(), not lock, function(v) push(v and 1 or 0) end)
		return
	end
	Text(form, s.label)
	local sl = vgui.Create("DNumSlider")
	sl:SetDark(true)
	sl:SetMinMax(s.min, s.max)
	sl:SetDecimals(s.dec)
	sl:SetValue(CV[s.name]:GetFloat())
	sl:SetEnabled(not lock)
	sl.PerformLayout = function(self) self.Label:SetWide(0) end
	sl.OnValueChanged = function(_, v) push(math.Round(v, s.dec)) end
	form:AddItem(sl)
end

local function Build(panel)
	if not IsValid(panel) or not IsValid(LocalPlayer()) then return end
	WR.Panel = panel
	panel:ClearControls()
	local admin = LocalPlayer():IsAdmin()

	panel:Button("Сбросить все настройки и бинды").DoClick = function()
		for _, b in ipairs(WR.Binds) do RunConsoleCommand("wr_bind_" .. b.id, tostring(b.def)) end
		for _, st in ipairs(WR.Settings) do
			if st.server then
				if admin then SendServer(st.name, st.def) end
			else
				RunConsoleCommand(st.name, st.def)
			end
		end
		timer.Simple(0.6, function() Build(panel) end)
	end

	local function AddBinds(name, weapon)
		local form = Section(panel, name)
		Text(form, "Нажми на кнопку, потом нужную клавишу или кнопку мыши. ПКМ по кнопке: убрать.")
		for _, b in ipairs(WR.Binds) do
			if (b.weapon or false) == weapon then
				Text(form, b.label)
				local bd = vgui.Create("DBinder")
				bd:SetTall(24)
				bd:SetSelectedNumber(CV["bind_" .. b.id]:GetInt())
				function bd:OnChange(num)
					RunConsoleCommand("wr_bind_" .. b.id, tostring(num))
				end
				form:AddItem(bd)
			end
		end
	end
	AddBinds("Бинды: удары и выстрелы", true)
	AddBinds("Бинды: управление телом", false)

	local hud = Section(panel, "Кружки рук на экране")
	hud:Button("Переместить кружки мышью", "wr_hud_edit")
	for _, s in ipairs(WR.Settings) do
		if s.hud then AddSetting(hud, s, admin) end
	end

	local set = Section(panel, "Настройки рагдолла")
	if not admin then Text(set, "Серые настройки меняет только админ.") end
	for _, s in ipairs(WR.Settings) do
		if not s.hud and not s.hidden and s.group ~= "hands" then AddSetting(set, s, admin) end
	end

	local hands = Section(panel, "Руки (кулаки)")
	local super = LocalPlayer():IsSuperAdmin()
	for _, h in ipairs({
		{"wyldi_hands_autogive", "Выдавать руки при спавне"},
		{"wyldi_hands_autoselect", "Автоматически брать руки в руки"},
	}) do
		local cvar = GetConVar(h[1])
		CheckRow(hands, h[2], cvar and cvar:GetBool() or false, super, function(v)
			net.Start("WyldiHands_SetConVar")
			net.WriteString(h[1])
			net.WriteBool(v)
			net.SendToServer()
		end)
	end

	for _, s in ipairs(WR.Settings) do
		if s.group == "hands" and not s.hidden then AddSetting(hands, s, admin) end
	end

	local pre = Section(panel, "Пресеты")
	local te = vgui.Create("DTextEntry")
	te:SetPlaceholderText("Название пресета")
	pre:AddItem(te)
	local lv = vgui.Create("DListView")
	lv:SetTall(120)
	lv:AddColumn("Пресеты")
	lv:SetMultiSelect(false)
	pre:AddItem(lv)
	local function fill()
		lv:Clear()
		for name in SortedPairs(LoadPresets()) do lv:AddLine(name) end
	end
	fill()
	local function selected()
		local id = lv:GetSelectedLine()
		if not id then return end
		return lv:GetLine(id):GetColumnText(1)
	end
	local function btn(text, fn)
		local b = vgui.Create("DButton")
		b:SetText(text)
		b.DoClick = fn
		pre:AddItem(b)
	end
	btn("Сохранить текущие", function()
		local n = string.Trim(te:GetValue())
		if n == "" then return end
		local t = LoadPresets()
		t[n] = Snapshot()
		SavePresets(t)
		fill()
	end)
	btn("Загрузить", function()
		local n = selected()
		local t = n and LoadPresets()[n]
		if not t then return end
		ApplyPreset(t)
		timer.Simple(0.4, function() Build(panel) end)
	end)
	btn("Удалить", function()
		local n = selected()
		if not n then return end
		local t = LoadPresets()
		t[n] = nil
		SavePresets(t)
		fill()
	end)
end

hook.Add("PopulateToolMenu", "WR_Tool", function()
	spawnmenu.AddToolMenuOption("Utilities", "W-Ragdoll", "wr_main", "Настройки", "", "", Build)
end)
