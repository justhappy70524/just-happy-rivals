local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local m_cl, m_f = math.clamp, math.floor
local t_i, t_f = table.insert, table.find
local I_n = Instance.new

Ctx.Set = Ctx.Set or {}
for k, v in pairs(Ctx.DefaultSet or {}) do
	if type(v) == "table" then
		Ctx.Set[k] = Ctx.Set[k] or {}
		for sK, sV in pairs(v) do
			if Ctx.Set[k][sK] == nil then
				Ctx.Set[k][sK] = (type(sV) == "table") and table.clone(sV) or sV
			end
		end
	elseif Ctx.Set[k] == nil then
		Ctx.Set[k] = v
	end
end
local Set = Ctx.Set
Ctx.Conns = Ctx.Conns or {}
local Conns = Ctx.Conns
Ctx.Token = Ctx.Token or math.random(1, 999999)

local function GenRndNm()
	local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	local out = ""
	local len = math.random(10, 20)
	for i = 1, len do
		local idx = math.random(1, #chars)
		out = out .. string.sub(chars, idx, idx)
	end
	return out
end

local UIParent = nil
if gethui then
	pcall(function() UIParent = gethui() end)
end
if not UIParent then
	local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
	if ok and coreGui then UIParent = coreGui end
end
if not UIParent then
	UIParent = LP:WaitForChild("PlayerGui", 5)
end

if UIParent then
	for _, child in ipairs(UIParent:GetChildren()) do
		if string.find(child.Name, "JH_") or string.find(child.Name, "JustHappy") then
			pcall(function() child:Destroy() end)
		end
	end
end

local ThemeColors = {
	Green = Color3.fromRGB(0, 255, 120),
	Cyan = Color3.fromRGB(0, 255, 255),
	Red = Color3.fromRGB(255, 85, 85),
	Purple = Color3.fromRGB(170, 85, 255)
}
local ThemeElements = { Sliders = {}, Toggles = {} }
local UI_Texts = {}
local pXB, pYB = nil, nil

local function RefreshLanguage()
	local lang = (Set.Visuals and Set.Visuals.Language) or "KO"
	local dict = (Ctx.Lang and Ctx.Lang[lang]) or (Ctx.Lang and Ctx.Lang.KO) or {}
	for _, item in ipairs(UI_Texts) do
		if item.isTab then
			item.object.Text = "   " .. (dict[item.key] or item.key)
		elseif item.isWhitelist then
			item.object.Text = (dict.Whitelist or "Whitelist ") .. item.index
		else
			item.object.Text = dict[item.key] or item.key
		end
	end
end

local function GetPresetSavePath()
	local slot = (Set.Visuals and Set.Visuals.PresetSlot) or "Slot1"
	return "Just_Happy Premium/JustHappy_Premium_" .. tostring(slot) .. ".json"
end

local function SvC()
	if writefile then
		pcall(function()
			if makefolder then pcall(makefolder, "Just_Happy Premium") end
			writefile(GetPresetSavePath(), HttpService:JSONEncode(Set))
		end)
	end
end

local function LdC()
	local path = GetPresetSavePath()
	if isfile and isfile(path) then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(readfile(path))
		end)
		if ok and type(decoded) == "table" then
			for k, v in pairs(decoded) do
				if type(v) == "table" and Set[k] then
					for sK, sV in pairs(v) do
						Set[k][sK] = sV
					end
				else
					Set[k] = v
				end
			end
			Set.Unloaded = false
			if type(Set.Combat.Whitelist) ~= "table" then
				Set.Combat.Whitelist = { "", "", "", "", "", "", "", "", "", "" }
			end
			if not Set.Combat.FireMouseButton then Set.Combat.FireMouseButton = "Left" end
			if not Set.Combat.TargetPriority then Set.Combat.TargetPriority = "Closest" end
			if Set.Combat.BackstabAssist == nil then Set.Combat.BackstabAssist = true end
			if not Set.Combat.HitboxScale then Set.Combat.HitboxScale = 1.0 end
			if not Set.Teleport.FacingMode then Set.Teleport.FacingMode = "None" end
			local w = Ctx.Weapons or {}
			if w.Primary and not t_f(w.Primary, Set.Combat.WeaponSlot1) then Set.Combat.WeaponSlot1 = "Assault Rifle" end
			if w.Secondary and not t_f(w.Secondary, Set.Combat.WeaponSlot2) then Set.Combat.WeaponSlot2 = "Handgun" end
			if w.Melee and not t_f(w.Melee, Set.Combat.WeaponSlot3) then Set.Combat.WeaponSlot3 = "Fists" end
			if w.Utility and not t_f(w.Utility, Set.Combat.WeaponSlot4) then Set.Combat.WeaponSlot4 = "Grenade" end
			if not Set.Visuals.Language then Set.Visuals.Language = "KO" end
			if not Set.Visuals.PresetSlot then Set.Visuals.PresetSlot = "Slot1" end
			if Set.Visuals.ESPTeamEnabled == nil then Set.Visuals.ESPTeamEnabled = true end
			if not Set.Visuals.ESPTeamColor then Set.Visuals.ESPTeamColor = "Blue" end
			if Set.Visuals.ESPEnemyEnabled == nil then Set.Visuals.ESPEnemyEnabled = true end
			if not Set.Visuals.ESPEnemyColor then Set.Visuals.ESPEnemyColor = "Red" end
			if Set.Visuals.ESPLobbyEnabled == nil then Set.Visuals.ESPLobbyEnabled = true end
			if not Set.Visuals.ESPLobbyColor then Set.Visuals.ESPLobbyColor = "Black" end
			if Set.Visuals.ESPShowHP == nil then Set.Visuals.ESPShowHP = false end
			if Set.Visuals.ESPShowDist == nil then Set.Visuals.ESPShowDist = false end
			if not Set.Teleport.MultiTPSpeed then Set.Teleport.MultiTPSpeed = 5 end
			if Set.Teleport.HemiShootDelay == nil then Set.Teleport.HemiShootDelay = 0.5 end
			if Set.Teleport.HemiAutoShoot == nil then Set.Teleport.HemiAutoShoot = true end
			if Set.Teleport.HemiAttackTime == nil then Set.Teleport.HemiAttackTime = 3 end
			if Set.Teleport.HemiVoidTime == nil then Set.Teleport.HemiVoidTime = 2 end
			if Set.Teleport.VoidSpinSpeed == nil then Set.Teleport.VoidSpinSpeed = 7 end
			if Set.Teleport.HemiOffsetDist == nil then Set.Teleport.HemiOffsetDist = 0.5 end
			if Set.Movement.PoseEnabled == nil then Set.Movement.PoseEnabled = false end
			if not Set.Movement.PoseMode then Set.Movement.PoseMode = "Flip" end
			if not Set.Movement.PoseSpeed then Set.Movement.PoseSpeed = 1 end
			if Ctx.UpdateUI then Ctx.UpdateUI() end
			RefreshLanguage()
		end
	end
