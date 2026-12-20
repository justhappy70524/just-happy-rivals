local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local m_cl, m_f = math.clamp, math.floor
local t_i, t_f, t_c, t_s = table.insert, table.find, table.clear, table.sort
local I_n = Instance.new

local PRESET_DIR = "Just_Happy Premium/Presets"
local GLOBAL_AUTO_FILE = "Just_Happy Premium/GlobalAutoLoad.json"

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
local SyncCallbacks = {}
local pXB, pYB = nil, nil

local presetList = {}
local selectedPresetName = nil
local activePresetName = nil
local presetStatusLabel = nil
local presetScrollFrame = nil
local presetListLayout = nil
local presetListPadding = nil
local autoTargetBtn = nil
local newPresetNameBox = nil

local function SetPresetStatus(msg, isError)
	local text = tostring(msg or "")
	Ctx.LastPresetStatus = text
	if Ctx.SetBottomStatus then
		pcall(Ctx.SetBottomStatus, "[프리셋] " .. text, isError and Color3.fromRGB(255, 110, 110) or Color3.fromRGB(140, 240, 180))
	end
	if presetStatusLabel and presetStatusLabel.Parent then
		presetStatusLabel.Text = text
		presetStatusLabel.TextColor3 = isError and Color3.fromRGB(255, 115, 115) or Color3.fromRGB(150, 245, 185)
	end
end

local function SanitizePresetName(raw)
	local s = tostring(raw or "")
	s = string.gsub(s, "^%s*(.-)%s*$", "%1")
	s = string.gsub(s, "[\\/:*?\"<>|]", "")
	s = string.gsub(s, "%.json$", "")
	s = string.gsub(s, "^%s*(.-)%s*$", "%1")
	return s
end

local function EnsurePresetDirs()
	if not makefolder then
		return false, "파일 생성(makefolder) 미지원 환경"
	end
	local ok1, err1 = pcall(function() makefolder("Just_Happy Premium") end)
	if not ok1 then
		return false, "폴더 생성 실패: " .. tostring(err1)
	end
	local ok2, err2 = pcall(function() makefolder(PRESET_DIR) end)
	if not ok2 then
		return false, "프리셋 폴더 생성 실패: " .. tostring(err2)
	end
	return true, nil
end

local function GetPresetFilePath(presetName)
	local clean = SanitizePresetName(presetName)
	if clean == "" then return nil end
	return PRESET_DIR .. "/" .. clean .. ".json"
end

local function RefreshLanguage()
	local lang = (Set.Visuals and Set.Visuals.Language) or "KO"
	local dict = (Ctx.Lang and Ctx.Lang[lang]) or (Ctx.Lang and Ctx.Lang.KO) or {}
	for _, item in ipairs(UI_Texts) do
		if item.isTab then
			item.object.Text = "   " .. (dict[item.key] or item.key)
		elseif item.isWhitelist then
			item.object.Text = (dict.Whitelist or "Whitelist ") .. item.index
		elseif item.isPlaceholder then
			item.object.PlaceholderText = dict[item.key] or item.key
		else
			item.object.Text = dict[item.key] or item.key
		end
	end
end

