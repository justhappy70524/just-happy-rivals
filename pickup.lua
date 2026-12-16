local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local V_z = Vector3.zero
local C_n = CFrame.new
local t_w, t_s = task.wait, task.spawn

local Set = Ctx.Set
if Set and Set.AutoPickup == nil then
	Set.AutoPickup = true
end

local function GetItemPos(item)
	if not item or not item.Parent then return nil end
	if item:IsA("BasePart") then
		return item.Position
	elseif item:IsA("Model") then
		local pri = item:FindFirstChild("Primary") or item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
		if pri and pri:IsA("BasePart") then
			return pri.Position
		end
	end
	return nil
end

local function FindNearestDrop(maxDist)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local dropFolder = Workspace:FindFirstChild("_Drop")
	if not dropFolder then return nil end

	local bestPos, bestDist = nil, maxDist or 250
	for _, child in ipairs(dropFolder:GetChildren()) do
		local pos = GetItemPos(child)
		if pos then
			local dist = (pos - hrp.Position).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestPos = pos
			end
		end
	end
	return bestPos
end

Ctx.FindNearestDrop = FindNearestDrop

t_s(function()
	while true do
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.AutoPickup then
			pcall(function()
				local char = LP.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local dropPos = FindNearestDrop(250)
					if dropPos then
						Ctx.IsPickingUpDrop = true
						local deadline = os.clock() + 0.35
						while os.clock() < deadline do
							if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or not Set.AutoPickup then break end
							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							hrp.CFrame = C_n(dropPos + Vector3.new(0, 1, 0))
							t_w(0.02)
						end
						Ctx.IsPickingUpDrop = false
					end
				end
			end)
		else
			Ctx.IsPickingUpDrop = false
		end
		t_w(0.1)
	end
end)
