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
local UI_SyncCallbacks = {}
local pXB, pYB = nil, nil

local PRESET_DIR = "Just_Happy Premium/Presets"
local GLOBAL_AUTO_PATH = "Just_Happy Premium/GlobalAutoLoad.json"

local selectedPresetName = ""
local presetListScroll = nil
local presetStatusLabel = nil
local activePresetLabel = nil
local presetNameBox = nil
local RefreshPresetListUI = nil
local isRefreshingList = false

local function SetPresetStatus(msg, isError)
	if presetStatusLabel and presetStatusLabel.Parent then
		presetStatusLabel.Text = tostring(msg or "")
		presetStatusLabel.TextColor3 = isError and Color3.fromRGB(255, 105, 105) or Color3.fromRGB(165, 235, 185)
	end
	if Ctx.SetBottomStatus then
		pcall(Ctx.SetBottomStatus, tostring(msg or ""), isError and Color3.fromRGB(255, 110, 110) or Color3.fromRGB(150, 240, 180))
	end
end

local function UpdateActivePresetBadge()
	if not (activePresetLabel and activePresetLabel.Parent) then return end
	local cur = ""
	if Set and Set.Visuals and type(Set.Visuals.ActivePresetName) == "string" then
		cur = Set.Visuals.ActivePresetName
	end
	local sel = (type(selectedPresetName) == "string") and selectedPresetName or ""
	if cur ~= "" then
		activePresetLabel.Text = "적용 중: " .. cur .. (sel ~= "" and ("  |  선택: " .. sel) or "")
	else
		activePresetLabel.Text = "적용 중: 없음" .. (sel ~= "" and ("  |  선택: " .. sel) or "")
	end
end

local function SanitizePresetName(raw)
	local s = tostring(raw or "")
	s = string.gsub(s, "^%s*(.-)%s*$", "%1")
	s = string.gsub(s, '[\\/:*?"<>|]', "")
	s = string.gsub(s, "%.json$", "")
	s = string.gsub(s, "^%s*(.-)%s*$", "%1")
	return s
end

local function GetPresetFilePath(presetName)
	local clean = SanitizePresetName(presetName)
	if clean == "" then return nil end
	return PRESET_DIR .. "/" .. clean .. ".json"
end

local function SafeIsFile(path)
	if not (isfile and type(path) == "string" and path ~= "") then
		return false
	end
	local ok, res = pcall(isfile, path)
	return ok and (res == true)
end

local function EnsurePresetDirs()
	if not makefolder then
		return false, "파일 폴더 생성 API(makefolder) 미지원"
	end
	pcall(makefolder, "Just_Happy Premium")
	pcall(makefolder, PRESET_DIR)
	if isfolder then
		local ok1, ex1 = pcall(isfolder, PRESET_DIR)
		if ok1 and not ex1 then
			local ok2 = pcall(makefolder, PRESET_DIR)
			if not ok2 then
				return false, "프리셋 폴더 생성 실패"
			end
		end
	end
	return true, nil
end

local function SaveGlobalAutoState(enabled, presetName)
	if not writefile then
		return false, "writefile 미지원으로 전체 자동 불러오기 저장 실패"
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		return false, dirErr
	end
	local payload = {
		Enabled = (enabled == true),
		PresetName = SanitizePresetName(presetName or "")
	}
	local okEnc, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not okEnc or type(encoded) ~= "string" then
		return false, "자동 불러오기 데이터 인코딩 실패"
	end
	local okW, errW = pcall(writefile, GLOBAL_AUTO_PATH, encoded)
	if not okW then
		return false, "자동 불러오기 파일 쓰기 실패: " .. tostring(errW)
	end
	return true, nil
end

local function LoadGlobalAutoState()
	if not (isfile and readfile) then
		return false, nil
	end
	if not SafeIsFile(GLOBAL_AUTO_PATH) then
		return false, nil
	end
	local okRead, raw = pcall(readfile, GLOBAL_AUTO_PATH)
	if not okRead or type(raw) ~= "string" or raw == "" then
		return false, nil
	end
	local okDec, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if okDec and type(decoded) == "table" then
		return true, decoded
	end
	return false, nil
end