local function NormalizeAndValidateSet(tbl)
	if type(tbl) ~= "table" then
		return false, "유효하지 않은 설정 테이블"
	end
	for k, v in pairs(tbl) do
		if type(v) == "table" and Set[k] then
			for sK, sV in pairs(v) do
				Set[k][sK] = (type(sV) == "table") and table.clone(sV) or sV
			end
		else
			Set[k] = v
		end
	end

	Set.Combat = Set.Combat or {}
	Set.Matchmaking = Set.Matchmaking or {}
	Set.Movement = Set.Movement or {}
	Set.Teleport = Set.Teleport or {}
	Set.Visuals = Set.Visuals or {}
	Set.Unloaded = false

	if type(Set.Combat.Whitelist) ~= "table" then
		Set.Combat.Whitelist = { "", "", "", "", "", "", "", "", "", "" }
	else
		for i = 1, 10 do
			if Set.Combat.Whitelist[i] == nil then
				Set.Combat.Whitelist[i] = ""
			else
				Set.Combat.Whitelist[i] = tostring(Set.Combat.Whitelist[i])
			end
		end
	end

	if not Set.Combat.FireMouseButton then Set.Combat.FireMouseButton = "Left" end
	if not Set.Combat.TargetPriority then Set.Combat.TargetPriority = "Closest" end
	if Set.Combat.BackstabAssist == nil then Set.Combat.BackstabAssist = true end
	if not Set.Combat.HitboxScale then Set.Combat.HitboxScale = 1.0 end
	if not Set.Combat.TargetPart then Set.Combat.TargetPart = "Head" end
	if Set.Combat.AutoPickWeapons == nil then Set.Combat.AutoPickWeapons = false end

	if not Set.Matchmaking.Mode then Set.Matchmaking.Mode = "1v1" end
	if Set.Matchmaking.AutoJoin == nil then Set.Matchmaking.AutoJoin = false end

	if Set.Movement.NoclipEnabled == nil then Set.Movement.NoclipEnabled = false end
	if Set.Movement.AutoRespawn == nil then Set.Movement.AutoRespawn = false end
	if Set.Movement.AutoWeaponSwitch == nil then Set.Movement.AutoWeaponSwitch = false end
	if not Set.Movement.WeaponSlotIndex then Set.Movement.WeaponSlotIndex = "1" end
	if Set.Movement.PoseEnabled == nil then Set.Movement.PoseEnabled = false end
	if not Set.Movement.PoseMode then Set.Movement.PoseMode = "Flip" end
	if not Set.Movement.PoseSpeed then Set.Movement.PoseSpeed = 1 end

	if Set.Teleport.TargetPlayerName == nil then Set.Teleport.TargetPlayerName = "" end
	if Set.Teleport.LoopTPTo == nil then Set.Teleport.LoopTPTo = false end
	if not Set.Teleport.FacingMode then Set.Teleport.FacingMode = "None" end
	if Set.Teleport.AutoEnemyTP == nil then Set.Teleport.AutoEnemyTP = false end
	if Set.Teleport.OrbitTP == nil then Set.Teleport.OrbitTP = false end
	if Set.Teleport.XOffset == nil then Set.Teleport.XOffset = 0 end
	if Set.Teleport.YOffset == nil then Set.Teleport.YOffset = 0 end
	if Set.Teleport.ZOffset == nil then Set.Teleport.ZOffset = 3 end
	if Set.Teleport.OrbitRadius == nil then Set.Teleport.OrbitRadius = 7 end
	if Set.Teleport.OrbitHeight == nil then Set.Teleport.OrbitHeight = 10 end
	if Set.Teleport.OrbitSpeed == nil then Set.Teleport.OrbitSpeed = 25 end
	if Set.Teleport.HemiTPEnabled == nil then Set.Teleport.HemiTPEnabled = false end
	if not Set.Teleport.HemiRadius then Set.Teleport.HemiRadius = 5000 end
	if not Set.Teleport.HemiCenterY then Set.Teleport.HemiCenterY = 400 end
	if Set.Teleport.HemiShootDelay == nil then Set.Teleport.HemiShootDelay = 0.5 end
	if Set.Teleport.HemiAutoShoot == nil then Set.Teleport.HemiAutoShoot = true end
	if Set.Teleport.HemiAttackTime == nil then Set.Teleport.HemiAttackTime = 3 end
	if Set.Teleport.HemiVoidTime == nil then Set.Teleport.HemiVoidTime = 2 end
	if Set.Teleport.VoidSpinSpeed == nil then Set.Teleport.VoidSpinSpeed = 7 end
	if Set.Teleport.HemiTargetName == nil then Set.Teleport.HemiTargetName = "" end
	if Set.Teleport.HemiOffsetDist == nil then Set.Teleport.HemiOffsetDist = 0.5 end
	if Set.Teleport.MultiTPEnabled == nil then Set.Teleport.MultiTPEnabled = false end
	if not Set.Teleport.MultiTPSpeed then Set.Teleport.MultiTPSpeed = 5 end

	local w = Ctx.Weapons or {}
	if w.Primary and not t_f(w.Primary, Set.Combat.WeaponSlot1) then Set.Combat.WeaponSlot1 = "Assault Rifle" end
	if w.Secondary and not t_f(w.Secondary, Set.Combat.WeaponSlot2) then Set.Combat.WeaponSlot2 = "Handgun" end
	if w.Melee and not t_f(w.Melee, Set.Combat.WeaponSlot3) then Set.Combat.WeaponSlot3 = "Fists" end
	if w.Utility and not t_f(w.Utility, Set.Combat.WeaponSlot4) then Set.Combat.WeaponSlot4 = "Grenade" end

	if Set.Visuals.ESPEnabled == nil then Set.Visuals.ESPEnabled = false end
	if Set.Visuals.ESPTeamEnabled == nil then Set.Visuals.ESPTeamEnabled = true end
	if not Set.Visuals.ESPTeamColor then Set.Visuals.ESPTeamColor = "Blue" end
	if Set.Visuals.ESPEnemyEnabled == nil then Set.Visuals.ESPEnemyEnabled = true end
	if not Set.Visuals.ESPEnemyColor then Set.Visuals.ESPEnemyColor = "Red" end
	if Set.Visuals.ESPLobbyEnabled == nil then Set.Visuals.ESPLobbyEnabled = true end
	if not Set.Visuals.ESPLobbyColor then Set.Visuals.ESPLobbyColor = "Black" end
	if Set.Visuals.ESPShowHP == nil then Set.Visuals.ESPShowHP = false end
	if Set.Visuals.ESPShowDist == nil then Set.Visuals.ESPShowDist = false end
	if Set.Visuals.CrosshairEnabled == nil then Set.Visuals.CrosshairEnabled = false end
	if not Set.Visuals.CrosshairSpeed then Set.Visuals.CrosshairSpeed = 4 end
	if Set.Visuals.ProfileVisible == nil then Set.Visuals.ProfileVisible = true end
	if Set.Visuals.ProfileX == nil then Set.Visuals.ProfileX = 15 end
	if Set.Visuals.ProfileY == nil then Set.Visuals.ProfileY = 45 end
	if not Set.Visuals.ThemeColor then Set.Visuals.ThemeColor = "Green" end
	if Set.Visuals.AutoScriptLoad == nil then Set.Visuals.AutoScriptLoad = true end
	if not Set.Visuals.Language then Set.Visuals.Language = "KO" end
	if Set.Visuals.GlobalAutoLoadPreset == nil then Set.Visuals.GlobalAutoLoadPreset = false end
	if Set.Visuals.GlobalAutoLoadTarget == nil then Set.Visuals.GlobalAutoLoadTarget = "" end

	return true, nil
end

local function SaveGlobalAutoLoadConfig()
	if not writefile then
		return false, "writefile 미지원 환경"
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		return false, dirErr
	end
	local payload = {
		enabled = (Set.Visuals and Set.Visuals.GlobalAutoLoadPreset == true),
		target = tostring((Set.Visuals and Set.Visuals.GlobalAutoLoadTarget) or "")
	}
	local okEnc, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not okEnc or type(encoded) ~= "string" then
		return false, "자동 로드 설정 인코딩 실패"
	end
	local okWrite, writeErr = pcall(function()
		writefile(GLOBAL_AUTO_FILE, encoded)
	end)
	if not okWrite then
		return false, "자동 로드 파일 저장 실패: " .. tostring(writeErr)
	end
	return true, nil
end

local function LoadGlobalAutoLoadConfig()
	if not isfile or not readfile then return end
	if not isfile(GLOBAL_AUTO_FILE) then return end
	local okRead, raw = pcall(function() return readfile(GLOBAL_AUTO_FILE) end)
	if not okRead or type(raw) ~= "string" or raw == "" then return end
	local okDec, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	if okDec and type(dec) == "table" then
		Set.Visuals.GlobalAutoLoadPreset = (dec.enabled == true)
		Set.Visuals.GlobalAutoLoadTarget = tostring(dec.target or "")
	end
end

local function SyncAllUI()
	for _, fn in ipairs(SyncCallbacks) do
		pcall(fn)
	end
	RefreshLanguage()
	if Ctx.UpdateUI then
		pcall(Ctx.UpdateUI)
	end
end

