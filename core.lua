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

local LOBBY_CENTER = V_n(1305.4, -657.0, 1083.3)
local LOBBY_RADIUS = 300
local cachedLobbyCenter = LOBBY_CENTER
local lastLobbyAnchorUpdate = 0

local COLOR_LOBBY = Color3.fromRGB(12, 12, 14)
local COLOR_ENEMY = Color3.fromRGB(255, 45, 45)
local COLOR_ALLY = Color3.fromRGB(45, 140, 255)
local COLOR_INFO_ENEMY = Color3.fromRGB(255, 85, 85)
local COLOR_INFO_ALLY = Color3.fromRGB(85, 170, 255)

local statusGui, statusLabel
local lastStatusText = ""
local lastStatusClock = 0

local function IsUnloaded()
	return (not Set) or (Set.Unloaded == true) or (Ctx.Token and _G.JustHappyCurrentToken ~= Ctx.Token)
end

local function HasLobbyKeyword(str)
	local low = s_l(tostring(str or ""))
	if low == "" then return false end
	return string.find(low, "lobby", 1, true) ~= nil
		or string.find(low, "waiting", 1, true) ~= nil
		or string.find(low, "shootingrange", 1, true) ~= nil
		or string.find(low, "menu", 1, true) ~= nil
end

local function HasExplicitMatchSignal(plr, char)
	if plr then
		if plr:GetAttribute("InMatch") == true then return true end
		local matchId = plr:GetAttribute("MatchId") or plr:GetAttribute("MatchID") or plr:GetAttribute("RoundId")
		if matchId ~= nil and tostring(matchId) ~= "" then return true end
		local envId = plr:GetAttribute("EnvironmentID")
		if envId ~= nil and tostring(envId) ~= "" and not HasLobbyKeyword(envId) then
			return true
		end
	end
	if char then
		if char:GetAttribute("InMatch") == true then return true end
		local envId = char:GetAttribute("EnvironmentID")
		if envId ~= nil and tostring(envId) ~= "" and not HasLobbyKeyword(envId) then
			return true
		end
	end
	return false
end

local function HasAnyLobbyAttribute(inst)
	if not inst or not inst.GetAttributes then return false end
	local ok, attrs = pcall(function() return inst:GetAttributes() end)
	if not ok or type(attrs) ~= "table" then return false end
	for k, v in pairs(attrs) do
		local lk = s_l(tostring(k))
		if lk == "inlobby" and v == true then
			return true
		end
		if lk == "inmatch" and v == false then
			return true
		end
		if type(v) == "string" and HasLobbyKeyword(v) then
			return true
		end
		if HasLobbyKeyword(lk) and (v == true or (type(v) == "string" and v ~= "")) then
			return true
		end
	end
	return false
end

local function GetLobbyAnchor()
	local now = os.clock()
	if (now - lastLobbyAnchorUpdate) < 5 then
		return cachedLobbyCenter, LOBBY_RADIUS
	end
	lastLobbyAnchorUpdate = now

	local lobbyFolder = Workspace:FindFirstChild("Lobby")
	if lobbyFolder then
		local sumPos, cnt = V_z, 0
		for _, d in ipairs(lobbyFolder:GetDescendants()) do
			if d:IsA("BasePart") then
				sumPos = sumPos + d.Position
				cnt = cnt + 1
				if cnt >= 60 then break end
			end
		end
		if cnt > 0 then
			cachedLobbyCenter = sumPos / cnt
			return cachedLobbyCenter, LOBBY_RADIUS
		end
	end

	return LOBBY_CENTER, LOBBY_RADIUS
end

local function GetEntityLocation(plrOrLp)
	local targetPlr = plrOrLp or LP
	if not targetPlr then
		return "lobby", "대상 없음"
	end

	local char = targetPlr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	if targetPlr:GetAttribute("InLobby") == true or targetPlr:GetAttribute("InMatch") == false then
		return "lobby", "속성(InLobby/InMatch)"
	end

	if HasAnyLobbyAttribute(targetPlr) or HasAnyLobbyAttribute(char) then
		return "lobby", "로비 속성/상태 감지"
	end

	if not char or not hrp then
		return "lobby", "캐릭터/HRP 없음"
	end

	if HasLobbyKeyword(char:GetAttribute("State"))
		or HasLobbyKeyword(char:GetAttribute("Zone"))
		or HasLobbyKeyword(char:GetAttribute("Area"))
		or HasLobbyKeyword(char.Parent and char.Parent.Name) then
		return "lobby", "캐릭터 구역/폴더"
	end

	if HasExplicitMatchSignal(targetPlr, char) then
		return "match", "매치 속성 확인"
	end

	local lobbyCenter, lobbyRadius = GetLobbyAnchor()
	local distToLobby = (hrp.Position - lobbyCenter).Magnitude
	if distToLobby <= lobbyRadius then
		return "lobby", string.format("로비 중심 %.0f studs 내", distToLobby)
	end

	return "match", "매치 좌표/상태"
