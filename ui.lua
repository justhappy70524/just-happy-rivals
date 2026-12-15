local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local s_f, s_l = string.format, string.lower
local m_cl, m_fl, m_ro = math.clamp, math.floor, math.round
local t_i = table.insert
local I_n = Instance.new

local Set = Ctx.Set
local Conns = Ctx.Conns
local LangDict = Ctx.LangDict or {
	EN = {
		Title = "JUST HAPPY HUB",
		Combat = "Combat", Movement = "Movement", Teleport = "Teleport", Visuals = "Visuals",
		AutoPickup = "Auto Pickup", AutoRespawn = "Auto Respawn", AutoWeaponSwitch = "Slot Spam",
		BodySpin = "Body Spin", AntiVoid = "Anti Void", Noclip = "Noclip",
		HemiTP = "Hit & Run + Orbit", AutoShoot = "Auto Shoot", MultiTP = "Multi TP",
		ESP = "ESP", ESPInfo = "ESP Info", Crosshair = "Crosshair", AutoLoad = "Auto Load",
		Theme = "Theme", Lang = "Language"
	},
	KO = {
		Title = "JUST HAPPY HUB",
		Combat = "전투", Movement = "이동", Teleport = "텔레포트", Visuals = "비주얼",
		AutoPickup = "자동 줍기", AutoRespawn = "오토 리스폰", AutoWeaponSwitch = "슬롯 키 연사",
		BodySpin = "몸체 회전", AntiVoid = "낙사 방지", Noclip = "노클립",
		HemiTP = "히트앤런 + 오빗", AutoShoot = "자동 사격", MultiTP = "멀티 TP",
		ESP = "ESP", ESPInfo = "ESP 정보", Crosshair = "크로스헤어", AutoLoad = "자동 로드",
		Theme = "테마", Lang = "언어"
	}
}

local Themes = {
	Green = Color3.fromRGB(0, 255, 120),
	Cyan = Color3.fromRGB(0, 255, 255),
	Red = Color3.fromRGB(255, 85, 85),
	Purple = Color3.fromRGB(170, 85, 255)
}

local function GetGuiParent()
	local ok, res = pcall(function() return CoreGui end)
	return (ok and res) or LP:WaitForChild("PlayerGui")
end

local function L(key)
	local lang = (Set and Set.Visuals and Set.Visuals.Language) or "KO"
	local d = LangDict[lang] or LangDict.KO
	return d[key] or LangDict.EN[key] or key
end

local ParentGui = GetGuiParent()
local Accents, LangItems = {}, {}

-- 상단 프로필 바
local ProfileGui = I_n("ScreenGui")
ProfileGui.Name = "JHProfileGui"
ProfileGui.ResetOnSpawn = false
ProfileGui.Parent = ParentGui

local ProfileFrame = I_n("Frame")
ProfileFrame.Size = UDim2.new(0, 320, 0, 36)
ProfileFrame.Position = UDim2.new(0.5, -160, 0, 10)
ProfileFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
ProfileFrame.BackgroundTransparency = 0.15
ProfileFrame.BorderSizePixel = 0
ProfileFrame.Parent = ProfileGui
I_n("UICorner", ProfileFrame).CornerRadius = UDim.new(0, 8)

local ProfileStroke = I_n("UIStroke")
ProfileStroke.Thickness = 1.5
ProfileStroke.Parent = ProfileFrame
table.insert(Accents, ProfileStroke)

local ProfileLabel = I_n("TextLabel")
ProfileLabel.Size = UDim2.new(1, -16, 1, 0)
ProfileLabel.Position = UDim2.new(0, 8, 0, 0)
ProfileLabel.BackgroundTransparency = 1
ProfileLabel.Font = Enum.Font.GothamBold
ProfileLabel.TextSize = 13
ProfileLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ProfileLabel.Text = "JH | Just_Happy Premium v1 | Loading..."
ProfileLabel.Parent = ProfileFrame

-- 킬 노티피케이션 컨테이너
local KillGui = I_n("ScreenGui")
KillGui.Name = "JHKillGui"
KillGui.ResetOnSpawn = false
KillGui.Parent = ParentGui

local KillHolder = I_n("Frame")
KillHolder.Size = UDim2.new(0, 270, 0, 260)
KillHolder.Position = UDim2.new(1, -285, 0.5, -130)
KillHolder.BackgroundTransparency = 1
KillHolder.Parent = KillGui

local KillList = I_n("UIListLayout")
KillList.Padding = UDim.new(0, 6)
KillList.VerticalAlignment = Enum.VerticalAlignment.Bottom
KillList.Parent = KillHolder