local function ScanPresetFiles()
	t_c(presetList)
	if not listfiles or not isfile then
		return false, "listfiles/isfile 미지원 환경"
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		return false, dirErr
	end
	local okList, files = pcall(function()
		return listfiles(PRESET_DIR)
	end)
	if not okList or type(files) ~= "table" then
		return false, "프리셋 목록 조회 실패: " .. tostring(files)
	end

	for _, fullPath in ipairs(files) do
		local pathStr = tostring(fullPath)
		local okCheck, exists = pcall(function() return isfile(pathStr) end)
		if okCheck and exists then
			local baseName = string.match(pathStr, "([^/\\]+)$") or pathStr
			if string.sub(string.lower(baseName), -5) == ".json" then
				local pName = SanitizePresetName(string.sub(baseName, 1, -6))
				if pName ~= "" and not t_f(presetList, pName) then
					t_i(presetList, pName)
				end
			end
		end
	end
	t_s(presetList, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return true, nil
end

local RebuildPresetScrollList

local function UpdateAutoLoadTargetButton()
	if not autoTargetBtn or not autoTargetBtn.Parent then return end
	local curTarget = tostring((Set.Visuals and Set.Visuals.GlobalAutoLoadTarget) or "")
	if curTarget == "" then
		autoTargetBtn.Text = "[전체 자동 대상] 없음 (클릭 변경)"
	else
		autoTargetBtn.Text = "[전체 자동 대상] " .. curTarget
	end
end

local function CreateNewPreset(rawName)
	local cleanName = SanitizePresetName(rawName)
	if cleanName == "" then
		SetPresetStatus("실패: 프리셋 이름을 입력해 주세요.", true)
		return false
	end
	if not writefile or not isfile then
		SetPresetStatus("실패: 파일 입출력 API를 사용할 수 없습니다.", true)
		return false
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		SetPresetStatus("실패: " .. tostring(dirErr), true)
		return false
	end

	ScanPresetFiles()
	local path = GetPresetFilePath(cleanName)
	if not path then
		SetPresetStatus("실패: 잘못된 프리셋 이름입니다.", true)
		return false
	end

	-- 동명이인(중복 이름) 생성 차단
	if t_f(presetList, cleanName) ~= nil or isfile(path) then
		SetPresetStatus("실패: 이미 '" .. cleanName .. "' 이름의 프리셋이 존재합니다. (중복 생성 불가)", true)
		return false
	end

	local okEnc, encoded = pcall(function()
		return HttpService:JSONEncode(Set)
	end)
	if not okEnc or type(encoded) ~= "string" then
		SetPresetStatus("실패: 설정 데이터를 직렬화할 수 없습니다.", true)
		return false
	end

	local okWrite, writeErr = pcall(function()
		writefile(path, encoded)
	end)
	if not okWrite then
		SetPresetStatus("실패: 파일 쓰기 오류 (" .. tostring(writeErr) .. ")", true)
		return false
	end

	selectedPresetName = cleanName
	activePresetName = cleanName
	if newPresetNameBox then
		newPresetNameBox.Text = ""
	end
	RebuildPresetScrollList()
	SetPresetStatus("생성 완료: '" .. cleanName .. "'", false)
	return true
end

local function OverwriteSelectedPreset()
	local targetName = SanitizePresetName(selectedPresetName or activePresetName)
	if targetName == "" then
		SetPresetStatus("실패: 수정할 프리셋을 목록에서 먼저 선택해 주세요.", true)
		return false
	end
	if not writefile or not isfile then
		SetPresetStatus("실패: 파일 입출력 API를 사용할 수 없습니다.", true)
		return false
	end
	local okDir, dirErr = EnsurePresetDirs()
	if not okDir then
		SetPresetStatus("실패: " .. tostring(dirErr), true)
		return false
	end
	local path = GetPresetFilePath(targetName)
	if not path or not isfile(path) then
		SetPresetStatus("실패: '" .. targetName .. "' 파일을 찾을 수 없습니다.", true)
		return false
	end

	local okEnc, encoded = pcall(function()
		return HttpService:JSONEncode(Set)
	end)
	if not okEnc or type(encoded) ~= "string" then
		SetPresetStatus("실패: 설정 데이터를 직렬화할 수 없습니다.", true)
		return false
	end

	local okWrite, writeErr = pcall(function()
		writefile(path, encoded)
	end)
	if not okWrite then
		SetPresetStatus("실패: 덮어쓰기 저장 오류 (" .. tostring(writeErr) .. ")", true)
		return false
	end

	activePresetName = targetName
	RebuildPresetScrollList()
	SetPresetStatus("수정 저장 완료: '" .. targetName .. "'", false)
	return true
end

local function LoadPresetByName(rawName, isAutoStart)
	local targetName = SanitizePresetName(rawName or selectedPresetName)
	if targetName == "" then
		if not isAutoStart then
			SetPresetStatus("실패: 불러올 프리셋을 목록에서 먼저 선택해 주세요.", true)
		end
		return false
	end
	if not isfile or not readfile then
		SetPresetStatus("실패: 파일 읽기 API를 사용할 수 없습니다.", true)
		return false
	end
	local path = GetPresetFilePath(targetName)
	if not path or not isfile(path) then
		SetPresetStatus("실패: '" .. targetName .. "' 파일이 존재하지 않습니다.", true)
		return false
	end

	local okRead, rawContent = pcall(function()
		return readfile(path)
	end)
	if not okRead or type(rawContent) ~= "string" or rawContent == "" then
		SetPresetStatus("실패: '" .. targetName .. "' 파일을 읽을 수 없습니다.", true)
		return false
	end

	local okDecode, decoded = pcall(function()
		return HttpService:JSONDecode(rawContent)
	end)
	if not okDecode or type(decoded) ~= "table" then
		SetPresetStatus("실패: '" .. targetName .. "' JSON 데이터가 손상되었습니다.", true)
		return false
	end

	local okNorm, normErr = NormalizeAndValidateSet(decoded)
	if not okNorm then
		SetPresetStatus("실패: 설정 반영 오류 (" .. tostring(normErr) .. ")", true)
		return false
	end

	selectedPresetName = targetName
	activePresetName = targetName
	SyncAllUI()
	if Ctx.QueueTeleport then
		pcall(Ctx.QueueTeleport)
	end
	RebuildPresetScrollList()
	if isAutoStart then
		SetPresetStatus("전체 자동 불러오기 완료: '" .. targetName .. "'", false)
	else
		SetPresetStatus("불러오기 완료: '" .. targetName .. "'", false)
	end
	return true
end

local function DeleteSelectedPreset()
	local targetName = SanitizePresetName(selectedPresetName)
	if targetName == "" then
		SetPresetStatus("실패: 삭제할 프리셋을 목록에서 먼저 선택해 주세요.", true)
		return false
	end
	if not delfile or not isfile then
		SetPresetStatus("실패: 파일 삭제(delfile) API를 사용할 수 없습니다.", true)
		return false
	end
	local path = GetPresetFilePath(targetName)
	if not path or not isfile(path) then
		SetPresetStatus("실패: '" .. targetName .. "' 파일이 이미 없거나 경로가 잘못되었습니다.", true)
		return false
	end

	local okDel, delErr = pcall(function()
		delfile(path)
	end)
	if not okDel then
		SetPresetStatus("실패: 삭제 오류 (" .. tostring(delErr) .. ")", true)
		return false
	end

	if activePresetName == targetName then
		activePresetName = nil
	end
	if Set.Visuals and Set.Visuals.GlobalAutoLoadTarget == targetName then
		Set.Visuals.GlobalAutoLoadTarget = ""
		SaveGlobalAutoLoadConfig()
	end
	selectedPresetName = nil

	ScanPresetFiles()
	if #presetList > 0 then
		selectedPresetName = presetList[1]
	end
	RebuildPresetScrollList()
	UpdateAutoLoadTargetButton()
	SetPresetStatus("삭제 완료: '" .. targetName .. "'", false)
	return true
end

local function SvC()
	if selectedPresetName and SanitizePresetName(selectedPresetName) ~= "" then
		return OverwriteSelectedPreset()
	end
	local typed = newPresetNameBox and SanitizePresetName(newPresetNameBox.Text) or ""
	if typed ~= "" then
		return CreateNewPreset(typed)
	end
	SetPresetStatus("실패: 새 프리셋 이름을 입력하거나 기존 프리셋을 선택해 주세요.", true)
	return false
end

local function LdC()
	if selectedPresetName and SanitizePresetName(selectedPresetName) ~= "" then
		return LoadPresetByName(selectedPresetName, false)
	end
	if activePresetName and SanitizePresetName(activePresetName) ~= "" then
		return LoadPresetByName(activePresetName, false)
	end
	SetPresetStatus("실패: 불러올 프리셋을 목록에서 선택해 주세요.", true)
	return false
end

LoadGlobalAutoLoadConfig()
ScanPresetFiles()
if #presetList > 0 then
	if Set.Visuals.GlobalAutoLoadTarget ~= "" and t_f(presetList, Set.Visuals.GlobalAutoLoadTarget) then
		selectedPresetName = Set.Visuals.GlobalAutoLoadTarget
	else
		selectedPresetName = presetList[1]
	end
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
			if tog.bg and tog.bg.Parent then
				local isOn = tog.stateFunc()
				TweenService:Create(tog.bg, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
					BackgroundColor3 = isOn and accent or Color3.fromRGB(45, 45, 45)
				}):Play()
			end
		end
		if presetScrollFrame then
			presetScrollFrame.ScrollBarImageColor3 = accent
		end
		UpdateAutoLoadTargetButton()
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

