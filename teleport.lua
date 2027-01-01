local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local vim = nil
pcall(function()
	vim = game:GetService("VirtualInputManager")
end)

local LP = Players.LocalPlayer
local m_s, m_c, m_pi, m_r, m_atan2 = math.sin, math.cos, math.pi, math.random, math.atan2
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
Ctx.PhaseLabel = "오프"
Ctx.PhaseRemaining = 0

local CurrentTargetPlayer = nil
local LockedAttackPlayer = nil
local cTP, lTFT, cTarg = nil, 0, nil
local lastTpLobbyNotify = 0
local expandedParts = {}

local function AimCameraAtWorldPos(worldPos)
	if typeof(worldPos) ~= "Vector3" then return end
	pcall(function()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local origin = cam.CFrame.Position
		if (worldPos - origin).Magnitude > 1e-4 then
			cam.CFrame = C_n(origin, worldPos)
		end
	end)
end

local function SafeMouseClick(btnCode, aimWorldPos)
	if not vim then return end
	if typeof(aimWorldPos) == "Vector3" then
		AimCameraAtWorldPos(aimWorldPos)
	end
	pcall(function()
		local cam = Workspace.CurrentCamera
		local clickX, clickY = 0, 0
		if cam and typeof(aimWorldPos) == "Vector3" then
			local vp = cam.ViewportSize
			local sp, onScreen = cam:WorldToViewportPoint(aimWorldPos)
			if onScreen then
				clickX = math.clamp(math.floor(sp.X + 0.5), 1, math.max(1, math.floor(vp.X - 1)))
				clickY = math.clamp(math.floor(sp.Y + 0.5), 1, math.max(1, math.floor(vp.Y - 1)))
			else
				clickX = math.floor(vp.X * 0.5)
				clickY = math.floor(vp.Y * 0.5)
			end
		elseif cam then
			local vp = cam.ViewportSize
			clickX = math.floor(vp.X * 0.5)
			clickY = math.floor(vp.Y * 0.5)
		end
		vim:SendMouseButtonEvent(clickX, clickY, btnCode, true, game, 0)
		t_w(0.01)
		vim:SendMouseButtonEvent(clickX, clickY, btnCode, false, game, 0)
	end)
end

