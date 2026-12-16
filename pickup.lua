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
Ctx.IsPickingUpDrop = false
Ctx.LastHealResult = "아직 시도 없음"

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
topRow.Text = "오프 (0.0s) | 히트앤런 꺼짐"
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

local function IsHealName(nameStr)
	local low = s_l(nameStr or "")
	return string.find(low, "health", 1, true) ~= nil
		or string.find(low, "heal", 1, true) ~= nil
		or string.find(low, "med", 1, true) ~= nil
end

local function FindNearestHealDrop(hrp)
	if not hrp then return nil, "HRP 없음" end

	local folder = GetDropFolder()
	local bestPart, bestDist = nil, math.huge

	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if IsHealName(child.Name) then
				local part = GetDropPart(child)
				if part then
					local d = (part.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestPart = part
					end
				end
			end
		end
	end

	if bestPart then
		return bestPart, nil
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Parent and IsHealName(desc.Parent.Name) then
			local d = (desc.Position - hrp.Position).Magnitude
			if d < bestDist then
				bestDist = d
				bestPart = desc
			end
		end
	end

	if bestPart then
		return bestPart, nil
	end

	if not folder then
		return nil, "드롭 폴더(_drop/_Drop/Drop) 및 힐 파트 없음"
	end
	return nil, "드롭 폴더 내 힐 아이템 없음"
end

local function IsHurt(hum)
	if not hum or hum.MaxHealth <= 0 then return false end
	return hum.Health > 0 and hum.Health < (hum.MaxHealth - 0.5)
end

local function TryHealInVoid(char, hrp, hum)
	local part, findErr = FindNearestHealDrop(hrp)
	if not part or not part.Parent then
		Ctx.LastHealResult = "실패: " .. (findErr or "힐 드롭 없음")
		return false
	end

	local beforeHP = hum.Health
	Ctx.IsPickingUpDrop = true
	Ctx.DropTargetType = "힐"

	for _ = 1, 8 do
		local curSet = GetSet()
		if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if not (curSet.Teleport and curSet.Teleport.HemiTPEnabled == true) then break end
		if Ctx.IsAttackingTarget or not Ctx.IsInVoidPhase then break end
		if not part or not part.Parent or not IsHurt(hum) then break end

		pcall(function()
			hrp.AssemblyLinearVelocity = V_z
			hrp.AssemblyAngularVelocity = V_z
			char:PivotTo(C_n(part.Position + Vector3.new(0, 1.2, 0)))
		end)
		t_w(0.03)
		if hum.Health > beforeHP + 0.1 or hum.Health >= hum.MaxHealth - 0.5 then
			break
		end
	end

	Ctx.IsPickingUpDrop = false
	Ctx.DropTargetType = ""

	local afterHP = hum.Health
	if afterHP > beforeHP + 0.1 then
		Ctx.LastHealResult = string.format("성공: %.0f -> %.0f (+%.0f)", beforeHP, afterHP, afterHP - beforeHP)
		return true
	end

	Ctx.LastHealResult = string.format("실패: 체력 변화 없음 (%.0f -> %.0f)", beforeHP, afterHP)
	return false
end

t_s(function()
	local lastAttemptClock = 0
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
			pcall(function() hudGui:Destroy() end)
			break
		end

		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hurt = IsHurt(hum)
		local hemiOn = (Set.Teleport and Set.Teleport.HemiTPEnabled == true)
		local inVoid = (Ctx.IsInVoidPhase == true)
		local attacking = (Ctx.IsAttackingTarget == true)

		if hurt and Set.AutoPickup ~= false and hemiOn and inVoid and not attacking and char and hrp and hum then
			if os.clock() - lastAttemptClock >= 0.45 then
				lastAttemptClock = os.clock()
				TryHealInVoid(char, hrp, hum)
			end
		elseif not inVoid then
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
		end

		pcall(function()
			local curHP = hum and math.floor(hum.Health + 0.5) or 0
			local maxHP = hum and math.floor(hum.MaxHealth + 0.5) or 0
			local phaseName = Ctx.PhaseLabel or "대기"
			local rem = tonumber(Ctx.PhaseRemaining) or 0
			local moveMsg = "대기 중"

			if not hemiOn then
				phaseName = "오프"
				rem = 0
				moveMsg = "히트앤런 꺼짐"
			elseif Ctx.IsPickingUpDrop then
				moveMsg = "힐 먹으러 가는 중"
			elseif hurt and inVoid and not attacking then
				moveMsg = "허공 구간 (힐 시도)"
			elseif hurt and attacking then
				moveMsg = "공격 중 (다음 허공 대기)"
			elseif hurt then
				moveMsg = "체력 감소 (허공 대기)"
			elseif attacking then
				moveMsg = "공격 중"
			end

			topRow.Text = string.format("%s (%.1fs)  |  %s", phaseName, rem, moveMsg)
			botRow.Text = string.format("체력: %d / %d  |  힐 필요: %s", curHP, maxHP, hurt and "예" or "아니오")
		end)

		t_w(hurt and 0.08 or 0.2)
	end
end)
