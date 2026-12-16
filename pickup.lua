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
Ctx.CurHP = 0
Ctx.MaxHP = 0
Ctx.CurAmmo = nil
Ctx.MaxAmmo = nil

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
hudFrame.Size = UDim2.new(0, 460, 0, 58)
hudFrame.Position = UDim2.new(0.5, -230, 1, -70)
hudFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
hudFrame.BackgroundTransparency = 0.15
hudFrame.BorderSizePixel = 0
hudFrame.Parent = hudGui

local hudCorner = Instance.new("UICorner")
hudCorner.CornerRadius = UDim.new(0, 8)
hudCorner.Parent = hudFrame

local topRow = Instance.new("TextLabel")
topRow.Size = UDim2.new(1, -16, 0, 24)
topRow.Position = UDim2.new(0, 8, 0, 4)
topRow.BackgroundTransparency = 1
topRow.TextColor3 = Color3.fromRGB(240, 245, 255)
topRow.Font = Enum.Font.GothamBold
topRow.TextSize = 13
topRow.TextXAlignment = Enum.TextXAlignment.Center
topRow.Text = "대기 (0.0s) | 대기 중"
topRow.Parent = hudFrame

local botRow = Instance.new("TextLabel")
botRow.Size = UDim2.new(1, -16, 0, 24)
botRow.Position = UDim2.new(0, 8, 0, 28)
botRow.BackgroundTransparency = 1
botRow.TextColor3 = Color3.fromRGB(175, 225, 195)
botRow.Font = Enum.Font.GothamBold
botRow.TextSize = 12
botRow.TextXAlignment = Enum.TextXAlignment.Center
botRow.Text = "체력: 0 / 0 | 총알: - / -"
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

local function NeedsHeal(hum)
	if not hum then return false end
	-- 최대 체력과 조금이라도 차이나면(예: 100 중 99 이하) 닳은 것으로 판정, 풀피(100/100)는 절대 false
	return hum.Health < (hum.MaxHealth - 0.5)
end

local function ReadAmmoCounts()
	local guiRoot = LP:FindFirstChild("PlayerGui")
	if not guiRoot then return nil, nil end

	local bestCur, bestMax = nil, nil
	for _, g in ipairs(guiRoot:GetDescendants()) do
		if g:IsA("TextLabel") and g.Visible and g.Text ~= "" then
			local txt = g.Text
			if not string.find(txt, "<", 1, true) then
				local curAmmo, maxAmmo = string.match(txt, "^%s*(%d+)%s*/%s*(%d+)%s*$")
				if curAmmo and maxAmmo then
					local cN, mN = tonumber(curAmmo), tonumber(maxAmmo)
					-- 일반 무기 탄창은 보통 최대 탄약이 5 이상이며, 리더보드/미션의 작은 숫자(0/4 등)와 구분
					if cN and mN and mN >= 5 and cN <= mN then
						bestCur, bestMax = cN, mN
						local fName = s_l(g:GetFullName())
						if string.find(fName, "ammo", 1, true) or string.find(fName, "weapon", 1, true) or string.find(fName, "gun", 1, true) then
							return cN, mN
						end
					end
				end
			end
		end
	end
	return bestCur, bestMax
end

local function NeedsAmmo(curAmmo, maxAmmo)
	if curAmmo == nil or maxAmmo == nil then return false end
	return curAmmo <= 0
end

local function CanPickupNow(Set)
	if Ctx.IsAttackingTarget then
		return false
	end
	if Set and Set.Teleport and (Set.Teleport.HemiTPEnabled or Set.Teleport.AutoHemiTP) then
		return Ctx.IsInVoidPhase == true
	end
	return true
end

local function FindNeededDropPart(maxDist, wantHeal, wantAmmo)
	if not wantHeal and not wantAmmo then return nil, nil end

	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil, nil end

	local folder = GetDropFolder()
	if not folder then return nil, nil end

	local bestPart, bestType, bestDist = nil, nil, maxDist or 250
	for _, child in ipairs(folder:GetChildren()) do
		local nLow = s_l(child.Name)
		local isHealth = string.find(nLow, "health", 1, true) or string.find(nLow, "heal", 1, true)
		local isAmmo = string.find(nLow, "ammo", 1, true)

		local matchedType = nil
		if wantHeal and isHealth then
			matchedType = "힐"
		elseif wantAmmo and isAmmo then
			matchedType = "총알"
		end

		if matchedType then
			local part = GetDropPart(child)
			if part then
				local dist = (part.Position - hrp.Position).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestPart = part
					bestType = matchedType
				end
			end
		end
	end
	return bestPart, bestType
end

Ctx.FindNeededDropPart = FindNeededDropPart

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
			local curAmmo, maxAmmo = ReadAmmoCounts()

			Ctx.CurHP = curHP
			Ctx.MaxHP = maxHP
			Ctx.CurAmmo = curAmmo
			Ctx.MaxAmmo = maxAmmo

			local phaseName = Ctx.PhaseLabel or "대기"
			local rem = tonumber(Ctx.PhaseRemaining) or 0
			local moveMsg = "대기 중"
			if Ctx.IsPickingUpDrop and Ctx.DropTargetType and Ctx.DropTargetType ~= "" then
				moveMsg = Ctx.DropTargetType .. " 먹으러 가는 중"
			elseif Ctx.IsAttackingTarget then
				moveMsg = "공격 우선 (드롭 잠금)"
			elseif Ctx.IsInVoidPhase then
				moveMsg = "허공 구간 (필요 시 드롭 가능)"
			end

			topRow.Text = string.format("%s (%.1fs)  |  %s", phaseName, rem, moveMsg)
			if curAmmo ~= nil and maxAmmo ~= nil then
				botRow.Text = string.format("체력: %d / %d  |  총알: %d / %d", curHP, maxHP, curAmmo, maxAmmo)
			else
				botRow.Text = string.format("체력: %d / %d  |  총알: - / -", curHP, maxHP)
			end
		end)

		t_w(0.05)
	end
end)

-- 드롭 픽업 루프
t_s(function()
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
			break
		end

		if Set.AutoPickup ~= false and CanPickupNow(Set) then
			pcall(function()
				local char = LP.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char and hrp and hum and hum.Health > 0 then
					local wantHeal = NeedsHeal(hum)
					local curAmmo, maxAmmo = ReadAmmoCounts()
					local wantAmmo = NeedsAmmo(curAmmo, maxAmmo)

					local targetPart, dropType = FindNeededDropPart(250, wantHeal, wantAmmo)
					if targetPart and targetPart.Parent and dropType then
						Ctx.IsPickingUpDrop = true
						Ctx.DropTargetType = dropType
						local deadline = os.clock() + 0.22
						while os.clock() < deadline do
							local curSet = GetSet()
							if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or curSet.AutoPickup == false then break end
							if Ctx.IsAttackingTarget then break end
							if dropType == "힐" and not NeedsHeal(hum) then break end
							if not targetPart or not targetPart.Parent then break end

							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							char:PivotTo(C_n(targetPart.Position + Vector3.new(0, 1, 0)))
							t_w(0.02)
						end
						Ctx.IsPickingUpDrop = false
						Ctx.DropTargetType = ""
					else
						Ctx.IsPickingUpDrop = false
						Ctx.DropTargetType = ""
					end
				else
					Ctx.IsPickingUpDrop = false
					Ctx.DropTargetType = ""
				end
			end)
		else
			Ctx.IsPickingUpDrop = false
			Ctx.DropTargetType = ""
		end
		t_w(0.1)
	end
end)