local function ATg(parent, key, getVal, onChanged)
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
	kb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	kb.Parent = tb
	I_n("UICorner", kb).CornerRadius = UDim.new(1, 0)

	local st = (getVal() == true)
	local function ApplyVisual(instant)
		st = (getVal() == true)
		local accent = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
		local tC = st and accent or Color3.fromRGB(45, 45, 45)
		local tP = st and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
		if instant then
			tb.BackgroundColor3 = tC
			kb.Position = tP
		else
			TweenService:Create(tb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = tC }):Play()
			TweenService:Create(kb, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = tP }):Play()
		end
	end

	ApplyVisual(true)
	t_i(ThemeElements.Toggles, { bg = tb, stateFunc = function() return st end })
	t_i(SyncCallbacks, function() ApplyVisual(true) end)
	t_i(UI_Texts, { object = l, key = key })

	t_i(Conns, tb.Activated:Connect(function()
		if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
		st = not st
		ApplyVisual(false)
		onChanged(st)
	end))
	return tb
end

local function ASlWithInput(parent, key, minV, maxV, getVal, onChanged, step, allowUnclampedInput)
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
	sf.BackgroundColor3 = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
	sf.BorderSizePixel = 0
	sf.Parent = sb
	I_n("UICorner", sf).CornerRadius = UDim.new(1, 0)

	t_i(ThemeElements.Sliders, sf)
	t_i(UI_Texts, { object = l, key = key })

	local function RenderVal(vl, fireCallback)
		local num = tonumber(vl)
		if num == nil then num = tonumber(getVal()) or minV end
		if allowUnclampedInput then
			local dt = m_cl((num - minV) / (maxV - minV), 0, 1)
			sf.Size = UDim2.new(dt, 0, 1, 0)
			vBox.Text = tostring(num)
			if fireCallback then onChanged(num) end
			return
		end
		num = m_cl(num, minV, maxV)
		num = m_f(num / step + 0.5) * step
		if step < 1 then num = tonumber(string.format("%.1f", num)) end
		local dt = m_cl((num - minV) / (maxV - minV), 0, 1)
		sf.Size = UDim2.new(dt, 0, 1, 0)
		vBox.Text = tostring(num)
		if fireCallback then onChanged(num) end
	end

	RenderVal(getVal(), false)
	t_i(SyncCallbacks, function() RenderVal(getVal(), false) end)

	local dragging = false
	local function OnSlide(input)
		local dt = m_cl((input.Position.X - sb.AbsolutePosition.X) / sb.AbsoluteSize.X, 0, 1)
		RenderVal(minV + ((maxV - minV) * dt), true)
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
			RenderVal(num, true)
		else
			RenderVal(getVal(), false)
		end
	end))
end

local function ATB(parent, key, getVal, onEdited, isWL, wlIdx)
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
	bx.Text = tostring(getVal() or "")
	bx.TextColor3 = Color3.fromRGB(255, 255, 255)
	bx.TextSize = 12
	bx.Font = Enum.Font.SourceSans
	bx.Parent = f
	I_n("UICorner", bx).CornerRadius = UDim.new(0, 4)

	t_i(SyncCallbacks, function()
		bx.Text = tostring(getVal() or "")
	end)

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

