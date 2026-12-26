local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

Ctx.Set = Ctx.Set or {}
Ctx.Conns = Ctx.Conns or {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local vim = nil
pcall(function()
	vim = game:GetService("VirtualInputManager")
end)

local LP = Players.LocalPlayer
local s_l = string.lower
local t_i = table.insert
local t_w, t_s, t_d = task.wait, task.spawn, task.delay

local Set = Ctx.Set
local Conns = Ctx.Conns

local lastLobbyNotifyState = nil
local simAngle = 0
local lastPoseClock = os.clock()
local origAutoRotate = nil
local wasPoseActive = false

local function SafeSendKey(isDown, keyCode)
	if not vim then return end
	pcall(function()
		vim:SendKeyEvent(isDown == true, keyCode, false, game)
	end)
end

local function SafeSendMouse(btnCode, isDown)
	if not vim then return end
	pcall(function()
		vim:SendMouseButtonEvent(0, 0, btnCode, isDown == true, game, 0)
	end)
end

local function GetFireMouseButtonCode()
	local btn = (Set and Set.Combat and Set.Combat.FireMouseButton) or "Left"
	if tostring(btn) == "Right" then
		return 1
	end
	return 0
end

Ctx.GetFireMouseButtonCode = GetFireMouseButtonCode

local function IsScriptUnloaded()
	return (not Set) or (Set.Unloaded == true) or (Ctx.Token and _G.JustHappyCurrentToken ~= Ctx.Token)
end

local function HasLobbyKeyword(str)
	local low = s_l(tostring(str or ""))
	if low == "" then return false end
	return string.find(low, "lobby", 1, true) ~= nil
		or string.find(low, "hub", 1, true) ~= nil
		or string.find(low, "waiting", 1, true) ~= nil
		or string.find(low, "shootingrange", 1, true) ~= nil
		or string.find(low, "safe", 1, true) ~= nil
		or string.find(low, "spawn", 1, true) ~= nil
		or string.find(low, "menu", 1, true) ~= nil
end

local function Notify(msg, color)
	if Ctx.SetBottomStatus then
		pcall(Ctx.SetBottomStatus, msg, color)
	end
end

local function IsWhitelisted(p)
	if not p or not Set or not Set.Combat or not Set.Combat.Whitelist then return false end
	local name = s_l(tostring(p.Name or ""))
	local disp = s_l(tostring(p.DisplayName or ""))
	for i = 1, 10 do
		local str = Set.Combat.Whitelist[i]
		if str and str ~= "" then
			local clean = s_l(string.gsub(tostring(str), "^%s*(.-)%s*$", "%1"))
			if clean ~= "" and (name == clean or disp == clean) then
				return true
			end
		end
	end
	return false
end

local function IsSameTeamByIdOrTeam(p)
	if not p or not LP then return false end
	if p == LP then return true end

	local ok1, myTeamId = pcall(function() return LP:GetAttribute("TeamID") end)
	local ok2, theirTeamId = pcall(function() return p:GetAttribute("TeamID") end)

	if ok1 and ok2 and type(myTeamId) == "string" and type(theirTeamId) == "string"
		and myTeamId ~= "" and theirTeamId ~= "" then
		return myTeamId == theirTeamId
	end

	if LP.Team and p.Team then
		return LP.Team == p.Team
	end

	return false
end

local function IsEnemy(p)
	if not p or p == LP then return false end
	if Ctx.IsEnemy then
		local ok, res = pcall(Ctx.IsEnemy, p)
		if ok and type(res) == "boolean" then
			return res
		end
	end
	return not IsSameTeamByIdOrTeam(p)
end

local function IiM()
	if IsScriptUnloaded() then
		return false
	end

	if Ctx.IsInMatchContext then
		local okMatch, inMatch = pcall(Ctx.IsInMatchContext)
		if okMatch and type(inMatch) == "boolean" then
			lastLobbyNotifyState = inMatch and "in_match" or "ctx_lobby"
			return inMatch
		end
	end

	if Ctx.IsPlayerInLobby then
		local okLobby, inLobby = pcall(Ctx.IsPlayerInLobby, LP)
		if okLobby and inLobby == true then
			if lastLobbyNotifyState ~= "ctx_lobby" then
				lastLobbyNotifyState = "ctx_lobby"
				Notify("[로비/비매치] 로비 상태 감지 -> 전투/이동 보류", Color3.fromRGB(255, 195, 90))
			end
			return false
		end
	end

	local okL, inLobbyAttr = pcall(function() return LP:GetAttribute("InLobby") end)
	local okM, inMatchAttr = pcall(function() return LP:GetAttribute("InMatch") end)
	if (okL and inLobbyAttr == true) or (okM and inMatchAttr == false) then
		if lastLobbyNotifyState ~= "attr_lobby" then
			lastLobbyNotifyState = "attr_lobby"
			Notify("[로비/비매치] 로비 속성 감지 -> 전투/이동 보류", Color3.fromRGB(255, 195, 90))
		end
		return false
	end

	local char = LP.Character
	if char then
		local okS, stAttr = pcall(function() return char:GetAttribute("State") end)
		local okZ, znAttr = pcall(function() return char:GetAttribute("Zone") end)
		if HasLobbyKeyword(okS and stAttr) or HasLobbyKeyword(okZ and znAttr) or HasLobbyKeyword(char.Parent and char.Parent.Name) then
			if lastLobbyNotifyState ~= "char_lobby" then
				lastLobbyNotifyState = "char_lobby"
				Notify("[로비/비매치] 캐릭터가 로비 구역에 있음", Color3.fromRGB(255, 195, 90))
			end
			return false
		end
	end

	lastLobbyNotifyState = "in_match"
	return true
end

local function IvE(p)
	if IsScriptUnloaded() then return false end
	if not p or p == LP then return false end
	if not IiM() then return false end

	local myChar = LP.Character
	local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")

	if Ctx.IsValidCombatTarget then
		local ok, valid = pcall(Ctx.IsValidCombatTarget, p, myHrp)
		if ok and type(valid) == "boolean" then
			return valid
		end
	end

	if Ctx.IsPlayerInLobby then
		local okLobby, targetInLobby = pcall(Ctx.IsPlayerInLobby, p)
		if okLobby and targetInLobby == true then
			Notify(string.format("[로비 제외] %s (로비 구역/상태)", tostring(p.Name)), Color3.fromRGB(255, 175, 90))
			return false
		end
	end

	if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
	local h = p.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then return false end
	if p.Character:FindFirstChildOfClass("ForceField") then
		Notify(string.format("[무적 제외] %s (ForceField 활성)", tostring(p.Name)), Color3.fromRGB(255, 175, 90))
		return false
	end
	local okPS, pState = pcall(function() return p:GetAttribute("State") end)
	local okPZ, pZone = pcall(function() return p:GetAttribute("Zone") end)
	local okCS, cState = pcall(function() return p.Character:GetAttribute("State") end)
	local okCZ, cZone = pcall(function() return p.Character:GetAttribute("Zone") end)
	if HasLobbyKeyword(okPS and pState) or HasLobbyKeyword(okPZ and pZone) or HasLobbyKeyword(okCS and cState) or HasLobbyKeyword(okCZ and cZone) then
		Notify(string.format("[로비 제외] %s (로비/구역 단서)", tostring(p.Name)), Color3.fromRGB(255, 175, 90))
		return false
	end
	if IsWhitelisted(p) then return false end
	return IsEnemy(p)
end

local function FWSP()
	if IsScriptUnloaded() or not Set or not Set.Combat or not Set.Combat.AutoPickWeapons then return end
	pcall(function()
		local r = ReplicatedStorage:FindFirstChild("Remotes")
		local re = r and r:FindFirstChild("Replication")
		local f = re and re:FindFirstChild("Fighter")
		local p = f and f:FindFirstChild("PickWeapons")
		if p and p:IsA("RemoteEvent") then
			p:FireServer({
				Set.Combat.WeaponSlot1,
				Set.Combat.WeaponSlot2,
				Set.Combat.WeaponSlot3,
				Set.Combat.WeaponSlot4
			})
		end
	end)
end

local function FMP()
	if IsScriptUnloaded() or not Set or not Set.Matchmaking or not Set.Matchmaking.AutoJoin then return end
	pcall(function()
		local r = ReplicatedStorage:FindFirstChild("Remotes")
		local m = r and r:FindFirstChild("Matchmaking")
		local j = m and m:FindFirstChild("JoinQueue")
		if j then
			t_s(function()
				if IsScriptUnloaded() then return end
				pcall(function()
					if j:IsA("RemoteFunction") then
						j:InvokeServer(Set.Matchmaking.Mode)
					elseif j:IsA("RemoteEvent") then
						j:FireServer(Set.Matchmaking.Mode)
					end
				end)
			end)
		end
	end)
end

Ctx.IsWhitelisted = IsWhitelisted
Ctx.IsEnemy = IsEnemy
Ctx.IsValidEnemy = IvE
Ctx.InMatch = IiM
Ctx.PickWeapons = FWSP
Ctx.JoinMatch = FMP

local function GetCharParts()
	local char = LP and LP.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then return nil end
	return char, hum, hrp
end

local function SaveOriginals(hum)
	if hum and origAutoRotate == nil then
		pcall(function() origAutoRotate = hum.AutoRotate end)
	end
end

local function RestorePoseCharacter(hum, hrp)
	pcall(function()
		if hum and hum.Parent then
			hum.AutoRotate = (origAutoRotate ~= nil) and origAutoRotate or true
			hum.PlatformStand = false
		end
		if hrp and hrp.Parent then
			hrp.Anchored = false
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
	end)
end

local function ApplyAntiAimPose()
	if IsScriptUnloaded() then
		if wasPoseActive then
			wasPoseActive = false
			local _, hum, hrp = GetCharParts()
			RestorePoseCharacter(hum, hrp)
		end
		return
	end

	local mv = Set and Set.Movement
	local active = (mv and mv.PoseEnabled == true)

	if not active then
		lastPoseClock = os.clock()
		if wasPoseActive then
			wasPoseActive = false
			local _, hum, hrp = GetCharParts()
			RestorePoseCharacter(hum, hrp)
		end
		return
	end

	local now = os.clock()
	local dt = math.clamp(now - lastPoseClock, 0, 0.1)
	lastPoseClock = now

	local speedMult = math.clamp(tonumber(mv.PoseSpeed) or 1.0, 0, 20)
	simAngle = (simAngle + dt * 4.0 * speedMult) % (math.pi * 2)

	local _, hum, hrp = GetCharParts()
	if not hum or not hrp then return end

	SaveOriginals(hum)
	wasPoseActive = true

	local mode = string.upper(tostring(mv.PoseMode or "FLIP"))
	pcall(function()
		hum.AutoRotate = false
		hum.PlatformStand = false

		local curPos = hrp.CFrame.Position
		hrp.Anchored = false
		hrp.AssemblyAngularVelocity = Vector3.zero

		if mode == "FLIP" then
			hrp.CFrame = CFrame.new(curPos) * CFrame.Angles(0, 0, math.pi)
		elseif mode == "LIEUP" or mode == "LIE_UP" then
			hrp.CFrame = CFrame.new(curPos) * CFrame.Angles(math.pi * 0.5, 0, 0)
		elseif mode == "SPINY" or mode == "SPIN_Y" then
			hrp.CFrame = CFrame.new(curPos) * CFrame.Angles(0, simAngle, 0)
		else
			hrp.CFrame = CFrame.new(curPos) * CFrame.Angles(0, 0, math.pi)
		end
	end)
end

t_i(Conns, RunService.Stepped:Connect(ApplyAntiAimPose))
t_i(Conns, RunService.RenderStepped:Connect(ApplyAntiAimPose))

t_s(function()
	while true do
		if IsScriptUnloaded() then break end
		if Set.Movement and Set.Movement.AutoRespawn then
			pcall(function()
				local c = LP and LP.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 then
					SafeSendKey(true, Enum.KeyCode.Space)
					t_w(0.05)
					SafeSendKey(false, Enum.KeyCode.Space)
				end
			end)
		end
		t_w(0.2)
	end
end)

t_s(function()
	while true do
		if IsScriptUnloaded() then break end
		if Set.Movement and Set.Movement.AutoWeaponSwitch and IiM() then
			pcall(function()
				local slotIdx = tonumber(Set.Movement.WeaponSlotIndex) or 1
				local targetKey = Enum.KeyCode.One
				if slotIdx == 2 then targetKey = Enum.KeyCode.Two
				elseif slotIdx == 3 then targetKey = Enum.KeyCode.Three
				elseif slotIdx == 4 then targetKey = Enum.KeyCode.Four end

				SafeSendKey(true, targetKey)
				t_w(0.02)
				SafeSendKey(false, targetKey)
			end)
		end
		t_w(0.1)
	end
end)

local isMouseDown = false
local isFiringLoopActive = false
local function StartAutoFire()
	if isFiringLoopActive then return end
	isFiringLoopActive = true
	t_s(function()
		while isMouseDown do
			if IsScriptUnloaded() then break end
			if IiM() then
				local btnCode = GetFireMouseButtonCode()
				SafeSendMouse(btnCode, true)
				t_w(0.01)
				SafeSendMouse(btnCode, false)
			end
			t_w(0.01)
		end
		isFiringLoopActive = false
	end)
end

t_i(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.UserInputType == Enum.UserInputType.MouseButton1 then
		isMouseDown = true
		StartAutoFire()
	end
end))

t_i(Conns, UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		isMouseDown = false
	end
end))

t_i(Conns, LP.CharacterAdded:Connect(function()
	if IsScriptUnloaded() then return end
	origAutoRotate = nil
	wasPoseActive = false
	lastLobbyNotifyState = nil
	if Ctx.ResetTargetTrack then
		pcall(Ctx.ResetTargetTrack)
	end
	if Set.Combat and Set.Combat.AutoPickWeapons then
		t_d(0.3, FWSP)
	end
end))
