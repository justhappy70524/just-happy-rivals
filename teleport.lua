local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer
local m_s, m_c, m_pi, m_r = math.sin, math.cos, math.pi, math.random
local C_n, C_a = CFrame.new, CFrame.Angles
local V_n, V_z = Vector3.new, Vector3.zero
local s_l = string.lower
local t_i = table.insert
local o_c, t_w, t_s = os.clock, task.wait, task.spawn

local function GetSet()
	return Ctx.Set or (_G.JH_Ctx and _G.JH_Ctx.Set)
end

local Conns = Ctx.Conns or {}
Ctx.Conns = Conns

Ctx.IsAttackingTarget = false
Ctx.IsInVoidPhase = false
Ctx.IsPickingUpDrop = false
Ctx.PhaseLabel = "대기"
Ctx.PhaseRemaining = 0

local CurrentTargetPlayer = nil
local cTP, lTFT, cTarg = nil, 0, nil

local function GSN(n)
	n = s_l(n or "")
	if n == "" then return nil end
	local pa = Players:GetPlayers()
	for i = 1, #pa do
		local p = pa[i]
		if string.sub(s_l(p.Name), 1, #n) == n or string.sub(s_l(p.DisplayName), 1, #n) == n then
			return p
		end
	end
	return nil
end

local function IsValidEnemy(p)
	if Ctx.IsValidEnemy then
		return Ctx.IsValidEnemy(p)
	end
	return p and p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") ~= nil
end

local function InMatch()
	if Ctx.InMatch then
		local ok, res = pcall(Ctx.InMatch)
		if ok and res ~= nil then
			return res
		end
	end
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char ~= nil and hum ~= nil and hum.Health > 0
end

local function IsHemiEnabled(Set)
	local tp = Set and Set.Teleport
	if not tp then return false end
	if tp.HemiTPEnabled or tp.AutoHemiTP or tp.HitAndRun or tp.HitAndRunEnabled or tp.HemiTP then
		return true
	end
	for k, v in pairs(tp) do
		if type(k) == "string" and type(v) == "boolean" and v == true then
			local kl = s_l(k)
			if string.find(kl, "hemi", 1, true) or string.find(kl, "hitandrun", 1, true) or string.find(kl, "void", 1, true) then
				return true
			end
		end
	end
	return false
end

local function GetBestTarget()
	local Set = GetSet()
	if Set and Set.Teleport and Set.Teleport.HemiTargetName and Set.Teleport.HemiTargetName ~= "" then
		local targetPlr = GSN(Set.Teleport.HemiTargetName)
		if targetPlr and IsValidEnemy(targetPlr) then
			local hrp = targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then return hrp, targetPlr end
		end
	end

	local mC = LP.Character
	local mH = mC and mC:FindFirstChild("HumanoidRootPart")
	if not mH then return nil, nil end

	if CurrentTargetPlayer and CurrentTargetPlayer.Parent then
		if IsValidEnemy(CurrentTargetPlayer) then
			local tH = CurrentTargetPlayer.Character and CurrentTargetPlayer.Character:FindFirstChild("HumanoidRootPart")
			if tH then return tH, CurrentTargetPlayer end
		end
	end

	local cP, cPlr, sD = nil, nil, math.huge
	local pa = Players:GetPlayers()
	for i = 1, #pa do
		local p = pa[i]
		if IsValidEnemy(p) then
			local tH = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if tH then
				local d = (tH.Position - mH.Position).Magnitude
				if d < sD then
					sD = d
					cP = tH
					cPlr = p
				end
			end
		end
	end

	CurrentTargetPlayer = cPlr
	return cP, cPlr
end

local function TT()
	if Ctx.IsPickingUpDrop then return end
	local Set = GetSet()
	if not Set or not Set.Teleport then return end
	local mC = LP.Character
	if not mC or not mC:FindFirstChild("HumanoidRootPart") then cTP = nil return end
	local mH = mC.HumanoidRootPart
	local nw = o_c()

	if nw - lTFT > 0.01 then
		lTFT = nw
		if Set.Teleport.AutoEnemyTP then
			cTarg, _ = GetBestTarget()
		else
			local tP = GSN(Set.Teleport.TargetPlayerName)
			cTarg = tP and tP.Character and tP.Character:FindFirstChild("HumanoidRootPart")
		end
	end

	local tP = cTarg
	if tP and tP.Parent and tP.Parent:FindFirstChildOfClass("Humanoid") and tP.Parent:FindFirstChildOfClass("Humanoid").Health > 0 then
		cTP = tP
		mH.AssemblyLinearVelocity = V_z
		mH.AssemblyAngularVelocity = V_z
		if Set.Teleport.OrbitTP then
			local oS = o_c() * (Set.Teleport.OrbitSpeed or 25)
			local rd, hg = Set.Teleport.OrbitRadius or 7, Set.Teleport.OrbitHeight or 10
			local fP = tP.Position + V_n(m_c(oS) * rd, hg, m_s(oS) * rd)
			mH.CFrame = C_n(fP, tP.Position)
		else
			local cC = Workspace.CurrentCamera
			if cC then
				local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
				mH.CFrame = C_n(tP.Position) * C_a(0, cY, 0) * C_n(Set.Teleport.XOffset, Set.Teleport.YOffset, Set.Teleport.ZOffset)
			end
		end
	else
		cTP = nil
	end
end

Ctx.ImmediateTP = TT
Ctx.StepTargetTP = TT
Ctx.GetBestTarget = GetBestTarget

t_i(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and (input.KeyCode == Enum.KeyCode.Nine or input.KeyCode == Enum.KeyCode.KeypadNine) then
		CurrentTargetPlayer = nil
	end
end))