local function ATBTarget(parent, key, getVal, onEdited)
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
	bx.Text = tostring(getVal() or "")
	bx.TextColor3 = Color3.fromRGB(255, 255, 255)
	bx.TextSize = 12
	bx.Font = Enum.Font.SourceSans
	bx.Size = UDim2.new(0, 90, 0, 24)
	bx.Position = UDim2.new(1, -117, 0.5, -12)
	bx.Parent = f
	I_n("UICorner", bx).CornerRadius = UDim.new(0, 4)

	t_i(SyncCallbacks, function()
		bx.Text = tostring(getVal() or "")
	end)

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

local function ACB(parent, key, options, getVal, onChanged)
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
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 12
	b.Parent = f
	I_n("UICorner", b).CornerRadius = UDim.new(0, 4)

	t_i(UI_Texts, { object = l, key = key })
	local cI = 1
	local function SyncOption()
		local curV = tostring(getVal() or options[1] or "")
		cI = t_f(options, curV) or 1
		b.Text = options[cI] or curV
	end
	SyncOption()
	t_i(SyncCallbacks, SyncOption)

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
ACB(cPnl, "FireButton", { "Left", "Right" }, function() return Set.Combat.FireMouseButton end, function(v) Set.Combat.FireMouseButton = v end)
ACB(cPnl, "TargetPriority", { "Closest", "LowestHP" }, function() return Set.Combat.TargetPriority end, function(v) Set.Combat.TargetPriority = v end)
ATg(cPnl, "BackstabAssist", function() return Set.Combat.BackstabAssist end, function(v) Set.Combat.BackstabAssist = v end)
ASlWithInput(cPnl, "HitboxExpand", 1, 5, function() return Set.Combat.HitboxScale end, function(v) Set.Combat.HitboxScale = v end, 0.1, true)
ACB(cPnl, "TargetPart", { "Head", "HumanoidRootPart" }, function() return Set.Combat.TargetPart end, function(v) Set.Combat.TargetPart = v end)
for i = 1, 10 do
	ATB(cPnl, "Whitelist", function() return Set.Combat.Whitelist[i] or "" end, function(v) Set.Combat.Whitelist[i] = v end, true, i)
end
ATg(cPnl, "AutoPick", function() return Set.Combat.AutoPickWeapons end, function(v)
	Set.Combat.AutoPickWeapons = v
	if v and Ctx.PickWeapons then Ctx.PickWeapons() end
end)
ACB(cPnl, "Slot1", Wep.Primary or { "Assault Rifle", "None" }, function() return Set.Combat.WeaponSlot1 end, function(v) Set.Combat.WeaponSlot1 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot2", Wep.Secondary or { "Handgun", "None" }, function() return Set.Combat.WeaponSlot2 end, function(v) Set.Combat.WeaponSlot2 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot3", Wep.Melee or { "Fists", "None" }, function() return Set.Combat.WeaponSlot3 end, function(v) Set.Combat.WeaponSlot3 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)
ACB(cPnl, "Slot4", Wep.Utility or { "Grenade", "None" }, function() return Set.Combat.WeaponSlot4 end, function(v) Set.Combat.WeaponSlot4 = v if Ctx.PickWeapons then Ctx.PickWeapons() end end)

-- Movement
ATg(mPnl, "Noclip", function() return Set.Movement.NoclipEnabled end, function(v) Set.Movement.NoclipEnabled = v end)
ATg(mPnl, "AutoRespawn", function() return Set.Movement.AutoRespawn end, function(v) Set.Movement.AutoRespawn = v end)
ATg(mPnl, "AutoWeaponSwitch", function() return Set.Movement.AutoWeaponSwitch end, function(v) Set.Movement.AutoWeaponSwitch = v end)
ACB(mPnl, "WeaponSwitchSlot", { "1", "2", "3", "4" }, function() return Set.Movement.WeaponSlotIndex end, function(v) Set.Movement.WeaponSlotIndex = v end)
ATg(mPnl, "PoseEnabled", function() return Set.Movement.PoseEnabled end, function(v) Set.Movement.PoseEnabled = v end)
ACB(mPnl, "PoseMode", { "Flip", "LieUp", "SpinY" }, function() return Set.Movement.PoseMode end, function(v) Set.Movement.PoseMode = v end)
ASlWithInput(mPnl, "PoseSpeed", 0.1, 10, function() return Set.Movement.PoseSpeed end, function(v) Set.Movement.PoseSpeed = v end, 0.1)
ATg(mPnl, "AutoJoin", function() return Set.Matchmaking.AutoJoin end, function(v)
	Set.Matchmaking.AutoJoin = v
	if v and Ctx.JoinMatch then task.spawn(Ctx.JoinMatch) end
end)
ACB(mPnl, "MatchMode", { "1v1", "2v2", "3v3", "4v4", "5v5", "경쟁 1v1", "경쟁 2v2", "경쟁 3v3" }, function() return Set.Matchmaking.Mode end, function(v) Set.Matchmaking.Mode = v end)