local function ListSavedPresets()
	local names = {}
	local seen = {}
	if not listfiles then
		return names
	end
	local okList, files = pcall(listfiles, PRESET_DIR)
	if not okList or type(files) ~= "table" then
		return names
	end
	for _, fullPath in ipairs(files) do
		local str = tostring(fullPath or "")
		if str ~= "" then
			local isDir = false
			if isfolder then
				local okDir, dRes = pcall(isfolder, str)
				if okDir and dRes == true then isDir = true end
			end
			if not isDir then
				local baseName = string.match(str, "([^/\\]+)$") or str
				if string.sub(string.lower(baseName), -5) == ".json" then
					local pName = SanitizePresetName(string.sub(baseName, 1, -6))
					local key = string.lower(pName)
					if pName ~= "" and not seen[key] then
						seen[key] = true
						t_i(names, pName)
					end
				end
			end
		end
	end
	table.sort(names, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return names
end

local function RefreshLanguage()
	local lang = (Set.Visuals and Set.Visuals.Language) or "KO"
	local dict = (Ctx.Lang and Ctx.Lang[lang]) or (Ctx.Lang and Ctx.Lang.KO) or {}
	for _, item in ipairs(UI_Texts) do
		if item.object and item.object.Parent then
			if item.isTab then
				item.object.Text = "   " .. (dict[item.key] or item.key)
			elseif item.isWhitelist then
				item.object.Text = (dict.Whitelist or "Whitelist ") .. item.index
			else
				item.object.Text = dict[item.key] or item.key
			end
		end
	end
end

local function SyncAllUIControls()
	for _, cb in ipairs(UI_SyncCallbacks) do
		if type(cb) == "function" then
			pcall(cb)
		end
	end
	if pXB and pYB and Set.Visuals then
		pXB.Text = tostring(Set.Visuals.ProfileX or 15)
		pYB.Text = tostring(Set.Visuals.ProfileY or 45)
	end
	UpdateActivePresetBadge()
	RefreshLanguage()
	if Ctx.UpdateUI then
		pcall(Ctx.UpdateUI)
	end
end

local function NormalizeAndApplyDecodedSet(decoded, presetName)
	if type(decoded) ~= "table" then
		return false, "설정 파일 형식이 올바르지 않음"
	end

	local def = Ctx.DefaultSet or {}
	for k, v in pairs(def) do
		if type(v) == "table" then
			Set[k] = Set[k] or {}
			local srcSub = (type(decoded[k]) == "table") and decoded[k] or {}
			for sK, sV in pairs(v) do
				if srcSub[sK] ~= nil then
					Set[k][sK] = (type(sV) == "table" and type(srcSub[sK]) == "table") and table.clone(srcSub[sK]) or srcSub[sK]
				else
					Set[k][sK] = (type(sV) == "table") and table.clone(sV) or sV
				end
			end
		elseif decoded[k] ~= nil then
			Set[k] = decoded[k]
		else
			Set[k] = v
		end
	end

	Set.Unloaded = false
	Set.Pickup = Set.Pickup or {}
	if Set.Pickup.AutoHealPickup == nil then Set.Pickup.AutoHealPickup = (Set.AutoPickup ~= false) end
	if Set.Pickup.AutoAmmoPickup == nil then Set.Pickup.AutoAmmoPickup = (Set.AutoPickup ~= false) end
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

	local hasAuto, autoData = LoadGlobalAutoState()
	if hasAuto and type(autoData) == "table" then
		Set.Visuals.AutoScriptLoad = (autoData.Enabled == true)
	elseif Set.Visuals.AutoScriptLoad == nil then
		Set.Visuals.AutoScriptLoad = true
	end

	if presetName and presetName ~= "" then
		Set.Visuals.ActivePresetName = presetName
		selectedPresetName = presetName
		if Set.Visuals.AutoScriptLoad == true then
			SaveGlobalAutoState(true, presetName)
		end
	end

	return true, nil
end

local function WritePresetData(presetName)
	if not writefile then
		return false, "파일 쓰기(writefile) 미지원"
	end
	local clean = SanitizePresetName(presetName)
	if clean == "" then
		return false, "유효한 프리셋 이름을 입력해 주세요"
	end
	local path = GetPresetFilePath(clean)
	if not path then
		return false, "프리셋 파일 경로 생성 실패"
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		return false, dirErr
	end

	local okEnc, encoded = pcall(function()
		return HttpService:JSONEncode(Set)
	end)
	if not okEnc or type(encoded) ~= "string" or encoded == "" then
		return false, "설정 JSON 직렬화 실패"
	end

	local okW, errW = pcall(writefile, path, encoded)
	if not okW then
		return false, "파일 저장 실패: " .. tostring(errW)
	end
	return true, clean
end

local function CreateNewPreset(rawName)
	local clean = SanitizePresetName(rawName)
	if clean == "" then
		SetPresetStatus("실패: 프리셋 이름이 비어 있습니다", true)
		return false
	end
	local path = GetPresetFilePath(clean)
	if not path then
		SetPresetStatus("실패: 잘못된 프리셋 이름입니다", true)
		return false
	end
	local lowerClean = string.lower(clean)
	for _, existingName in ipairs(ListSavedPresets()) do
		if string.lower(existingName) == lowerClean then
			SetPresetStatus("실패: 이미 같은 이름('" .. clean .. "')의 프리셋이 있습니다 (동명이인 생성 불가)", true)
			return false
		end
	end
	if SafeIsFile(path) then
		SetPresetStatus("실패: 이미 같은 이름('" .. clean .. "')의 프리셋이 있습니다 (동명이인 생성 불가)", true)
		return false
	end

	local okSave, resOrErr = WritePresetData(clean)
	if not okSave then
		SetPresetStatus("실패: " .. tostring(resOrErr), true)
		return false
	end

	Set.Visuals.ActivePresetName = clean
	selectedPresetName = clean
	if Set.Visuals.AutoScriptLoad == true then
		SaveGlobalAutoState(true, clean)
	end
	if presetNameBox then
		presetNameBox.Text = ""
	end
	if RefreshPresetListUI then
		RefreshPresetListUI()
	end
	UpdateActivePresetBadge()
	SetPresetStatus("생성 완료: '" .. clean .. "'", false)
	return true
end

local function SvC()
	local targetName = SanitizePresetName(selectedPresetName)
	if targetName == "" then
		targetName = SanitizePresetName(Set.Visuals and Set.Visuals.ActivePresetName)
	end
	if targetName == "" then
		SetPresetStatus("실패: 수정 저장할 프리셋을 먼저 선택해 주세요", true)
		return false
	end

	local okSave, resOrErr = WritePresetData(targetName)
	if not okSave then
		SetPresetStatus("실패: " .. tostring(resOrErr), true)
		return false
	end

	Set.Visuals.ActivePresetName = targetName
	selectedPresetName = targetName
	if Set.Visuals.AutoScriptLoad == true then
		SaveGlobalAutoState(true, targetName)
	end
	if RefreshPresetListUI then
		RefreshPresetListUI()
	end
	UpdateActivePresetBadge()
	SetPresetStatus("수정 저장 완료: '" .. targetName .. "'", false)
	return true
end

local function LoadPresetByName(targetName, silentInitial)
	local clean = SanitizePresetName(targetName)
	if clean == "" then
		if not silentInitial then
			SetPresetStatus("실패: 불러올 프리셋이 선택되지 않았습니다", true)
		end
		return false
	end

	local path = GetPresetFilePath(clean)
	if not path or not readfile then
		if not silentInitial then
			SetPresetStatus("실패: 파일 읽기 API(readfile) 미지원", true)
		end
		return false
	end

	local okRead, raw = pcall(readfile, path)
	if not okRead or type(raw) ~= "string" or raw == "" then
		if not silentInitial then
			SetPresetStatus("실패: '" .. clean .. "' 파일을 찾을 수 없거나 읽을 수 없습니다", true)
		end
		return false
	end

	local okDec, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not okDec or type(decoded) ~= "table" then
		if not silentInitial then
			SetPresetStatus("실패: '" .. clean .. "' JSON 파싱 실패(손상된 파일)", true)
		end
		return false
	end

	local okApply, applyErr = NormalizeAndApplyDecodedSet(decoded, clean)
	if not okApply then
		if not silentInitial then
			SetPresetStatus("실패: " .. tostring(applyErr), true)
		end
		return false
	end

	SyncAllUIControls()
	if RefreshPresetListUI then
		RefreshPresetListUI()
	end
	if not silentInitial then
		SetPresetStatus("불러오기 완료: '" .. clean .. "'", false)
	end
	return true
end

local function LdC()
	local target = SanitizePresetName(selectedPresetName)
	if target == "" then
		target = SanitizePresetName(Set.Visuals and Set.Visuals.ActivePresetName)
	end
	return LoadPresetByName(target, false)
end

local function DeleteSelectedPreset()
	local clean = SanitizePresetName(selectedPresetName)
	if clean == "" then
		SetPresetStatus("실패: 삭제할 프리셋을 목록에서 선택해 주세요", true)
		return false
	end
	local path = GetPresetFilePath(clean)
	if not path or not delfile then
		SetPresetStatus("실패: 파일 삭제 API(delfile) 미지원", true)
		return false
	end

	if isfile then
		local okEx, exists = pcall(isfile, path)
		if okEx and exists == false then
			if selectedPresetName == clean then selectedPresetName = "" end
			if Set.Visuals and Set.Visuals.ActivePresetName == clean then Set.Visuals.ActivePresetName = "" end
			if RefreshPresetListUI then RefreshPresetListUI() end
			UpdateActivePresetBadge()
			SetPresetStatus("실패: '" .. clean .. "' 파일이 이미 없습니다", true)
			return false
		end
	end

	local okDel, errDel = pcall(delfile, path)
	if not okDel then
		SetPresetStatus("실패: '" .. clean .. "' 삭제 오류 (" .. tostring(errDel) .. ")", true)
		return false
	end

	if string.lower(selectedPresetName) == string.lower(clean) then
		selectedPresetName = ""
	end
	if Set.Visuals and string.lower(tostring(Set.Visuals.ActivePresetName or "")) == string.lower(clean) then
		Set.Visuals.ActivePresetName = ""
	end

	local hasAuto, autoData = LoadGlobalAutoState()
	if hasAuto and type(autoData) == "table" and string.lower(SanitizePresetName(autoData.PresetName)) == string.lower(clean) then
		SaveGlobalAutoState(Set.Visuals and Set.Visuals.AutoScriptLoad == true, "")
	end

	UpdateActivePresetBadge()
	if RefreshPresetListUI then
		RefreshPresetListUI()
	end
	SetPresetStatus("삭제 완료: '" .. clean .. "'", false)
	return true
end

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

local function ATg(parent, key, defaultVal, onChanged, getter)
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

	local st = (defaultVal == true)
	local function ApplyVisual(animated)
		local tC = st and (ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)) or Color3.fromRGB(45, 45, 45)
		local tP = st and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
		if animated then
			TweenService:Create(tb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = tC }):Play()
			TweenService:Create(kb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = tP }):Play()
		else
			tb.BackgroundColor3 = tC
			kb.Position = tP
		end
	end

	ApplyVisual(false)
	t_i(ThemeElements.Toggles, { bg = tb, stateFunc = function() return st end })
	t_i(UI_Texts, { object = l, key = key })

	t_i(UI_SyncCallbacks, function()
		if type(getter) == "function" then
			st = (getter() == true)
			ApplyVisual(false)
		end
	end)

	t_i(Conns, tb.Activated:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		st = not st
		ApplyVisual(true)
		onChanged(st)
	end))
	return tb