end

LdC()

local TabButtons = {}
local PrF, PrS = I_n("Frame"), I_n("UIStroke")
local FlB, FlS = I_n("TextButton"), I_n("UIStroke")

local function UpdUIFunc()
	pcall(function()
		local accent = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
		PrS.Color = accent
		FlS.Color = accent
		FlB.TextColor3 = accent
		PrF.Visible = Set.Visuals.ProfileVisible
		for _, btn in pairs(TabButtons) do
			if btn.BackgroundColor3 == Color3.fromRGB(40, 40, 40) then
				btn.TextColor3 = accent
			end
		end
		for _, sliderFill in ipairs(ThemeElements.Sliders) do
			if sliderFill and sliderFill.Parent then
				sliderFill.BackgroundColor3 = accent
			end
		end
		for _, tog in ipairs(ThemeElements.Toggles) do
			if tog.bg and tog.bg.Parent and tog.stateFunc() then
				TweenService:Create(tog.bg, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundColor3 = accent }):Play()
			end
		end
	end)
end

local function MDrag(frame, handle)
	local dragging, dragStart, startPos
	local bC = handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)
	local cC = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local nX, nY = startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y
			frame.Position = UDim2.new(startPos.X.Scale, nX, startPos.Y.Scale, nY)
			if frame == PrF then
				Set.Visuals.ProfileX = nX
				Set.Visuals.ProfileY = nY
				if pXB and pYB and not UserInputService:GetFocusedTextBox() then
					pXB.Text = tostring(nX)
					pYB.Text = tostring(nY)
				end
			end
		end
	end)
	local eC = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	t_i(Conns, bC)
	t_i(Conns, cC)
	t_i(Conns, eC)
end

local PrG = I_n("ScreenGui")
PrG.Name = "JH_PrG_" .. GenRndNm()
PrG.ResetOnSpawn = false
PrG.IgnoreGuiInset = true
PrG.Parent = UIParent

PrF.Name = "JH_PrF_" .. GenRndNm()
PrF.Size = UDim2.new(0, 330, 0, 36)
PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
PrF.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
PrF.BorderSizePixel = 0
PrF.Parent = PrG
I_n("UICorner", PrF).CornerRadius = UDim.new(0, 6)
PrS.Thickness = 1.5
PrS.Parent = PrF

local PrT = I_n("TextLabel")
PrT.Size = UDim2.new(1, -24, 1, 0)
PrT.Position = UDim2.new(0, 12, 0, 0)
PrT.BackgroundTransparency = 1
PrT.TextColor3 = Color3.fromRGB(255, 255, 255)
PrT.TextSize = 14
PrT.Font = Enum.Font.SourceSansBold
PrT.TextXAlignment = Enum.TextXAlignment.Left
PrT.Text = "JH | Just_Happy Premium v1 | Loading..."
PrT.Parent = PrF
MDrag(PrF, PrF)

local MG = I_n("ScreenGui")
MG.Name = "JH_MG_" .. GenRndNm()
MG.ResetOnSpawn = false
MG.IgnoreGuiInset = true
MG.Parent = UIParent

local MF = I_n("Frame")
MF.Name = "JH_MainFrame"
MF.Size = UDim2.new(0, 550, 0, 380)
MF.Position = UDim2.new(0.5, -275, 0.5, -190)
MF.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MF.BorderSizePixel = 0
MF.Visible = false
MF.Parent = MG
I_n("UICorner", MF).CornerRadius = UDim.new(0, 8)

local TB = I_n("Frame")
TB.Size = UDim2.new(1, 0, 0, 40)
TB.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
TB.BorderSizePixel = 0
TB.Parent = MF
I_n("UICorner", TB).CornerRadius = UDim.new(0, 8)

