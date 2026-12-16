local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local V_z = Vector3.zero
local C_n = CFrame.new
local s_l = string.lower
local t_w, t_s = task.wait, task.spawn

local function GetSet()
	return Ctx.Set or (_G.JH_Ctx and _G.JH_Ctx.Set)
end

if GetSet() and GetSet().AutoPickup == nil then
	GetSet().AutoPickup = true
end

Ctx.DropTargetType = ""
Ctx.PendingHeal = false

pcall(function()
	local old = CoreGui:FindFirstChild("JH_StatusBottomHUD")
	if old then old:Destroy() end
	local pGui = LP:FindFirstChild("PlayerGui")
	if pGui then
		local old2 = pGui:FindFirstChild("JH_StatusBottomHUD")
		if old2 then old2:Destroy() end
	end
end)

local hudGui = Instance.new("ScreenGui")
hudGui.Name = "JH_StatusBottomHUD"
hudGui.ResetOnSpawn = false
pcall(function() hudGui.Parent = CoreGui end)
if not hudGui.Parent then
	hudGui.Parent = LP:WaitForChild("PlayerGui")
end

local hudFrame = Instance.new("Frame")
hudFrame.Size = UDim2.new(0, 440, 0, 54)
hudFrame.Position = UDim2.new(0.5, -220, 1, -66)
hudFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
hudFrame.BackgroundTransparency = 0.2
hudFrame.BorderSizePixel = 0
hudFrame.Parent = hudGui

local hudCorner = Instance.new("UICorner")
hudCorner.CornerRadius = UDim.new(0, 8)
hudCorner.Parent = hudFrame

local topRow = Instance.new("TextLabel")
topRow.Size = UDim2.new(1, -16, 0, 22)
topRow.Position = UDim2.new(0, 8, 0, 4)
topRow.BackgroundTransparency = 1
topRow.TextColor3 = Color3.fromRGB(240, 245, 255)
topRow.Font = Enum.Font.GothamBold
topRow.TextSize = 12
topRow.TextXAlignment = Enum.TextXAlignment.Center
topRow.Text = "대기 (0.0s) | 대기 중"
topRow.Parent = hudFrame

local botRow = Instance.new("TextLabel")
botRow.Size = UDim2.new(1, -16, 0, 22)
botRow.Position = UDim2.new(0, 8, 0, 26)
botRow.BackgroundTransparency = 1
botRow.TextColor3 = Color3.fromRGB(175, 225, 195)
botRow.Font = Enum.Font.GothamBold
botRow.TextSize = 11
botRow.TextXAlignment = Enum.TextXAlignment.Center
botRow.Text = "체력: 0 / 0 | 힐 필요: 아니오"
botRow.Parent = hudFrame

local function GetDropFolder()
	return Workspace:FindFirstChild("_drop") or Workspace:FindFirstChild("_Drop") or Workspace:FindFirstChild("Drop")
end

local function GetDropPart(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		local pri = inst:FindFirstChild("Primary") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		if pri and pri:IsA("BasePart") then
			return pri
		end
	end
	return nil
end

local function IsHurt(hum)
	if not hum or hum.MaxHealth <= 0 then return false end
	return hum.Health < (hum.MaxHealth - 0.5)
end

local function IsHemiMainEnabled(Set)
	local tp = Set and Set.Teleport
	if not tp then return false end
	return tp.HemiTPEnabled == true
end

local function CanHealInVoidNow(Set)
	if not IsHemiMainEnabled(Set) then
		return false
	end
	if Ctx.IsAttackingTarget then
		return false
	end
	return Ctx.IsInVoidPhase == true
end

local function FindNearestHealDrop()
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local bestPart, bestDist = nil, math.huge
	local folder = GetDropFolder()
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			local nLow = s_l(child.Name)
			if string.find(nLow, "health", 1, true) or string.find(nLow, "heal", 1, true) then
				local part = GetDropPart(child)
				if part then
					local dist = (part.Position - hrp.Position).Magnitude
					if dist < bestDist then
						bestDist = dist
						bestPart = part
					end
				end
			end
		end
	end

	if bestPart then
		return bestPart
	end

	-- 폴더가 없거나 비어 있을 때를 대비해 _drop 계열 하위 파트 탐색
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Primary" and d.Parent then
			local pLow = s_l(d.Parent.Name)
			if string.find(pLow, "health", 1, true) or string.find(pLow, "heal", 1, true) then
				local dist = (d.Position - hrp.Position).Magnitude
				if dist < bestDist then
					bestDist = dist
					bestPart = d
				end
			end
		end
	end
	return bestPart
end

-- 하단 HUD 갱신 루프
t_s(function()
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then
			pcall(function() hudGui:Destroy() end)
			break
		end

		pcall(function()
			local char = LP.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local curHP = hum and math.floor(hum.Health + 0.5) or 0
			local maxHP = hum and math.floor(hum.MaxHealth + 0.5) or 0
			local hurt = IsHurt(hum)
			Ctx.PendingHeal = hurt

			local phaseName = Ctx.PhaseLabel or "대기"
			local rem = tonumber(Ctx.PhaseRemaining) or 0
			local moveMsg = "대기 중"

			if not IsHemiMainEnabled(Set) then
				phaseName = "오프"
				rem = 0
				moveMsg = "히트앤런 꺼짐"
			elseif Ctx.IsPickingUpDrop then
				moveMsg = "힐 먹으러 가는 중"
			elseif hurt and Ctx.IsInVoidPhase then
				moveMsg = "허공 구간 (힐 이동 준비)"
			elseif hurt then
				moveMsg = "체력 감소 (다음 허공 대기)"
			elseif Ctx.IsAttackingTarget then
				moveMsg = "공격 중 (힐 잠금)"
			end

			topRow.Text = string.format("%s (%.1fs)  |  %s", phaseName, rem, moveMsg)
			botRow.Text = string.format("체력: %d / %d  |  힐 필요: %s", curHP, maxHP, hurt and "예" or "아니오")
		end)

		t_w(0.15)
	end
end)

-- 체력 닳았을 때 + 허공 구간일 때만 힐 드롭 TP
t_s(function()
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
			break
		end

		local hurt = false
		pcall(function()
			local char = LP.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hrp and hum and hum.Health > 0 then
				hurt = IsHurt(hum)
				Ctx.PendingHeal = hurt

				if hurt and Set.AutoPickup ~= false and CanHealInVoidNow(Set) then
					local targetPart = FindNearestHealDrop()
					if targetPart and targetPart.Parent then
						Ctx.IsPickingUpDrop = true
						Ctx.DropTargetType = "힐"

						local deadline = os.clock() + 0.25
						while os.clock() < deadline do
							local curSet = GetSet()
							if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
							if not IsHemiMainEnabled(curSet) then break end
							if Ctx.IsAttackingTarget or not Ctx.IsInVoidPhase then break end
							if not IsHurt(hum) then break end
							if not targetPart or not targetPart.Parent then break end

							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							char:PivotTo(C_n(targetPart.Position + Vector3.new(0, 1, 0)))
							t_w(0.02)
						end

						Ctx.IsPickingUpDrop = false
						Ctx.DropTargetType = ""
					end
				end
			end
		end)

		if not hurt then
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
			t_w(0.3)
		else
			t_w(0.08)
		end
	end
end)