end

local function ASlWithInput(parent, key, minV, maxV, defaultV, onChanged, step, allowUnclampedInput, getter)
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

	local function SetVisualOnly(vl)
		local num = tonumber(vl) or defaultV
		local dt = m_cl((num - minV) / (maxV - minV), 0, 1)
		sf.Size = UDim2.new(dt, 0, 1, 0)
		vBox.Text = tostring(num)
	end

	t_i(UI_SyncCallbacks, function()
		if type(getter) == "function" then
			SetVisualOnly(getter())
		end
	end)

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

local function ATB(parent, key, defaultV, onEdited, isWL, wlIdx, getter)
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
	t_i(UI_SyncCallbacks, function()
		if type(getter) == "function" then
			bx.Text = tostring(getter() or "")
		end
	end)
	t_i(Conns, bx.FocusLost:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		onEdited(bx.Text)
	end))
	return bx
end

local function ATBTarget(parent, key, defaultV, onEdited, getter)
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
	t_i(UI_SyncCallbacks, function()
		if type(getter) == "function" then
			bx.Text = tostring(getter() or "")
		end
	end)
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

local function ACB(parent, key, options, defaultVal, onChanged, getter)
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

	t_i(UI_SyncCallbacks, function()
		if type(getter) == "function" then
			local curVal = getter()
			local idx = t_f(options, curVal)
			if idx then
				cI = idx
				b.Text = options[cI]
			elseif curVal ~= nil then
				b.Text = tostring(curVal)
			end
		end
	end)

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
ACB(cPnl, "FireButton", { "Left", "Right" }, Set.Combat.FireMouseButton, function(v) Set.Combat.FireMouseButton = v end, function() return Set.Combat.FireMouseButton end)
ACB(cPnl, "TargetPriority", { "Closest", "LowestHP" }, Set.Combat.TargetPriority, function(v) Set.Combat.TargetPriority = v end, function() return Set.Combat.TargetPriority end)
ATg(cPnl, "BackstabAssist", Set.Combat.BackstabAssist, function(v) Set.Combat.BackstabAssist = v end, function() return Set.Combat.BackstabAssist end)
ASlWithInput(cPnl, "HitboxExpand", 1, 5, Set.Combat.HitboxScale, function(v) Set.Combat.HitboxScale = v end, 0.1, true, function() return Set.Combat.HitboxScale end)
ACB(cPnl, "TargetPart", { "Head", "HumanoidRootPart" }, Set.Combat.TargetPart, function(v) Set.Combat.TargetPart = v end, function() return Set.Combat.TargetPart end)
for i = 1, 10 do
	local wlIndex = i
	ATB(cPnl, "Whitelist", Set.Combat.Whitelist[wlIndex] or "", function(v) Set.Combat.Whitelist[wlIndex] = v end, true, wlIndex, function() return Set.Combat.Whitelist[wlIndex] end)