-- Teleport
ATB(tPnl, "TargetName", function() return Set.Teleport.TargetPlayerName end, function(v) Set.Teleport.TargetPlayerName = v end)
AAB(tPnl, "ImmediateTP", function() if Ctx.ImmediateTP then Ctx.ImmediateTP() end end)
ATg(tPnl, "LoopTP", function() return Set.Teleport.LoopTPTo end, function(v) Set.Teleport.LoopTPTo = v end)
ACB(tPnl, "FacingMode", { "None", "LookAt", "MatchDir" }, function() return Set.Teleport.FacingMode end, function(v) Set.Teleport.FacingMode = v end)
ATg(tPnl, "Orbit", function() return Set.Teleport.OrbitTP end, function(v) Set.Teleport.OrbitTP = v end)
ASlWithInput(tPnl, "OrbitRad", 1, 30, function() return Set.Teleport.OrbitRadius end, function(v) Set.Teleport.OrbitRadius = v end, 1)
ASlWithInput(tPnl, "OrbitH", -20, 50, function() return Set.Teleport.OrbitHeight end, function(v) Set.Teleport.OrbitHeight = v end, 1)
ASlWithInput(tPnl, "OrbitSp", 1, 100, function() return Set.Teleport.OrbitSpeed end, function(v) Set.Teleport.OrbitSpeed = v end, 1)
ATg(tPnl, "AutoEnemy", function() return Set.Teleport.AutoEnemyTP end, function(v) Set.Teleport.AutoEnemyTP = v end)
ATB(tPnl, "OffsetX", function() return Set.Teleport.XOffset end, function(v) Set.Teleport.XOffset = tonumber(v) or 0 end)
ATB(tPnl, "OffsetY", function() return Set.Teleport.YOffset end, function(v) Set.Teleport.YOffset = tonumber(v) or 0 end)
ATB(tPnl, "OffsetZ", function() return Set.Teleport.ZOffset end, function(v) Set.Teleport.ZOffset = tonumber(v) or 3 end)
ATg(tPnl, "HemiTP", function() return Set.Teleport.HemiTPEnabled end, function(v) Set.Teleport.HemiTPEnabled = v end)
ATBTarget(tPnl, "HemiTarget", function() return Set.Teleport.HemiTargetName end, function(v) Set.Teleport.HemiTargetName = v end)
ASlWithInput(tPnl, "HemiOffset", -10, 10, function() return Set.Teleport.HemiOffsetDist end, function(v) Set.Teleport.HemiOffsetDist = v end, 0.1)
ASlWithInput(tPnl, "HemiDelay", 0, 5, function() return Set.Teleport.HemiShootDelay end, function(v) Set.Teleport.HemiShootDelay = v end, 0.1)
ATg(tPnl, "AutoShoot", function() return Set.Teleport.HemiAutoShoot end, function(v) Set.Teleport.HemiAutoShoot = v end)
ASlWithInput(tPnl, "AttackTime", 0, 10, function() return Set.Teleport.HemiAttackTime end, function(v) Set.Teleport.HemiAttackTime = v end, 0.1, true)
ASlWithInput(tPnl, "VoidTime", 0, 10, function() return Set.Teleport.HemiVoidTime end, function(v) Set.Teleport.HemiVoidTime = v end, 0.1, true)
ASlWithInput(tPnl, "VoidSpeed", 0, 10000, function() return Set.Teleport.VoidSpinSpeed end, function(v) Set.Teleport.VoidSpinSpeed = v end, 1, true)
ASlWithInput(tPnl, "HemiRad", 0, 10000, function() return Set.Teleport.HemiRadius end, function(v) Set.Teleport.HemiRadius = v end, 10, true)
ASlWithInput(tPnl, "HemiCenter", 0, 10000, function() return Set.Teleport.HemiCenterY end, function(v) Set.Teleport.HemiCenterY = v end, 10, true)
ATg(tPnl, "MultiTP", function() return Set.Teleport.MultiTPEnabled end, function(v) Set.Teleport.MultiTPEnabled = v end)
ASlWithInput(tPnl, "MultiTPSpeed", 1, 10, function() return Set.Teleport.MultiTPSpeed end, function(v) Set.Teleport.MultiTPSpeed = v end, 1)

-- Visuals
ATg(vPnl, "ESP", function() return Set.Visuals.ESPEnabled end, function(v) Set.Visuals.ESPEnabled = v end)
ATg(vPnl, "ESPTeam", function() return Set.Visuals.ESPTeamEnabled end, function(v) Set.Visuals.ESPTeamEnabled = v end)
ACB(vPnl, "ESPTeamColor", EspCols, function() return Set.Visuals.ESPTeamColor end, function(v) Set.Visuals.ESPTeamColor = v end)
ATg(vPnl, "ESPEnemy", function() return Set.Visuals.ESPEnemyEnabled end, function(v) Set.Visuals.ESPEnemyEnabled = v end)
ACB(vPnl, "ESPEnemyColor", EspCols, function() return Set.Visuals.ESPEnemyColor end, function(v) Set.Visuals.ESPEnemyColor = v end)
ATg(vPnl, "ESPLobby", function() return Set.Visuals.ESPLobbyEnabled end, function(v) Set.Visuals.ESPLobbyEnabled = v end)
ACB(vPnl, "ESPLobbyColor", EspCols, function() return Set.Visuals.ESPLobbyColor end, function(v) Set.Visuals.ESPLobbyColor = v end)
ATg(vPnl, "ESPShowHP", function() return Set.Visuals.ESPShowHP end, function(v) Set.Visuals.ESPShowHP = v end)
ATg(vPnl, "ESPShowDist", function() return Set.Visuals.ESPShowDist end, function(v) Set.Visuals.ESPShowDist = v end)
ATg(vPnl, "Crosshair", function() return Set.Visuals.CrosshairEnabled end, function(v) Set.Visuals.CrosshairEnabled = v end)
ASlWithInput(vPnl, "CrosshairSp", 1, 20, function() return Set.Visuals.CrosshairSpeed end, function(v) Set.Visuals.CrosshairSpeed = v end, 1)

-- Config: 새 프리셋 생성 (동명이인 차단)
local createFrame = MkC(cfPnl, 40)
newPresetNameBox = I_n("TextBox")
newPresetNameBox.Size = UDim2.new(1, -108, 0, 26)
newPresetNameBox.Position = UDim2.new(0, 10, 0.5, -13)
newPresetNameBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
newPresetNameBox.PlaceholderText = "새 프리셋 이름"
newPresetNameBox.Text = ""
newPresetNameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
newPresetNameBox.PlaceholderColor3 = Color3.fromRGB(145, 145, 145)
newPresetNameBox.Font = Enum.Font.SourceSansBold
newPresetNameBox.TextSize = 12
newPresetNameBox.ClearTextOnFocus = false
newPresetNameBox.Parent = createFrame
I_n("UICorner", newPresetNameBox).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = newPresetNameBox, key = "PresetNameInput", isPlaceholder = true })

local createBtn = I_n("TextButton")
createBtn.Size = UDim2.new(0, 86, 0, 26)
createBtn.Position = UDim2.new(1, -96, 0.5, -13)
createBtn.BackgroundColor3 = Color3.fromRGB(40, 110, 60)
createBtn.Text = "만들기"
createBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
createBtn.Font = Enum.Font.SourceSansBold
createBtn.TextSize = 12
createBtn.Parent = createFrame
I_n("UICorner", createBtn).CornerRadius = UDim.new(0, 4)
t_i(UI_Texts, { object = createBtn, key = "CreatePreset" })
t_i(Conns, createBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	CreateNewPreset(newPresetNameBox.Text)
end))