end

Ctx.GetEntityLocation = GetEntityLocation
Ctx.IsPlayerInLobby = function(plr)
	local loc = GetEntityLocation(plr or LP)
	return loc == "lobby"
end

local function NormalizeTeamValue(val)
	if val == nil then return nil end
	local s = s_l(tostring(val))
	s = string.gsub(s, "^team[_:%-%s]*", "")
	if s == "" then return nil end
	return s
end

local function CollectTeamSignals(plr)
	local signals = {}
	if not plr then return signals end

	local attrKeys = { "TeamID", "TeamId", "Team", "Squad", "SquadID", "Side", "Faction" }
	for _, k in ipairs(attrKeys) do
		local v = plr:GetAttribute(k)
		local norm = NormalizeTeamValue(v)
		if norm then
			t_i(signals, k .. ":" .. norm)
		end
	end

	if plr.Team then
		local tn = NormalizeTeamValue(plr.Team.Name)
		if tn then
			t_i(signals, "team:" .. tn)
		end
	end

	if plr.Neutral == false and plr.TeamColor then
		local cn = NormalizeTeamValue(plr.TeamColor.Name)
		if cn then
			t_i(signals, "color:" .. cn)
		end
	end

	return signals
end

local function IsSameTeam(targetPlayer)
	if not targetPlayer or not LP then
		return false
	end
	if targetPlayer == LP then
		return true
	end

	if Set and Set.Combat and Set.Combat.TeamCheck == false then
		return false
	end

	if LP.Team and targetPlayer.Team and LP.Team == targetPlayer.Team then
		return true
	end

	if LP.Neutral == false and targetPlayer.Neutral == false and LP.TeamColor and targetPlayer.TeamColor and LP.TeamColor == targetPlayer.TeamColor then
		return true
	end

	local myTeamId = NormalizeTeamValue(LP:GetAttribute("TeamID") or LP:GetAttribute("TeamId") or LP:GetAttribute("Team"))
	local theirTeamId = NormalizeTeamValue(targetPlayer:GetAttribute("TeamID") or targetPlayer:GetAttribute("TeamId") or targetPlayer:GetAttribute("Team"))
	if myTeamId and theirTeamId then
		return myTeamId == theirTeamId
	end

	local mySignals = CollectTeamSignals(LP)
	local theirSignals = CollectTeamSignals(targetPlayer)
	for _, ms in ipairs(mySignals) do
		for _, ts in ipairs(theirSignals) do
			if ms == ts then
				return true
			end
		end
	end

	return false
end

local function IsEnemy(targetPlayer)
	if not targetPlayer or targetPlayer == LP then
		return false
	end
	if GetEntityLocation(LP) == "lobby" or GetEntityLocation(targetPlayer) == "lobby" then
		return false
	end
	if IsSameTeam(targetPlayer) then
		return false
	end
	return true
end

local function GetPlayerVisualColor(targetPlayer, isInfoLabel)
	if GetEntityLocation(targetPlayer) == "lobby" then
		return COLOR_LOBBY
	end
	local isEnemy = IsEnemy(targetPlayer)
	local isWL = (Ctx.IsWhitelisted and Ctx.IsWhitelisted(targetPlayer)) or false
	local isTarget = isEnemy and not isWL
	if isInfoLabel then
		return isTarget and COLOR_INFO_ENEMY or COLOR_INFO_ALLY
	end
	return isTarget and COLOR_ENEMY or COLOR_ALLY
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
		local pg = LP:FindFirstChild("PlayerGui")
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
		local pg = LP:FindFirstChild("PlayerGui")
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

