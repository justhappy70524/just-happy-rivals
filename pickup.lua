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

local function CollectDropPositions(root, maxDist, hrpPos, outList)
	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("BasePart") then
			local dist = (desc.Position - hrpPos).Magnitude
			if dist <= maxDist then
				table.insert(outList, { pos = desc.Position, dist = dist })
			end
		end
	end
end

local function FindNearestDrop(maxDist)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local dropFolder = Workspace:FindFirstChild("_Drop")
	if not dropFolder then return nil end

	local candidates = {}
	CollectDropPositions(dropFolder, maxDist or 250, hrp.Position, candidates)

	local bestPos, bestDist = nil, math.huge
	for _, item in ipairs(candidates) do
		if item.dist < bestDist then
			bestDist = item.dist
			bestPos = item.pos
		end
	end
	return bestPos
end

Ctx.FindNearestDrop = FindNearestDrop

t_s(function()
	while true do
		local Set = Ctx.Set
		if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token then break end
		if Set.AutoPickup ~= false then
			pcall(function()
				local char = LP.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local dropPos = FindNearestDrop(250)
					if dropPos then
						Ctx.IsPickingUpDrop = true
						local deadline = os.clock() + 0.45
						while os.clock() < deadline do
							local curSet = Ctx.Set
							if not curSet or curSet.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or curSet.AutoPickup == false then break end
							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							char:PivotTo(C_n(dropPos))
							hum:MoveTo(dropPos)
							t_w(0.03)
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