local TL = I_n("TextLabel")
TL.Size = UDim2.new(1, -20, 1, 0)
TL.Position = UDim2.new(0, 15, 0, 0)
TL.BackgroundTransparency = 1
TL.Text = "Just_Happy Premium v1 (Rivals Special)"
TL.TextColor3 = Color3.fromRGB(255, 255, 255)
TL.TextSize = 14
TL.Font = Enum.Font.SourceSansBold
TL.TextXAlignment = Enum.TextXAlignment.Left
TL.Parent = TB

local MFv = false
local function TogM()
	MFv = not MFv
	MF.Visible = MFv
	if MFv then
		MF.Size = UDim2.new(0, 500, 0, 350)
		TweenService:Create(MF, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 550, 0, 380) }):Play()
	end
end

t_i(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.RightShift then
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		TogM()
	end
end))
MDrag(MF, TB)

local TG = I_n("ScreenGui")
TG.Name = "JH_TG_" .. GenRndNm()
TG.ResetOnSpawn = false
TG.IgnoreGuiInset = true
TG.Parent = UIParent

FlB.Size = UDim2.new(0, 45, 0, 45)
FlB.Position = UDim2.new(0, 20, 0, 140)
FlB.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
FlB.Text = "JH"
FlB.Font = Enum.Font.SourceSansBold
FlB.TextSize = 16
FlB.Parent = TG
I_n("UICorner", FlB).CornerRadius = UDim.new(0, 25)
FlS.Thickness = 2
FlS.Parent = FlB
MDrag(FlB, FlB)
t_i(Conns, FlB.Activated:Connect(TogM))

local TC = I_n("Frame")
TC.Size = UDim2.new(0, 130, 1, -40)
TC.Position = UDim2.new(0, 0, 0, 40)
TC.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
TC.BorderSizePixel = 0
TC.Parent = MF

local CC = I_n("Frame")
CC.Size = UDim2.new(1, -130, 1, -40)
CC.Position = UDim2.new(0, 130, 0, 40)
CC.BackgroundTransparency = 1
CC.Parent = MF

local Pnls = {}
local function MkPnl(name)
	local p = I_n("ScrollingFrame")
	p.Size = UDim2.new(1, 0, 1, 0)
	p.Position = UDim2.new(0, 0, 0, 0)
	p.BackgroundTransparency = 1
	p.ScrollBarThickness = 3
	p.Visible = false
	p.Parent = CC
	local l = I_n("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 8)
	l.Parent = p
	local pd = I_n("UIPadding")
	pd.PaddingTop = UDim.new(0, 12)
	pd.PaddingBottom = UDim.new(0, 12)
	pd.PaddingLeft = UDim.new(0, 12)
	pd.PaddingRight = UDim.new(0, 12)
	pd.Parent = p
	l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		p.CanvasSize = UDim2.new(0, 0, 0, l.AbsoluteContentSize.Y + 24)
	end)
	Pnls[name] = p
	return p
end

local cPnl, mPnl, tPnl, vPnl, cfPnl = MkPnl("Combat"), MkPnl("Movement"), MkPnl("Teleport"), MkPnl("Visuals"), MkPnl("Config")

local function SwT(tabName)
	for n, p in pairs(Pnls) do
		p.Visible = (n == tabName)
	end
	local accent = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
	for n, btn in pairs(TabButtons) do
		if n == tabName then
			TweenService:Create(btn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(40, 40, 40), TextColor3 = accent }):Play()
		else
			TweenService:Create(btn, TweenInfo.new(0.2), { BackgroundColor3 = Color3.fromRGB(25, 25, 25), TextColor3 = Color3.fromRGB(160, 160, 160) }):Play()
		end
	end
end

local tCnt = 0
local function AddTB(tabName)
	local b = I_n("TextButton")
	b.Size = UDim2.new(1, 0, 0, 40)
	b.Position = UDim2.new(0, 0, 0, tCnt * 40)
	b.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	b.BorderSizePixel = 0
	b.Text = "   " .. tabName
	b.TextColor3 = Color3.fromRGB(160, 160, 160)
	b.TextSize = 14
	b.Font = Enum.Font.SourceSansBold
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Parent = TC
	t_i(Conns, b.Activated:Connect(function() SwT(tabName) end))
	TabButtons[tabName] = b
	t_i(UI_Texts, { object = b, key = tabName, isTab = true })
	tCnt = tCnt + 1
end

AddTB("Combat")
AddTB("Movement")
AddTB("Teleport")
AddTB("Visuals")
AddTB("Config")
SwT("Combat")

local function MkC(parent, h)
	local c = I_n("Frame")
	c.Size = UDim2.new(1, 0, 0, h)
	c.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	c.Parent = parent
	I_n("UICorner", c).CornerRadius = UDim.new(0, 6)
	return c
end