local function IsInMatchContext()
	if IsUnloaded() then
		return false
	end
	local loc, reason = GetEntityLocation(LP)
	if loc == "lobby" then
		SetBottomStatus(string.format("[위치: 로비] %s -> 작동 보류", reason), Color3.fromRGB(255, 195, 90))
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

	local tLoc, tReason = GetEntityLocation(targetPlayer)
	if tLoc == "lobby" then
		SetBottomStatus(string.format("[로비 제외] %s (%s)", targetPlayer.Name, tReason), Color3.fromRGB(255, 175, 90))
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

	if HasLobbyKeyword(targetPlayer:GetAttribute("State"))
		or HasLobbyKeyword(targetPlayer:GetAttribute("Status"))
		or HasLobbyKeyword(targetPlayer:GetAttribute("Zone"))
		or HasLobbyKeyword(targetPlayer:GetAttribute("Area")) then
		SetBottomStatus(string.format("[로비 제외] %s (플레이어 로비 속성)", targetPlayer.Name), Color3.fromRGB(255, 175, 90))
		return false
	end

	local char = targetPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hrp or not hum or hum.Health <= 0 then
		return false
	end

	if char:FindFirstChildOfClass("ForceField") then
		SetBottomStatus(string.format("[무적 제외] %s (ForceField 활성)", targetPlayer.Name), Color3.fromRGB(255, 175, 90))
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
	local limit = timeoutSec or (Set and Set.Combat and Set.Combat.StuckTargetTimeout) or 2.5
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
		local droppedName = targetPlayer.Name
		ResetTargetTrack()
		SetBottomStatus(string.format("[교착 해제] %s 체력 변화 없음 (%.1fs) -> 다음 대상 전환", droppedName, limit), Color3.fromRGB(255, 120, 120))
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
		if q then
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
		if IsUnloaded() then return end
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
end

local function cIG(c)
	local bg = I_n("BillboardGui")
	bg.Name = "JHInfo"
	bg.AlwaysOnTop = true
	bg.Size = UDim2.new(0, 200, 0, 50)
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
		if r then
			r.Anchored = false
			r.AssemblyAngularVelocity = V_z
		end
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
		Workspace.FallenPartsDestroyHeight = -500
	end)
end

Ctx.Unload = UnS
_G.JustHappyUnload = UnS

EnsureBottomStatusGui()

local fpsC, cRot, pSA = 0, 0, false
t_s(function()
	while true do
		if IsUnloaded() then break end
		local prF = Ctx.UI and Ctx.UI.ProfileGui and Ctx.UI.ProfileGui:FindFirstChildOfClass("Frame")
		local prT = Ctx.UI and Ctx.UI.ProfileLabel

		pcall(function() Stats:GetRealInboundPing() end)
		local cFPS = fpsC
		fpsC = 0

		if prT then
			prT.Text = string.format("JH | Just_Happy Premium v1 | Active | %s | %d FPS", LP.Name, cFPS)
			if not pSA and prF then
				pcall(function()
					local tS = TextService:GetTextSize(prT.Text, prT.TextSize, prT.Font, Vector2.new(9999, 36))
					prF.Size = UDim2.new(0, tS.X + 30, 0, 36)
					pSA = true
				end)
			end
		end

		if Set.Combat and Set.Combat.AutoPickWeapons and Ctx.PickWeapons then
			Ctx.PickWeapons()
		end
		if Set.Matchmaking and Set.Matchmaking.AutoJoin and Ctx.JoinMatch then
			Ctx.JoinMatch()
		end

		local pA = Players:GetPlayers()
		local eE = Set.Visuals and Set.Visuals.ESPEnabled
		local iE = Set.Visuals and Set.Visuals.ESPInfoEnabled
		local mC = LP.Character
		local mH = mC and mC:FindFirstChild("HumanoidRootPart")

		for i = 1, #pA do
			local p = pA[i]
			if p ~= LP then
				local c = p.Character
				if c and c:FindFirstChild("HumanoidRootPart") then
					local isAlive = false
					local hum = c:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then isAlive = true end

					if eE and isAlive then
						local h = HlC[p]
						if not h or h.Parent ~= c then
							h = c:FindFirstChild("JHESP") or I_n("Highlight")
							h.Name = "JHESP"
							h.FillTransparency = 0.4
							h.Adornee = c
							h.Parent = c
							HlC[p] = h
						end
						local espColor = GetPlayerVisualColor(p, false)
						h.FillColor = espColor
						h.OutlineColor = espColor
						h.Enabled = true
					else
						local h = HlC[p] or c:FindFirstChild("JHESP")
						if h then pcall(function() h:Destroy() end) HlC[p] = nil end
					end

					if iE and isAlive then
						local l = IfC[p]
						if not l or l.Parent == nil or l.Parent.Parent ~= c then
							pcall(function() if c:FindFirstChild("JHInfo") then c.JHInfo:Destroy() end end)
							l = cIG(c)
							IfC[p] = l
						end
						local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
						if h and r and mH then
							local hp, mHp, dt, cW = m_ro(h.Health), m_ro(h.MaxHealth), m_ro((r.Position - mH.Position).Magnitude), "Bare Hands"
							local tl = c:FindFirstChildOfClass("Tool")
							if tl then cW = tl.Name end
							l.Text = string.format("[HP: %d/%d]\n[DIST: %d studs]\n[WEAPON: %s]", hp, mHp, dt, cW)
							l.TextColor3 = GetPlayerVisualColor(p, true)
							l.Visible = true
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

		t_w(0.5)
	end
end)