-- 히트앤런(공격 ↔ 허공) 통합 루프
t_s(function()
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then
			Ctx.IsAttackingTarget = false
			Ctx.IsInVoidPhase = false
			Ctx.PhaseLabel = "종료"
			Ctx.PhaseRemaining = 0
			break
		end

		local hemiOn = IsHemiEnabled(Set)
		if hemiOn and InMatch() then
			local mC = LP.Character
			local mH, h = mC and mC:FindFirstChild("HumanoidRootPart"), mC and mC:FindFirstChildOfClass("Humanoid")
			if mH and h and h.Health > 0 then
				local cC = Workspace.CurrentCamera
				local tH, tPlr = GetBestTarget()
				if tH and tH.Parent then
					local tC = tH.Parent
					local partName = (Set.Combat and Set.Combat.TargetPart) or "Head"
					local tHd = tC:FindFirstChild(partName) or tC:FindFirstChild("Head") or tH
					local rd = Set.Teleport.HemiRadius or 5000
					local cY = Set.Teleport.HemiCenterY or 400

					-- [공격 구간]
					Ctx.IsAttackingTarget = true
					Ctx.IsInVoidPhase = false
					Ctx.PhaseLabel = "공격중"

					local attackStart = o_c()
					local attackDuration = tonumber(Set.Teleport.HemiAttackTime) or 1.2
					local shootDelay = tonumber(Set.Teleport.HemiShootDelay) or 0.05
					local offsetVal = tonumber(Set.Teleport.HemiOffsetDist) or 0.5

					while true do
						local elapsed = o_c() - attackStart
						local rem = math.max(0, attackDuration - elapsed)
						Ctx.PhaseRemaining = rem
						if elapsed >= attackDuration then break end
						local curSet = GetSet()
						if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
						if not IsHemiEnabled(curSet) then break end
						if not tPlr or not tPlr.Character or not tPlr.Character:FindFirstChild("HumanoidRootPart") then
							CurrentTargetPlayer = nil
							break
						end
						local humCheck = tPlr.Character:FindFirstChildOfClass("Humanoid")
						if humCheck and humCheck.Health <= 0 then
							CurrentTargetPlayer = nil
							break
						end

						if not Ctx.IsPickingUpDrop then
							pcall(function()
								mH.AssemblyLinearVelocity, mH.AssemblyAngularVelocity = V_z, V_z
								local oS = o_c() * (Set.Teleport.OrbitSpeed or 25)
								local oRad, oHgt = Set.Teleport.OrbitRadius or 5, Set.Teleport.OrbitHeight or 3
								local combinedPos = tHd.Position + V_n(m_c(oS) * oRad, oHgt, m_s(oS) * oRad) + (tH.CFrame.LookVector * offsetVal)

								local lookCFrame = C_n(combinedPos, tHd.Position)
								mH.CFrame = lookCFrame
								if cC then cC.CFrame = lookCFrame end

								if elapsed >= shootDelay then
									VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
									t_w(0.01)
									VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
								end
							end)
						end
						t_w(0.02)
					end
					Ctx.PhaseRemaining = 0

					-- [허공 구간: 공격이 끝난 뒤에만 드롭 TP 허용]
					Ctx.IsAttackingTarget = false
					Ctx.IsInVoidPhase = true
					Ctx.PhaseLabel = "허공"

					local voidStart = o_c()
					local voidDuration = tonumber(Set.Teleport.HemiVoidTime) or 1.0
					local voidSpeed = tonumber(Set.Teleport.VoidSpinSpeed) or 7

					while true do
						local elapsed = o_c() - voidStart
						local rem = math.max(0, voidDuration - elapsed)
						Ctx.PhaseRemaining = rem
						if elapsed >= voidDuration then break end
						local curSet = GetSet()
						if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
						if not Ctx.IsPickingUpDrop then
							pcall(function()
								if tH and tH.Parent then
									local tAngle, pAngle = m_r() * m_pi * 2, m_r() * m_pi * 0.45
									local hX, hY, hZ = m_c(tAngle) * m_c(pAngle) * rd, m_s(pAngle) * rd + cY, m_s(tAngle) * m_c(pAngle) * rd
									local dSP = tH.Position + V_n(hX, hY, hZ)
									mH.AssemblyLinearVelocity, mH.AssemblyAngularVelocity = V_z, V_z
									mH.CFrame = C_n(dSP, tH.Position)
									if cC then cC.CFrame = C_n(dSP, tH.Position) end
								end
							end)
						end
						t_w(1 / math.max(1, voidSpeed * 10))
					end

					Ctx.PhaseRemaining = 0
					Ctx.IsInVoidPhase = false
					Ctx.PhaseLabel = "대기"
				else
					Ctx.IsAttackingTarget = false
					Ctx.IsInVoidPhase = false
					Ctx.PhaseLabel = "타깃 대기"
					Ctx.PhaseRemaining = 0
					CurrentTargetPlayer = nil
					t_w(0.1)
				end
			else
				Ctx.IsAttackingTarget = false
				Ctx.IsInVoidPhase = false
				Ctx.PhaseLabel = "대기"
				Ctx.PhaseRemaining = 0
				t_w(0.2)
			end
		else
			Ctx.IsAttackingTarget = false
			Ctx.IsInVoidPhase = false
			Ctx.PhaseLabel = "대기"
			Ctx.PhaseRemaining = 0
			t_w(0.1)
		end
	end
end)