end
ATg(cPnl, "AutoPick", Set.Combat.AutoPickWeapons, function(v)
	Set.Combat.AutoPickWeapons = v
	if v and Ctx.PickWeapons then Ctx.PickWeapons() end
end, function() return Set.Combat.AutoPickWeapons end)
ACB(cPnl, "Slot1", Wep.Primary or { "Assault Rifle", "None" }, Set.Combat.WeaponSlot1, function(v) Set.Combat.WeaponSlot1 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end, function() return Set.Combat.WeaponSlot1 end)
ACB(cPnl, "Slot2", Wep.Secondary or { "Handgun", "None" }, Set.Combat.WeaponSlot2, function(v) Set.Combat.WeaponSlot2 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end, function() return Set.Combat.WeaponSlot2 end)
ACB(cPnl, "Slot3", Wep.Melee or { "Fists", "None" }, Set.Combat.WeaponSlot3, function(v) Set.Combat.WeaponSlot3 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end, function() return Set.Combat.WeaponSlot3 end)
ACB(cPnl, "Slot4", Wep.Utility or { "Grenade", "None" }, Set.Combat.WeaponSlot4, function(v) Set.Combat.WeaponSlot4 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end, function() return Set.Combat.WeaponSlot4 end)

-- Movement
ATg(mPnl, "Noclip", Set.Movement.NoclipEnabled, function(v) Set.Movement.NoclipEnabled = v end, function() return Set.Movement.NoclipEnabled end)
ATg(mPnl, "AutoRespawn", Set.Movement.AutoRespawn, function(v) Set.Movement.AutoRespawn = v end, function() return Set.Movement.AutoRespawn end)
ATg(mPnl, "AutoWeaponSwitch", Set.Movement.AutoWeaponSwitch, function(v) Set.Movement.AutoWeaponSwitch = v end, function() return Set.Movement.AutoWeaponSwitch end)
ACB(mPnl, "WeaponSwitchSlot", { "1", "2", "3", "4" }, Set.Movement.WeaponSlotIndex, function(v) Set.Movement.WeaponSlotIndex = v end, function() return Set.Movement.WeaponSlotIndex end)
ATg(mPnl, "PoseEnabled", Set.Movement.PoseEnabled, function(v) Set.Movement.PoseEnabled = v end, function() return Set.Movement.PoseEnabled end)
ACB(mPnl, "PoseMode", { "Flip", "LieUp", "SpinY" }, Set.Movement.PoseMode, function(v) Set.Movement.PoseMode = v end, function() return Set.Movement.PoseMode end)
ASlWithInput(mPnl, "PoseSpeed", 0.1, 10, Set.Movement.PoseSpeed, function(v) Set.Movement.PoseSpeed = v end, 0.1, false, function() return Set.Movement.PoseSpeed end)
ATg(mPnl, "AutoJoin", Set.Matchmaking.AutoJoin, function(v)
	Set.Matchmaking.AutoJoin = v
	if v and Ctx.JoinMatch then task.spawn(Ctx.JoinMatch) end
end, function() return Set.Matchmaking.AutoJoin end)
ACB(mPnl, "MatchMode", { "1v1", "2v2", "3v3", "4v4", "5v5", "경쟁 1v1", "경쟁 2v2", "경쟁 3v3" }, Set.Matchmaking.Mode, function(v) Set.Matchmaking.Mode = v end, function() return Set.Matchmaking.Mode end)