local function ATg(parent, key, defaultVal, onChanged)
	local f = MkC(parent, 45)
	local l = I_n("TextLabel")
	l.Size = UDim2.new(0.7, 0, 1, 0)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = key
	l.TextColor3 = Color3.fromRGB(220, 220, 220)
	l.TextSize = 14
	l.Font = Enum.Font.SourceSansBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = f

	local tb = I_n("TextButton")
	tb.Size = UDim2.new(0, 50, 0, 26)
	tb.Position = UDim2.new(1, -62, 0.5, -13)
	tb.AutoButtonColor = false
	tb.Text = ""
	tb.Parent = f
	I_n("UICorner", tb).CornerRadius = UDim.new(1, 0)

	local kb = I_n("Frame")
	kb.Size = UDim2.new(0, 20, 0, 20)
	kb.Position = defaultVal and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
	kb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	kb.Parent = tb
	I_n("UICorner", kb).CornerRadius = UDim.new(1, 0)

	local st = defaultVal
	local accent = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
	tb.BackgroundColor3 = st and accent or Color3.fromRGB(45, 45, 45)
	t_i(ThemeElements.Toggles, { bg = tb, stateFunc = function() return st end })
	t_i(UI_Texts, { object = l, key = key })

	t_i(Conns, tb.Activated:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		st = not st
		local tC = st and (ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)) or Color3.fromRGB(45, 45, 45)
		local tP = st and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
		TweenService:Create(tb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = tC }):Play()
		TweenService:Create(kb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = tP }):Play()
		onChanged(st)
	end))
	return tb
end

local function ASlWithInput(parent, key, minV, maxV, defaultV, onChanged, step, allowUnclampedInput)
	step = step or 1
	local f = MkC(parent, 55)
	local l = I_n("TextLabel")
	l.Size = UDim2.new(0.7, 0, 0, 25)
	l.Position = UDim2.new(0, 12, 0, 5)
	l.BackgroundTransparency = 1
	l.Text = key
	l.TextColor3 = Color3.fromRGB(220, 220, 220)
	l.TextSize = 13
	l.Font = Enum.Font.SourceSansBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = f

	local vBox = I_n("TextBox")
	vBox.Size = UDim2.new(0, 80, 0, 24)
	vBox.Position = UDim2.new(1, -92, 0, 5)
	vBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	vBox.Text = tostring(defaultV)
	vBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	vBox.TextSize = 14
	vBox.Font = Enum.Font.SourceSansBold
	vBox.Parent = f
	I_n("UICorner", vBox).CornerRadius = UDim.new(0, 4)

	local sb = I_n("Frame")
	sb.Size = UDim2.new(1, -24, 0, 6)
	sb.Position = UDim2.new(0, 12, 0, 35)
	sb.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	sb.BorderSizePixel = 0
	sb.Parent = f
	I_n("UICorner", sb).CornerRadius = UDim.new(1, 0)

	local sf = I_n("Frame")
	sf.Size = UDim2.new(m_cl((defaultV - minV) / (maxV - minV), 0, 1), 0, 1, 0)
	sf.BackgroundColor3 = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
	sf.BorderSizePixel = 0
	sf.Parent = sb
	I_n("UICorner", sf).CornerRadius = UDim.new(1, 0)

	t_i(ThemeElements.Sliders, sf)
	t_i(UI_Texts, { object = l, key = key })

	local dragging = false
	local function UpdateVal(vl, fromInput)
		if fromInput and allowUnclampedInput then
			local dt = m_cl((vl - minV) / (maxV - minV), 0, 1)
			sf.Size = UDim2.new(dt, 0, 1, 0)
			vBox.Text = tostring(vl)
			onChanged(vl)
			return
		end
		vl = m_cl(vl, minV, maxV)
		vl = m_f(vl / step + 0.5) * step
		if step < 1 then vl = tonumber(string.format("%.1f", vl)) end
		local dt = m_cl((vl - minV) / (maxV - minV), 0, 1)
		sf.Size = UDim2.new(dt, 0, 1, 0)
		vBox.Text = tostring(vl)
		onChanged(vl)
	end

	local function OnSlide(input)
		local dt = m_cl((input.Position.X - sb.AbsolutePosition.X) / sb.AbsoluteSize.X, 0, 1)
		UpdateVal(minV + ((maxV - minV) * dt), false)
	end

	t_i(Conns, sb.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			OnSlide(input)
		end
	end))
	t_i(Conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			OnSlide(input)
		end
	end))
	t_i(Conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	t_i(Conns, vBox.FocusLost:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		local num = tonumber(vBox.Text)
		if num ~= nil then
			UpdateVal(num, true)
		else
			vBox.Text = tostring(defaultV)
		end
	end))
end