local function IsGameLoading()
	local pg = LP and LP:FindFirstChild("PlayerGui")
	if pg then
		for _, gui in ipairs(pg:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Enabled then
				local low = s_l(tostring(gui.Name or ""))
				if low == "loadingscreen" or low == "loadinggui" or string.find(low, "transition", 1, true) then
					return true
				end
			end
		end
	end
	return false
end

local function GetFireBtnCode(setObj)
	if Ctx.GetFireMouseButtonCode then
		local ok, code = pcall(Ctx.GetFireMouseButtonCode)
		if ok and (code == 0 or code == 1) then
			return code
		end
	end
	local btn = (setObj and setObj.Combat and setObj.Combat.FireMouseButton) or "Left"
	return (tostring(btn) == "Right") and 1 or 0
end

local function GetFacingMode(setObj)
	local mode = setObj and setObj.Teleport and setObj.Teleport.FacingMode
	if mode == "LookAt" or mode == "MatchDir" then
		return mode
	end
	return "None"
end

local function GetTargetFlatLook(targetHrp)
	if not targetHrp or not targetHrp.Parent then
		return V_n(0, 0, -1)
	end
	local ok, look = pcall(function() return targetHrp.CFrame.LookVector end)
	if not ok or typeof(look) ~= "Vector3" then
		return V_n(0, 0, -1)
	end
	local flat = V_n(look.X, 0, look.Z)
	if flat.Magnitude > 1e-4 then
		return flat.Unit
	end
	return V_n(0, 0, -1)
end

local function GetCharacterYawCFrame(pos, targetHrp, fallbackYaw)
	if targetHrp and targetHrp.Parent then
		local flat = GetTargetFlatLook(targetHrp)
		local yaw = m_atan2(-flat.X, -flat.Z)
		return C_n(pos) * C_a(0, yaw, 0)
	end
	return C_n(pos) * C_a(0, fallbackYaw or 0, 0)
end

local function GetLookAtYawCFrame(pos, targetPos)
	local diff = targetPos - pos
	local flat = V_n(diff.X, 0, diff.Z)
	if flat.Magnitude > 1e-4 then
		return C_n(pos, V_n(targetPos.X, pos.Y, targetPos.Z))
	end
	return C_n(pos)
end

local function ApplyBackstabAlignment(mH, targetHrp, setObj, distOverride)
	if not mH or not mH.Parent or not targetHrp or not targetHrp.Parent then return end
	pcall(function()
		local flatLook = GetTargetFlatLook(targetHrp)
		local backDist = tonumber(distOverride)
		if backDist == nil then
			backDist = math.clamp(tonumber(setObj and setObj.Teleport and setObj.Teleport.ZOffset) or 2.2, 0.8, 50)
		end
		local yOff = math.clamp(tonumber(setObj and setObj.Teleport and setObj.Teleport.YOffset) or 0, -50, 50)
		local xOff = math.clamp(tonumber(setObj and setObj.Teleport and setObj.Teleport.XOffset) or 0, -50, 50)
		local rightVec = V_n(-flatLook.Z, 0, flatLook.X)
		local behindPos = targetHrp.Position - (flatLook * backDist) + (rightVec * xOff) + V_n(0, yOff, 0)
		mH.CFrame = GetCharacterYawCFrame(behindPos, targetHrp, 0)
	end)
end

local function RestoreExpandedHitboxes()
	for part, origSize in pairs(expandedParts) do
		if part and part.Parent and typeof(origSize) == "Vector3" then
			pcall(function()
				part.Size = origSize
			end)
		end
		expandedParts[part] = nil
	end
end

local function UpdateTargetHitboxScale(targetPlr, scale)
	scale = math.clamp(tonumber(scale) or 1.0, 1.0, 10.0)
	if scale <= 1.01 or not targetPlr or not targetPlr.Character then
		if next(expandedParts) ~= nil then
			RestoreExpandedHitboxes()
		end
		return
	end
	local char = targetPlr.Character
	for _, name in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso", "Head" }) do
		local p = char:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			if not expandedParts[p] then
				expandedParts[p] = p.Size
			end
			local desired = expandedParts[p] * scale
			if (p.Size - desired).Magnitude > 0.05 then
				pcall(function()
					p.Size = desired
				end)
			end
		end
	end
end

local function IsScriptUnloaded(Set)
	local s = Set or GetSet()
	return (not s) or (s.Unloaded == true) or (Ctx.Token and _G.JustHappyCurrentToken ~= Ctx.Token)
end

local function HasLobbyKeyword(str)
	local low = s_l(tostring(str or ""))
	if low == "" then return false end
	return string.find(low, "lobby", 1, true) ~= nil
		or string.find(low, "hub", 1, true) ~= nil
		or string.find(low, "waiting", 1, true) ~= nil
		or string.find(low, "shootingrange", 1, true) ~= nil
end

local function IsPlayerInLobbyState(p, isSelf)
	if not p then return true end
	local okL, inLobbyAttr = pcall(function() return p:GetAttribute("InLobby") end)
	local okM, inMatchAttr = pcall(function() return p:GetAttribute("InMatch") end)
	if (okL and inLobbyAttr == true) or (okM and inMatchAttr == false) then
		return true
	end
	if not isSelf then
		if Ctx.IsPlayerInLobby then
			local okLobby, inLobby = pcall(Ctx.IsPlayerInLobby, p)
			if okLobby and inLobby == true then
				return true
			end
		end
		local okS, pState = pcall(function() return p:GetAttribute("State") end)
		local okZ, pZone = pcall(function() return p:GetAttribute("Zone") end)
		if HasLobbyKeyword(okS and pState) or HasLobbyKeyword(okZ and pZone) then
			return true
		end
		local char = p.Character
		if char then
			local okCS, cState = pcall(function() return char:GetAttribute("State") end)
			local okCZ, cZone = pcall(function() return char:GetAttribute("Zone") end)
			if HasLobbyKeyword(okCS and cState)
				or HasLobbyKeyword(okCZ and cZone)
				or HasLobbyKeyword(char.Parent and char.Parent.Name) then
				return true
			end
		end
	end
	return false
end

local function Notify(msg, color)
	if Ctx.SetBottomStatus then
		pcall(Ctx.SetBottomStatus, msg, color)
	end
end

local function GSN(n)
	n = s_l(tostring(n or ""))
	if n == "" then return nil end
	local pa = Players:GetPlayers()
	for i = 1, #pa do
		local p = pa[i]
		if p and string.sub(s_l(tostring(p.Name or "")), 1, #n) == n or string.sub(s_l(tostring(p.DisplayName or "")), 1, #n) == n then
			return p
		end
	end
	return nil
end

local function InMatch()
	if IsScriptUnloaded() or IsGameLoading() then
		return false
	end
	if IsPlayerInLobbyState(LP, true) then
		return false
	end
	local char = LP and LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char ~= nil and hum ~= nil and hum.Health > 0 then
		return true
	end
	if Ctx.InMatch then
		local ok, res = pcall(Ctx.InMatch)
		if ok and type(res) == "boolean" then
			return res
		end
	end
	if Ctx.IsInMatchContext then
		local ok, res = pcall(Ctx.IsInMatchContext)
		if ok and type(res) == "boolean" then
			return res
		end
	end
	return false
end

local function IsValidEnemy(p, myHrp)
	if IsScriptUnloaded() then
		return false
	end
	if not p or p == LP then
		return false
	end
	if not InMatch() then
		return false
	end
	if IsPlayerInLobbyState(p, false) then
		return false
	end
	if Ctx.IsValidEnemy then
		local ok, res = pcall(Ctx.IsValidEnemy, p)
		if ok and type(res) == "boolean" and res == false then
			return false
		end
	end
	local hrpRef = myHrp or (LP and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart"))
	if Ctx.IsValidCombatTarget then
		local ok, res = pcall(Ctx.IsValidCombatTarget, p, hrpRef)
		if ok and type(res) == "boolean" then
			return res
		end
	end
	local char = p.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char ~= nil and hrp ~= nil and hum ~= nil and hum.Health > 0 and char:FindFirstChildOfClass("ForceField") == nil
end

local function ClearTargetState()
	CurrentTargetPlayer = nil
	LockedAttackPlayer = nil
	cTP = nil
	cTarg = nil
	RestoreExpandedHitboxes()
	if Ctx.ResetTargetTrack then
		pcall(Ctx.ResetTargetTrack)
	end
end

local function ShouldDropCurrentTarget(plr, myHrp)
	if not plr then return true end
	if not InMatch() then return true end
	if Ctx.ShouldDropTarget then
		local ok, shouldDrop = pcall(Ctx.ShouldDropTarget, plr, myHrp)
		if ok and shouldDrop == true then
			return true
		end
	end
	return not IsValidEnemy(plr, myHrp)
end

local function IsHemiEnabled(Set)
	local tp = Set and Set.Teleport
	if not tp then return false end
	return tp.HemiTPEnabled == true
end

local function ResetHemiState(label)
	Ctx.IsAttackingTarget = false
	Ctx.IsInVoidPhase = false
	Ctx.PhaseLabel = label or "오프"
	Ctx.PhaseRemaining = 0
end

local function GetBestTarget()
	local mC = LP and LP.Character
	local mH = mC and mC:FindFirstChild("HumanoidRootPart")
	if not mH or not InMatch() then
		ClearTargetState()
		return nil, nil
	end

	local Set = GetSet()
	if Set and Set.Teleport and Set.Teleport.HemiTargetName and Set.Teleport.HemiTargetName ~= "" then
		local targetPlr = GSN(Set.Teleport.HemiTargetName)
		if targetPlr and IsValidEnemy(targetPlr, mH) and not ShouldDropCurrentTarget(targetPlr, mH) then
			local hrp = targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				CurrentTargetPlayer = targetPlr
				return hrp, targetPlr
			end
		end
	end

	if LockedAttackPlayer and LockedAttackPlayer.Parent then
		if ShouldDropCurrentTarget(LockedAttackPlayer, mH) then
			LockedAttackPlayer = nil
			if CurrentTargetPlayer == LockedAttackPlayer then
				CurrentTargetPlayer = nil
			end
		else
			local lH = LockedAttackPlayer.Character and LockedAttackPlayer.Character:FindFirstChild("HumanoidRootPart")
			if lH then
				CurrentTargetPlayer = LockedAttackPlayer
				return lH, LockedAttackPlayer
			end
		end
	else
		LockedAttackPlayer = nil
	end

	if CurrentTargetPlayer and CurrentTargetPlayer.Parent then
		if ShouldDropCurrentTarget(CurrentTargetPlayer, mH) then
			CurrentTargetPlayer = nil
		else
			local tH = CurrentTargetPlayer.Character and CurrentTargetPlayer.Character:FindFirstChild("HumanoidRootPart")
			if tH then return tH, CurrentTargetPlayer end
		end
	else
		CurrentTargetPlayer = nil
	end

	local priority = (Set and Set.Combat and Set.Combat.TargetPriority) or "Closest"
	local cP, cPlr, bestScore = nil, nil, math.huge
	local pa = Players:GetPlayers()
	for i = 1, #pa do
		local p = pa[i]
		if IsValidEnemy(p, mH) then
			local tH = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local tHum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if tH then
				local score = (tH.Position - mH.Position).Magnitude
				if priority == "LowestHP" and tHum then
					score = tHum.Health
				end
				if score < bestScore then
					bestScore = score
					cP = tH
					cPlr = p
				end
			end
		end
	end

	CurrentTargetPlayer = cPlr
	return cP, cPlr
end

t_i(Conns, RunService.RenderStepped:Connect(function()
	local Set = GetSet()
	if IsScriptUnloaded(Set) or IsGameLoading() then
		RestoreExpandedHitboxes()
		return
	end
	pcall(function()
		local scale = (Set and Set.Combat and Set.Combat.HitboxScale) or 1.0
		local activePlr = LockedAttackPlayer or CurrentTargetPlayer
		if scale > 1.01 and activePlr and activePlr.Parent and InMatch() then
			UpdateTargetHitboxScale(activePlr, scale)
		elseif next(expandedParts) ~= nil then
			RestoreExpandedHitboxes()
		end
	end)
end))

local function TT()
	if IsScriptUnloaded() or IsGameLoading() then return end
	if Ctx.IsPickingUpDrop then return end
	if not InMatch() then
		ClearTargetState()
		local now = o_c()
		if now - lastTpLobbyNotify > 2.0 then
			lastTpLobbyNotify = now
			Notify("[로비/비매치] 매치 밖이라 텔레포트 보류", Color3.fromRGB(255, 195, 90))
		end
		return
	end

	local Set = GetSet()
	if not Set or not Set.Teleport then return end
	if not Set.Teleport.OrbitTP and not Set.Teleport.AutoEnemyTP and (not Set.Teleport.TargetPlayerName or Set.Teleport.TargetPlayerName == "") then
		return
	end
	local mC = LP and LP.Character
	if not mC or not mC:FindFirstChild("HumanoidRootPart") then cTP = nil return end
	local mH = mC.HumanoidRootPart
	local nw = o_c()

	if nw - lTFT > 0.02 then
		lTFT = nw
		if Set.Teleport.AutoEnemyTP then
			cTarg, _ = GetBestTarget()
		else
			local tP = GSN(Set.Teleport.TargetPlayerName)
			if tP and IsValidEnemy(tP, mH) and not ShouldDropCurrentTarget(tP, mH) then
				cTarg = tP.Character and tP.Character:FindFirstChild("HumanoidRootPart")
			else
				cTarg = nil
			end
		end
	end

	local tP = cTarg
	if tP and tP.Parent and tP.Parent:FindFirstChildOfClass("Humanoid") and tP.Parent:FindFirstChildOfClass("Humanoid").Health > 0 then
		pcall(function()
			cTP = tP
			mH.AssemblyLinearVelocity = V_z
			mH.AssemblyAngularVelocity = V_z
			local facingMode = GetFacingMode(Set)

			if Set.Combat and Set.Combat.BackstabAssist == true and facingMode == "MatchDir" and not Set.Teleport.OrbitTP then
				ApplyBackstabAlignment(mH, tP, Set)
				return
			end

			if Set.Teleport.OrbitTP then
				local oS = o_c() * math.clamp(tonumber(Set.Teleport.OrbitSpeed) or 25, 0, 200)
				local rd = math.clamp(tonumber(Set.Teleport.OrbitRadius) or 7, 0.5, 200)
				local hg = math.clamp(tonumber(Set.Teleport.OrbitHeight) or 10, -100, 200)
				local fP = tP.Position + V_n(m_c(oS) * rd, hg, m_s(oS) * rd)
				if facingMode == "MatchDir" then
					mH.CFrame = GetCharacterYawCFrame(fP, tP, 0)
				elseif facingMode == "LookAt" then
					mH.CFrame = GetLookAtYawCFrame(fP, tP.Position)
				else
					local _, curY, _ = mH.CFrame:ToOrientation()
					mH.CFrame = C_n(fP) * C_a(0, curY, 0)
				end
			else
				local ox = math.clamp(tonumber(Set.Teleport.XOffset) or 0, -200, 200)
				local oy = math.clamp(tonumber(Set.Teleport.YOffset) or 0, -200, 200)
				local oz = math.clamp(tonumber(Set.Teleport.ZOffset) or 3, -200, 200)
				local offsetVec = V_n(ox, oy, oz)
				if facingMode == "MatchDir" then
					local baseCF = GetCharacterYawCFrame(tP.Position, tP, 0)
					mH.CFrame = baseCF * C_n(offsetVec)
				elseif facingMode == "LookAt" then
					local cC = Workspace.CurrentCamera
					local camYaw = 0
					if cC then
						local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
						camYaw = cY
					end
					local targetPos = (C_n(tP.Position) * C_a(0, camYaw, 0) * C_n(offsetVec)).Position
					mH.CFrame = GetLookAtYawCFrame(targetPos, tP.Position)
				else
					local cC = Workspace.CurrentCamera
					local camYaw = 0
					if cC then
						local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
						camYaw = cY
					end
					mH.CFrame = C_n(tP.Position) * C_a(0, camYaw, 0) * C_n(offsetVec)
				end
			end
		end)
	else
		cTP = nil
	end
end

Ctx.ImmediateTP = TT
Ctx.StepTargetTP = TT
Ctx.GetBestTarget = GetBestTarget

t_i(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and (input.KeyCode == Enum.KeyCode.Nine or input.KeyCode == Enum.KeyCode.KeypadNine) then
		ClearTargetState()
	end
end))

t_s(function()
	while true do
		local Set = GetSet()
		if IsScriptUnloaded(Set) then
			ResetHemiState("종료")
			RestoreExpandedHitboxes()
			break
		end

		if IsGameLoading() then
			ResetHemiState("로딩 대기")
			t_w(0.25)
		elseif not IsHemiEnabled(Set) then
			ResetHemiState("오프")
			t_w(0.08)
		elseif not InMatch() then
			ClearTargetState()
			ResetHemiState("대기")
			t_w(0.15)
		else
			local mC = LP and LP.Character
			local mH, h = mC and mC:FindFirstChild("HumanoidRootPart"), mC and mC:FindFirstChildOfClass("Humanoid")
			if mH and h and h.Health > 0 then
				local tH, tPlr = GetBestTarget()
				if tH and tH.Parent and tPlr and IsValidEnemy(tPlr, mH) then
					LockedAttackPlayer = tPlr
					CurrentTargetPlayer = tPlr

					local tC = tH.Parent
					local partName = (Set.Combat and Set.Combat.TargetPart) or "Head"
					local tHd = tC:FindFirstChild(partName) or tC:FindFirstChild("Head") or tH
					local rd = math.clamp(tonumber(Set.Teleport.HemiRadius) or 5000, 0, 20000)
					local cY = math.clamp(tonumber(Set.Teleport.HemiCenterY) or 400, -5000, 20000)
					local attackDuration = math.clamp(tonumber(Set.Teleport.HemiAttackTime) or 0, 0, 60)
					local voidDuration = math.clamp(tonumber(Set.Teleport.HemiVoidTime) or 0, 0, 60)

					if attackDuration <= 0 and voidDuration <= 0 then
						t_w(0.03)
					end

					if attackDuration > 0 then
						Ctx.IsAttackingTarget = true
						Ctx.IsInVoidPhase = false
						Ctx.PhaseLabel = "공격중"
						Notify(string.format("[히트앤런:공격중] %s", tostring(tPlr.Name)), Color3.fromRGB(120, 255, 160))

						local attackStart = o_c()
						local shootDelay = math.max(0, tonumber(Set.Teleport.HemiShootDelay) or 0)
						local offsetVal = math.clamp(tonumber(Set.Teleport.HemiOffsetDist) or 0.5, -50, 50)
						local targetInvalid = false

						while true do
							local curSet = GetSet()
							if IsScriptUnloaded(curSet) or not IsHemiEnabled(curSet) or IsGameLoading() then
								ResetHemiState("오프")
								break
							end
							if not InMatch() or not tPlr or not tPlr.Parent or not IsValidEnemy(tPlr, mH) or ShouldDropCurrentTarget(tPlr, mH) then
								targetInvalid = true
								break
							end
							local curAtkDur = math.clamp(tonumber(curSet.Teleport.HemiAttackTime) or 0, 0, 60)
							local elapsed = o_c() - attackStart
							local rem = math.max(0, curAtkDur - elapsed)
							Ctx.PhaseRemaining = rem
							if elapsed >= curAtkDur then break end

							local curHrp = tPlr.Character and tPlr.Character:FindFirstChild("HumanoidRootPart")
							local humCheck = tPlr.Character and tPlr.Character:FindFirstChildOfClass("Humanoid")
							if not curHrp or not humCheck or humCheck.Health <= 0 then
								targetInvalid = true
								break
							end
							tH = curHrp
							tHd = tPlr.Character:FindFirstChild(partName) or tPlr.Character:FindFirstChild("Head") or tH

							if not Ctx.IsPickingUpDrop and mH and mH.Parent and tH and tH.Parent and tHd and tHd.Parent then
								pcall(function()
									mH.AssemblyLinearVelocity, mH.AssemblyAngularVelocity = V_z, V_z
									local facingMode = GetFacingMode(curSet)
									if curSet.Combat and curSet.Combat.BackstabAssist == true and facingMode == "MatchDir" then
										ApplyBackstabAlignment(mH, tH, curSet, math.max(0.8, offsetVal))
									else
										local oS = o_c() * math.clamp(tonumber(curSet.Teleport.OrbitSpeed) or 25, 0, 200)
										local oRad = math.clamp(tonumber(curSet.Teleport.OrbitRadius) or 5, 0.5, 200)
										local oHgt = math.clamp(tonumber(curSet.Teleport.OrbitHeight) or 3, -100, 200)
										local combinedPos = tHd.Position + V_n(m_c(oS) * oRad, oHgt, m_s(oS) * oRad) + (tH.CFrame.LookVector * offsetVal)

										if facingMode == "MatchDir" then
											mH.CFrame = GetCharacterYawCFrame(combinedPos, tH, 0)
										elseif facingMode == "LookAt" then
											mH.CFrame = GetLookAtYawCFrame(combinedPos, tHd.Position)
										else
											mH.CFrame = C_n(combinedPos, tHd.Position)
										end
									end
									AimCameraAtWorldPos(tHd.Position)
								end)

								if curSet.Teleport.HemiAutoShoot and elapsed >= shootDelay then
									SafeMouseClick(GetFireBtnCode(curSet), tHd.Position)
								end
							end
							t_w(0.03)
						end

						if targetInvalid then
							if LockedAttackPlayer == tPlr then
								LockedAttackPlayer = nil
							end
							if CurrentTargetPlayer == tPlr then
								CurrentTargetPlayer = nil
							end
						end
					end

					if voidDuration > 0 and IsHemiEnabled(GetSet()) and InMatch() and tPlr and tPlr.Parent and IsValidEnemy(tPlr, mH) then
						Ctx.IsAttackingTarget = false
						Ctx.IsInVoidPhase = true
						Ctx.PhaseLabel = "허공"
						Notify("[히트앤런:허공] 위치 전환 중", Color3.fromRGB(140, 210, 255))

						local voidStart = o_c()

						while true do
							local curSet = GetSet()
							if IsScriptUnloaded(curSet) or not IsHemiEnabled(curSet) or IsGameLoading() then
								ResetHemiState("오프")
								break
							end
							if not InMatch() or not tPlr or not tPlr.Parent or IsPlayerInLobbyState(tPlr, false) then
								ClearTargetState()
								ResetHemiState("대기")
								break
							end
							local curVoidDur = math.clamp(tonumber(curSet.Teleport.HemiVoidTime) or 0, 0, 60)
							local elapsed = o_c() - voidStart
							local rem = math.max(0, curVoidDur - elapsed)
							Ctx.PhaseRemaining = rem
							if elapsed >= curVoidDur then break end
							if not Ctx.IsPickingUpDrop and mH and mH.Parent then
								local curSpd = math.clamp(tonumber(curSet.Teleport.VoidSpinSpeed) or 7, 0.1, 10000)
								pcall(function()
									local anchorHrp = (tPlr and tPlr.Character and tPlr.Character:FindFirstChild("HumanoidRootPart")) or tH
									if anchorHrp and anchorHrp.Parent then
										local curRd = math.clamp(tonumber(curSet.Teleport.HemiRadius) or rd, 0, 20000)
										local curCY = math.clamp(tonumber(curSet.Teleport.HemiCenterY) or cY, -5000, 20000)
										local tAngle, pAngle = m_r() * m_pi * 2, m_r() * m_pi * 0.45
										local hX, hY, hZ = m_c(tAngle) * m_c(pAngle) * curRd, m_s(pAngle) * curRd + curCY, m_s(tAngle) * m_c(pAngle) * curRd
										local dSP = anchorHrp.Position + V_n(hX, hY, hZ)
										mH.AssemblyLinearVelocity, mH.AssemblyAngularVelocity = V_z, V_z
										local facingMode = GetFacingMode(curSet)
										if facingMode == "MatchDir" then
											mH.CFrame = GetCharacterYawCFrame(dSP, anchorHrp, 0)
										elseif facingMode == "LookAt" then
											mH.CFrame = GetLookAtYawCFrame(dSP, anchorHrp.Position)
										else
											mH.CFrame = C_n(dSP, anchorHrp.Position)
										end
									end
								end)
								t_w(math.clamp(1 / math.max(1, curSpd * 10), 0.02, 0.25))
							else
								t_w(0.03)
							end
						end
					end

					if not IsHemiEnabled(GetSet()) then
						ResetHemiState("오프")
					elseif InMatch() then
						Ctx.PhaseRemaining = 0
						Ctx.IsInVoidPhase = false
						Ctx.PhaseLabel = "대기"
					end
				else
					ResetHemiState("타깃 대기")
					ClearTargetState()
					t_w(0.1)
				end
			else
				ResetHemiState("대기")
				t_w(0.2)
			end
		end
	end
end)

t_s(function()
	local cIdx = 1
	while true do
		local Set = GetSet()
		if IsScriptUnloaded(Set) then break end
		if IsGameLoading() then
			t_w(0.25)
		elseif Set.Teleport and Set.Teleport.MultiTPEnabled and not Set.Teleport.HemiTPEnabled and InMatch() then
			if not Ctx.IsPickingUpDrop then
				pcall(function()
					local mC = LP and LP.Character
					local mH = mC and mC:FindFirstChild("HumanoidRootPart")
					if mH and mC:FindFirstChildOfClass("Humanoid") and mC:FindFirstChildOfClass("Humanoid").Health > 0 then
						local tgs = {}
						local pa = Players:GetPlayers()
						for i = 1, #pa do
							local p = pa[i]
							if IsValidEnemy(p, mH) then
								local tH = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
								if tH then t_i(tgs, tH) end
							end
						end
						if #tgs > 0 then
							if cIdx > #tgs then cIdx = 1 end
							local tH = tgs[cIdx]
							if tH and tH.Parent then
								mH.AssemblyLinearVelocity = V_z
								mH.AssemblyAngularVelocity = V_z
								local facingMode = GetFacingMode(Set)
								if Set.Combat and Set.Combat.BackstabAssist == true and facingMode == "MatchDir" then
									ApplyBackstabAlignment(mH, tH, Set)
								else
									local ox = math.clamp(tonumber(Set.Teleport.XOffset) or 0, -200, 200)
									local oy = math.clamp(tonumber(Set.Teleport.YOffset) or 0, -200, 200)
									local oz = math.clamp(tonumber(Set.Teleport.ZOffset) or 3, -200, 200)
									local offsetVec = V_n(ox, oy, oz)
									if facingMode == "MatchDir" then
										local baseCF = GetCharacterYawCFrame(tH.Position, tH, 0)
										mH.CFrame = baseCF * C_n(offsetVec)
									elseif facingMode == "LookAt" then
										local cC = Workspace.CurrentCamera
										local camYaw = 0
										if cC then
											local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
											camYaw = cY
										end
										local targetPos = (C_n(tH.Position) * C_a(0, camYaw, 0) * C_n(offsetVec)).Position
										mH.CFrame = GetLookAtYawCFrame(targetPos, tH.Position)
									else
										local cC = Workspace.CurrentCamera
										if cC then
											local _, cY, _ = cC.CFrame:ToEulerAnglesYXZ()
											mH.CFrame = C_n(tH.Position) * C_a(0, cY, 0) * C_n(offsetVec)
										else
											mH.CFrame = C_n(tH.Position) * C_n(offsetVec)
										end
									end
								end
							end
							if #tgs > 1 then
								cIdx = cIdx + 1
								if cIdx > #tgs then cIdx = 1 end
							else
								cIdx = 1
							end
						else
							cIdx = 1
						end
					end
				end)
			end
			local spd = math.clamp(tonumber(Set.Teleport.MultiTPSpeed) or 5, 0.5, 20)
			t_w(math.clamp(1 / spd, 0.05, 1.0))
		else
			cIdx = 1
			t_w(0.1)
		end
	end
end)