-- Teleport
ATB(tPnl, "TargetName", Set.Teleport.TargetPlayerName, function(v) Set.Teleport.TargetPlayerName = v end, false, nil, function() return Set.Teleport.TargetPlayerName end)
AAB(tPnl, "ImmediateTP", function() if Ctx.ImmediateTP then Ctx.ImmediateTP() end end)
ATg(tPnl, "LoopTP", Set.Teleport.LoopTPTo, function(v) Set.Teleport.LoopTPTo = v end, function() return Set.Teleport.LoopTPTo end)
ACB(tPnl, "FacingMode", { "None", "LookAt", "MatchDir" }, Set.Teleport.FacingMode, function(v) Set.Teleport.FacingMode = v end, function() return Set.Teleport.FacingMode end)
ATg(tPnl, "Orbit", Set.Teleport.OrbitTP, function(v) Set.Teleport.OrbitTP = v end, function() return Set.Teleport.OrbitTP end)
ASlWithInput(tPnl, "OrbitRad", 1, 30, Set.Teleport.OrbitRadius, function(v) Set.Teleport.OrbitRadius = v end, 1, false, function() return Set.Teleport.OrbitRadius end)
ASlWithInput(tPnl, "OrbitH", -20, 50, Set.Teleport.OrbitHeight, function(v) Set.Teleport.OrbitHeight = v end, 1, false, function() return Set.Teleport.OrbitHeight end)
ASlWithInput(tPnl, "OrbitSp", 1, 100, Set.Teleport.OrbitSpeed, function(v) Set.Teleport.OrbitSpeed = v end, 1, false, function() return Set.Teleport.OrbitSpeed end)
ATg(tPnl, "AutoEnemy", Set.Teleport.AutoEnemyTP, function(v) Set.Teleport.AutoEnemyTP = v end, function() return Set.Teleport.AutoEnemyTP end)
ATB(tPnl, "OffsetX", Set.Teleport.XOffset, function(v) Set.Teleport.XOffset = tonumber(v) or 0 end, false, nil, function() return Set.Teleport.XOffset end)
ATB(tPnl, "OffsetY", Set.Teleport.YOffset, function(v) Set.Teleport.YOffset = tonumber(v) or 0 end, false, nil, function() return Set.Teleport.YOffset end)
ATB(tPnl, "OffsetZ", Set.Teleport.ZOffset, function(v) Set.Teleport.ZOffset = tonumber(v) or 3 end, false, nil, function() return Set.Teleport.ZOffset end)
ATg(tPnl, "HemiTP", Set.Teleport.HemiTPEnabled, function(v) Set.Teleport.HemiTPEnabled = v end, function() return Set.Teleport.HemiTPEnabled end)
ATBTarget(tPnl, "HemiTarget", Set.Teleport.HemiTargetName, function(v) Set.Teleport.HemiTargetName = v end, function() return Set.Teleport.HemiTargetName end)
ASlWithInput(tPnl, "HemiOffset", -10, 10, Set.Teleport.HemiOffsetDist, function(v) Set.Teleport.HemiOffsetDist = v end, 0.1, false, function() return Set.Teleport.HemiOffsetDist end)
ASlWithInput(tPnl, "HemiDelay", 0, 5, Set.Teleport.HemiShootDelay, function(v) Set.Teleport.HemiShootDelay = v end, 0.1, false, function() return Set.Teleport.HemiShootDelay end)
ATg(tPnl, "AutoShoot", Set.Teleport.HemiAutoShoot, function(v) Set.Teleport.HemiAutoShoot = v end, function() return Set.Teleport.HemiAutoShoot end)
ASlWithInput(tPnl, "AttackTime", 0, 10, Set.Teleport.HemiAttackTime, function(v) Set.Teleport.HemiAttackTime = v end, 0.1, true, function() return Set.Teleport.HemiAttackTime end)
ASlWithInput(tPnl, "VoidTime", 0, 10, Set.Teleport.HemiVoidTime, function(v) Set.Teleport.HemiVoidTime = v end, 0.1, true, function() return Set.Teleport.HemiVoidTime end)
ASlWithInput(tPnl, "VoidSpeed", 0, 10000, Set.Teleport.VoidSpinSpeed, function(v) Set.Teleport.VoidSpinSpeed = v end, 1, true, function() return Set.Teleport.VoidSpinSpeed end)
ASlWithInput(tPnl, "HemiRad", 0, 10000, Set.Teleport.HemiRadius, function(v) Set.Teleport.HemiRadius = v end, 10, true, function() return Set.Teleport.HemiRadius end)
ASlWithInput(tPnl, "HemiCenter", 0, 10000, Set.Teleport.HemiCenterY, function(v) Set.Teleport.HemiCenterY = v end, 10, true, function() return Set.Teleport.HemiCenterY end)
ATg(tPnl, "MultiTP", Set.Teleport.MultiTPEnabled, function(v) Set.Teleport.MultiTPEnabled = v end, function() return Set.Teleport.MultiTPEnabled end)
ASlWithInput(tPnl, "MultiTPSpeed", 1, 10, Set.Teleport.MultiTPSpeed, function(v) Set.Teleport.MultiTPSpeed = v end, 1, false, function() return Set.Teleport.MultiTPSpeed end)

