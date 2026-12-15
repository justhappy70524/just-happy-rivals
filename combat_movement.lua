local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer
local s_l = string.lower
local t_i = table.insert
local t_w, t_s, t_d = task.wait, task.spawn, task.delay

local Set = Ctx.Set
local Conns = Ctx.Conns

local function IsWhitelisted(p)
	if not p or not Set or not Set.Combat or not Set.Combat.Whitelist then return false end
	local name = s_l(p.Name)
	local disp = s_l(p.DisplayName)
	for i = 1, 10 do
		local str = Set.Combat.Whitelist[i]
		if str and str ~= "" then
			local clean = s_l(string.gsub(str, "^%s*(.-)%s*$","%1"))
			if clean ~= "" and (name == clean or disp == clean) then
				return true
			end
		end
	end
	return false
end

local function IsEnemy(p)
	if not p or p == LP then return false end
	if Set and Set.Combat and Set.Combat.TeamCheck then
		if LP.Team or p.Team then
			return LP.Team ~= p.Team
		end
	end
	return true
end

local function IvE(p)
	if not p or p == LP then return false end
	if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
	local h = p.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then return false end
	if IsWhitelisted(p) then return false end
	return IsEnemy(p)
end

local function IiM()
	return true
end

local function FWSP()
	if not Set or not Set.Combat or not Set.Combat.AutoPickWeapons or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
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
	if not Set or not Set.Matchmaking or not Set.Matchmaking.AutoJoin or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	pcall(function()
		local r = ReplicatedStorage:FindFirstChild("Remotes")
		local m = r and r:FindFirstChild("Matchmaking")
		local j = m and m:FindFirstChild("JoinQueue")
		if j then
			t_s(function()
				if j:IsA("RemoteFunction") then
					j:InvokeServer(Set.Matchmaking.Mode)
				elseif j:IsA("RemoteEvent") then
					j:FireServer(Set.Matchmaking.Mode)
				end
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

-- 오토 리스폰 (사망 시 스페이스바 연타)
t_s(function()
	while true do
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.Movement and Set.Movement.AutoRespawn then
			pcall(function()
				local c = LP.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 then
					VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
					t_w(0.05)
					VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
				end
			end)
		end
		t_w(0.2)
	end
end)

-- 지정 무기 슬롯 키 반복 연사
t_s(function()
	while true do
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.Movement and Set.Movement.AutoWeaponSwitch then
			pcall(function()
				local slotIdx = tonumber(Set.Movement.WeaponSlotIndex) or 1
				local targetKey = Enum.KeyCode.One
				if slotIdx == 2 then targetKey = Enum.KeyCode.Two
				elseif slotIdx == 3 then targetKey = Enum.KeyCode.Three
				elseif slotIdx == 4 then targetKey = Enum.KeyCode.Four end

				VirtualInputManager:SendKeyEvent(true, targetKey, false, game)
				t_w(0.02)
				VirtualInputManager:SendKeyEvent(false, targetKey, false, game)
			end)
		end
		t_w(0.1)
	end
end)

-- 캐릭터 몸체 자동 회전
t_s(function()
	while true do
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.Movement and Set.Movement.BodySpin then
			pcall(function()
				local c = LP.Character
				local hrp = c and c:FindFirstChild("HumanoidRootPart")
				if hrp then
					local speed = (Set.Movement.BodySpinSpeed or 10) * 0.05
					local _, curY, _ = hrp.CFrame:ToOrientation()
					hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, curY + (Set.Movement.BodySpinDir == "Left" and speed or -speed), 0)
				end
			end)
		end
		t_w(0.03)
	end
end)

-- 마우스 좌클릭 홀드 시 자동 연사
local isMouseDown = false
local isFiringLoopActive = false
local function StartAutoFire()
	if isFiringLoopActive then return end
	isFiringLoopActive = true
	t_s(function()
		while isMouseDown do
			if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
				t_w(0.01)
				VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
			end)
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
	if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then return end
	if Set.Combat and Set.Combat.AutoPickWeapons then
		t_d(0.3, FWSP)
	end
end))