local lTC = nil
local rSC
rSC = RunService.RenderStepped:Connect(function()
	if IsUnloaded() then
		if rSC then rSC:Disconnect() end
		for _, line in pairs(Tracers) do pcall(function() line:Destroy() end) end
		t_c(Tracers)
		return
	end

	fpsC = fpsC + 1
	local mC, cC = LP.Character, Workspace.CurrentCamera
	local cCn = Ctx.UI and Ctx.UI.CrosshairCenter

	for p, line in pairs(Tracers) do
		if not Players:FindFirstChild(p.Name) then
			pcall(function() line:Destroy() end)
			Tracers[p] = nil
		end
	end

	if Set.Visuals and Set.Visuals.ESPEnabled and mC and mC:FindFirstChild("HumanoidRootPart") and cC then
		local screenSize = cC.ViewportSize
		local startPos = Vector2.new(screenSize.X / 2, screenSize.Y)
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local hrp = p.Character.HumanoidRootPart
					local screenPos, onScreen = cC:WorldToViewportPoint(hrp.Position)
					if onScreen then
						local line = Tracers[p]
						if not line then
							line = Drawing.new("Line")
							line.Thickness = 1.5
							line.Transparency = 0.7
							Tracers[p] = line
						end
						line.Color = GetPlayerVisualColor(p, false)
						line.From = startPos
						line.To = Vector2.new(screenPos.X, screenPos.Y)
						line.Visible = true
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
			line.Visible = false
		end
	end

	if Set.Teleport and (Set.Teleport.LoopTPTo or Set.Teleport.AutoEnemyTP) then
		if not Set.Teleport.HemiTPEnabled and not Set.Teleport.MultiTPEnabled and IsInMatchContext() and Ctx.StepTargetTP then
			pcall(Ctx.StepTargetTP)
		end
	end

	if mC and mC:FindFirstChild("HumanoidRootPart") and mC:FindFirstChildOfClass("Humanoid") then
		local h = mC:FindFirstChildOfClass("Humanoid")
		if lTC and lTC.Parent then
			local lH = lTC:FindFirstChildOfClass("Humanoid")
			if lH and lH.Health <= 0 then
				local dN = lTC.Name
				lTC = nil
				t_s(function() pcall(cKN, dN) end)
			end
		end

		if Set.Movement and Set.Movement.AntiVoid and h.Health > 0 then
			pcall(function()
				if Workspace.FallenPartsDestroyHeight ~= -2000000 then
					Workspace.FallenPartsDestroyHeight = -2000000
				end
			end)
		elseif Set.Movement and not Set.Movement.AntiVoid and h.Health > 0 then
			pcall(function()
				if Workspace.FallenPartsDestroyHeight ~= -500 then
					Workspace.FallenPartsDestroyHeight = -500
				end
			end)
		end

		if Set.Movement and Set.Movement.NoclipEnabled then
			for _, pt in ipairs(mC:GetChildren()) do
				if pt:IsA("BasePart") then
					pt.CanCollide = false
				end
			end
		end
	end

	if cCn then
		if Set.Visuals and Set.Visuals.CrosshairEnabled then
			cCn.Visible = true
			cRot = (cRot + (Set.Visuals.CrosshairSpeed or 4)) % 360
			cCn.Rotation = cRot
		else
			cCn.Visible = false
		end
	end
end)

t_i(Conns, rSC)
RegTQ()
