local Ctx = _G.JH_Ctx or {}
_G.JH_Ctx = Ctx

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local V_z = Vector3.zero
local C_n = CFrame.new
local s_l = string.lower
local t_w, t_s = task.wait, task.spawn

local Set = Ctx.Set
if Set and Set.AutoPickup == nil then
	Set.AutoPickup = true
end

local DropKeywords = {
	"health", "heal", "medkit", "med", "hp",
	"ammo", "bullet", "bullets", "mag", "pickup", "drop"
}

local IgnoreKeywords = {
	"viewmodel", "viewmodels", "fakemass", "chamber",
	"reloadbullets", "bulletholder", "leftitem", "rightitem", "camera"
}

local function IsIgnoredPath(fullName)
	local low = s_l(fullName or "")
	for i = 1, #IgnoreKeywords do
		if string.find(low, IgnoreKeywords[i], 1, true) then
			return true
		end
	end
	return false
end

local function LooksLikeDrop(inst)
	if not inst or not inst.Parent then return false end
	if not (inst:IsA("BasePart") or inst:IsA("Model")) then return false end

	local fullName = inst:GetFullName()
	if IsIgnoredPath(fullName) then
		return false
	end

	local name = s_l(inst.Name)
	for i = 1, #DropKeywords do
		if string.find(name, DropKeywords[i], 1, true) then
			return true
		end
	end

	for _, attrName in ipairs({"DropType", "PickupType", "ItemType", "Type"}) do
		local val = inst:GetAttribute(attrName)
		if type(val) == "string" then
			local vLow = s_l(val)
			for i = 1, #DropKeywords do
				if string.find(vLow, DropKeywords[i], 1, true) then
					return true
				end
			end
		end
	end

	return false
end

local function GetDropPosition(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		local pri = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		if pri then return pri.Position end
	end
	return nil
end

local function FindNearestDrop(maxDist)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local bestPos, bestDist = nil, maxDist or 140
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if LooksLikeDrop(desc) then
			local pos = GetDropPosition(desc)
			if pos then
				local dist = (pos - hrp.Position).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestPos = pos
				end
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
					local dropPos = FindNearestDrop(140)
					if dropPos then
						Ctx.IsPickingUpDrop = true
						local deadline = os.clock() + 0.35
						while os.clock() < deadline do
							if not Set or Set.Unloaded or _G.JustHappyCurrentToken ~= Ctx.Token or not Set.AutoPickup then break end
							hrp.AssemblyLinearVelocity = V_z
							hrp.AssemblyAngularVelocity = V_z
							hrp.CFrame = C_n(dropPos + Vector3.new(0, 1.5, 0))
							t_w(0.03)
						end
						Ctx.IsPickingUpDrop = false
					end
				end
			end)
		else
			Ctx.IsPickingUpDrop = false
		end
		t_w(0.75)
	end
end)