-- Config: 위아래 스크롤 프리셋 목록
local listBoxContainer = MkC(cfPnl, 132)
local listHeader = I_n("TextLabel")
listHeader.Size = UDim2.new(1, -20, 0, 18)
listHeader.Position = UDim2.new(0, 10, 0, 4)
listHeader.BackgroundTransparency = 1
listHeader.Text = "저장된 프리셋 목록 (위/아래 스크롤 후 선택)"
listHeader.TextColor3 = Color3.fromRGB(190, 190, 190)
listHeader.Font = Enum.Font.SourceSansBold
listHeader.TextSize = 11
listHeader.TextXAlignment = Enum.TextXAlignment.Left
listHeader.Parent = listBoxContainer

presetScrollFrame = I_n("ScrollingFrame")
presetScrollFrame.Size = UDim2.new(1, -20, 0, 102)
presetScrollFrame.Position = UDim2.new(0, 10, 0, 24)
presetScrollFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
presetScrollFrame.BorderSizePixel = 0
presetScrollFrame.ScrollBarThickness = 4
presetScrollFrame.ScrollingDirection = Enum.ScrollingDirection.Y
presetScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
presetScrollFrame.Parent = listBoxContainer
I_n("UICorner", presetScrollFrame).CornerRadius = UDim.new(0, 4)

presetListLayout = I_n("UIListLayout")
presetListLayout.SortOrder = Enum.SortOrder.LayoutOrder
presetListLayout.Padding = UDim.new(0, 4)
presetListLayout.Parent = presetScrollFrame

presetListPadding = I_n("UIPadding")
presetListPadding.PaddingTop = UDim.new(0, 4)
presetListPadding.PaddingBottom = UDim.new(0, 4)
presetListPadding.PaddingLeft = UDim.new(0, 4)
presetListPadding.PaddingRight = UDim.new(0, 4)
presetListPadding.Parent = presetScrollFrame

t_i(Conns, presetListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	presetScrollFrame.CanvasSize = UDim2.new(0, 0, 0, presetListLayout.AbsoluteContentSize.Y + 8)
end))

RebuildPresetScrollList = function()
	if not presetScrollFrame or not presetScrollFrame.Parent then return end
	for _, ch in ipairs(presetScrollFrame:GetChildren()) do
		if ch:IsA("TextButton") or ch:IsA("TextLabel") then
			ch:Destroy()
		end
	end

	ScanPresetFiles()
	local accent = ThemeColors[Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)

	if #presetList == 0 then
		local emptyLbl = I_n("TextLabel")
		emptyLbl.Size = UDim2.new(1, -8, 0, 28)
		emptyLbl.BackgroundTransparency = 1
		emptyLbl.Text = "저장된 프리셋이 없습니다. 위에서 이름을 적고 '만들기'를 누르세요."
		emptyLbl.TextColor3 = Color3.fromRGB(140, 140, 140)
		emptyLbl.Font = Enum.Font.SourceSans
		emptyLbl.TextSize = 11
		emptyLbl.Parent = presetScrollFrame
		presetScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 36)
		return
	end

	for idx, pName in ipairs(presetList) do
		local itemBtn = I_n("TextButton")
		itemBtn.LayoutOrder = idx
		itemBtn.Size = UDim2.new(1, -8, 0, 26)
		itemBtn.AutoButtonColor = false
		itemBtn.Font = Enum.Font.SourceSansBold
		itemBtn.TextSize = 12
		itemBtn.TextXAlignment = Enum.TextXAlignment.Left
		itemBtn.Parent = presetScrollFrame
		I_n("UICorner", itemBtn).CornerRadius = UDim.new(0, 4)

		local isSel = (selectedPresetName == pName)
		local isAct = (activePresetName == pName)
		local suffix = isAct and "  [적용중]" or ""
		itemBtn.Text = "  " .. pName .. suffix
		itemBtn.BackgroundColor3 = isSel and Color3.fromRGB(52, 56, 66) or Color3.fromRGB(36, 36, 36)
		itemBtn.TextColor3 = isSel and accent or Color3.fromRGB(230, 230, 230)

		t_i(Conns, itemBtn.Activated:Connect(function()
			if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
			selectedPresetName = pName
			RebuildPresetScrollList()
			SetPresetStatus("선택됨: '" .. pName .. "' (불러오기 / 저장 / 삭제 가능)", false)
		end))
	end

	presetScrollFrame.CanvasSize = UDim2.new(0, 0, 0, #presetList * 30 + 8)
end

-- Config: 불러오기 / 수정 저장 / 삭제 버튼 행
local actionRow = I_n("Frame")
actionRow.Size = UDim2.new(1, 0, 0, 38)
actionRow.BackgroundTransparency = 1
actionRow.Parent = cfPnl

local loadBtn = I_n("TextButton")
loadBtn.Size = UDim2.new(0.32, -4, 1, 0)
loadBtn.Position = UDim2.new(0, 0, 0, 0)
loadBtn.BackgroundColor3 = Color3.fromRGB(38, 65, 115)
loadBtn.Text = "불러오기"
loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
loadBtn.Font = Enum.Font.SourceSansBold
loadBtn.TextSize = 12
loadBtn.Parent = actionRow
I_n("UICorner", loadBtn).CornerRadius = UDim.new(0, 5)
t_i(UI_Texts, { object = loadBtn, key = "LoadPreset" })
t_i(Conns, loadBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	LoadPresetByName(selectedPresetName, false)
end))

local saveBtn = I_n("TextButton")
saveBtn.Size = UDim2.new(0.32, -4, 1, 0)
saveBtn.Position = UDim2.new(0.34, 0, 0, 0)
saveBtn.BackgroundColor3 = Color3.fromRGB(40, 95, 55)
saveBtn.Text = "저장"
saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveBtn.Font = Enum.Font.SourceSansBold
saveBtn.TextSize = 12
saveBtn.Parent = actionRow
I_n("UICorner", saveBtn).CornerRadius = UDim.new(0, 5)
t_i(UI_Texts, { object = saveBtn, key = "SavePreset" })
t_i(Conns, saveBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	OverwriteSelectedPreset()
end))