local function ATB(parent, key, defaultV, onEdited, isWL, wlIdx)
	local f = MkC(parent, 40)
	local l = I_n("TextLabel")
	l.Size = UDim2.new(0, 250, 1, 0)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = isWL and ("Whitelist " .. wlIdx) or key
	l.TextColor3 = Color3.fromRGB(220, 220, 220)
	l.TextSize = 14
	l.Font = Enum.Font.SourceSansBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = f

	local bx = I_n("TextBox")
	bx.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	bx.Text = tostring(defaultV)
	bx.TextColor3 = Color3.fromRGB(255, 255, 255)
	bx.TextSize = 12
	bx.Font = Enum.Font.SourceSans
	bx.Parent = f
	I_n("UICorner", bx).CornerRadius = UDim.new(0, 4)

	if isWL then
		bx.Size = UDim2.new(0, 90, 0, 24)
		bx.Position = UDim2.new(1, -117, 0.5, -12)
		local btnL = I_n("TextButton")
		btnL.Size = UDim2.new(0, 20, 0, 24)
		btnL.Position = UDim2.new(1, -142, 0.5, -12)
		btnL.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		btnL.Text = "<"
		btnL.TextColor3 = Color3.fromRGB(255, 255, 255)
		btnL.Font = Enum.Font.SourceSansBold
		btnL.TextSize = 14
		btnL.Parent = f
		I_n("UICorner", btnL).CornerRadius = UDim.new(0, 4)

		local btnR = I_n("TextButton")
		btnR.Size = UDim2.new(0, 20, 0, 24)
		btnR.Position = UDim2.new(1, -22, 0.5, -12)
		btnR.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		btnR.Text = ">"
		btnR.TextColor3 = Color3.fromRGB(255, 255, 255)
		btnR.Font = Enum.Font.SourceSansBold
		btnR.TextSize = 14
		btnR.Parent = f
		I_n("UICorner", btnR).CornerRadius = UDim.new(0, 4)

		local function cyclePlayer(dir)
			local plrs = Players:GetPlayers()
			local names = { "" }
			for i = 1, #plrs do
				if plrs[i] ~= LP then t_i(names, plrs[i].Name) end
			end
			local curIdx = t_f(names, bx.Text) or 1
			local nextIdx = curIdx + dir
			if nextIdx > #names then nextIdx = 1 end
			if nextIdx < 1 then nextIdx = #names end
			bx.Text = names[nextIdx]
			onEdited(bx.Text)
		end

		t_i(Conns, btnL.Activated:Connect(function() cyclePlayer(-1) end))
		t_i(Conns, btnR.Activated:Connect(function() cyclePlayer(1) end))
	else
		bx.Size = UDim2.new(0, 130, 0, 24)
		bx.Position = UDim2.new(1, -142, 0.5, -12)
	end

	t_i(UI_Texts, { object = l, key = key, isWhitelist = isWL, index = wlIdx })
	t_i(Conns, bx.FocusLost:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		onEdited(bx.Text)
	end))
	return bx
end

local function ATBTarget(parent, key, defaultV, onEdited)
	local f = MkC(parent, 40)
	local l = I_n("TextLabel")
	l.Size = UDim2.new(0, 220, 1, 0)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = key
	l.TextColor3 = Color3.fromRGB(220, 220, 220)
	l.TextSize = 14
	l.Font = Enum.Font.SourceSansBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = f

	local bx = I_n("TextBox")
	bx.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	bx.Text = tostring(defaultV)
	bx.TextColor3 = Color3.fromRGB(255, 255, 255)
	bx.TextSize = 12
	bx.Font = Enum.Font.SourceSans
	bx.Size = UDim2.new(0, 90, 0, 24)
	bx.Position = UDim2.new(1, -117, 0.5, -12)
	bx.Parent = f
	I_n("UICorner", bx).CornerRadius = UDim.new(0, 4)

	local btnL = I_n("TextButton")
	btnL.Size = UDim2.new(0, 20, 0, 24)
	btnL.Position = UDim2.new(1, -142, 0.5, -12)
	btnL.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	btnL.Text = "<"
	btnL.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnL.Font = Enum.Font.SourceSansBold
	btnL.TextSize = 14
	btnL.Parent = f
	I_n("UICorner", btnL).CornerRadius = UDim.new(0, 4)

	local btnR = I_n("TextButton")
	btnR.Size = UDim2.new(0, 20, 0, 24)
	btnR.Position = UDim2.new(1, -22, 0.5, -12)
	btnR.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	btnR.Text = ">"
	btnR.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnR.Font = Enum.Font.SourceSansBold
	btnR.TextSize = 14
	btnR.Parent = f
	I_n("UICorner", btnR).CornerRadius = UDim.new(0, 4)

	local function cyclePlayer(dir)
		local plrs = Players:GetPlayers()
		local names = { "" }
		for i = 1, #plrs do
			if plrs[i] ~= LP then t_i(names, plrs[i].Name) end
		end
		local curIdx = t_f(names, bx.Text) or 1
		local nextIdx = curIdx + dir
		if nextIdx > #names then nextIdx = 1 end
		if nextIdx < 1 then nextIdx = #names end
		bx.Text = names[nextIdx]
		onEdited(bx.Text)
	end

	t_i(Conns, btnL.Activated:Connect(function() cyclePlayer(-1) end))
	t_i(Conns, btnR.Activated:Connect(function() cyclePlayer(1) end))
	t_i(UI_Texts, { object = l, key = key })
	t_i(Conns, bx.FocusLost:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		onEdited(bx.Text)
	end))
	return bx
end

local function AAB(parent, key, onClick)
	local f = MkC(parent, 40)
	local b = I_n("TextButton")
	b.Size = UDim2.new(1, -24, 1, -12)
	b.Position = UDim2.new(0, 12, 0.5, -14)
	b.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	b.Text = key
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 13
	b.Parent = f
	I_n("UICorner", b).CornerRadius = UDim.new(0, 4)
	t_i(UI_Texts, { object = b, key = key })
	t_i(Conns, b.Activated:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		TweenService:Create(b, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { BackgroundColor3 = Color3.fromRGB(80, 80, 80) }):Play()
		onClick()
	end))
	return b
end