-- Visuals
ATg(vPnl, "ESP", Set.Visuals.ESPEnabled, function(v) Set.Visuals.ESPEnabled = v end, function() return Set.Visuals.ESPEnabled end)
ATg(vPnl, "ESPTeam", Set.Visuals.ESPTeamEnabled, function(v) Set.Visuals.ESPTeamEnabled = v end, function() return Set.Visuals.ESPTeamEnabled end)
ACB(vPnl, "ESPTeamColor", EspCols, Set.Visuals.ESPTeamColor, function(v) Set.Visuals.ESPTeamColor = v end, function() return Set.Visuals.ESPTeamColor end)
ATg(vPnl, "ESPEnemy", Set.Visuals.ESPEnemyEnabled, function(v) Set.Visuals.ESPEnemyEnabled = v end, function() return Set.Visuals.ESPEnemyEnabled end)
ACB(vPnl, "ESPEnemyColor", EspCols, Set.Visuals.ESPEnemyColor, function(v) Set.Visuals.ESPEnemyColor = v end, function() return Set.Visuals.ESPEnemyColor end)
ATg(vPnl, "ESPLobby", Set.Visuals.ESPLobbyEnabled, function(v) Set.Visuals.ESPLobbyEnabled = v end, function() return Set.Visuals.ESPLobbyEnabled end)
ACB(vPnl, "ESPLobbyColor", EspCols, Set.Visuals.ESPLobbyColor, function(v) Set.Visuals.ESPLobbyColor = v end, function() return Set.Visuals.ESPLobbyColor end)
ATg(vPnl, "ESPShowHP", Set.Visuals.ESPShowHP, function(v) Set.Visuals.ESPShowHP = v end, function() return Set.Visuals.ESPShowHP end)
ATg(vPnl, "ESPShowDist", Set.Visuals.ESPShowDist, function(v) Set.Visuals.ESPShowDist = v end, function() return Set.Visuals.ESPShowDist end)
ATg(vPnl, "Crosshair", Set.Visuals.CrosshairEnabled, function(v) Set.Visuals.CrosshairEnabled = v end, function() return Set.Visuals.CrosshairEnabled end)
ASlWithInput(vPnl, "CrosshairSp", 1, 20, Set.Visuals.CrosshairSpeed, function(v) Set.Visuals.CrosshairSpeed = v end, 1, false, function() return Set.Visuals.CrosshairSpeed end)

-- Config
Set.Pickup = Set.Pickup or {}
if Set.Pickup.AutoHealPickup == nil then
	Set.Pickup.AutoHealPickup = (Set.AutoPickup ~= false)
end
if Set.Pickup.AutoAmmoPickup == nil then
	Set.Pickup.AutoAmmoPickup = (Set.AutoPickup ~= false)
end

ATg(cfPnl, "AutoHealPickup", Set.Pickup.AutoHealPickup, function(v)
	Set.Pickup.AutoHealPickup = v
	SetPresetStatus("힐 자동 픽업: " .. (v and "ON" or "OFF"), false)
end, function()
	return Set.Pickup.AutoHealPickup
end)

ATg(cfPnl, "AutoAmmoPickup", Set.Pickup.AutoAmmoPickup, function(v)
	Set.Pickup.AutoAmmoPickup = v
	SetPresetStatus("총알 자동 픽업: " .. (v and "ON" or "OFF"), false)
end, function()
	return Set.Pickup.AutoAmmoPickup
end)

local createCard = MkC(cfPnl, 44)
local createLbl = I_n("TextLabel")
createLbl.Size = UDim2.new(0.34, 0, 1, 0)
createLbl.Position = UDim2.new(0, 12, 0, 0)
createLbl.BackgroundTransparency = 1
createLbl.Text = "새 프리셋 이름"
createLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
createLbl.TextSize = 13
createLbl.Font = Enum.Font.SourceSansBold
createLbl.TextXAlignment = Enum.TextXAlignment.Left
createLbl.Parent = createCard
t_i(UI_Texts, { object = createLbl, key = "PresetNameInput" })

presetNameBox = I_n("TextBox")
presetNameBox.Size = UDim2.new(0.42, 0, 0, 26)
presetNameBox.Position = UDim2.new(0.35, 0, 0.5, -13)
presetNameBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
presetNameBox.PlaceholderText = "이름 입력"
presetNameBox.Text = ""
presetNameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
presetNameBox.TextSize = 12
presetNameBox.Font = Enum.Font.SourceSans
presetNameBox.ClearTextOnFocus = false
presetNameBox.Parent = createCard
I_n("UICorner", presetNameBox).CornerRadius = UDim.new(0, 4)