local delBtn = I_n("TextButton")
delBtn.Size = UDim2.new(0.32, -4, 1, 0)
delBtn.Position = UDim2.new(0.68, 0, 0, 0)
delBtn.BackgroundColor3 = Color3.fromRGB(115, 38, 42)
delBtn.Text = "삭제"
delBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
delBtn.Font = Enum.Font.SourceSansBold
delBtn.TextSize = 12
delBtn.Parent = actionRow
I_n("UICorner", delBtn).CornerRadius = UDim.new(0, 5)
t_i(UI_Texts, { object = delBtn, key = "DeletePreset" })
t_i(Conns, delBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	DeleteSelectedPreset()
end))

-- Config: 전체 적용 자동 불러오기 (모든 설정 개별이 아닌 스크립트 전역 기준)
ATg(cfPnl, "GlobalAutoLoadPreset", function() return Set.Visuals.GlobalAutoLoadPreset end, function(v)
	Set.Visuals.GlobalAutoLoadPreset = (v == true)
	if Set.Visuals.GlobalAutoLoadPreset and (not Set.Visuals.GlobalAutoLoadTarget or Set.Visuals.GlobalAutoLoadTarget == "") then
		if selectedPresetName then
			Set.Visuals.GlobalAutoLoadTarget = selectedPresetName
		elseif #presetList > 0 then
			Set.Visuals.GlobalAutoLoadTarget = presetList[1]
		end
	end
	local okSave, errSave = SaveGlobalAutoLoadConfig()
	UpdateAutoLoadTargetButton()
	if not okSave then
		SetPresetStatus("실패: 전체 자동 로드 설정 저장 오류 (" .. tostring(errSave) .. ")", true)
	else
		SetPresetStatus("전체 자동 불러오기: " .. (Set.Visuals.GlobalAutoLoadPreset and ("활성 (" .. tostring(Set.Visuals.GlobalAutoLoadTarget) .. ")") or "비활성"), false)
	end
end)

local autoTargetFrame = MkC(cfPnl, 40)
autoTargetBtn = I_n("TextButton")
autoTargetBtn.Size = UDim2.new(1, -20, 0, 26)
autoTargetBtn.Position = UDim2.new(0, 10, 0.5, -13)
autoTargetBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
autoTargetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoTargetBtn.Font = Enum.Font.SourceSansBold
autoTargetBtn.TextSize = 12
autoTargetBtn.Parent = autoTargetFrame
I_n("UICorner", autoTargetBtn).CornerRadius = UDim.new(0, 4)
UpdateAutoLoadTargetButton()

t_i(Conns, autoTargetBtn.Activated:Connect(function()
	if Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	ScanPresetFiles()
	local candidates = { "" }
	for _, pName in ipairs(presetList) do
		t_i(candidates, pName)
	end
	local curIdx = t_f(candidates, tostring(Set.Visuals.GlobalAutoLoadTarget or "")) or 1
	local nextIdx = curIdx + 1
	if nextIdx > #candidates then nextIdx = 1 end
	Set.Visuals.GlobalAutoLoadTarget = candidates[nextIdx]
	UpdateAutoLoadTargetButton()
	local okSave, errSave = SaveGlobalAutoLoadConfig()
	if not okSave then
		SetPresetStatus("실패: 전체 자동 대상 저장 오류 (" .. tostring(errSave) .. ")", true)
	else
		local tgt = Set.Visuals.GlobalAutoLoadTarget
		SetPresetStatus("전체 자동 대상 변경: " .. (tgt ~= "" and ("'" .. tgt .. "'") or "없음"), false)
	end
end))

-- Config: 실패/상태 안내 표시줄
local statusBox = MkC(cfPnl, 36)
presetStatusLabel = I_n("TextLabel")
presetStatusLabel.Size = UDim2.new(1, -20, 1, 0)
presetStatusLabel.Position = UDim2.new(0, 10, 0, 0)
presetStatusLabel.BackgroundTransparency = 1
presetStatusLabel.Text = "준비됨 (중복 이름 생성 차단 / 선택 후 불러오기·저장·삭제)"
presetStatusLabel.TextColor3 = Color3.fromRGB(165, 220, 185)
presetStatusLabel.Font = Enum.Font.SourceSansBold
presetStatusLabel.TextSize = 11
presetStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
presetStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
presetStatusLabel.Parent = statusBox

RebuildPresetScrollList()

ACB(cfPnl, "LangOpt", { "KO", "EN" }, function() return Set.Visuals.Language end, function(v) Set.Visuals.Language = v RefreshLanguage() end)
ATg(cfPnl, "ProfileVis", function() return Set.Visuals.ProfileVisible end, function(v) Set.Visuals.ProfileVisible = v UpdUIFunc() end)
pXB = ATB(cfPnl, "ProfileX", function() return Set.Visuals.ProfileX end, function(v)
	Set.Visuals.ProfileX = tonumber(v) or 15
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end)
pYB = ATB(cfPnl, "ProfileY", function() return Set.Visuals.ProfileY end, function(v)
	Set.Visuals.ProfileY = tonumber(v) or 45
	PrF.Position = UDim2.new(0, Set.Visuals.ProfileX, 0, Set.Visuals.ProfileY)
end)
ACB(cfPnl, "ThemeColor", { "Green", "Cyan", "Red", "Purple" }, function() return Set.Visuals.ThemeColor end, function(v) Set.Visuals.ThemeColor = v UpdUIFunc() end)
ATg(cfPnl, "AutoLoad", function() return Set.Visuals.AutoScriptLoad end, function(v)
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
	LoadConfig = LdC,
	CreatePreset = CreateNewPreset,
	OverwritePreset = OverwriteSelectedPreset,
	LoadPresetByName = LoadPresetByName,
	DeletePreset = DeleteSelectedPreset,
	SyncAllUI = SyncAllUI
}
Ctx.UpdateUI = UpdUIFunc

-- 스크립트 시작 시 전역 자동 불러오기 적용
if Set.Visuals.GlobalAutoLoadPreset == true and Set.Visuals.GlobalAutoLoadTarget ~= "" then
	LoadPresetByName(Set.Visuals.GlobalAutoLoadTarget, true)
else
	SyncAllUI()
end