local function ACB(parent, key, options, defaultVal, onChanged)
	local f = MkC(parent, 40)
	local l = I_n("TextLabel")
	l.Size = UDim2.new(0.55, 0, 1, 0)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = key
	l.TextColor3 = Color3.fromRGB(220, 220, 220)
	l.TextSize = 13
	l.Font = Enum.Font.SourceSansBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = f

	local b = I_n("TextButton")
	b.Size = UDim2.new(0, 110, 0, 24)
	b.Position = UDim2.new(1, -122, 0.5, -12)
	b.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	b.Text = tostring(defaultVal)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 12
	b.Parent = f
	I_n("UICorner", b).CornerRadius = UDim.new(0, 4)

	t_i(UI_Texts, { object = l, key = key })
	local cI = t_f(options, defaultVal) or 1
	b.Text = options[cI] or tostring(defaultVal)

	t_i(Conns, b.Activated:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		cI = cI + 1
		if cI > #options then cI = 1 end
		b.Text = options[cI]
		onChanged(options[cI])
	end))
	return b
end

local Wep = Ctx.Weapons or {}
local EspCols = Ctx.ESPColorOptions or { "Red", "Green", "Blue", "Yellow", "Cyan", "Purple", "White", "Black" }

-- Combat
ACB(cPnl, "FireButton", { "Left", "Right" }, Set.Combat.FireMouseButton, function(v) Set.Combat.FireMouseButton = v end)
ACB(cPnl, "TargetPriority", { "Closest", "LowestHP" }, Set.Combat.TargetPriority, function(v) Set.Combat.TargetPriority = v end)
ATg(cPnl, "BackstabAssist", Set.Combat.BackstabAssist, function(v) Set.Combat.BackstabAssist = v end)
ASlWithInput(cPnl, "HitboxExpand", 1, 5, Set.Combat.HitboxScale, function(v) Set.Combat.HitboxScale = v end, 0.1, true)
ACB(cPnl, "TargetPart", { "Head", "HumanoidRootPart" }, Set.Combat.TargetPart, function(v) Set.Combat.TargetPart = v end)
for i = 1, 10 do
	ATB(cPnl, "Whitelist", Set.Combat.Whitelist[i] or "", function(v) Set.Combat.Whitelist[i] = v end, true, i)