-- 크로스헤어 GUI
local CrosshairGui = I_n("ScreenGui")
CrosshairGui.Name = "JHCrosshairGui"
CrosshairGui.ResetOnSpawn = false
CrosshairGui.Parent = ParentGui

local CrosshairCenter = I_n("Frame")
CrosshairCenter.Size = UDim2.new(0, 24, 0, 24)
CrosshairCenter.Position = UDim2.new(0.5, -12, 0.5, -12)
CrosshairCenter.BackgroundTransparency = 1
CrosshairCenter.Visible = false
CrosshairCenter.Parent = CrosshairGui

for i = 0, 3 do
	local bar = I_n("Frame")
	bar.Size = UDim2.new(0, 2, 0, 7)
	bar.Position = UDim2.new(0.5, -1, 0.5, -1)
	bar.AnchorPoint = Vector2.new(0.5, 1.5)
	bar.Rotation = i * 90
	bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bar.BorderSizePixel = 0
	bar.Parent = CrosshairCenter
	table.insert(Accents, bar)
end

-- 메인 메뉴 GUI
local MainGui = I_n("ScreenGui")
MainGui.Name = "JHMainGui"
MainGui.ResetOnSpawn = false
MainGui.Parent = ParentGui

local MainFrame = I_n("Frame")
MainFrame.Size = UDim2.new(0, 470, 0, 340)
MainFrame.Position = UDim2.new(0.5, -235, 0.5, -170)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = MainGui
I_n("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local MainStroke = I_n("UIStroke")
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame
table.insert(Accents, MainStroke)

local Header = I_n("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
I_n("UICorner", Header).CornerRadius = UDim.new(0, 10)

local TitleLbl = I_n("TextLabel")
TitleLbl.Size = UDim2.new(1, -20, 1, 0)
TitleLbl.Position = UDim2.new(0, 14, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 14
TitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLbl.Text = L("Title")
TitleLbl.Parent = Header
table.insert(LangItems, { obj = TitleLbl, key = "Title" })

-- 플로팅 토글 버튼
local ToggleGui = I_n("ScreenGui")
ToggleGui.Name = "JHToggleGui"
ToggleGui.ResetOnSpawn = false
ToggleGui.Parent = ParentGui

local ToggleBtn = I_n("TextButton")
ToggleBtn.Size = UDim2.new(0, 44, 0, 44)
ToggleBtn.Position = UDim2.new(0, 16, 0.5, -22)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
ToggleBtn.Text = "JH"
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Active = true
ToggleBtn.Draggable = true
ToggleBtn.Parent = ToggleGui
I_n("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)
local ToggleStroke = I_n("UIStroke", ToggleBtn)
ToggleStroke.Thickness = 1.5
table.insert(Accents, ToggleStroke)

local function SetMenuVisible(v)
	MainFrame.Visible = v
end
ToggleBtn.MouseButton1Click:Connect(function() SetMenuVisible(not MainFrame.Visible) end)
t_i(Conns, UserInputService.InputBegan:Connect(function(inp, gp)
	if not gp and inp.KeyCode == Enum.KeyCode.RightShift then
		SetMenuVisible(not MainFrame.Visible)
	end
end))

-- 탭 바 및 페이지 생성
local TabBar = I_n("Frame")
TabBar.Size = UDim2.new(0, 118, 1, -48)
TabBar.Position = UDim2.new(0, 10, 0, 44)
TabBar.BackgroundTransparency = 1
TabBar.Parent = MainFrame

local TabLayout = I_n("UIListLayout", TabBar)
TabLayout.Padding = UDim.new(0, 6)

local ContentHolder = I_n("Frame")
ContentHolder.Size = UDim2.new(1, -144, 1, -50)
ContentHolder.Position = UDim2.new(0, 134, 0, 44)
ContentHolder.BackgroundTransparency = 1
ContentHolder.Parent = MainFrame

local Pages, TabButtons = {}, {}

local function CreatePage(name)
	local page = I_n("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.ScrollBarThickness = 3
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = ContentHolder

	local layout = I_n("UIListLayout", page)
	layout.Padding = UDim.new(0, 6)
	Pages[name] = page
	return page
end

local function SelectTab(name)
	for k, p in pairs(Pages) do p.Visible = (k == name) end
	for k, b in pairs(TabButtons) do
		b.BackgroundColor3 = (k == name) and Color3.fromRGB(45, 45, 56) or Color3.fromRGB(28, 28, 34)
	end
end

local function AddTab(key)
	local btn = I_n("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(235, 235, 245)
	btn.Text = L(key)
	btn.Parent = TabBar
	I_n("UICorner", btn).CornerRadius = UDim.new(0, 6)
	TabButtons[key] = btn
	table.insert(LangItems, { obj = btn, key = key })
	local page = CreatePage(key)
	btn.MouseButton1Click:Connect(function() SelectTab(key) end)
	return page
end

local function AddToggle(page, key, getter, setter)
	local row = I_n("TextButton")
	row.Size = UDim2.new(1, -4, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	row.Text = ""
	row.Parent = page
	I_n("UICorner", row).CornerRadius = UDim.new(0, 6)

	local lbl = I_n("TextLabel")
	lbl.Size = UDim2.new(1, -64, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.fromRGB(240, 240, 245)
	lbl.Text = L(key)
	lbl.Parent = row
	table.insert(LangItems, { obj = lbl, key = key })

	local badge = I_n("TextLabel")
	badge.Size = UDim2.new(0, 44, 0, 20)
	badge.Position = UDim2.new(1, -52, 0.5, -10)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.TextColor3 = Color3.fromRGB(255, 255, 255)
	badge.Parent = row
	I_n("UICorner", badge).CornerRadius = UDim.new(0, 5)

	local function Refresh()
		local on = getter()
		badge.Text = on and "ON" or "OFF"
		badge.BackgroundColor3 = on and Color3.fromRGB(45, 165, 95) or Color3.fromRGB(70, 70, 82)
	end
	Refresh()

	row.MouseButton1Click:Connect(function()
		setter(not getter())
		Refresh()
	end)
end

local function AddSlider(page, labelText, minV, maxV, step, getter, setter)
	local frame = I_n("Frame")
	frame.Size = UDim2.new(1, -4, 0, 42)
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	frame.Parent = page
	I_n("UICorner", frame).CornerRadius = UDim.new(0, 6)

	local lbl = I_n("TextLabel")
	lbl.Size = UDim2.new(1, -16, 0, 18)
	lbl.Position = UDim2.new(0, 8, 0, 2)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 11
	lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
	lbl.Parent = frame

	local bar = I_n("Frame")
	bar.Size = UDim2.new(1, -20, 0, 6)
	bar.Position = UDim2.new(0, 10, 0, 26)
	bar.BackgroundColor3 = Color3.fromRGB(55, 55, 68)
	bar.Parent = frame
	I_n("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local fill = I_n("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(0, 255, 120)
	fill.Parent = bar
	I_n("UICorner", fill).CornerRadius = UDim.new(1, 0)
	table.insert(Accents, fill)

	local function SetFromX(x)
		local alpha = m_cl((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
		local raw = minV + (maxV - minV) * alpha
		local snapped = m_ro(raw / step) * step
		snapped = m_cl(snapped, minV, maxV)
		setter(snapped)
		fill.Size = UDim2.new(m_cl((snapped - minV) / math.max(0.0001, maxV - minV), 0, 1), 0, 1, 0)
		lbl.Text = s_f("%s: %s", labelText, tostring(snapped))
	end

	local dragging = false
	bar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			SetFromX(inp.Position.X)
		end
	end)
	t_i(Conns, UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end))
	t_i(Conns, UserInputService.InputChanged:Connect(function(inp)
		if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
			SetFromX(inp.Position.X)
		end
	end))

	local initV = getter() or minV
	fill.Size = UDim2.new(m_cl((initV - minV) / math.max(0.0001, maxV - minV), 0, 1), 0, 1, 0)
	lbl.Text = s_f("%s: %s", labelText, tostring(initV))
end

-- 페이지 구성
local pCombat = AddTab("Combat")
local pMove = AddTab("Movement")
local pTP = AddTab("Teleport")
local pVis = AddTab("Visuals")

Set.Combat = Set.Combat or {}
Set.Movement = Set.Movement or {}
Set.Teleport = Set.Teleport or {}
Set.Visuals = Set.Visuals or {}

AddToggle(pCombat, "AutoWeaponSwitch", function() return Set.Movement.AutoWeaponSwitch end, function(v) Set.Movement.AutoWeaponSwitch = v end)
AddSlider(pCombat, "Weapon Slot", 1, 4, 1, function() return Set.Movement.WeaponSlotIndex or 1 end, function(v) Set.Movement.WeaponSlotIndex = v end)

AddToggle(pMove, "AutoPickup", function() return Set.AutoPickup ~= false end, function(v) Set.AutoPickup = v end)
AddSlider(pMove, "Pickup HP %", 0.1, 1.0, 0.05, function() return Set.PickupHpThreshold or 0.7 end, function(v) Set.PickupHpThreshold = v end)
AddToggle(pMove, "AutoRespawn", function() return Set.Movement.AutoRespawn end, function(v) Set.Movement.AutoRespawn = v end)
AddToggle(pMove, "BodySpin", function() return Set.Movement.BodySpin end, function(v) Set.Movement.BodySpin = v end)
AddSlider(pMove, "Spin Speed", 1, 30, 1, function() return Set.Movement.BodySpinSpeed or 10 end, function(v) Set.Movement.BodySpinSpeed = v end)
AddToggle(pMove, "AntiVoid", function() return Set.Movement.AntiVoid end, function(v) Set.Movement.AntiVoid = v end)
AddToggle(pMove, "Noclip", function() return Set.Movement.NoclipEnabled end, function(v) Set.Movement.NoclipEnabled = v end)

AddToggle(pTP, "HemiTP", function() return Set.Teleport.HemiTPEnabled end, function(v) Set.Teleport.HemiTPEnabled = v end)
AddToggle(pTP, "AutoShoot", function() return Set.Teleport.HemiAutoShoot end, function(v) Set.Teleport.HemiAutoShoot = v end)
AddSlider(pTP, "Orbit Speed", 5, 60, 1, function() return Set.Teleport.OrbitSpeed or 25 end, function(v) Set.Teleport.OrbitSpeed = v end)
AddSlider(pTP, "Orbit Radius", 2, 25, 1, function() return Set.Teleport.OrbitRadius or 7 end, function(v) Set.Teleport.OrbitRadius = v end)
AddSlider(pTP, "Orbit Height", -10, 25, 1, function() return Set.Teleport.OrbitHeight or 10 end, function(v) Set.Teleport.OrbitHeight = v end)
AddToggle(pTP, "MultiTP", function() return Set.Teleport.MultiTPEnabled end, function(v) Set.Teleport.MultiTPEnabled = v end)

AddToggle(pVis, "ESP", function() return Set.Visuals.ESPEnabled end, function(v) Set.Visuals.ESPEnabled = v end)
AddToggle(pVis, "ESPInfo", function() return Set.Visuals.ESPInfoEnabled end, function(v) Set.Visuals.ESPInfoEnabled = v end)
AddToggle(pVis, "Crosshair", function() return Set.Visuals.CrosshairEnabled end, function(v) Set.Visuals.CrosshairEnabled = v end)
AddToggle(pVis, "AutoLoad", function() return Set.Visuals.AutoScriptLoad end, function(v) Set.Visuals.AutoScriptLoad = v end)

-- 테마 및 언어 전환 버튼
local themeOrder = { "Green", "Cyan", "Red", "Purple" }
local themeBtn = I_n("TextButton")
themeBtn.Size = UDim2.new(1, -4, 0, 32)
themeBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
themeBtn.Font = Enum.Font.GothamSemibold
themeBtn.TextSize = 12
themeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
themeBtn.Parent = pVis
I_n("UICorner", themeBtn).CornerRadius = UDim.new(0, 6)

local function ApplyTheme()
	local col = Themes[Set.Visuals.ThemeColor] or Themes.Green
	themeBtn.Text = L("Theme") .. ": " .. tostring(Set.Visuals.ThemeColor or "Green")
	for _, item in ipairs(Accents) do
		if item:IsA("UIStroke") then
			item.Color = col
		elseif item:IsA("Frame") then
			item.BackgroundColor3 = col
		end
	end
end

local function ApplyLang()
	TitleLbl.Text = L("Title")
	themeBtn.Text = L("Theme") .. ": " .. tostring(Set.Visuals.ThemeColor or "Green")
	for _, entry in ipairs(LangItems) do
		entry.obj.Text = L(entry.key)
	end
end

themeBtn.MouseButton1Click:Connect(function()
	local idx = 1
	for i, name in ipairs(themeOrder) do
		if name == Set.Visuals.ThemeColor then idx = i break end
	end
	Set.Visuals.ThemeColor = themeOrder[(idx % #themeOrder) + 1]
	ApplyTheme()
end)

local langBtn = I_n("TextButton")
langBtn.Size = UDim2.new(1, -4, 0, 32)
langBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
langBtn.Font = Enum.Font.GothamSemibold
langBtn.TextSize = 12
langBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
langBtn.Text = L("Lang") .. ": " .. tostring(Set.Visuals.Language or "KO")
langBtn.Parent = pVis
I_n("UICorner", langBtn).CornerRadius = UDim.new(0, 6)

langBtn.MouseButton1Click:Connect(function()
	Set.Visuals.Language = (Set.Visuals.Language == "EN") and "KO" or "EN"
	langBtn.Text = L("Lang") .. ": " .. Set.Visuals.Language
	ApplyLang()
end)

ApplyTheme()
ApplyLang()
SelectTab("Combat")

Ctx.UI = {
	ProfileGui = ProfileGui,
	ProfileLabel = ProfileLabel,
	MainGui = MainGui,
	ToggleGui = ToggleGui,
	CrosshairGui = CrosshairGui,
	CrosshairCenter = CrosshairCenter,
	KillGui = KillGui
}