local createBtn = I_n("TextButton")
createBtn.Size = UDim2.new(0.19, 0, 0, 26)
createBtn.Position = UDim2.new(0.79, 0, 0.5, -13)
createBtn.BackgroundColor3 = Color3.fromRGB(35, 95, 55)
createBtn.Text = "만들기"
createBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
createBtn.Font = Enum.Font.SourceSansBold
createBtn.TextSize = 12
createBtn.Parent = createCard
I_n("UICorner", createBtn).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = createBtn, key = "CreatePreset" })
t_i(Conns, createBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	CreateNewPreset(presetNameBox.Text)
end))

local listCard = I_n("Frame")
listCard.Size = UDim2.new(1, 0, 0, 148)
listCard.BackgroundColor3 = Color3.fromRGB(26, 26, 28)
listCard.BorderSizePixel = 0
listCard.Parent = cfPnl
I_n("UICorner", listCard).CornerRadius = UDim.new(0, 6)

activePresetLabel = I_n("TextLabel")
activePresetLabel.Size = UDim2.new(1, -20, 0, 20)
activePresetLabel.Position = UDim2.new(0, 10, 0, 4)
activePresetLabel.BackgroundTransparency = 1
activePresetLabel.Text = "적용 중: 없음"
activePresetLabel.TextColor3 = Color3.fromRGB(185, 205, 235)
activePresetLabel.TextSize = 12
activePresetLabel.Font = Enum.Font.SourceSansBold
activePresetLabel.TextXAlignment = Enum.TextXAlignment.Left
activePresetLabel.TextTruncate = Enum.TextTruncate.AtEnd
activePresetLabel.Parent = listCard

presetListScroll = I_n("ScrollingFrame")
presetListScroll.Size = UDim2.new(1, -16, 0, 114)
presetListScroll.Position = UDim2.new(0, 8, 0, 26)
presetListScroll.BackgroundColor3 = Color3.fromRGB(20, 20, 22)
presetListScroll.BorderSizePixel = 0
presetListScroll.ScrollBarThickness = 4
presetListScroll.Parent = listCard
I_n("UICorner", presetListScroll).CornerRadius = UDim.new(0, 4)

local presetListLayout = I_n("UIListLayout")
presetListLayout.SortOrder = Enum.SortOrder.LayoutOrder
presetListLayout.Padding = UDim.new(0, 4)
presetListLayout.Parent = presetListScroll

local presetListPad = I_n("UIPadding")
presetListPad.PaddingTop = UDim.new(0, 6)
presetListPad.PaddingBottom = UDim.new(0, 6)
presetListPad.PaddingLeft = UDim.new(0, 6)
presetListPad.PaddingRight = UDim.new(0, 6)
presetListPad.Parent = presetListScroll

presetListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	presetListScroll.CanvasSize = UDim2.new(0, 0, 0, presetListLayout.AbsoluteContentSize.Y + 12)
end)

RefreshPresetListUI = function()
	if isRefreshingList then return end
	if not (presetListScroll and presetListScroll.Parent) then return end
	isRefreshingList = true

	pcall(function()
		for _, child in ipairs(presetListScroll:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local items = ListSavedPresets()
		if #items == 0 then
			local emptyLbl = I_n("TextLabel")
			emptyLbl.Size = UDim2.new(1, 0, 0, 28)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Text = "저장된 프리셋이 없습니다. 위에서 이름을 적고 만들기를 눌러 주세요."
			emptyLbl.TextColor3 = Color3.fromRGB(145, 145, 155)
			emptyLbl.TextSize = 12
			emptyLbl.Font = Enum.Font.SourceSans
			emptyLbl.Parent = presetListScroll
			return
		end

		local activeLower = string.lower(tostring((Set.Visuals and Set.Visuals.ActivePresetName) or ""))
		local selLower = string.lower(tostring(selectedPresetName or ""))

		for idx, pName in ipairs(items) do
			local pLower = string.lower(pName)
			local isSelected = (selLower ~= "" and selLower == pLower)
			local isActive = (activeLower ~= "" and activeLower == pLower)
			local rowBtn = I_n("TextButton")
			rowBtn.LayoutOrder = idx
			rowBtn.Size = UDim2.new(1, -4, 0, 28)
			rowBtn.BackgroundColor3 = isSelected and Color3.fromRGB(52, 72, 110) or Color3.fromRGB(34, 34, 38)
			rowBtn.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(215, 215, 220)
			rowBtn.Font = isSelected and Enum.Font.SourceSansBold or Enum.Font.SourceSans
			rowBtn.TextSize = 13
			rowBtn.TextXAlignment = Enum.TextXAlignment.Left
			rowBtn.Text = "  " .. pName .. (isActive and "  [적용 중]" or "")
			rowBtn.Parent = presetListScroll
			I_n("UICorner", rowBtn).CornerRadius = UDim.new(0, 4)

			rowBtn.Activated:Connect(function()
				if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
				selectedPresetName = pName
				UpdateActivePresetBadge()
				RefreshPresetListUI()
			end)
		end
	end)

	isRefreshingList = false
end

local cBF = I_n("Frame")
cBF.Size = UDim2.new(1, 0, 0, 38)
cBF.BackgroundTransparency = 1
cBF.Parent = cfPnl

local sB = I_n("TextButton")
sB.Size = UDim2.new(0.32, 0, 1, 0)
sB.Position = UDim2.new(0, 0, 0, 0)
sB.BackgroundColor3 = Color3.fromRGB(35, 90, 45)
sB.Text = "선택 프리셋 저장"
sB.TextColor3 = Color3.fromRGB(255, 255, 255)
sB.Font = Enum.Font.SourceSansBold
sB.TextSize = 12
sB.Parent = cBF
I_n("UICorner", sB).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = sB, key = "SaveSet" })
t_i(Conns, sB.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	SvC()
end))