end
ATg(cPnl, "AutoPick", Set.Combat.AutoPickWeapons, function(v)
	Set.Combat.AutoPickWeapons = v
	if v and Ctx.PickWeapons then Ctx.PickWeapons() end
end)
ACB(cPnl, "Slot1", Wep.Primary or { "Assault Rifle", "None" }, Set.Combat.WeaponSlot1, function(v) Set.Combat.WeaponSlot1 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot2", Wep.Secondary or { "Handgun", "None" }, Set.Combat.WeaponSlot2, function(v) Set.Combat.WeaponSlot2 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot3", Wep.Melee or { "Fists", "None" }, Set.Combat.WeaponSlot3, function(v) Set.Combat.WeaponSlot3 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot4", Wep.Utility or { "Grenade", "None" }, Set.Combat.WeaponSlot4, function(v) Set.Combat.WeaponSlot4 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)

-- Movement
ATg(mPnl, "Noclip", Set.Movement.NoclipEnabled, function(v) Set.Movement.NoclipEnabled = v end)
ATg(mPnl, "AutoRespawn", Set.Movement.AutoRespawn, function(v) Set.Movement.AutoRespawn = v end)
ATg(mPnl, "AutoWeaponSwitch", Set.Movement.AutoWeaponSwitch, function(v) Set.Movement.AutoWeaponSwitch = v end)
ACB(mPnl, "WeaponSwitchSlot", { "1", "2", "3", "4" }, Set.Movement.WeaponSlotIndex, function(v) Set.Movement.WeaponSlotIndex = v end)
ATg(mPnl, "PoseEnabled", Set.Movement.PoseEnabled, function(v) Set.Movement.PoseEnabled = v end)
ACB(mPnl, "PoseMode", { "Flip", "LieUp", "SpinY" }, Set.Movement.PoseMode, function(v) Set.Movement.PoseMode = v end)
ASlWithInput(mPnl, "PoseSpeed", 0.1, 10, Set.Movement.PoseSpeed, function(v) Set.Movement.PoseSpeed = v end, 0.1)
ATg(mPnl, "AutoJoin", Set.Matchmaking.AutoJoin, function(v)
	Set.Matchmaking.AutoJoin = v
	if v and Ctx.JoinMatch then task.spawn(Ctx.JoinMatch) end
end)
ACB(mPnl, "MatchMode", { "1v1", "2v2", "3v3", "4v4", "5v5", "경쟁 1v1", "경쟁 2v2", "경쟁 3v3" }, Set.Matchmaking.Mode, function(v) Set.Matchmaking.Mode = v end)

-- Teleport
ATB(tPnl, "TargetName", Set.Teleport.TargetPlayerName, function(v) Set.Teleport.TargetPlayerName = v end)
AAB(tPnl, "ImmediateTP", function() if Ctx.ImmediateTP then Ctx.ImmediateTP() end end)
ATg(tPnl, "LoopTP", Set.Teleport.LoopTPTo, function(v) Set.Teleport.LoopTPTo = v end)
ACB(tPnl, "FacingMode", { "None", "LookAt", "MatchDir" }, Set.Teleport.FacingMode, function(v) Set.Teleport.FacingMode = v end)
ATg(tPnl, "Orbit", Set.Teleport.OrbitTP, function(v) Set.Teleport.OrbitTP = v end)
ASlWithInput(tPnl, "OrbitRad", 1, 30, Set.Teleport.OrbitRadius, function(v) Set.Teleport.OrbitRadius = v end, 1)
ASlWithInput(tPnl, "OrbitH", -20, 50, Set.Teleport.OrbitHeight, function(v) Set.Teleport.OrbitHeight = v end, 1)
ASlWithInput(tPnl, "OrbitSp", 1, 100, Set.Teleport.OrbitSpeed, function(v) Set.Teleport.OrbitSpeed = v end, 1)
ATg(tPnl, "AutoEnemy", Set.Teleport.AutoEnemyTP, function(v) Set.Teleport.AutoEnemyTP = v end)
ATB(tPnl, "OffsetX", Set.Teleport.XOffset, function(v) Set.Teleport.XOffset = tonumber(v) or 0 end)
ATB(tPnl, "OffsetY", Set.Teleport.YOffset, function(v) Set.Teleport.YOffset = tonumber(v) or 0 end)
ATB(tPnl, "OffsetZ", Set.Teleport.ZOffset, function(v) Set.Teleport.ZOffset = tonumber(v) or 3 end)
ATg(tPnl, "HemiTP", Set.Teleport.HemiTPEnabled, function(v) Set.Teleport.HemiTPEnabled = v end)
ATBTarget(tPnl, "HemiTarget", Set.Teleport.HemiTargetName, function(v) Set.Teleport.HemiTargetName = v end)
ASlWithInput(tPnl, "HemiOffset", -10, 10, Set.Teleport.HemiOffsetDist, function(v) Set.Teleport.HemiOffsetDist = v end, 0.1)
ASlWithInput(tPnl, "HemiDelay", 0, 5, Set.Teleport.HemiShootDelay, function(v) Set.Teleport.HemiShootDelay = v end, 0.1)
ATg(tPnl, "AutoShoot", Set.Teleport.HemiAutoShoot, function(v) Set.Teleport.HemiAutoShoot = v end)
ASlWithInput(tPnl, "AttackTime", 0, 10, Set.Teleport.HemiAttackTime, function(v) Set.Teleport.HemiAttackTime = v end, 0.1, true)
ASlWithInput(tPnl, "VoidTime", 0, 10, Set.Teleport.HemiVoidTime, function(v) Set.Teleport.HemiVoidTime = v end, 0.1, true)
ASlWithInput(tPnl, "VoidSpeed", 0, 10000, Set.Teleport.VoidSpinSpeed, function(v) Set.Teleport.VoidSpinSpeed = v end, 1, true)
ASlWithInput(tPnl, "HemiRad", 0, 10000, Set.Teleport.HemiRadius, function(v) Set.Teleport.HemiRadius = v end, 10, true)
ASlWithInput(tPnl, "HemiCenter", 0, 10000, Set.Teleport.HemiCenterY, function(v) Set.Teleport.HemiCenterY = v end, 10, true)
ATg(tPnl, "MultiTP", Set.Teleport.MultiTPEnabled, function(v) Set.Teleport.MultiTPEnabled = v end)
ASlWithInput(tPnl, "MultiTPSpeed", 1, 10, Set.Teleport.MultiTPSpeed, function(v) Set.Teleport.MultiTPSpeed = v end, 1)

-- Visuals
ATg(vPnl, "ESP", Set.Visuals.ESPEnabled, function(v) Set.Visuals.ESPEnabled = v end)
ATg(vPnl, "ESPTeam", Set.Visuals.ESPTeamEnabled, function(v) Set.Visuals.ESPTeamEnabled = v end)
ACB(vPnl, "ESPTeamColor", EspCols, Set.Visuals.ESPTeamColor, function(v) Set.Visuals.ESPTeamColor = v end)
ATg(vPnl, "ESPEnemy", Set.Visuals.ESPEnemyEnabled, function(v) Set.Visuals.ESPEnemyEnabled = v end)
ACB(vPnl, "ESPEnemyColor", EspCols, Set.Visuals.ESPEnemyColor, function(v) Set.Visuals.ESPEnemyColor = v end)
ATg(vPnl, "ESPLobby", Set.Visuals.ESPLobbyEnabled, function(v) Set.Visuals.ESPLobbyEnabled = v end)
ACB(vPnl, "ESPLobbyColor", EspCols, Set.Visuals.ESPLobbyColor, function(v) Set.Visuals.ESPLobbyColor = v end)
ATg(vPnl, "ESPShowHP", Set.Visuals.ESPShowHP, function(v) Set.Visuals.ESPShowHP = v end)
ATg(vPnl, "ESPShowDist", Set.Visuals.ESPShowDist, function(v) Set.Visuals.ESPShowDist = v end)
ATg(vPnl, "Crosshair", Set.Visuals.CrosshairEnabled, function(v) Set.Visuals.CrosshairEnabled = v end)
ASlWithInput(vPnl, "CrosshairSp", 1, 20, Set.Visuals.CrosshairSpeed, function(v) Set.Visuals.CrosshairSpeed = v end, 1)

-- Config
ACB(cfPnl, "PresetSlot", { "Slot1", "Slot2", "Slot3" }, Set.Visuals.PresetSlot, function(v) Set.Visuals.PresetSlot = v end)

local cBF = I_n("Frame")
cBF.Size = UDim2.new(1, 0, 0, 40)
cBF.BackgroundTransparency = 1
cBF.Parent = cfPnl

local sB = I_n("TextButton")
sB.Size = UDim2.new(0.48, 0, 1, 0)
sB.Position = UDim2.new(0, 0, 0, 0)
sB.BackgroundColor3 = Color3.fromRGB(35, 90, 45)
sB.Text = "Save Current Settings"
sB.TextColor3 = Color3.fromRGB(255, 255, 255)
sB.Font = Enum.Font.SourceSansBold
sB.TextSize = 13
sB.Parent = cBF
t_i(UI_Texts, { object = sB, key = "SaveSet" })
t_i(Conns, sB.Activated:Connect(SvC))

local lB = I_n("TextButton")
lB.Size = UDim2.new(0.48, 0, 1, 0)
lB.Position = UDim2.new(0.52, 0, 0, 0)
lB.BackgroundColor3 = Color3.fromRGB(35, 45, 90)
lB.Text = "Load Saved Settings"
lB.TextColor3 = Color3.fromRGB(255, 255, 255)
lB.Font = Enum.Font.SourceSansBold
lB.TextSize = 13
lB.Parent = cBF
t_i(UI_Texts, { object = lB, key = "LoadSet" })
t_i(Conns, lB.Activated:Connect(function()
	LdC()
	UpdUIFunc()
	if Ctx.QueueTeleport then Ctx.QueueTeleport() end
	RefreshLanguage()
end))

ACB(cfPnl, "LangOpt", { "KO", "EN" }, Set.Visuals.Language, function(v) Set.Visuals.Language = v RefreshLanguage() end)
ATg(cfPnl, "ProfileVis", Set.Visuals.ProfileVisible, function(v) Set.Visuals.ProfileVisible = v UpdUIFunc() end)
pXB = ATB(cfPnl, "ProfileX", Set.Visuals.ProfileX, function(v)
	Set.Visuals.ProfileX = tonumber(v) or 15
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end)
pYB = ATB(cfPnl, "ProfileY", Set.Visuals.ProfileY, function(v)
	Set.Visuals.ProfileY = tonumber(v) or 45
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end)
ACB(cfPnl, "ThemeColor", { "Green", "Cyan", "Red", "Purple" }, Set.Visuals.ThemeColor, function(v) Set.Visuals.ThemeColor = v UpdUIFunc() end)
ATg(cfPnl, "AutoLoad", Set.Visuals.AutoScriptLoad, function(v)
	Set.Visuals.AutoScriptLoad = v
	if v and Ctx.QueueTeleport then Ctx.QueueTeleport() end
end)
AAB(cfPnl, "Unload", function()
	if Ctx.Unload then Ctx.Unload() end
end)

local CG = I_n("ScreenGui")
CG.Name = "JH_CG_" .. GenRndNm()
CG.ResetOnSpawn = false
CG.IgnoreGuiInset = true
CG.Parent = UIParent

local CCn = I_n("Frame")
CCn.Size = UDim2.new(0, 40, 0, 40)
CCn.Position = UDim2.new(0.5, 0, 0.5, 0)
CCn.AnchorPoint = Vector2.new(0.5, 0.5)
CCn.BackgroundTransparency = 1
CCn.Visible = false
CCn.Parent = CG

local function cCL(s, p)
	local l = I_n("Frame")
	l.Size = s
	l.Position = p
	l.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
	l.BorderSizePixel = 0
	l.Parent = CCn
end
cCL(UDim2.new(0, 2, 0, 12), UDim2.new(0.5, -1, 0, 0))
cCL(UDim2.new(0, 2, 0, 12), UDim2.new(0.5, -1, 1, -12))
cCL(UDim2.new(0, 12, 0, 2), UDim2.new(0, 0, 0.5, -1))
cCL(UDim2.new(0, 12, 0, 2), UDim2.new(1, -12, 0.5, -1))

local KG = I_n("ScreenGui")
KG.Name = "JH_KG_" .. GenRndNm()
KG.ResetOnSpawn = false
KG.IgnoreGuiInset = true
KG.Parent = UIParent

local KL = I_n("UIListLayout")
KL.HorizontalAlignment = Enum.HorizontalAlignment.Right
KL.VerticalAlignment = Enum.VerticalAlignment.Top
KL.SortOrder = Enum.SortOrder.LayoutOrder
KL.Padding = UDim.new(0, 8)
KL.Parent = KG

local KP = I_n("UIPadding")
KP.PaddingTop = UDim.new(0, 25)
KP.PaddingRight = UDim.new(0, 25)
KP.Parent = KG

Ctx.UI = {
	ProfileGui = PrG,
	ProfileLabel = PrT,
	MainGui = MG,
	ToggleGui = TG,
	CrosshairGui = CG,
	CrosshairCenter = CCn,
	KillGui = KG,
	UpdateTheme = UpdUIFunc,
	RefreshLanguage = RefreshLanguage,
	SaveConfig = SvC,
	LoadConfig = LdC
}
Ctx.UpdateUI = UpdUIFunc

UpdUIFunc()
RefreshLanguage()