-- 멀티 타겟 순환 TP
t_s(function()
	local cIdx = 1
	while true do
		local Set = GetSet()
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.Teleport and Set.Teleport.MultiTPEnabled and InMatch() then
			if not Ctx.IsPickingUpDrop then
				pcall(function()
					local mC = LP.Character
					local mH = mC and mC:FindFirstChild("HumanoidRootPart")
					if mH and mC:FindFirstChildOfClass("Humanoid") and mC:FindFirstChildOfClass("Humanoid").Health > 0 then
						local tgs = {}
						local pa = Players:GetPlayers()
						for i = 1, #pa do
							local p = pa[i]
							if IsValidEnemy(p) then
								local tH = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
								if tH then t_i(tgs, tH) end
							end
						end
						if #tgs > 0 then
							if cIdx > #tgs then cIdx = 1 end
							local tH = tgs[cIdx]
							if tH then
								mH.AssemblyLinearVelocity = V_z
								mH.AssemblyAngularVelocity = V_z
								local cC = Workspace.CurrentCamera
								if cC then
									local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
									mH.CFrame = C_n(tH.Position) * C_a(0, cY, 0) * C_n(Set.Teleport.XOffset, Set.Teleport.YOffset, Set.Teleport.ZOffset)
								else
									mH.CFrame = C_n(tH.Position) * C_n(Set.Teleport.XOffset, Set.Teleport.YOffset, Set.Teleport.ZOffset)
								end
							end
							if #tgs > 1 then
								cIdx = cIdx + 1
								if cIdx > #tgs then cIdx = 1 end
							else
								cIdx = 1
							end
						end
					end
				end)
			end
			t_w(1 / (Set.Teleport.MultiTPSpeed or 5))
		else
			t_w(0.1)
		end
	end
end)