local lB = I_n("TextButton")
lB.Size = UDim2.new(0.32, 0, 1, 0)
lB.Position = UDim2.new(0.34, 0, 0, 0)
lB.BackgroundColor3 = Color3.fromRGB(35, 55, 105)
lB.Text = "선택 프리셋 불러오기"
lB.TextColor3 = Color3.fromRGB(255, 255, 255)
lB.Font = Enum.Font.SourceSansBold
lB.TextSize = 12
lB.Parent = cBF
I_n("UICorner", lB).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = lB, key = "LoadSet" })
t_i(Conns, lB.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	if LdC() then
		if Ctx.QueueTeleport then Ctx.QueueTeleport() end
	end
end))

local dB = I_n("TextButton")
dB.Size = UDim2.new(0.32, 0, 1, 0)
dB.Position = UDim2.new(0.68, 0, 0, 0)
dB.BackgroundColor3 = Color3.fromRGB(115, 38, 42)
dB.Text = "선택 프리셋 삭제"
dB.TextColor3 = Color3.fromRGB(255, 255, 255)
dB.Font = Enum.Font.SourceSansBold
dB.TextSize = 12
dB.Parent = cBF
I_n("UICorner", dB).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = dB, key = "DeletePreset" })
t_i(Conns, dB.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	DeleteSelectedPreset()
end))

local statusCard = MkC(cfPnl, 32)
presetStatusLabel = I_n("TextLabel")
presetStatusLabel.Size = UDim2.new(1, -20, 1, 0)
presetStatusLabel.Position = UDim2.new(0, 10, 0, 0)
presetStatusLabel.BackgroundTransparency = 1
presetStatusLabel.Text = "안내: 프리셋 이름을 입력해 만들거나 목록에서 선택해 주세요."
presetStatusLabel.TextColor3 = Color3.fromRGB(165, 235, 185)
presetStatusLabel.TextSize = 12
presetStatusLabel.Font = Enum.Font.SourceSansBold
presetStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
presetStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
presetStatusLabel.Parent = statusCard

ATg(cfPnl, "AutoLoad", Set.Visuals.AutoScriptLoad, function(v)
	Set.Visuals.AutoScriptLoad = v
	local activeName = SanitizePresetName((Set.Visuals and Set.Visuals.ActivePresetName) or selectedPresetName)
	local okSave, errSave = SaveGlobalAutoState(v, activeName)
	if not okSave then
		SetPresetStatus("실패: " .. tostring(errSave), true)
	else
		SetPresetStatus("전체 자동 불러오기 설정 저장됨 (" .. (v and "ON" or "OFF") .. ")", false)
	end
	if v and Ctx.QueueTeleport then Ctx.QueueTeleport() end
end, function() return Set.Visuals.AutoScriptLoad end)

ACB(cfPnl, "LangOpt", { "KO", "EN" }, Set.Visuals.Language, function(v) Set.Visuals.Language = v RefreshLanguage() end, function() return Set.Visuals.Language end)
ATg(cfPnl, "ProfileVis", Set.Visuals.ProfileVisible, function(v) Set.Visuals.ProfileVisible = v UpdUIFunc() end, function() return Set.Visuals.ProfileVisible end)
pXB = ATB(cfPnl, "ProfileX", Set.Visuals.ProfileX, function(v)
	Set.Visuals.ProfileX = tonumber(v) or 15
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end, false, nil, function() return Set.Visuals.ProfileX end)
pYB = ATB(cfPnl, "ProfileY", Set.Visuals.ProfileY, function(v)
	Set.Visuals.ProfileY = tonumber(v) or 45
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end, false, nil, function() return Set.Visuals.ProfileY end)
ACB(cfPnl, "ThemeColor", { "Green", "Cyan", "Red", "Purple" }, Set.Visuals.ThemeColor, function(v) Set.Visuals.ThemeColor = v UpdUIFunc() end, function() return Set.Visuals.ThemeColor end)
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
	LoadConfig = LdC,
	CreatePreset = CreateNewPreset,
	DeletePreset = DeleteSelectedPreset
}
Ctx.UpdateUI = UpdUIFunc

local hasAutoInit, autoInitData = LoadGlobalAutoState()
if hasAutoInit and type(autoInitData) == "table" then
	Set.Visuals.AutoScriptLoad = (autoInitData.Enabled == true)
	local autoTarget = SanitizePresetName(autoInitData.PresetName)
	if autoTarget ~= "" then
		selectedPresetName = autoTarget
		if Set.Visuals.AutoScriptLoad == true then
			local okAutoLoad = LoadPresetByName(autoTarget, true)
			if not okAutoLoad then
				SetPresetStatus("자동 불러오기 실패: '" .. autoTarget .. "' 파일을 찾을 수 없거나 손상됨", true)
			end
		end
	end
end

RefreshPresetListUI()
SyncAllUIControls()
