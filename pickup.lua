local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local V_z = Vector3.zero
local C_n = CFrame.new
local t_w, t_s = task.wait, task.spawn

if Ctx.Set and Ctx.Set.AutoPickup == nil then
	Ctx.Set.AutoPickup = true
end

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

local function FindNearestDropPart(maxDist)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local folder = GetDropFolder()
	if not folder then return nil end

	local bestPart, bestDist = nil, maxDist or 250
	for _, child in ipairs(folder:GetChildren()) do
		local part = GetDropPart(child)
		if part then
			local dist = (part.Position - hrp.Position).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestPart = part
			end
		end
	end
	return bestPart
end

Ctx.FindNearestDropPart = FindNearestDropPart

t_s(function()
	while true do
		local Set = Ctx.Set
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.AutoPickup ~= false then
			pcall(function()
				local char = LP.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char and hrp and hum and hum.Health > 0 then
					local targetPart = FindNearestDropPart(250)
					if targetPart and targetPart.Parent then
						Ctx.IsPickingUpDrop = true
						local deadline = os.clock() + 0.25
						while os.clock() < deadline do
							local curSet = Ctx.Set
							if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or curSet.AutoPickup == false then break end
							if not targetPart or not targetPart.Parent then break end
							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							char:PivotTo(C_n(targetPart.Position + Vector3.new(0, 1, 0)))
							t_w(0.02)
						end
						Ctx.IsPickingUpDrop = false
					end
				end
			end)
		else
			Ctx.IsPickingUpDrop = false
		end
		t_w(0.12)
	end
end)
