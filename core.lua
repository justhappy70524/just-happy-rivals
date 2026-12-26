local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

Ctx.Set = Ctx.Set or {}
Ctx.Conns = Ctx.Conns or {}
Ctx.UI = Ctx.UI or {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local m_rd, m_ro = math.rad, math.round
local C_n, C_a = CFrame.new, CFrame.Angles
local V_n, V_z = Vector3.new, Vector3.zero
local t_i, t_c = table.insert, table.clear
local t_w, t_s, t_d = task.wait, task.spawn, task.delay
local I_n = Instance.new
local s_l = string.lower

local Set = Ctx.Set
local Conns = Ctx.Conns

local hasDrawing = false
pcall(function()
	if Drawing and type(Drawing.new) == "function" then
		hasDrawing = true
	end
end)

local ESPColorPalette = {
	Red = Color3.fromRGB(255, 45, 45),
	Green = Color3.fromRGB(45, 235, 110),
	Blue = Color3.fromRGB(45, 140, 255),
	Yellow = Color3.fromRGB(255, 220, 45),
	Cyan = Color3.fromRGB(45, 235, 235),
	Purple = Color3.fromRGB(175, 85, 255),
	White = Color3.fromRGB(245, 245, 245),
	Black = Color3.fromRGB(12, 12, 14)
}

local function ResolveESPColor(colorName, fallback)
	if typeof(colorName) == "Color3" then return colorName end
	local key = tostring(colorName or "")
	return ESPColorPalette[key] or fallback
end

local statusGui, statusLabel
local lastStatusText = ""
local lastStatusClock = 0

local function IsUnloaded()
	return (not Set) or (Set.Unloaded == true) or (Ctx.Token and _G.JustHappyCurrentToken ~= Ctx.Token)
end

local function GetSafeEnvId(plr)
	if not plr or not plr.GetAttribute then return nil end
	local ok, val = pcall(function()
		return plr:GetAttribute("EnvironmentID")
	end)
	if not ok or val == nil then return nil end
	local s = tostring(val)
	if s == "" then return nil end
	return s
end

local function GetSafeTeamId(plr)
	if not plr or not plr.GetAttribute then return nil end
	local ok, val = pcall(function()
		return plr:GetAttribute("TeamID")
	end)
	if not ok or type(val) ~= "string" or val == "" then return nil end
	return val
end

local function HasDuelOrMatchTag(plr)
	if not plr or not plr.GetAttribute then return false end
	local okInMatch, inMatchAttr = pcall(function()
		return plr:GetAttribute("InMatch")
	end)
	if okInMatch and inMatchAttr == true then
		return true
	end
	local ok, spec = pcall(function()
		return plr:GetAttribute("SpectatingDuelObjectID")
	end)
	if ok and spec ~= nil and tostring(spec) ~= "" then
		return true
	end
	return false
end

local function IsSameTeam(targetPlayer)
	if not targetPlayer or not LP then
		return false
	end
	if targetPlayer == LP then
		return true
	end

	local myTeamId = GetSafeTeamId(LP)
	local theirTeamId = GetSafeTeamId(targetPlayer)

	if myTeamId and theirTeamId then
		return myTeamId == theirTeamId
	end

	if LP.Team and targetPlayer.Team then
		return LP.Team == targetPlayer.Team
	end

	return false
end

local function IsEnemy(targetPlayer)
	if not targetPlayer or targetPlayer == LP then
		return false
	end
	return not IsSameTeam(targetPlayer)
end

Ctx.IsSameTeam = IsSameTeam
Ctx.IsEnemy = IsEnemy

local function EnsureBottomStatusGui()
	if IsUnloaded() then return nil end
	if statusLabel and statusLabel.Parent then
		return statusLabel
	end

	pcall(function()
		local oldCore = CoreGui:FindFirstChild("JH_BottomStatusGui")
		if oldCore then oldCore:Destroy() end
		local pg = LP and LP:FindFirstChild("PlayerGui")
		if pg and pg:FindFirstChild("JH_BottomStatusGui") then
			pg.JH_BottomStatusGui:Destroy()
		end
	end)

	local gui = I_n("ScreenGui")
	gui.Name = "JH_BottomStatusGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	pcall(function() gui.Parent = CoreGui end)
	if not gui.Parent then
		local pg = LP and LP:FindFirstChild("PlayerGui")
		if pg then gui.Parent = pg end
	end

	local bar = I_n("Frame")
	bar.Name = "StatusBar"
	bar.AnchorPoint = Vector2.new(1, 1)
	bar.Position = UDim2.new(1, -20, 1, -18)
	bar.Size = UDim2.new(0, 460, 0, 28)
	bar.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	bar.BackgroundTransparency = 0.25
	bar.BorderSizePixel = 0
	bar.Parent = gui

	local corner = I_n("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = bar

	local stroke = I_n("UIStroke")
	stroke.Color = Color3.fromRGB(70, 85, 110)
	stroke.Thickness = 1
	stroke.Transparency = 0.4
	stroke.Parent = bar

	local lbl = I_n("TextLabel")
	lbl.Name = "StatusLabel"
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 8, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = Color3.fromRGB(255, 225, 120)
	lbl.TextXAlignment = Enum.TextXAlignment.Right
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = "[위치] 확인 중"
	lbl.Parent = bar

	statusGui = gui
	statusLabel = lbl
	return statusLabel
end

local function SetBottomStatus(msg, color)
	if IsUnloaded() then return end
	local text = tostring(msg or "")
	if text == "" then return end

	local now = os.clock()
	if text == lastStatusText and (now - lastStatusClock) < 0.8 then
		return
	end
	lastStatusText = text
	lastStatusClock = now

	Ctx.LastStatus = text

	pcall(function()
		local lbl = EnsureBottomStatusGui()
		if lbl then
			lbl.Text = text
			lbl.TextColor3 = color or Color3.fromRGB(255, 225, 120)
		end
	end)
end

Ctx.SetBottomStatus = SetBottomStatus
Ctx.NotifyStatus = SetBottomStatus

local function HasLobbyKeyword(str)
	local low = s_l(tostring(str or ""))
	if low == "" then return false end
	return string.find(low, "lobby", 1, true) ~= nil
		or string.find(low, "hub", 1, true) ~= nil
		or string.find(low, "waiting", 1, true) ~= nil
		or string.find(low, "shootingrange", 1, true) ~= nil
		or string.find(low, "menu", 1, true) ~= nil
end

local function IsPlayerInLobbyState(plr)
	if not plr then return true end
	local okL, inLobbyAttr = pcall(function() return plr:GetAttribute("InLobby") end)
	local okM, inMatchAttr = pcall(function() return plr:GetAttribute("InMatch") end)
	if (okL and inLobbyAttr == true) or (okM and inMatchAttr == false) then
		return true
	end

	local char = plr.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return true
	end

	local okS, stAttr = pcall(function() return char:GetAttribute("State") end)
	local okZ, znAttr = pcall(function() return char:GetAttribute("Zone") end)
	local okA, arAttr = pcall(function() return char:GetAttribute("Area") end)
	if HasLobbyKeyword(okS and stAttr)
		or HasLobbyKeyword(okZ and znAttr)
		or HasLobbyKeyword(okA and arAttr)
		or HasLobbyKeyword(char.Parent and char.Parent.Name) then
		return true
	end

	local envId = GetSafeEnvId(plr)
	local teamId = GetSafeTeamId(plr)
	if envId == nil and teamId == nil and plr.Team == nil and not HasDuelOrMatchTag(plr) then
		return true
	end

	return false
end

local function GetEntityLocation(plrOrLp)
	local targetPlr = plrOrLp or LP
	if not targetPlr then
		return "lobby", "대상 없음"
	end

	if IsPlayerInLobbyState(LP) then
		return "lobby", "로비/대기 상태"
	end

	if targetPlr == LP then
		return "match", "매치/게임 참여 중"
	end

	if IsPlayerInLobbyState(targetPlr) then
		return "lobby", "대상 로비/대기 상태"
	end

	local myEnv = GetSafeEnvId(LP)
	local theirEnv = GetSafeEnvId(targetPlr)
	if myEnv then
		if theirEnv ~= myEnv then
			return "lobby", "다른 EnvironmentID"
		end
	elseif theirEnv then
		return "lobby", "대상만 EnvironmentID 보유"
	end

	return "match", "동일 구역/매치 대상"
end

Ctx.GetEntityLocation = GetEntityLocation
Ctx.IsPlayerInLobby = function(plr)
	local ok, loc = pcall(GetEntityLocation, plr or LP)
	return (not ok) or (loc == "lobby")
end

local function GetPlayerESPState(targetPlayer)
	local vis = (Set and Set.Visuals) or {}
	local lobbyCol = ResolveESPColor(vis.ESPLobbyColor, ESPColorPalette.Black)
	local teamCol = ResolveESPColor(vis.ESPTeamColor, ESPColorPalette.Blue)
	local enemyCol = ResolveESPColor(vis.ESPEnemyColor, ESPColorPalette.Red)

	if vis.ESPEnabled == false then
		return false, lobbyCol, "off"
	end

	local okLoc, loc = pcall(GetEntityLocation, targetPlayer)
	if not okLoc or loc == "lobby" then
		local enabled = (vis.ESPLobbyEnabled ~= false)
		return enabled, lobbyCol, "lobby"
	end

	if IsSameTeam(targetPlayer) then
		local enabled = (vis.ESPTeamEnabled ~= false)
		return enabled, teamCol, "team"
	end

	local enabled = (vis.ESPEnemyEnabled ~= false)
	return enabled, enemyCol, "enemy"
end

local function GetPlayerVisualColor(targetPlayer, isInfoLabel)
	local ok, col = pcall(function()
		local _, c = GetPlayerESPState(targetPlayer)
		return c
	end)
	return ok and col or ResolveESPColor(Set and Set.Visuals and Set.Visuals.ESPLobbyColor, ESPColorPalette.Black)
end

Ctx.GetPlayerVisualColor = GetPlayerVisualColor

local function IsInMatchContext()
	if IsUnloaded() then
		return false
	end
	local ok, loc, reason = pcall(GetEntityLocation, LP)
	if not ok or loc ~= "match" then
		pcall(SetBottomStatus, string.format("[위치: 로비/비매치] %s -> 작동 보류", tostring(reason or "상태확인")), Color3.fromRGB(255, 195, 90))
		return false
	end
	return true
end

Ctx.IsInMatchContext = IsInMatchContext

local function IsValidCombatTarget(targetPlayer, myHrp)
	if IsUnloaded() then
		return false
	end
	if not targetPlayer or targetPlayer == LP then
		return false
	end
	if not IsInMatchContext() then
		return false
	end

	local okLoc, tLoc, tReason = pcall(GetEntityLocation, targetPlayer)
	if not okLoc or tLoc ~= "match" then
		pcall(SetBottomStatus, string.format("[로비/비매치 제외] %s (%s)", tostring(targetPlayer.Name), tostring(tReason)), Color3.fromRGB(255, 175, 90))
		return false
	end

	if not IsEnemy(targetPlayer) then
		return false
	end

	if Ctx.IsWhitelisted then
		local okWl, isWl = pcall(Ctx.IsWhitelisted, targetPlayer)
		if okWl and isWl == true then
			return false
		end
	end

	local char = targetPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hrp or not hum or hum.Health <= 0 then
		return false
	end

	if char:FindFirstChildOfClass("ForceField") then
		pcall(SetBottomStatus, string.format("[무적 제외] %s (ForceField 활성)", tostring(targetPlayer.Name)), Color3.fromRGB(255, 175, 90))
		return false
	end

	return true
end

Ctx.IsValidCombatTarget = IsValidCombatTarget

local targetTrack = {
	player = nil,
	lastHp = nil,
	lastHitClock = 0,
}

local function ResetTargetTrack()
	targetTrack.player = nil
	targetTrack.lastHp = nil
	targetTrack.lastHitClock = 0
end

local function ShouldDropTarget(targetPlayer, myHrp, timeoutSec)
	local limit = tonumber(timeoutSec) or (Set and Set.Combat and tonumber(Set.Combat.StuckTargetTimeout)) or 2.5
	if limit < 0.5 then limit = 0.5 end
	if not IsValidCombatTarget(targetPlayer, myHrp) then
		ResetTargetTrack()
		return true
	end

	local char = targetPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		ResetTargetTrack()
		return true
	end

	local now = os.clock()
	if targetTrack.player ~= targetPlayer then
		targetTrack.player = targetPlayer
		targetTrack.lastHp = hum.Health
		targetTrack.lastHitClock = now
		return false
	end

	if hum.Health < (targetTrack.lastHp or hum.Health) - 0.5 then
		targetTrack.lastHp = hum.Health
		targetTrack.lastHitClock = now
		return false
	end

	if (now - targetTrack.lastHitClock) >= limit then
		local droppedName = tostring(targetPlayer.Name)
		ResetTargetTrack()
		pcall(SetBottomStatus, string.format("[교착 해제] %s 체력 변화 없음 (%.1fs) -> 다음 대상 전환", droppedName, limit), Color3.fromRGB(255, 120, 120))
		return true
	end

	return false
end

Ctx.ShouldDropTarget = ShouldDropTarget
Ctx.ResetTargetTrack = ResetTargetTrack

local HlC, IfC, Tracers = {}, {}, {}
local ThemeColors = {
	Green = Color3.fromRGB(0, 255, 120),
	Cyan = Color3.fromRGB(0, 255, 255),
	Red = Color3.fromRGB(255, 85, 85),
	Purple = Color3.fromRGB(170, 85, 255)
}

local function RegTQ()
	if Set and Set.Visuals and Set.Visuals.AutoScriptLoad and not Set.Unloaded then
		local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
		if type(q) == "function" then
			pcall(function()
				q([[if not game:IsLoaded() then game.Loaded:Wait() end repeat task.wait(0.1) until game:GetService("Players").LocalPlayer task.wait(0.5) pcall(function() loadstring(game:HttpGet("https://raw.githubusercontent.com/justhappy70524/just-happy-rivals/refs/heads/main/main.lua"))() end)]])
			end)
		end
	end
end

Ctx.QueueTeleport = RegTQ

pcall(function()
	t_i(Conns, LP.OnTeleport:Connect(function(state)
		if state == Enum.TeleportState.Started then
			RegTQ()
		end
	end))
end)

local function cKN(vN)
	if IsUnloaded() then return end
	local kg = Ctx.UI and Ctx.UI.KillGui
	if not kg or not kg.Parent then return end

	pcall(function()
		local f = I_n("Frame")
		f.Size = UDim2.new(0, 260, 0, 55)
		f.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
		f.BackgroundTransparency = 0.25
		f.BorderSizePixel = 0
		f.Parent = kg

		local b = I_n("Frame")
		b.Size = UDim2.new(0, 5, 1, 0)
		b.BackgroundColor3 = ThemeColors[Set.Visuals and Set.Visuals.ThemeColor] or Color3.fromRGB(0, 255, 120)
		b.BorderSizePixel = 0
		b.BackgroundTransparency = 0
		b.Parent = f

		local pd = I_n("UIPadding")
		pd.PaddingLeft = UDim.new(0, 15)
		pd.PaddingTop = UDim.new(0, 6)
		pd.Parent = f

		local t = I_n("TextLabel")
		t.Size = UDim2.new(1, 0, 0, 20)
		t.BackgroundTransparency = 1
		t.Text = "Player Elimination"
		t.Font = Enum.Font.GothamBold
		t.TextSize = 14
		t.TextColor3 = Color3.fromRGB(255, 255, 255)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Parent = f

		local st = I_n("TextLabel")
		st.Size = UDim2.new(1, 0, 0, 20)
		st.Position = UDim2.new(0, 0, 0, 20)
		st.BackgroundTransparency = 1
		st.Text = "Eliminated " .. tostring(vN)
		st.Font = Enum.Font.Gotham
		st.TextSize = 12
		st.TextColor3 = Color3.fromRGB(220, 220, 220)
		st.TextXAlignment = Enum.TextXAlignment.Left
		st.Parent = f

		t_d(3, function()
			if IsUnloaded() or not f.Parent then return end
			pcall(function()
				local fI = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				local t1 = TweenService:Create(f, fI, { BackgroundTransparency = 1 })
				local t2 = TweenService:Create(b, fI, { BackgroundTransparency = 1 })
				local t3 = TweenService:Create(t, fI, { TextTransparency = 1 })
				local t4 = TweenService:Create(st, fI, { TextTransparency = 1 })
				t1:Play() t2:Play() t3:Play() t4:Play()
				t1.Completed:Connect(function()
					pcall(function() f:Destroy() end)
				end)
			end)
		end)
	end)
end

local function cIG(c)
	local bg = I_n("BillboardGui")
	bg.Name = "JHInfo"
	bg.AlwaysOnTop = true
	bg.Size = UDim2.new(0, 180, 0, 36)
	bg.Adornee = c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
	bg.StudsOffset = V_n(0, 3.5, 0)

	local l = I_n("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(255, 255, 255)
	l.TextSize = 12
	l.Font = Enum.Font.GothamBold
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	l.TextYAlignment = Enum.TextYAlignment.Bottom
	l.Parent = bg

	bg.Parent = c
	return l
end

local function UnS()
	ResetTargetTrack()
	if Set then Set.Unloaded = true end
	if _G.JustHappyCurrentToken == Ctx.Token then
		_G.JustHappyCurrentToken = nil
	end
	for _, c in ipairs(Conns) do
		if c and c.Connected then
			pcall(function() c:Disconnect() end)
		end
	end
	t_c(Conns)

	pcall(function()
		if statusGui then statusGui:Destroy() end
		statusGui, statusLabel = nil, nil
		if Ctx.UI then
			if Ctx.UI.ProfileGui then Ctx.UI.ProfileGui:Destroy() end
			if Ctx.UI.MainGui then Ctx.UI.MainGui:Destroy() end
			if Ctx.UI.ToggleGui then Ctx.UI.ToggleGui:Destroy() end
			if Ctx.UI.CrosshairGui then Ctx.UI.CrosshairGui:Destroy() end
			if Ctx.UI.KillGui then Ctx.UI.KillGui:Destroy() end
		end
	end)

	for _, h in pairs(HlC) do
		if h and h.Parent then pcall(function() h:Destroy() end) end
	end
	t_c(HlC)

	for _, l in pairs(IfC) do
		if l and l.Parent then pcall(function() l.Parent:Destroy() end) end
	end
	t_c(IfC)

	for _, line in pairs(Tracers) do
		pcall(function() line:Destroy() end)
	end
	t_c(Tracers)

	pcall(function()
		local c = LP.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if h then
			h.AutoRotate = true
			h.PlatformStand = false
		end
		if r then r.AssemblyAngularVelocity = V_z end
		local t = c and (c:FindFirstChild("Torso") or c:FindFirstChild("LowerTorso"))
		local rJ = r and r:FindFirstChild("RootJoint") or (t and t:FindFirstChild("Root"))
		local hd = c and c:FindFirstChild("Head")
		local nk = t and t:FindFirstChild("Neck") or (hd and hd:FindFirstChild("Neck"))
		if rJ then rJ.C0 = C_n(0, 0, 0) * C_a(m_rd(-90), 0, m_rd(180)) end
		if nk then nk.C0 = C_n(0, 1, 0) * C_a(0, 0, 0) end
		if c then
			for _, pt in ipairs(c:GetChildren()) do
				if pt:IsA("BasePart") then pt.CanCollide = true end
			end
		end
	end)
end

Ctx.Unload = UnS
_G.JustHappyUnload = UnS

EnsureBottomStatusGui()

local fpsC, cRot, pSA = 0, 0, false
t_s(function()
	while true do
		if IsUnloaded() then break end
		pcall(function()
			local prF = Ctx.UI and Ctx.UI.ProfileGui and Ctx.UI.ProfileGui:FindFirstChildOfClass("Frame")
			local prT = Ctx.UI and Ctx.UI.ProfileLabel

			pcall(function() Stats:GetRealInboundPing() end)
			local cFPS = fpsC
			fpsC = 0

			if prT and prT.Parent then
				prT.Text = string.format("JH | Just_Happy Premium v1 | Active | %s | %d FPS", tostring(LP and LP.Name or ""), cFPS)
				if not pSA and prF and prF.Parent then
					pcall(function()
						local tS = TextService:GetTextSize(prT.Text, prT.TextSize, prT.Font, Vector2.new(9999, 36))
						prF.Size = UDim2.new(0, tS.X + 30, 0, 36)
						pSA = true
					end)
				end
			end

			if Set.Combat and Set.Combat.AutoPickWeapons and Ctx.PickWeapons then
				pcall(Ctx.PickWeapons)
			end
			if Set.Matchmaking and Set.Matchmaking.AutoJoin and Ctx.JoinMatch then
				pcall(Ctx.JoinMatch)
			end

			local pA = Players:GetPlayers()
			local vis = Set.Visuals or {}
			local showHP = (vis.ESPShowHP == true)
			local showDist = (vis.ESPShowDist == true)
			local anyInfo = showHP or showDist
			local mC = LP and LP.Character
			local mH = mC and mC:FindFirstChild("HumanoidRootPart")

			for i = 1, #pA do
				local p = pA[i]
				if p and p ~= LP then
					local c = p.Character
					if c and c:FindFirstChild("HumanoidRootPart") then
						local isAlive = false
						local hum = c:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 then isAlive = true end

						local espEnabled, espColor = GetPlayerESPState(p)

						if espEnabled and isAlive then
							local h = HlC[p]
							if not h or h.Parent ~= c then
								h = c:FindFirstChild("JHESP") or I_n("Highlight")
								h.Name = "JHESP"
								h.FillTransparency = 0.4
								h.Adornee = c
								h.Parent = c
								HlC[p] = h
							end
							h.FillColor = espColor
							h.OutlineColor = espColor
							h.Enabled = true
						else
							local h = HlC[p] or c:FindFirstChild("JHESP")
							if h then pcall(function() h:Destroy() end) HlC[p] = nil end
						end

						if anyInfo and isAlive then
							local l = IfC[p]
							if not l or l.Parent == nil or l.Parent.Parent ~= c then
								pcall(function() if c:FindFirstChild("JHInfo") then c.JHInfo:Destroy() end end)
								l = cIG(c)
								IfC[p] = l
							end
							local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
							if h and r and l then
								local infoParts = {}
								if showHP then
									t_i(infoParts, string.format("[HP: %d/%d]", m_ro(h.Health), m_ro(h.MaxHealth)))
								end
								if showDist and mH then
									t_i(infoParts, string.format("[DIST: %d studs]", m_ro((r.Position - mH.Position).Magnitude)))
								end
								if #infoParts > 0 then
									l.Text = table.concat(infoParts, "\n")
									l.TextColor3 = espColor
									l.Visible = true
								else
									l.Visible = false
								end
							end
						else
							local l = IfC[p]
							if l then pcall(function() if l.Parent then l.Parent:Destroy() end end) IfC[p] = nil end
							pcall(function() if c:FindFirstChild("JHInfo") then c.JHInfo:Destroy() end end)
						end
					else
						if HlC[p] then pcall(function() HlC[p]:Destroy() end) HlC[p] = nil end
						if IfC[p] then pcall(function() IfC[p].Parent:Destroy() end) IfC[p] = nil end
					end
				end
			end
		end)

		t_w(0.5)
	end
end)

local lTC = nil
local rSC
rSC = RunService.RenderStepped:Connect(function()
	if IsUnloaded() then
		if rSC then pcall(function() rSC:Disconnect() end) end
		for _, line in pairs(Tracers) do pcall(function() line:Destroy() end) end
		t_c(Tracers)
		return
	end

	pcall(function()
		fpsC = fpsC + 1
		local mC, cC = LP and LP.Character, Workspace.CurrentCamera
		local cCn = Ctx.UI and Ctx.UI.CrosshairCenter

		for p, line in pairs(Tracers) do
			if not p or not p.Parent or not Players:FindFirstChild(p.Name) then
				pcall(function() line:Destroy() end)
				Tracers[p] = nil
			end
		end

		if hasDrawing and Set.Visuals and Set.Visuals.ESPEnabled and mC and mC:FindFirstChild("HumanoidRootPart") and cC then
			local screenSize = cC.ViewportSize
			local startPos = Vector2.new(screenSize.X / 2, screenSize.Y)
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
					local hum = p.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						local espEnabled, espColor = GetPlayerESPState(p)
						if espEnabled then
							local hrp = p.Character.HumanoidRootPart
							local screenPos, onScreen = cC:WorldToViewportPoint(hrp.Position)
							if onScreen then
								local line = Tracers[p]
								if not line then
									local okL, created = pcall(function() return Drawing.new("Line") end)
									if okL and created then
										created.Thickness = 1.5
										created.Transparency = 0.7
										Tracers[p] = created
										line = created
									end
								end
								if line then
									line.Color = espColor
									line.From = startPos
									line.To = Vector2.new(screenPos.X, screenPos.Y)
									line.Visible = true
								end
							elseif Tracers[p] then
								Tracers[p].Visible = false
							end
						elseif Tracers[p] then
							Tracers[p].Visible = false
						end
					elseif Tracers[p] then
						Tracers[p].Visible = false
					end
				elseif Tracers[p] then
					Tracers[p].Visible = false
				end
			end
		else
			for _, line in pairs(Tracers) do
				pcall(function() line.Visible = false end)
			end
		end

		if Set.Teleport and (Set.Teleport.LoopTPTo or Set.Teleport.AutoEnemyTP) then
			if not Set.Teleport.HemiTPEnabled and not Set.Teleport.MultiTPEnabled and IsInMatchContext() and Ctx.StepTargetTP then
				pcall(Ctx.StepTargetTP)
			end
		end

		if mC and mC:FindFirstChild("HumanoidRootPart") and mC:FindFirstChildOfClass("Humanoid") then
			if lTC and lTC.Parent then
				local lH = lTC:FindFirstChildOfClass("Humanoid")
				if lH and lH.Health <= 0 then
					local dN = lTC.Name
					lTC = nil
					t_s(function() pcall(cKN, dN) end)
				end
			end

			if Set.Movement and Set.Movement.NoclipEnabled then
				for _, pt in ipairs(mC:GetChildren()) do
					if pt:IsA("BasePart") then
						pt.CanCollide = false
					end
				end
			end
		end

		if cCn and cCn.Parent then
			if Set.Visuals and Set.Visuals.CrosshairEnabled then
				cCn.Visible = true
				cRot = (cRot + (tonumber(Set.Visuals.CrosshairSpeed) or 4)) % 360
				cCn.Rotation = cRot
			else
				cCn.Visible = false
			end
		end
	end)
end)

t_i(Conns, rSC)
RegTQ()
